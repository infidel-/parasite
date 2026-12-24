# L2 balancing bot (worker brief)

**Status: Phase 6 now.** Phases done: 5 (f0d66afc: upkeep, both rivals, habitat leave fixes; defenses won by index 27/32, 13/22, 5/9; the Group's team 0/7), 4b (98efb9d7: base prep, 5 game fixes; first defense lean 2/4, strong 5/6, every later defense lost; library bell now calls security once, 9d86979f), 4 (7b632011: loop, raids, defenses, per-fight stats; every PHASE2 run lost to the first base defense), 3 + 3b (BotL2 Phase I/II, f4f9de6a; ~9/20 reach PHASE2), 2 (harness), 0 (a40c874b), 1 (fixtures `l2-strong-t1-v1.2`, `l2-lean-t1-v1.2` in `tests/saves`, by the controller). (The controller updates this line at each phase boundary.)

**Controller:** session `parasite-2 [a7871d]` (`ListAgents`; there is another `parasite-2`, so send to the `[a7871d]`
ref). You are the worker: read `docs/worker-loop.md` § Worker first. **You never use CDP** (no `mcp__chrome-devtools__*`,
no `make reload`) and never touch git (no add, commit, stash, checkout, reset). You edit, build with `cd src && make`,
run headless batches with `tools/box.sh tools/test.mjs` (on yuggoth), log, report, and hold.

## Goal
The user, verbatim: "we want the bot and it's not just testing, we want balancing data ... i don't want to spend my
nights playing, i want balancing ... fights must be played out of course, this is important balancing data".

A headless bot policy that plays cult level 2 from a saved fixture: Metamorphosis I (library book) → Metamorphosis II
(habitat ritual, Cor Nefandum, two rivals) → defenses, heresies, research, strike → raze a rival in a real fight →
wipe both rivals. Every fight is played out by the bot, and every run prints stats that `tools/test.mjs` aggregates into
`reports/l2-balance.md`. Level 3 does not exist in code.

The user's decisions:
- Start from console `cult stage` states saved as fixtures (the controller makes them: `l2-strong`, `l2-lean`).
- One rival first (the combat one), then expand to both; every stat is bucketed by rival info id
  (`cultusFerri`, `bloodedMask`, `manipulators`, `pharaonicSlumber`).
- Difficulty is ignored (there is no cult difficulty yet).
- No balance constant changes in this job. Findings go to the controller, the user decides.

## Rules for this job
- Code style and the rest come from the repo CLAUDE.md; follow it to the letter. New `.hx` files only where the brief
  marks them ❔.
- Bot and harness code lives in `src/test/` and `tools/test.mjs`. Game code changes only in Phase 0.
- The game facts you need are in the "Facts" section below; read the cited code before relying on them.
- `tests/README.md` gets a line for every new suite, scenario or Make target in the phase that adds it.
- Touch only the files listed for the phase. Anything else is a question to the controller first.
- At the end of each phase: `cd src && make` passes (build + quick headless tests). Add a `LOG.md` entry (files, what
  changed, build result, the batch numbers), send the controller a one-line summary, and **hold**.
- Same failure twice in a row: stop and tell the controller.

## Phase 0: combat and rebirth fixes (game code)
Files: `src/ai/CommonLogic.hx`, `src/const/Jobs.hx`, `src/game/PlayerArea.hx`, `src/game/AreaGame.hx`, `src/game/Game.hx`,
`src/game/Player.hx` (only if needed), `src/cult/missions/BaseDefenseLogic.hx` (comment), `src/test/Scenarios.hx`,
`tests/README.md`, `docs/relations.md`, `changes.md`.
- **A missed player attack costs 2 AP, a hit 1.** `CommonLogic.logicAttack` calls `game.playerArea.actionPost()` on a
  player miss (~line 274), then `PlayerArea.attackAction` (~683) and `attackObjectAction` (~734) call it again. Delete
  the one in `logicAttack`. First grep every path where a player attacker reaches `logicAttack` and confirm each
  posts exactly once afterwards. Keep the alert line above it.
- **Delete the dead roll** in `PlayerArea.onDamageHost` (~1638-1644: "10% chance of parasite receiving part of damage",
  computed, never applied). The user: "remove code for 2, you keep hitting it and its a legacy thing".
- **Rebirth inside a mission area stays in that area.** The user: "rebirth right there near the location entering
  stairs/sewer hatches ... this will be the default behavior now". Today `Game.beginRebirth` (~518) always switches to
  the region map and moves to the ovum, and that leave despawns the mission's AIs (a raid garrison never comes back).
  - Move the arrival pick out of `AreaGame.enter()` (~385-411: military base → `findOutsideLocation`, uninhabited or
    turn 0 → `findEmptyLocation`, else a random `info.exit` object, `findEmptyLocationNear` when not walkable) into a
    `public function entryLocation()`, and call it from `enter()`. Behaviour of `enter()` unchanged.
  - In `beginRebirth`: when `player.inMissionArea()`, stay in `LOCATION_AREA` and put the freed parasite at
    `game.area.entryLocation()` (read how `enter()` places a free parasite and do the same). Everything else of the
    rebirth stays (ovum level loss and improvement reset in `Player.death`, `turns += 9`, the message, the sound).
  - The note "a mission area can't be left until its mission completes" already lives in `AreaGame.canLeave`; nothing
    else should change. Check each mission area type has a usable arrival: library (stairs), raid sewer and other
    sewer missions (`SewerExit`), city-cell missions (strike, heresy kill, kill, persuade), the base habitat during a
    Base Defense. Report any that falls back to `findEmptyLocation`.
  - `BaseDefenseLogic.hx` ~98: the comment says rebirth walked the player out; make it true again.
- **Duplicate job names** (`src/const/Jobs.hx`; the user approved the rename). `getJobInfo` reads `jobsByName`, which
  keeps the LAST block holding a name, so a corporate L2 'operations director' counts as a combat L3 (it broke the
  level-3 cap and Phase I's "exactly one L3"). Pairs, by block line: 'operations director' (corpo L2 ~907 / agent L3
  ~1296), 'research assistant' (student L2 / scientist L1), 'paralegal' and 'legal secretary' (formalCivilian L2 /
  lawfare civilian L1), 'site supervisor' (foreman L1 / security L2), 'lieutenant colonel' (police L3 / officer L2),
  'intelligence officer' (agent L2 / officer L1), 'chief of staff' (political L3 / soldier L3), 'intelligence chief'
  (police L3 / agent L3), 'field supervisor' (security L2 / agent L2), 'operations officer' (agent L2 / officer L2),
  and 'cashier' twice in one block. Keep the name in the block whose meaning it fits best and give the other a new,
  plausible, unique job title in the same register (e.g. 'covert operations director'); drop the in-block repeat.
  List every rename in your report (the controller tells the user; the new `N()` strings get translated later).
  Add a scenario `job-names`: no name in two blocks (every `names` entry maps back to its own block).
- **Scenarios** (`src/test/Scenarios.hx`, register them like the others, and their `tests/README.md` lines):
  - `miss-cost`: a player attack forced to miss (find how other scenarios force a roll, or set the skill to 0 / use a
    target the roll can't hit) leaves `playerArea.ap` one lower, not two.
  - `rebirth-mission`: from the raid stage (see how `rival-raid` gets into the sewer area), make an ovum (see
    `makeOvum`), `player.death(...)`, `endRebirth()`: still in the same area id, parasite free, within 1 tile of a
    `SewerExit` (or on the arrival tile), the garrison AIs still present, ovum one level lower.
- **Docs:** `docs/relations.md` rebirth row (~82-88) and the line ~341 ("rebirth walks you out") and ~386: rebirth now
  stays in a mission area; add the invariant "a rebirth never leaves a mission area" to the invariants table (~523).
  `changes.md` under the current version (`src/VERSION`): Fixes `- game: a missed attack no longer costs a whole turn`;
  Changes `- game: a parasite dying in a mission is reborn at the mission area's entrance`; Fixes `- cult: followers with a job name shared by two jobs no longer count at the wrong level` (list kept sorted).
- Check: `cd src && make` passes with both new scenarios. Report: the logicAttack paths you checked, and the arrival
  each mission area type gets.

## Phase 1: fixtures (controller, not you)

## Phase 2: harness — `l2` suite and `@stat`
Files: `src/test/Headless.hx`, `src/test/Bot.hx`, `tools/test.mjs`, root `Makefile`, `tests/README.md`.
- Run id `l2:<fixture>:<seed>:<steps>`, cloned from the `cult` suite: suite-name check (`Headless.hx` ~194-206), a
  `plan()` block, a `dispatch()` branch, `l2Run` cloned from `cultRun` (~727-786), static `botPolicy = 'l2'`, and the
  start string `save/<fixture>`.
- A stop hook in `play()` (today it only stops on goal or `bot.step() == false`, ~548-551): l2 stops on `WIPED_ALL`,
  on game finished, or the step cap.
- Milestones through the `onStep` closure: PHASE1_START, LIBRARY, PHASE1, HABITAT, PHASE2, REVEALED_1..3, RAZE,
  RAID_IN, ALTAR_DOWN, WIPED_<infoID>, WIPED_ALL; losses REBIRTH, DEFENSE_LOST, LOST_<reason>.
- `@stat <kind> <key> <value>` lines (kind e.g. `run`, `raid`, `defense`, `strike`, `heresy`, `library`), with the rival
  info id inside the key where it applies. Force `game.config.extendedInfo` on for l2 runs.
- `tools/test.mjs`: tally kind `l2` (~104-108), parse `@stat` next to `@reach` (~118), `--report <file>` writing a
  markdown table per fixture × rival (n, median, p10, p90, win rate), and an `l2:PHASE2=N` reach gate (~157-160).
- Root `Makefile`: `make l2 count=N` runs only the l2 batch on both fixtures.
- Fixtures: `save/l2-strong-t1-v1.2.json.gz` and `save/l2-lean-t1-v1.2.json.gz` (both NOOB saves, region map, a
  habitat, exactly one L3). `--count` seeds per fixture; the step cap is the id's `<steps>` (default 6000).
- The stats in this phase are the run-level ones you can read without the bot: turns to each milestone, money and
  power at start/end, final cult size, rival info ids (`@stat run rival_combat <id>`, `@stat run rival_noncombat <id>`),
  outcome (`wiped_all`, `lost_<reason>`, `stalled`, `cap`). Per-fight stats come in Phase 4; leave a single
  `stat(kind, key, value)` helper in `l2Run` for them.
- A stub `src/test/BotL2.hx` is Phase 3's; here `Bot.step` for policy `l2` just returns null so the random fallback
  plays.
- Check: `node tools/test.mjs --kind l2 --count 2` (or however the kind filter is spelled) runs 4 ids end to end, each
  prints milestones + `@stat` lines, and `--report /tmp/x.md` writes a table. `cd src && make` still passes (the l2
  suite is NOT in the quick cut).

## Phase 3: bot Phase I and II
Files: ❔ `src/test/BotL2.hx`, `src/test/Bot.hx`, `src/test/Headless.hx` (only for milestones/stats), `tests/README.md`,
`docs/jobs/l2-bot/LOG.md`.
- `BotL2` holds the `Bot` (pass it in) and does the policy; `Bot.l2Goal` becomes a one-line delegate. Make the Bot
  helpers it needs reachable (public or `@:allow(test.BotL2)`), do not copy them.
- **First: the host problem Phase 2 surfaced.** Random play loses the cult in 10-30 turns: the player rides the cult
  LEADER, every host's energy drains each turn (`Player.turn` ~157-170, `__Math.hostEnergyPerTurn`), and the leader's
  death is `Cult.destroy()`. Read how a player keeps a cult alive in practice: what happens to the leader when the
  parasite leaves it (in an area, then on leaving the area; does the member survive as data?), whether energy comes back
  anywhere (habitat, nutrients), and whether the leader can be re-ridden. Report the facts before writing the policy,
  then make the bot do what a careful player does (most likely: get off the leader somewhere safe early and play on
  ordinary hosts, swapping a host before it expires). Losing the cult is a real outcome only when a fight causes it.
- **Phase I:** Initiate `metamorphosisPhaseI` (cult window, `initiateOrdeal` submenu), then let a cult turn pass (the
  ordeal offers nothing before), travel to the library marker on the region map, `enterMissionArea` (or `enterArea`),
  deal with the librarian (kill it, or approach the lectern out of its 3-cell sign range while possible; a parasite
  cannot attach to it while it holds the sign), `get` the book next to the lectern (the host must be human and have
  room), leave by the stairs (`leaveArea`). Reference: `Scenarios.phase1Library`, `takeBook`, `leaveByStairs`.
- **Phase II:** `enterHabitat`, Initiate `metamorphosisPhaseII`, then its ordeal entry's `channelRitual` 3 times,
  answering each vision CHOICE window. Reference: `Scenarios.phase2Ritual`.
- Weapons: learn the host's unlearned weapon once (`learn.<id>`) when the host carries one.
- After PHASE2 the policy may return null (Phase 4 takes it from there); stop the run at PHASE2 for this phase's check
  if that is simplest, behind a flag Phase 4 removes.
- Check: `node tools/test.mjs --suite l2 --count 10` on both fixtures: most runs reach PHASE2; every run that doesn't
  has its stall explained in the log (milestone reached, trail). `cd src && make` passes.

## Phase 4: L2 loop and fights, combat rival
Files: `src/test/BotL2.hx`, `src/test/Headless.hx` (stats), `tools/test.mjs` (report columns only if needed),
`tests/README.md`, `docs/jobs/l2-bot/LOG.md`. Game code: none (a game bug goes to the controller).
- Remove `stopAtPhase2`. After PHASE2 each step, in order: 1) in a mission area: fight; 2) an active Base Defense: go
  home, `enterHabitat`/base, fight; 3) a heresy: pay with power or money when the Cult window offers it, else run its
  kill mission; 4) research the COMBAT rival (one research at a time; skip if already running) to revealed 3; 5) cull
  it once (pressure >= 20, revealed >= 1); 6) raze it: travel, `enterMissionArea`, summon every free armed member,
  fight to the altar down and the defenders dead, leave by a SewerExit. Rest between fights: back to the habitat,
  wait cult turns while hosts and members heal.
- Fights reuse Phase 3's pieces: armed member as host, followers `command.attack` (altar too), member body first on a
  host loss, a ward's line left when not attacking it. A rebirth stays in the area (phase 0): keep fighting from the
  entrance.
- Stats via `Headless.stat(kind, key, value)`, one line per fight, kind `raid` / `defense` / `heresy` / `library`:
  turns, host_hp_lost, hosts_lost, rebirths, members_in, members_lost, kills_ours, kills_theirs, altar_turns (raid),
  waves (raid/defense), outcome (won/lost/fled). `library` gets the Phase I fight's numbers too (it is the biggest
  killer today). Snapshots at step boundaries; who-killed-whom from the death log lines or `ModEventRegistry`
  `AI_DIE_PRE` if that is simpler.
- The non-combat rival is left alone this phase (heresies still answered).
- Check: `node tools/test.mjs --suite l2 --count 10 --report <scratch>` on both fixtures: runs past PHASE2 reach RAZE /
  RAID_IN / ALTAR_DOWN / WIPED_<combat id>; per-fight `@stat` lines in the report; every stall explained in the log.
  `cd src && make` passes.
## Phase 4b: prepare for the first defense, and three game fixes
Files: `src/test/BotL2.hx`, `src/test/Scenarios.hx`, `tests/README.md`, `docs/jobs/l2-bot/LOG.md`, plus the game files
each fix needs (`changes.md` Fixes line each, `docs/relations.md` row when it adds an invariant).
- **The bot prepares like a careful player** (the user: "rely on cult members and weapons"). Between PHASE2 and the
  first defense, with the cult's money and power: build the base's defense organs in Forma (turrets, custodes, whatever
  the base offers; see `Scenarios` `base-build`, `base-tend`, `base-custos`), fill the roster (recruit), arm the
  followers from BazaarNet (guns and armour), and keep the research going. Order it by what the numbers say defends the
  heart. Log a `prep` stat line at the first defense: organs built, members, armed members, money and power left.
  No constant changes: if a fresh base still can't hold, that is the finding.
- **Game fixes** (one scenario each where cheap, else say why not):
  1. a member that died as the player's host stays on a base defense attacker's `enemies` (lean seed 9 invariant).
  2. a member under `CMD_LEAVE_AREA` can be attached to and then despawns under the player: the attach (or invade)
     cancels its leave order.
  3. the Phase II heart can grow over the player's cell in an alcove and wall the player in: the growth never covers
     the player's cell, or the player is moved to a free cell next to it.
  (callHelp summoning the leader goes to the user; leave it.)
- Check: `--suite l2 --count 10` on both fixtures; report first-defense win rate per fixture, the prep lines, how far
  runs get past it (RAZE / RAID_IN / ALTAR_DOWN / WIPED_*). `cd src && make` passes.

## Phase 5: both rivals and the endgame
Files: `src/test/BotL2.hx`, `src/test/Headless.hx` (stats), `tests/README.md`, `docs/jobs/l2-bot/LOG.md`. Game code only
with the controller's yes.
- **Between defenses first:** every PHASE2 run loses a LATER defense. Find out why from the logs (the heart left
  unrepaired? organs not rebuilt? members dead and not replaced? pressure climbing faster after a win?) and make the
  bot do what a careful player does between defenses: repair the heart, rebuild what fell, recruit and re-arm, grow
  custodes once the Caldarium is affordable. Log a `prep` line before EVERY defense (index 1, 2, 3...), not only the
  first. If the base still can't hold, say which number runs out.
- **Both rivals:** combat rival first, then the non-combat one (heresies answered as now). The Pharaonic Slumber eye:
  hit the sleeping ally awake or wait it out. `WIPED_ALL` ends the run.
- Check: `--suite l2 --count 10` on both fixtures: defenses won per index, how far past the first defense, all four rival
  ids in the rival table across the batch (raise `--count` if a rival never comes up). `cd src && make` passes.
## Phase 6: report plumbing
Files: `tools/test.mjs` (`l2Report`), root `Makefile` (`l2`), `src/test/BotL2.hx` / `Headless.hx` only for a missing stat,
`tests/README.md`, `docs/jobs/l2-bot/LOG.md`. No game code.
The flat `stat | n | median` dump stays at the bottom as an appendix. Above it, per fixture, tables a balancer reads:
- **Funnel:** runs reaching each milestone, as a count and a % of the runs (PHASE1, PHASE2, first defense won, REVEALED_3,
  RAZE, WIPED_<combat>, WIPED_ALL), plus where the runs that didn't reach the next one died (LOST_* reason, at what stage).
- **Defenses by index:** for index 1, 2, 3...: fought, won, attacker (rival id or `group`), median turns, heart HP lost,
  members lost, custodes lost, the `prep<N>` numbers beside it (organs, turret levels, members on hand, custodes).
- **Fights by kind and opponent:** defense, raid, strike, heresy, library and group, grouped by rival id: n, win rate,
  median/p90 turns, host HP lost, hosts lost, rebirths, members lost, kills by side.
- **Economy:** cult money and power at PHASE2 and at the end, spent on what (BazaarNet, research, cull, Forma), the
  combat resource over time. If a number isn't logged yet, add the `@stat` line in BotL2.
- `make l2 count=N` writes `reports/l2-balance.md` and then runs `make report`.
- Check: `make l2 count=10`. Spot-check two runs' raw `@stat` lines (`--log`) against their rows in the report, and
  say which two in LOG.md. `cd src && make` passes.

## Facts (from the controller's exploration; read the code before relying on them)
- One cult turn = 10 time units (area turn 1, region move 5). **All cult turns stop while the player is in a mission
  area** (`Cult.turnInternal` ~616-636). Ordeal actions show only while `actions < members.length`; ordeals created
  with `actions = requiredMembers` (Phase I, research) offer nothing until one cult turn passes.
- Mission areas can't be left until the mission completes (`AreaGame.canLeave`). No saving inside one.
- Phase I: exactly one L3 member, free. Library: the librarian burns the parasite for 2/turn within 3 cells in sight;
  book on the lectern (`get`, adjacent), leave by stairs (`leaveArea`). Phase II: inside a habitat, Initiate,
  `channelRitual` ×3, a vision CHOICE window after stages 1 and 2. Success: level 2, base, two rivals (one
  `RIVAL_COMBAT`: cultusFerri|bloodedMask; one `RIVAL_NON_COMBAT`: manipulators|pharaonicSlumber).
- Rivals: strategic turn every 10 cult turns; base pressure ≥ 30 starts a Base Defense (12 cult turns; attackers spawn
  only when the player is in the base habitat). Heresy (non-combat rivals): pay flavour power or money, or kill.
  Research ×3 reveals the base; Strike needs revealed ≥ 1; Raze needs revealed 3, can't be annulled.
- Raid: sewer area, altar HP `min(80, 20 + 5·roster)`, snares, wards (cardinal lines, always hit 4-10), garrison 4
  (combat) / 6, combat rivals send reserve waves at 2/3 and 1/3 altar HP. Killing the leader wipes the rival; then
  only the altar is left. Win = altar down + no rival cultists left. `callHelp` brings 1-4 free members after 5 turns.
- Player attacks: `T` (key-up) targets, `s` shoots (ranged weapon, visible), `a` melee (adjacent);
  `attackRivalBaseOrgan` when adjacent to an altar part. Weapons must be learned (`learn.<id>`). No ammo.
