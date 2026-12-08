// headless runner for the game tests (bin/test.js, built by src/project_test.hxml)
//
// usage: node tools/test.mjs [--quick] [--suite all|smoke|fuzz] [--start s1,s2] [--seed N]
//                            [--count N] [--steps N] [--trace] [--report FILE] [--raw FILE]
//        --suite l2 plays the level 2 balancing bot from tests/saves/l2-*; --report writes its tables
//        node tools/test.mjs --run <id>        one run, as a failure's replay line prints it
//   or:  make test [args="..."]   /   cd src && make (runs --quick)
//
// TWO ROLES. Without --run this is the PARENT: it asks bin/test.js for the suite's run ids
// (--plan), spawns one child process per id, pools them over the cores and prints the summary. With
// --run it is a CHILD: it installs the shim below and loads bin/test.js, which plays that one run.
// A process per run is the point — see the header of src/test/Headless.hx.
//
// THE SHIM. This runs the REAL game: Game, UI, GameScene, render.View, Sounds and Images are all
// constructed and called. Only the LEAF browser APIs underneath them are stubbed — THREE, the DOM,
// WebAudio — with the bottomless proxy tools/genrun.mjs uses. That split is the whole design: a
// stubbed game.scene or game.ui would hand logic a truthy proxy wherever it reads a value back
// (view3d.liftDepart, the play* booleans, scene.images job data), and logic would silently take
// the wrong branch. Read-backs from real Haxe objects are real; render.View is never shown, so its
// `running` stays false and every play* call answers "not handled" exactly as it does off-3D.
//
// what is NOT a bottomless proxy, and why each one has to be real:
//   - the canvas: its width/height size AreaGame.getViewRect, and 0/0 is a NaN rect that spawns
//     nothing and mutes every sound
//   - window.host: Config/Profile/Loader/Saver read real strings off it; a proxy there parses as
//     garbage. saves live in an in-memory slot map the tests read back
//   - Math.random: seeded, fixed while the bundle loads and reseeded per run by test.Bot.seed, so a
//     seed is a replayable game — Std.random compiles to Math.random
//   - fetch: never resolves, like a texture that never finished loading. a real node fetch on a
//     relative url rejects, and an unhandled rejection kills node
import { spawn } from 'node:child_process';
import { availableParallelism } from 'node:os';
import { createRequire, register } from 'node:module';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import { ENV, APP } from './env.mjs';
import { gunzipSync, gzipSync } from 'node:zlib';
import { existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const self = fileURLToPath(import.meta.url);
const args = process.argv.slice(2);

// run this script again as a child with extra args; resolves to its exit code and output
const child = (extra) => new Promise((done) => {
  const p = spawn(process.execPath, [self, ...args, ...extra]);
  let out = '';
  p.stdout.on('data', (d) => { out += d; });
  p.stderr.on('data', (d) => { out += d; });
  p.on('close', (code) => done({ code, out }));
});

// nearest-rank percentile of a sorted list
const pct = (sorted, p) => sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))];
// "n, median, p10, p90" of a list of numbers, as table cells
const spread = (xs) => {
  if (xs.length == 0)
    return '0 | | | ';
  const a = [...xs].sort((x, y) => x - y);
  return [a.length, pct(a, 0.5), pct(a, 0.1), pct(a, 0.9)].join(' | ');
};

// median and nearest-rank p90 of a list of numbers, as one cell each ('' when empty)
const med = (xs) => (xs.length == 0 ? '' : pct([...xs].sort((x, y) => x - y), 0.5));
const p90 = (xs) => (xs.length == 0 ? '' : pct([...xs].sort((x, y) => x - y), 0.9));
// a markdown table
const table = (head, rows) => ['| ' + head.join(' | ') + ' |', '|' + head.map(() => '---').join('|') + '|', ...rows.map((r) => '| ' + r.join(' | ') + ' |'), ''];
// "key n, key n" of a list of words, most common first
const counts = (xs) => {
  const m = new Map();
  for (const x of xs)
    m.set(x, (m.get(x) ?? 0) + 1);
  return [...m].sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1)).map(([k, n]) => k + ' ' + n).join(', ');
};
const pctOf = (n, of) => (of == 0 ? '0%' : Math.round(100 * n / of) + '%');

// one run's @stat lines sorted out: the fights in order (a fight ends on its `outcome` line; keys are
// `<rival info id>_<field>`, the library's have no rival), the prep<N> blocks, the spend ledger, the econ samples
const l2Parse = (stats) => {
  const fights = [];
  const open = new Map();
  const prep = new Map();
  const spend = new Map();
  const econ = new Map();
  const run = new Map();
  const group = [];
  for (const { kind, key, value } of stats) {
    const v = isNaN(+value) || value.trim() == '' ? value : +value;
    if (kind == 'group')
      group.push([key, v]);
    else if (kind == 'run')
      run.set(key, v);
    else if (kind == 'spend')
      spend.set(key, v);
    else if (kind == 'econ')
      econ.set(key, v);
    else if (kind.startsWith('prep')) {
      const n = +kind.slice(4);
      if (!prep.has(n))
        prep.set(n, new Map());
      prep.get(n).set(key, v);
    } else {
      const rival = kind == 'library' ? '' : key.split('_')[0];
      const field = kind == 'library' ? key : key.slice(rival.length + 1);
      if (!open.has(kind))
        open.set(kind, { kind, rival });
      const f = open.get(kind);
      f[field] = v;
      if (field == 'outcome') {
        fights.push(f);
        open.delete(kind);
      }
    }
  }
  return { fights, prep, spend, econ, run, group };
};

// the l2 balancing report (markdown). Per fixture: the funnel, the defenses by index, the fights by kind and
// opponent, the economy; the older flat tables (outcomes, milestones, rivals, every numeric @stat) are the appendix
const l2Report = (runs) => {
  const out = ['# L2 balance', '', 'Generated by `make l2` (`node tools/test.mjs --suite l2`); turns are game turns; p90 is nearest-rank; cells are medians unless named otherwise.', ''];
  for (const r of runs)
    r.p = l2Parse(r.stats);
  for (const fx of [...new Set(runs.map((r) => r.fixture))].sort()) {
    const rs = runs.filter((r) => r.fixture == fx);
    const outcome = (r) => r.p.run.get('outcome') ?? '?';
    out.push('## ' + fx, '', rs.length + ' runs.', '');

    // funnel: the milestones in the order a run meets them; a run's last stage is the highest it reached, and
    // where it stopped is the outcome (with the fight it died in, when it did)
    const stages = [
      ['PHASE1', (r) => r.reach.has('PHASE1')],
      ['PHASE2', (r) => r.reach.has('PHASE2')],
      ['first defense won', (r) => r.p.prep.get(1)?.get('won') == 1],
      ['REVEALED_3', (r) => r.reach.has('REVEALED_3')],
      ['RAZE', (r) => r.reach.has('RAZE')],
      ['WIPED_<combat rival>', (r) => r.reach.has('WIPED_' + r.p.run.get('rival_combat'))],
      ['WIPED_ALL', (r) => r.reach.has('WIPED_ALL')],
    ];
    const last = (r) => stages.reduce((k, [, f], i) => (f(r) ? i : k), -1);
    const where = (r) => {
      const lost = [...r.p.fights].reverse().find((f) => f.outcome == 'lost');
      return outcome(r) + (lost ? ' in a ' + lost.kind + (lost.rival ? ' (' + lost.rival + ')' : '') : '');
    };
    out.push('### Funnel', '');
    out.push(...table(['stage', 'runs', '% of runs', 'ended here (outcome)'], [
      ['start', rs.length, '100%', counts(rs.filter((r) => last(r) < 0).map(where))],
      ...stages.map(([name, f], i) => [name, rs.filter(f).length, pctOf(rs.filter(f).length, rs.length),
        counts(rs.filter((r) => last(r) == i).map(where))]),
    ]));
    out.push('A run counts at the highest stage it reached; the stages are not strictly nested (a rival can be wiped by a cull, with no RAZE, and REVEALED_3 can come before the first defense).', '');

    // defenses by index
    const dmax = Math.max(0, ...rs.map((r) => Math.max(0, ...r.p.prep.keys())));
    if (dmax > 0) {
      out.push('### Defenses by index', '');
      const rows = [];
      for (let i = 1; i <= dmax; i++) {
        const ds = rs.map((r) => ({ r, d: r.p.fights.filter((f) => f.kind == 'defense')[i - 1], pr: r.p.prep.get(i) })).filter((x) => x.d != null || x.pr != null);
        if (ds.length == 0)
          continue;
        const fs = ds.filter((x) => x.d).map((x) => x.d);
        const g = (key, from) => med(from.filter((x) => x != null && typeof x == 'number'));
        const pv = (key) => g(key, ds.map((x) => x.pr?.get(key)));
        rows.push([i, ds.length, ds.filter((x) => x.pr?.get('won') == 1).length, pctOf(ds.filter((x) => x.pr?.get('won') == 1).length, ds.length),
          counts(fs.map((f) => f.rival)), g('turns', fs.map((f) => f.turns)), g('', fs.map((f) => f.heart_hp_lost)),
          g('', fs.map((f) => f.members_lost)), g('', fs.map((f) => f.custodes_lost)),
          pv('organs'), pv('turrets') + ' (' + pv('turret_levels') + ')', pv('members') + ' / ' + pv('free') + ' / ' + pv('armed'), pv('custodes'), pv('heart_hp'), pv('pressure')]);
      }
      out.push(...table(['#', 'fought', 'won', 'win', 'attacker', 'turns', 'heart HP lost', 'members lost', 'custodes lost',
        'prep: organs', 'turrets (levels)', 'members / free / armed', 'custodes', 'heart HP', 'pressure'], rows));
      out.push('`prep` columns are the numbers at the defense\'s start (`@stat prep<N>`); a defense still open at the step cap counts as not won.', '');
    }

    // fights by kind and opponent
    out.push('### Fights by kind and opponent', '');
    const groups = new Map();
    for (const r of rs)
      for (const f of r.p.fights) {
        const k = f.kind + ' | ' + (f.rival || '-');
        if (!groups.has(k))
          groups.set(k, []);
        groups.get(k).push(f);
      }
    const order = ['defense', 'raid', 'strike', 'heresy', 'library'];
    out.push(...table(['kind', 'opponent', 'n', 'win rate', 'turns', 'p90 turns', 'host HP lost', 'hosts lost', 'rebirths', 'members lost', 'kills ours', 'kills theirs'],
      [...groups].sort((a, b) => order.indexOf(a[0].split(' | ')[0]) - order.indexOf(b[0].split(' | ')[0]) || (a[0] < b[0] ? -1 : 1)).map(([k, fs]) => {
        const c = (key) => med(fs.map((f) => f[key]).filter((x) => typeof x == 'number'));
        return [...k.split(' | '), fs.length, pctOf(fs.filter((f) => f.won == 1).length, fs.length), c('turns'),
          p90(fs.map((f) => f.turns).filter((x) => typeof x == 'number')), c('host_hp_lost'), c('hosts_lost'), c('rebirths'), c('members_lost'), c('kills_ours'), c('kills_theirs')];
      })));
    out.push('`kills theirs` is the followers and hosts we lost; a fight cut off by the end of the run counts as lost (or open at the step cap).', '');

    // the Group: its priority over time, the teams that formed, what raised the priority
    out.push('### Group', '');
    const gv = (r, key) => r.p.group.filter(([k]) => k == key).map(([, v]) => v);
    const gBuckets = [...new Set(rs.flatMap((r) => r.p.group.map(([k]) => k).filter((k) => k.startsWith('priority_t')).map((k) => +k.slice(10))))].sort((a, b) => a - b);
    out.push('Rows with fewer than 3 runs left out.', '');
    out.push(...table(['turn', 'runs', 'median priority', 'p90'], gBuckets.filter((t) => rs.flatMap((r) => gv(r, 'priority_t' + t)).length >= 3).map((t) => {
      const xs = rs.flatMap((r) => gv(r, 'priority_t' + t));
      return [t, xs.length, med(xs), p90(xs)];
    })));
    const teams = rs.flatMap((r) => gv(r, 'team_level').map((level, i) => ({ level, priority: gv(r, 'team_priority')[i], turn: gv(r, 'team_turn')[i], timeout: gv(r, 'team_timeout')[i] })));
    const dLevel = rs.flatMap((r) => gv(r, 'defense_team_level'));
    const dSize = rs.flatMap((r) => gv(r, 'defense_team_size'));
    out.push(...table(['teams formed', 'runs with one', 'level at creation', 'median priority then', 'median turn formed', 'p90 turn', 'median teamTimeout then', 'defense team level', 'defense team size'], [[
      teams.length, rs.filter((r) => gv(r, 'team_level').length > 0).length, counts(teams.map((t) => 'L' + t.level)),
      med(teams.map((t) => t.priority)), med(teams.map((t) => t.turn)), p90(teams.map((t) => t.turn)), med(teams.map((t) => t.timeout)),
      counts(dLevel.map((l) => 'L' + l)), med(dSize)]]));
    const srcs = new Map();
    for (const r of rs)
      for (const [k, v] of r.p.group) {
        const m = /^src_(.*)_(calls|pts)$/.exec(k);
        if (!m)
          continue;
        if (!srcs.has(m[1]))
          srcs.set(m[1], { calls: 0, pts: 0, runs: 0 });
        const x = srcs.get(m[1]);
        x[m[2]] += v;
        if (m[2] == 'calls')
          x.runs++;
      }
    out.push(...table(['caller', 'runs', 'calls', 'net priority change'], [...srcs].sort((a, b) => b[1].pts - a[1].pts).map(([k, x]) => [k, x.runs, x.calls, Math.round(10 * x.pts) / 10])));
    out.push('`net priority change` is the sum of the Group priority changes made by the caller (raisePriority is named by ITS caller; 0 while a team is out, the call lowers the team\'s distance instead; a negative number is a lowering). `AreaGame.set_alertness<X` is the alertness bleed, with what raised the alertness after the `<`. `Group.onTeamMemberDeath` is +10 per team member killed, `Group.onRepelAmbush` +15.', '');

    // economy
    out.push('### Economy', '');
    const run = (key) => rs.map((r) => r.p.run.get(key)).filter((x) => typeof x == 'number');
    out.push(...table(['purse', 'n', 'at start', 'at PHASE2', 'at end'], [
      ['money', run('money_p2').length, med(run('money_start')), med(run('money_p2')), med(run('money_end'))],
      ['power resources (all kinds)', run('res_p2').length, med(run('res_start')), med(run('res_p2')), med(run('res_end'))],
      ['members\' power', run('power_p2').length, med(run('power_start')), med(run('power_p2')), med(run('power_end'))],
    ]));
    const spendKeys = [...new Set(rs.flatMap((r) => [...r.p.spend.keys()]))].sort();
    out.push(...table(['spent on', 'runs', 'median per run', 'p90', 'total'], spendKeys.map((k) => {
      const xs = rs.map((r) => r.p.spend.get(k)).filter((x) => x != null);
      return [k.replace('_', ': '), xs.length, med(xs), p90(xs), xs.reduce((a, b) => a + b, 0)];
    })));
    out.push('Spend is read from the purses step by step: `money` / `power` are the cult\'s, paid through an ordeal\'s page, BazaarNet or Seek the pure (`other`: a drop with no choice behind it); `stock` is the base\'s flesh + blood + bone spent while Forma is open.', '');
    const buckets = [...new Set(rs.flatMap((r) => [...r.p.econ.keys()].filter((k) => k.startsWith('combat_t')).map((k) => +k.slice(8))))].sort((a, b) => a - b);
    out.push(...table(['turns after PHASE2', 'runs', 'combat resource', 'money'], buckets.map((t) => {
      const xs = rs.map((r) => r.p.econ.get('combat_t' + t)).filter((x) => x != null);
      return [t + '+', xs.length, med(xs), med(rs.map((r) => r.p.econ.get('money_t' + t)).filter((x) => x != null))];
    })));

    // appendix: the flat tables
    out.push('### Appendix: outcomes, milestones, rivals, every numeric stat', '');
    const outcomes = new Map();
    for (const r of rs)
      outcomes.set(outcome(r), (outcomes.get(outcome(r)) ?? 0) + 1);
    out.push('| outcome | runs |', '|---|---|', ...[...outcomes].sort().map(([o, n]) => '| ' + o + ' | ' + n + ' |'), '');
    // milestones, in the order a run meets them
    const names = [];
    for (const r of rs)
      for (const n of r.reach.keys())
        if (!names.includes(n))
          names.push(n);
    out.push('| milestone | n | median turn | p10 | p90 |', '|---|---|---|---|---|');
    const mmed = (n) => pct(rs.filter((r) => r.reach.has(n)).map((r) => r.reach.get(n)).sort((x, y) => x - y), 0.5);
    names.sort((a, b) => mmed(a) - mmed(b));
    for (const n of names)
      out.push('| ' + n + ' | ' + spread(rs.filter((r) => r.reach.has(n)).map((r) => r.reach.get(n))) + ' |');
    out.push('');
    // the rivals: each run names its combat and non-combat rival
    const rivals = new Map();
    for (const r of rs)
      for (const s of r.stats)
        if (s.kind == 'run' && (s.key == 'rival_combat' || s.key == 'rival_noncombat')) {
          if (!rivals.has(s.value))
            rivals.set(s.value, []);
          rivals.get(s.value).push(r);
        }
    out.push('| rival | n | wiped | win rate | n | median turn to wipe | p10 | p90 |', '|---|---|---|---|---|---|---|---|');
    for (const [id, rr] of [...rivals].sort()) {
      const won = rr.filter((r) => r.reach.has('WIPED_' + id));
      out.push('| ' + id + ' | ' + rr.length + ' | ' + won.length + ' | ' + Math.round(100 * won.length / rr.length) + '% | ' +
        spread(won.map((r) => r.reach.get('WIPED_' + id))) + ' |');
    }
    out.push('');
    // every other number: kind, key, n, median, p10, p90
    const keys = new Map();
    for (const r of rs)
      for (const s of r.stats)
        if (!(s.kind == 'run' && s.key.startsWith('rival_')) && s.value.trim() != '' && !isNaN(+s.value)) {
          const k = s.kind + ' ' + s.key;
          if (!keys.has(k))
            keys.set(k, []);
          keys.get(k).push(+s.value);
        }
    out.push('| stat | n | median | p10 | p90 |', '|---|---|---|---|---|');
    for (const [k, xs] of [...keys].sort())
      out.push('| ' + k + ' | ' + spread(xs) + ' |');
    out.push('');
  }
  return out.join('\n');
};

// the parent: plan, run every id in its own process, report. exit codes from src/test/Headless.hx
// (0 ok, 1 failed, 3 known failure, 2 bad arguments)
if (!args.includes('--run') && !args.includes('--plan')) {
  const t0 = Date.now();
  const planned = await child(['--plan']);
  if (planned.code != 0) {
    process.stdout.write(planned.out);
    process.exit(planned.code);
  }
  const ids = JSON.parse(planned.out.trim().split('\n').pop());
  const results = new Array(ids.length);
  let next = 0;
  const worker = async () => {
    while (next < ids.length) {
      const i = next++;
      let r = await child(['--run', ids[i]]);
      // a language run's English twin: the same play must save the same, apart from the log
      const lh = /^@lochash (\S+)$/m.exec(r.out);
      if (lh) {
        const twin = ids[i].replace(/^loc:[^:]+:/, 'loc:en:');
        const t = await child(['--run', twin]);
        const th = /^@lochash (\S+)$/m.exec(t.out);
        if (t.code != 0 || !th || th[1] != lh[1])
          r = { code: 1, out: r.out + ids[i] + ': its save differs from the English twin ' + twin + "'s, apart from the log" +
            (t.code != 0 ? ' (the twin exited ' + t.code + ')' : '') + '\n    both saves: tests/out/' +
            ids[i].replaceAll(':', '-').replaceAll('/', '-') + '.json.gz, tests/out/' + twin.replaceAll(':', '-').replaceAll('/', '-') + '.json.gz\n' +
            t.out };
      }
      // a continue run's second half, in a fresh process of its own
      if (/^@resume$/m.test(r.out)) {
        const b = await child(['--run', ids[i], '--resume']);
        r = { code: b.code, out: r.out + b.out };
      }
      // a failure is played again in a fresh process, stopped the step before, for its save
      const at = /^@fail (\d+)$/m.exec(r.out);
      if (at && +at[1] > 0)
        r.out += (await child(['--run', ids[i], '--stop', at[1]])).out;
      results[i] = r;
    }
  };
  await Promise.all(Array.from({ length: Math.min(availableParallelism(), ids.length) }, worker));
  let failed = 0;
  let known = 0;
  // each run's slowest bot step (`@slow <ms> <where>`): the soak lists the worst five
  const slow = [];
  // the goal runs (tutorial, timeline, endgame, cult): per kind, how many reached their goal (exit 0, else stalled:
  // exit 4), and each milestone of the chain on the way, with the turns it took (`@reach <goal> <turn>`)
  const tally = new Map();
  const l2Runs = [];
  for (let i = 0; i < ids.length; i++) {
    const r = results[i];
    // a timeline run that learned event 11 by console is tallied apart: its PROGRESS_TIMELINE is given
    const kind = ids[i].split(':')[0] + (ids[i].includes('+learn_event_11') ? '+11' : '');
    if (kind == 'tutorial' ||
        kind == 'timeline' ||
        kind == 'timeline+11' ||
        kind == 'endgame' ||
        kind == 'l2' ||
        kind == 'cult') {
      if (!tally.has(kind))
        tally.set(kind, { runs: 0, goals: 0, milestones: [], reachedBy: new Map() });
      const t = tally.get(kind);
      t.runs++;
      if (r.code == 0)
        t.goals++;
      const order = /^@milestones (\S+)$/m.exec(r.out);
      if (order)
        for (const m of order[1].split(',').filter((x) => x.length > 0))
          if (!t.milestones.includes(m))
            t.milestones.push(m);
      for (const [, g, turn] of r.out.matchAll(/^@reach (\S+) (\d+)$/gm)) {
        if (!t.reachedBy.has(g))
          t.reachedBy.set(g, []);
        t.reachedBy.get(g).push(+turn);
      }
    }
    for (const [, n, some] of r.out.matchAll(/^@locmiss (\d+) ?(.*)$/gm))
      if (+n > 0 && !args.includes('--quick'))
        console.log('[test] ' + ids[i] + ': ' + n + ' strings with no translation met in play' + (some ? ': ' + some : ''));
    // the l2 runs' balancing numbers: `@stat <kind> <key> <value>`, kept per run for the report
    if (kind == 'l2')
      l2Runs.push({
        id: ids[i],
        raw: r.out.split('\n').filter((l) => /^@(stat|reach) /.test(l)).join('\n'),
        fixture: ids[i].split(':')[1].replace(/^save\//, '').replace(/\.json\.gz$/, ''),
        reach: new Map([...r.out.matchAll(/^@reach (\S+) (\d+)$/gm)].map((m) => [m[1], +m[2]])),
        stats: [...r.out.matchAll(/^@stat (\S+) (\S+) (.*)$/gm)].map((m) => ({ kind: m[1], key: m[2], value: m[3] })),
      });
    for (const [, ms, where] of r.out.matchAll(/^@slow (\d+) (.*)$/gm))
      slow.push({ ms: +ms, line: ids[i] + ' ' + where });
    if (r.code == 0)
      continue;
    if (r.code == 3) known++;
    else if (r.code != 4) failed++;
    // the quick cut (every build) counts its known failures and stalls without listing them
    if ((r.code != 3 && r.code != 4) || !args.includes('--quick'))
      process.stdout.write(r.out.split('\n').filter((l) => !l.startsWith('@')).join('\n'));
  }
  if (!args.includes('--quick'))
    for (const x of slow.sort((a, b) => b.ms - a.ms).slice(0, 5))
      console.log('[test] slow step ' + x.ms + ' ms: ' + x.line);
  // no bot step may take longer than SLOW_MS: about three times the worst measured (2026-11-07, 450 ms,
  // the first entry into an old save's city area, which migrates its grid)
  const SLOW_MS = 1500;
  const tooSlow = slow.filter((x) => x.ms > SLOW_MS);
  for (const x of tooSlow)
    console.log('[test] TOO SLOW: step ' + x.ms + ' ms > ' + SLOW_MS + ': ' + x.line);
  const secs = ((Date.now() - t0) / 1000).toFixed(1);
  console.log('[test] ' + ids.length + ' runs, ' + failed + ' failed, ' + known + ' known (' + secs + ' s)' +
    (known > 0 ? ' — known failures are filed in tests/known.json' : ''));
  // a goal suite passes when enough runs reach each gated milestone, not all of them: --reach
  // GOAL=N,... is the minimum number of runs per milestone (GOAL_ / SCENARIO_ALIEN_ dropped). The
  // defaults are one run each, under what the bots measured (2026-11-07; the quick cut's 5 seeds:
  // TRAVEL_EVENT 2; the soak's 40: LEARN_NPC 9, CREATE_HABITAT 16, USE_COMPUTER 6; the timeline's
  // 20: PROGRESS_TIMELINE 3; the endgame's 40: FINISH 5): low enough for the bots' own deaths, high
  // enough that a broken step in the chain, which nothing gets past, fails. Raise them as the bots
  // improve. `kind:GOAL=N` counts that kind's runs alone (the tutorial's chain has PROGRESS_TIMELINE
  // too, and the timeline+11 runs are given it)
  const ri = args.indexOf('--reach');
  const spec = (ri >= 0 ? args[ri + 1] :
    (args.includes('--quick') ? 'TRAVEL_EVENT=1' :
      'LEARN_NPC=1,CREATE_HABITAT=1,USE_COMPUTER=1,timeline:PROGRESS_TIMELINE=1,FINISH=1,PROFANE_DONE=1'));
  const shortName = (g) => g.replace(/^GOAL_|^SCENARIO_ALIEN_/, '');
  for (const [kind, t] of tally) {
    // the milestone table is the soak's; every build's quick cut prints only the verdict
    for (const g of (args.includes('--quick') ? [] : t.milestones.filter((m) => t.reachedBy.has(m)))) {
      const turns = t.reachedBy.get(g);
      turns.sort((a, b) => a - b);
      console.log('[test]   ' + shortName(g).padEnd(27) + ' ' + String(turns.length).padStart(3) + '/' + t.runs +
        ', turns min ' + turns[0] + ' / median ' + turns[turns.length >> 1] + ' / max ' + turns[turns.length - 1]);
    }
    console.log('[test] ' + kind + ': ' + t.goals + '/' + t.runs + ' reached the goal');
  }
  const rp = args.indexOf('--report');
  if (rp >= 0 && l2Runs.length > 0) {
    writeFileSync(resolve(root, args[rp + 1]), l2Report(l2Runs));
    console.log('[test] l2 report: ' + args[rp + 1]);
    // --raw FILE: every l2 run's @stat and @reach lines as played, to check the tables against
    const rw = args.indexOf('--raw');
    if (rw >= 0)
      writeFileSync(resolve(root, args[rw + 1]), l2Runs.map((x) => '## ' + x.id + '\n' + x.raw + '\n').join('\n'));
  }
  // each gate counts the runs of the kind whose chain has that milestone; a gate no kind in this
  // suite has is skipped (a --suite or --start that leaves its kind out)
  const short = [];
  for (const [name, n] of spec.split(',').filter((x) => x.length > 0).map((x) => x.split('='))) {
    const [k, g] = (name.includes(':') ? name.split(':') : [null, name]);
    const t = (k != null ? tally.get(k) : [...tally.values()].find((x) => x.milestones.some((m) => shortName(m) == g)));
    if (t == null)
      continue;
    const got = [...t.reachedBy.entries()].filter(([m]) => shortName(m) == g).reduce((a, [, v]) => a + v.length, 0);
    if (got < +n)
      short.push(name + ' ' + got + ' < ' + n);
  }
  const low = short.length > 0;
  if (tally.size > 0)
    console.log('[test] gates ' + spec + (low ? ' — TOO FEW: ' + short.join(', ') : ' met'));
  process.exit(failed > 0 || low || tooSlow.length > 0 ? 1 : 0);
}

// the report goes out through __out; the game's own console chatter (debug dumps, [mods] lines) is
// dropped unless --trace, which also keeps its haxe traces (test.Headless)
globalThis.__out = console.log.bind(console);
if (!process.argv.includes('--trace'))
  console.log = console.info = console.debug = console.warn = console.group = console.groupEnd = () => {};

// the mp3s under app/sound, as electron's main process lists them for Sounds (MainElectron
// listSoundFiles): an empty list logs "Sound [x] not found" on every play. sorted, because readdir
// order is the filesystem's and Sounds picks variants off this list
const listSounds = (dir, prefix) => {
  let out = [];
  let names;
  try { names = readdirSync(dir).sort(); } catch (e) { return out; }
  for (const name of names) {
    const rel = prefix.length == 0 ? name : prefix + '/' + name;
    if (name.endsWith('.mp3')) out.push(rel);
    else if (name.indexOf('.') < 0 && statSync(resolve(dir, name)).isDirectory())
      out = out.concat(listSounds(resolve(dir, name), rel));
  }
  return out;
};

// returns itself for any property, call or construction; `then` answers with a function that never
// calls back, so a promise chained off a stub stays pending instead of throwing
const stub = new Proxy(function () {}, {
  get: (t, k) => {
    if (k === Symbol.toPrimitive) return () => 0;
    if (k === Symbol.iterator) return function* () {};
    if (k === 'then') return () => stub;
    // a stub element has no children, or `while (el.firstChild != null) el.removeChild(...)`
    // (ActionsHud, GoalsHud) never ends
    if (k === 'firstChild') return null;
    return stub;
  },
  apply: () => stub,
  construct: () => stub,
  set: () => true,
  has: () => true,
});

// an object whose own fields are real and whose every other field is the stub
const over = (o) => new Proxy(o, {
  get: (t, k) => (k in t ? t[k] : stub),
  set: (t, k, v) => { t[k] = v; return true; },
  has: () => true,
});

// a fixed Math.random while the bundle loads, so any static initializer that rolls rolls the same;
// each run then reseeds it itself (test.Bot.seed, with gen.Rng's mulberry32)
let rngState = 1;
Math.random = () => {
  rngState = (rngState + 0x6D2B79F5) | 0;
  let t = rngState;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};

const canvas = over({ id: 'canvas', width: 1920, height: 1080 });

// the mods a fixture was saved with (its _activeMods), as MainElectron's scan describes them, from
// the dev install's parasite/dev (the examples' `make` installs them there). a new game or a preset
// runs with none. a mod not installed is left out, and the load says so the way the game does
const modInfos = () => {
  const run = args[args.indexOf('--run') + 1] ?? '';
  const f = run.split(':');
  const start = ((f[0] == 'loc' ? f[2] : f[1]) ?? '').split('+')[0];
  // the `mods` start: a new game with every mod installed
  const ids = (start == 'mods' ? readdirSync(resolve(ENV.BUILD, 'dev')).sort().map((id) => ({ id })) :
    start.startsWith('save/') ?
      JSON.parse(gunzipSync(readFileSync(resolve(root, 'tests', 'saves', start.substr(5)))))._activeMods ?? [] : []);
  const out = [];
  for (const { id } of ids) {
    const rootDir = resolve(ENV.BUILD, 'dev', id);
    if (!existsSync(resolve(rootDir, 'manifest.json')))
      continue;
    const m = JSON.parse(readFileSync(resolve(rootDir, 'manifest.json'), 'utf8'));
    out.push({ ...m, name: m.name ?? m.id, author: m.author ?? '', rootDir, source: 'sideload-dev', assets: [],
      hasModCss: existsSync(resolve(rootDir, 'mod.css')) });
  }
  return out;
};
const mods = modInfos();

// ModLoader imports each mod's entry from mod://<id>/<file>, which electron's protocol handler serves;
// a loader hook serves it here. the entry is a plain Haxe script, so as a module it sees no `exports`
// and @:expose puts its class on window, the contract ModLoader reads
register('data:text/javascript,' + encodeURIComponent(`
import { readFileSync } from 'node:fs';
let roots = {};
export function initialize(data) { roots = data; }
export function resolve(spec, ctx, next) {
  return spec.startsWith('mod://') ? { url: spec, shortCircuit: true } : next(spec, ctx);
}
export function load(url, ctx, next) {
  if (!url.startsWith('mod://'))
    return next(url, ctx);
  const [id, ...rest] = url.substr(6).split('/');
  return { format: 'module', source: readFileSync(roots[id] + '/' + rest.join('/'), 'utf8'), shortCircuit: true };
}
`), { data: Object.fromEntries(mods.map((m) => [m.id, m.rootDir])) });

// in-memory host: save slots, a log sink that counts the alerts UI.onError writes through it
const saves = new Map();
const metas = new Map();
const host = {
  platform: 'linux',
  isDebug: true,
  settings: { read: () => null, write: () => true },
  // a continue run's second half plays with the first half's profile (profileText)
  profile: { read: () => host.profileText ?? null, write: () => true, exists: () => host.profileText != null },
  save: {
    read: (s) => saves.get(s) ?? null,
    write: (s, d) => { saves.set(s, d); return true; },
    exists: (s) => saves.has(s),
    readMeta: (s) => metas.get(s) ?? null,
    writeMeta: (s, d) => { metas.set(s, d); return true; },
    delete: (s) => { saves.delete(s); metas.delete(s); return true; },
  },
  // a loc run's language (loc:<code>:...): fr, de from the shipped electron/lang, pseudo from Loc itself
  lang: () => {
    const run = args[args.indexOf('--run') + 1] ?? '';
    const code = run.startsWith('loc:') ? run.split(':')[1] : 'en';
    return { code, available: ['en', code],
      json: code == 'en' || code == 'pseudo' ? null : readFileSync(resolve(root, 'electron', 'lang', code + '.json'), 'utf8') };
  },
  consoleHistory: { read: () => null, write: () => true, exists: () => false },
  // testmod registers `bad*` ids on purpose, to see them rejected (examples/testmod)
  log: { append: (line) => {
    if (!/^MOD REGISTER REJECT \[testmod\] .*id "bad/.test(String(line)))
      host.alerts.push(String(line));
    return true;
  } },
  assets: { listSounds: () => listSounds(resolve(APP, 'sound'), '') },
  mods: { list: () => mods, rescan: () => mods, openFolder: () => {} },
  shell: { openExternal: () => {} },
  steam: { active: () => false },
  debug: { writeRegionRoads: () => {}, writeRegionBuildings: () => {}, writeImage: () => {} },
  quit: () => {},
  reload: () => {},
  onFocusChange: () => {},
  // test side: every line UI.onError forwarded, the failures already filed (tests/known.json, id
  // -> where it is filed), a gzipped fixture loaded into a slot, and a gzipped file written out
  alerts: [],
  known: [],
  loadFixture: (slot, path) => {
    saves.set(slot, gunzipSync(readFileSync(resolve(root, path))).toString('utf8'));
    return true;
  },
  readOut: (name) => gunzipSync(readFileSync(resolve(root, 'tests', 'out', name))).toString('utf8'),
  writeOut: (name, data) => {
    mkdirSync(resolve(root, 'tests', 'out'), { recursive: true });
    writeFileSync(resolve(root, 'tests', 'out', name), gzipSync(data));
    return true;
  },
};
// the fixture saves under tests/saves, which the compat and roundtrip suites load
host.fixtures = readdirSync(resolve(root, 'tests', 'saves')).filter((f) => f.endsWith('.json.gz')).sort();
const knownPath = resolve(root, 'tests', 'known.json');
if (existsSync(knownPath))
  host.known = JSON.parse(readFileSync(knownPath, 'utf8'));

globalThis.THREE = stub;
globalThis.Image = function () { return stub; };
// the bare DOM classes the bundle names (casts, constructors); node has Event of its own
globalThis.HTMLInputElement = stub;
globalThis.MouseEvent = stub;
globalThis.ResizeObserver = stub;
// the one other extern library (soundmanager2); its onready never fires, so Sounds stays unready
globalThis.SoundManager = stub;
globalThis.localStorage = stub;
globalThis.host = host;
// fetch serves a mod's own files (ModLoader.loadLang reads mod://<id>/lang/<code>.json); anything
// else stays pending, as a blocked remote fetch does
globalThis.fetch = (url) => {
  if (!String(url).startsWith('mod://'))
    return new Promise(() => {});
  const [id, ...rest] = String(url).substr(6).split('/');
  const m = mods.find((x) => x.id == id);
  const file = m ? resolve(m.rootDir, ...rest) : null;
  return Promise.resolve(file && existsSync(file) ? new Response(readFileSync(file)) : new Response(null, { status: 404 }));
};
globalThis.requestAnimationFrame = () => 0;
// the game clock (GameScene's setInterval(game.update)) is driven by the tests, not by time
globalThis.setInterval = () => 0;
globalThis.document = over({
  getElementById: (id) => (id === 'canvas' ? canvas : stub),
});
// window falls through to node's real globals where they exist and to the stub where they do not
globalThis.window = new Proxy(globalThis, {
  get: (t, k) => (k in t ? t[k] : stub),
  set: (t, k, v) => { t[k] = v; return true; },
  has: () => true,
});
process.on('unhandledRejection', (e) => host.alerts.push('unhandled rejection: ' + (e && e.stack || e)));

createRequire(import.meta.url)(resolve(root, 'bin', 'test.js'));
