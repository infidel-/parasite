# L2 bot worker log

One entry per iteration: phase, files, what changed, `make` result, batch numbers. Newest last.

## Phase 0: combat and rebirth fixes (2026-12-08)
Files: `src/ai/CommonLogic.hx`, `src/game/PlayerArea.hx`, `src/game/AreaGame.hx`, `src/game/Game.hx`, `src/game/Player.hx` (one comment), `src/cult/missions/BaseDefenseLogic.hx` (comment), `src/const/Jobs.hx`, `src/test/Scenarios.hx`, `tests/README.md`, `docs/relations.md`, `changes.md`. `make` also rewrote `loc/en.json` (the +11 new job strings; not mine to stage or revert).
- `logicAttack`: removed the `actionPost()` on a player miss. Only two callers pass a player attacker (`PlayerArea.attackAction`, `attackObjectAction`), both call `actionPost()` once right after.
- `onDamageHost`: removed the dead 10% roll.
- `AreaGame.entryLocation()` extracted from `enter()`; `beginRebirth` stays in a mission area and `moveTo` its entry.
- Jobs: 11 renames + the in-block `cashier` repeat dropped. New scenarios `job-names`, `miss-cost`, `rebirth-mission`.
- `cd src && make`: 72 runs, 0 failed.
