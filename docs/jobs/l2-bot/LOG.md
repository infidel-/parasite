# L2 bot worker log

One entry per iteration: phase, files, what changed, `make` result, batch numbers. Newest last.

## Phase 0: combat and rebirth fixes (2026-12-08)
Files: `src/ai/CommonLogic.hx`, `src/game/PlayerArea.hx`, `src/game/AreaGame.hx`, `src/game/Game.hx`, `src/game/Player.hx` (one comment), `src/cult/missions/BaseDefenseLogic.hx` (comment), `src/const/Jobs.hx`, `src/test/Scenarios.hx`, `tests/README.md`, `docs/relations.md`, `changes.md`. `make` also rewrote `loc/en.json` (the +11 new job strings; not mine to stage or revert).
- `logicAttack`: removed the `actionPost()` on a player miss. Only two callers pass a player attacker (`PlayerArea.attackAction`, `attackObjectAction`), both call `actionPost()` once right after.
- `onDamageHost`: removed the dead 10% roll.
- `AreaGame.entryLocation()` extracted from `enter()`; `beginRebirth` stays in a mission area and `moveTo` its entry.
- Jobs: 11 renames + the in-block `cashier` repeat dropped. New scenarios `job-names`, `miss-cost`, `rebirth-mission`.
- `cd src && make`: 72 runs, 0 failed.

## Phase 2: harness — `l2` suite and `@stat` (2026-12-08)
Files: `src/test/Headless.hx`, `src/test/Bot.hx`, `tools/test.mjs`, `Makefile`, `tests/README.md`.
- `Headless`: run id `l2:save/<fixture>:<seed>:<steps>` (`dispatch`, `plan` for `--suite l2` only: `l2-*` fixtures × `--count` (3) at `--steps` (6000), not in `all`/quick), `l2Run` (milestones read off the game each step via `onStep`, rivals remembered since a wiped rival leaves `game.cults`), `stat(kind, key, value)` helper, `stopRun` flag checked in `play()`'s loop, `extendedInfo` forced on for policy `l2`. Exit 0 on WIPED_ALL, 4 (stalled, tallied) otherwise.
- `Bot`: policy `l2` calls a stub `l2Goal` returning null (random fallback).
- `test.mjs`: tally kind `l2` (milestone union across runs), `@stat` parse, `--report FILE` (outcomes, milestone turns, rival table with win rate, every numeric stat; n/median/p10/p90), gate `--reach l2:PHASE2=N` works through the existing syntax.
- `Makefile`: `make l2 [count=3] [steps=6000]` (writes `reports/l2-balance.md`).
- Checked: `node tools/test.mjs --suite l2 --count 2 --steps 600 --report <file>` = 4 ids end to end, 0 failed, milestones + `@stat` lines, report table written. With random play the cult dies in 10-30 turns on both fixtures (`lost_cultDead`, leader host expires), so only LOST_cultDead shows. On `region-cult-rival-base-t234-v0.21` (level 2 with rivals) the milestone detection reads PHASE1..PHASE2, REVEALED_1..3, RAZE and both rival ids correctly. `--reach l2:PHASE2=1` fails when no run reaches it.
- `cd src && make`: 72 runs, 0 failed (l2 not in the quick cut).
- Not exercised yet: LIBRARY, RAID_IN, ALTAR_DOWN, WIPED_*, REBIRTH, DEFENSE_LOST, LOST_<finish reason> (need the Phase 3-4 bot).
- `money_start`/stats read at the end of the first step, not before it.
