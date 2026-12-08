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

## Phase 3: bot Phase I and II (2026-12-08)
Files: `src/test/BotL2.hx` (new), `src/test/Bot.hx` (`l2` field, `l2Goal` delegate, `@:allow`), `src/test/Headless.hx` (`stopAtPhase2`, outcome `phase2`, `--log N`), `tests/README.md`.
- Policy: step off the leader inside an area (never fight with it, never leave it in an area with alertness >= FLEE or an alerted armed AI: a police officer killing it as an area AI ends the cult), ride NPC hosts (never the leader, the host just left, or an AI that cannot be attached), swap under 25 energy, walk out so the leader turns back into data. A habitat refuses to be left with a free AI in it, the leader included, so the leader is walked out first.
- Library: travel to the marker, learn items, summon up to three free armed members (`callMember`), wait for them, ride the one with the best `health + gun`, learn its gun then mark it active (`active.<id>`; the first known weapon is the blade otherwise), shoot the librarian (sign range 3, 2 dmg/turn), `get` the book from beside the lectern, walk to the stairs from BESIDE them (the stairs cell is not walkable; `Bot.leave` walked to it and failed forever: that alone took PHASE2 from 0/10 to 4/20), `leaveArea`.
- Fights: an alerted armed AI in sight is shot with a gun in hand, else punched when adjacent. T with no target twice in a turn passes the turn instead (it looped forever on an off-screen guard).
- Phase II: `enterHabitat`, `metamorphosisPhaseII`, `channelRitual` x3 with vision answers (reached in 4 runs).
- `cd src && make`: see the controller note; l2 is not in the quick cut.
- Batch `node tools/test.mjs --suite l2 --count 10 --steps 3000`: 20 runs, 0 failed, **4/20 reach PHASE2** (lean 2, strong 5, 6, 9), 1 more holds PHASE1 (strong 7).
- Stalls (all `lost_*`, game over at ovum 0 — a bare parasite has 10 hp and a death ends the game):
  - 11 runs (lean 1, 4, 5, 6, 7, 9, 10; strong 1, 2, 4, 8, 10) reach LIBRARY and die to the guards: civilians call the security / police, the sign-fight or gunfire raises alertness, guards with pistols (2-8 a shot) arrive while the host (9 hp civilian, or the member) is mid-fight or walking the ~20 cells to the stairs; the host dies, the bare parasite is shot dead in 2-3 turns. Lean has no armed member, so the keeper dies to fists (9 hp keeper, 2-4 a punch, sign 2/turn on a 9 hp host).
  - 2 runs (lean 3, 8) `lost_noEnergy`: the bare parasite is inside the keeper's sign range with no host it may attach to (`cannot attach`), the sign burns it.
  - strong 7: took the book (PHASE1) and died to police on the way to the habitat.
  - strong 3: `lost_cultDead` at T32: the leader (host) fought a police officer after a street-thug shootout in the first city cell and was killed as host; the first area there was hot and had no exit within reach.
- Not done: followers' `command.attack` on the keeper and guards (brief priority 2), attach-to-a-guard-body when the host dies (3). Followers are summoned but fight only what attacks them.
- Finding: the library kills an unevolved ovum-0 parasite: the bell after the book plus civilians calling security make the walk out lethal in most runs, and nothing in these fixtures (ovum 0, BRAIN_PROBE2/MICROHABITAT1) can absorb a death.

## Phase 3b: lean on the members (2026-12-08)
Files: `src/test/BotL2.hx` only (+ `Bot.hx` TRAIL touched and put back to 30).
- Summon EVERY free armed member into the library (one `callMember` at a time: the next waits while `canCallHelp()` is false, up to 40 turns for all to arrive); with no armed member, the three hardiest.
- Followers: `engage()` targets (T), opens the command menu (`key c`) and presses `command.attack` on the keeper and on each guard in sight, once per turn (`ordered()` skips a target every follower already has). The command menu state is handled in `step`.
- Bare parasite attaches to the nearest living member before anyone else (`nearestMember`; dead bodies cannot be attached).
- With the book in hand only a guard within one cell is answered; the bot walks on (followers hold the rest).
- Loops fixed: targeting that never lands on the target (8 rotations a turn, then Escape), `T` twice a turn.
- Batch `node tools/test.mjs --suite l2 --count 10 --steps 3000` (lean fixture re-made with armed followers, fa4fb20b): 20 runs, **6/20 PHASE2** (lean 6, 9; strong 2, 4, 6, 8), **4 failed on an invariant**, 9 `lost_noHealth`, 1 `lost_cultDead`.
- The 4 invariant breaks (lean 3, 10; strong 1, 7) are a game bug, not the bot: `AI <follower> has enemy <guard>, not in the area`, always one area after the library. The follower leaves the library with the dead or alive guard still on `enemies`; `AreaGame.leave()` removes the AIs one by one and `removeAI` clears the id only from the AIs still in `_ai`, so a member removed before the guard keeps its id, and the member object (AI is the cult's member record) re-enters the next area with it. Sending the followers off with `command.leaveArea` first (which wipes the list) did not help: they re-add the enemy in the turn it takes to leave. These runs were on their way to PHASE2 (PHASE1 reached), so the true count is nearer 10/20.
- Stalls: 9 runs die to guards in the library (11 before): backups keep coming after the bell (a run met 14 guards), the host dies on the way to the stairs and the bare parasite is shot before it takes a member; strong 3 loses the leader as host (hot first city cell, unchanged).
- `cd src && make`: passes (72 runs, 0 failed).

## Phase 4: L2 loop and fights, combat rival (2026-12-08)
Files: `src/test/BotL2.hx`, `src/test/Headless.hx` (`stopAtPhase2` removed, `stat` public, `BotL2.flush` at the end of `l2Run`), `tests/README.md`. No game code.
- Loop after PHASE2 (`stage() == 'done'`): `loopCult` (an ordeal's page pays its price, power before money; the root opens a payable heresy or the combat rival's research; else Initiate `rivalResearch` to revealed 3, `rivalStrike` once at pressure >= 20, `rivalAttack` once the free members are healed to 85% or 60 steps of rest), `loopRegion`/`nextMission` (base defense under way, unpaid heresy, strike, raze; else home to rest), `restInBase` (Cult window business, the armed members called in, wait), `fightMission` (muster, learn, nearest enemy shot from sight else closed in on, the altar last via `attackRivalBaseOrgan`, a turn passes while nothing shows). `muster` is now `summon` + ride the best member; a bare parasite with no host calls the faithful again every 20 turns. `wait()` puts the reason in the trail.
- Per-fight stats (`track`/`beginFight`/`endFight`, kinds raid/defense/strike/heresy/library; the fight in hand when the run ends is flushed as `lost` or `open`).
- Fixes the loop needed: a habitat exit is no cell the path engine reaches (walk to beside it; walk onto it only when walkable and reachable); the habitat ritual is channelled on the open cell with the most walkable neighbours (the heart grows beside the player: lean seed 1 was walled into the alcove by it and could never leave); a habitat refuses to be left with followers in it, so they are sent off with the command menu's "Leave us!" first, and a member under that command is never taken as a host (a hosted member with the command despawned under the player: invariant break, strong seed 10); `attachHost` refused twice in a turn (clothing) marks that AI for 30 turns; the leaver waits at most 12 steps for an alerted follower; `track` once ended every city-cell fight at once (its mission has no area id).
- Dropped: `callHelp` in an emergency defense (it summons random free members, the LEADER among them: lean 1 and 5 lost the cult that way).
- Batch `node tools/test.mjs --suite l2 --count 10 --steps 6000`: 20 runs, 1 failed (invariant, below), **9/20 reach PHASE2**, 9 `lost_noHealth` (8 in the library as in 3b, 1 on the way back), 1 `lost_cultDead` (strong 3, T32, first city cell), **every PHASE2 run ends `lost_corNefandum`** (9/9, turns 289-1091 median 587). REVEALED_1 4/20, REVEALED_3 2/20, RAZE 1/20; RAID_IN, ALTAR_DOWN, WIPED_<combat id> not reached on these fixtures.
- Why the PHASE2 runs stall at the base defense: pressure reaches 30 about 100-400 turns after PHASE2, the 4 attackers (thugs with chainsaws, a soldier with a rifle, security) spawn beside the heart and kill it in 8-15 AREA turns. Lean: one armed follower, the defense is lost (members_in 0-2, win 0/5). Strong: wins about half of its first defenses (members_in 3-4, 109-154 turns) and loses the next. Research (3 sequential ordeals: 2 free members, one cult turn before it can be paid, then a payment) has not finished before the first defense in 18 of 20 runs.
- Raid code exercised on the dev fixture `region-cult-rival-base-t234-v0.21` (level 2, rivals revealed): strike won (kills 3), defense won, a raid on the non-combat rival won (altar down in 47 turns, `WIPED_pharaonicSlumber`, `ALTAR_DOWN`). Other seeds of it end `cap`: the host dies at the garrison, no armed member is left to ride and the bare parasite waits (the rival's scientists keep shooting it; in the fixture it never dies).
- Open for the controller (game side): (1) lean 9: invariant `AI 83 has enemy 9, not in the area` — a member that died as the player's host (id 9) stays on the attackers' `enemies` once its body is gone, in a base defense; (2) a member under `CMD_LEAVE_AREA` can be attached to and then despawns under the player; (3) the heart can grow over the player's own cell in an alcove and wall it in (lean seed 1 before the open-cell rule).
- `cd src && make`: 72 runs, 0 failed.
