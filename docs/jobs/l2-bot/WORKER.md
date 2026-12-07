# L2 balancing bot (worker brief)

**Status: Phase 2 now.** Phases done: 0 (a40c874b), 1 (fixtures `l2-strong-t1-v1.2`, `l2-lean-t1-v1.2` in `tests/saves`, by the controller). (The controller updates this line at each phase boundary.)

**Controller:** session `parasite-2 [a7871d]` (`ListAgents`; there is another `parasite-2`, so send to the `[a7871d]`
ref). You are the worker: read `docs/worker-loop.md` § Worker first. **You never use CDP** (no `mcp__chrome-devtools__*`,
no `make reload`) and never touch git (no add, commit, stash, checkout, reset). You edit, build with `cd src && make`,
run headless batches with `node tools/test.mjs`, log, report, and hold.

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
Files: ❔ `src/test/BotL2.hx`, `src/test/Bot.hx`.
(Detailed at the phase boundary.)

## Phase 4: L2 loop and fights, combat rival
## Phase 5: both rivals and the endgame
## Phase 6: report plumbing
(Detailed at each boundary.)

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
