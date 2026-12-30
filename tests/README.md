# Headless game tests

The real game logic, run under node with no renderer and played by bots. They catch crashes, stuck
states, broken invariants and saves that do not survive a load.

| run | what it does |
|---|---|
| `cd src && make` | builds the game, then runs the **quick cut** (`--quick`, 77 runs, 3-8 s) and the terminal version's test |
| `make test` | the full soak: every suite, 20 seeds, 1000 steps (627 runs, ~30 s) |
| `make test args="--suite fuzz --start s21 --count 50"` | one suite, chosen start points and seeds |
| `make test args="--run <id>"` | replay ONE run: the id a failure prints |
| `make l2 count=N [steps=6000]` | the L2 balancing bot (suite `l2`) from both `l2-*` fixtures, N seeds each, and its tables in `reports/l2-balance.md` (not part of the soak or the quick cut) |
| `make -C src tty-test` | the terminal version (`src/tty/`): every window, keys and clicks, at 156x42, the same without a host, and at 80x24 in German; part of both `make` and `make test` |

**They run on yuggoth, not on this machine** (the user, 2026-12-25): `make` compiles here, then `tools/box.sh` sends the
bundle and what it reads to the laptop, plays there and brings `tests/out/` and `reports/` back. So `--report` and
`--raw` files belong in one of those two folders; anything written elsewhere stays on the box. Never call
`node tools/test.mjs` yourself: `tools/box.sh tools/test.mjs <arguments>` skips the compile. If the box can't be
reached, nothing is tested and `make` fails: say so and stop. `make TEST_HOST=` runs them here, when the user asks for it.
The box's side is in [`docs/test-box.md`](../docs/test-box.md).

Arguments are `--suite all|smoke|fuzz|compat|roundtrip|continue|loc|tutorial|timeline|endgame|cult|l2|scenario`, `--start new,s1,save/<file>`
(a start is `new`, `sandbox`, `mods`, a preset or a fixture, then console commands chained with `+`,
`_` for a space: `s1+cult_stage_level1`, `new+cult_stage_level2-rival-attack`; `cult stage` runs whatever earlier
stage is missing, so one command reaches any cult state; the harness's own step `safe-habitat` moves the fixture's habitat to the nearest tile the Group cannot reach, `--suite l2 --start save/l2-strong-t1-v1.2.json.gz+safe-habitat`; `bot-caldarium3` has the l2 bot raise its Caldarium to level 3, 6 custodes, ahead of the turret upgrades; `bot-walls` has it ring the heart with ribwalls once its turrets stand, in place of the default Porta grown across the attackers' way; `bot-porta3` has it raise the passage Porta to level 3 right after the turrets' second level; `bot-garrison` holds research and culls while they would leave fewer than 3 free members),
`--seed N`, `--count N`, `--steps N`, `--report FILE` (the l2 suite's markdown tables), and for the tutorial `--goal GOAL_X` (default
`SCENARIO_ALIEN_FIND_SHIP`, quick `GOAL_TRAVEL_EVENT`) and `--reach GOAL=N,...` (`kind:GOAL=N`
counts that kind's runs alone, as `timeline:PROGRESS_TIMELINE=1`), `--save-at GOAL`
(write the game the moment a goal run reaches that goal, to `tests/out/`, the makings of a fixture). Add `--full` to print a known failure's whole report, `--stop N` to
write the state before step N as a save, and `--trace` to keep the game's own console output.

## How it works

- **The real game, with leaf stubs.** `src/test/Headless.hx` boots `Game`, `UI`, `GameScene`,
  `render.View`, `Sounds` and `Images` as `Main` does, minus the canvas, the warm and the menu.
  `tools/test.mjs` stubs only the leaf browser APIs underneath (THREE, the DOM, WebAudio) with a
  bottomless proxy, the trick `tools/genrun.mjs` uses. Stubbing `game.scene` or `game.ui` instead
  would hand logic a truthy proxy wherever it reads a value back (`view3d.liftDepart`, the `play*`
  booleans, the `scene.images` job tables). The view is never shown, so `View.running` stays false
  and logic takes its own non-3D path.
- **What is real, not stubbed:**
  - the canvas size, which drives the view rect, spawns and sounds;
  - `window.host`, an in-memory save map plus the sound list from `app/sound`, and a fixture's mods;
  - `Math.random`, seeded per run. `Std.random` compiles to it, so a run id is a replay.
- **The seams in shipped code.** `#if headless` in `GameScene.draw` releases the window queue the 3D
  reveal would release. The boot calls `Sounds.init`, which soundmanager's onready would. The proxy
  answers `firstChild` with null, so the HUD's `while (firstChild != null)` loops end.
- **One run per process.** `--plan` lists a suite's run ids, `--run <id>` plays one, and the parent
  runner pools a process per id over the cores (`TEST_WORKERS` of `env` on the box). Two games in one process do not roll the same: the
  s1 preset then s11 drew a different timeline than s11 alone. A process is the only clean slate,
  and the only way a run id is a replay.
- **The bot** (`src/test/Bot.hx`) uses the player's own entry points: `ActionsHud.action(i)`,
  `keyAction`, `UI.handleMovement` (numpad codes), Escape through `UI.onKey`, a window's
  `action(i)` and `UI.closeWindow`. The only UI rules it copies are the three navbar gates (Evo,
  Cult, Body). Its choices come from its own `gen.Rng` stream. It has two policies:
  - **random**: weighted picks among moves, actions, windows and Escape. It also aims: T enters
    targeting (on key up, as `UI.onKeyUp` has it), the targeting keys rotate and confirm, and `s`/`a`
    shoot or hit a target. It answers the Difficulty window and toggles the Ovum window's marks;
  - **goal**: walks the tutorial chain the way a player would, and on through the timeline and the
    habitat to USE_COMPUTER.

  The goal policy works like this:
  - **Hosts.** It walks to the nearest calm, unarmed human the way a mouse click walks
    (`setPath`). A target with witnesses around (who would call the police) counts as further away.
    It attaches, hardens its grip and invades; a parasite running out of energy invades early once
    the grip gives that a fair chance. A dog is ridden to a human, and the parasite steps out next to
    them.
  - **Evolution.** It evolves Brain Probe in the Evolution window, and waits for it. Then, while it
    goes on with the rest, any organ improvement for EVOLVE_ORGAN, then Microhabitat. For
    GROW_ORGAN it grows an organ in the Body window.
  - **Learning.** It learns the host's items in the Body window, and probes the brain until the
    host's health is down to 3.
  - **Leaving.** It leaves an area once its alertness reaches 50, for ENTER_SEWERS, and for an event
    area it wants. A city is left by its sewer hatch (learned first), other areas by Leave Area. It
    changes host first when the host has less than 50 energy for the trip.
  - **Region map.** It travels (`PlayerRegion.setTarget`) to the event area whose location it
    knows while TRAVEL_EVENT, LEARN_CLUE or LEARN_NPC want it, and waits outside while that area's
    alertness is 50 or more (it falls by one a turn on the region map). Otherwise, and whenever it
    needs a new host, it enters the nearest calm inhabited area that is not the one it just fled.
  - **Clues.** In the event area a literate host picks up the clue papers and reads them (Body
    window), and an event participant's brain is probed until it has nothing left.
  - **Habitat.** For CREATE_HABITAT it goes down to the region map and creates the habitat under
    the area it is in. For USE_COMPUTER it rides to a human carrying a smartphone or a laptop (one
    who knows computers too, while the parasite does not, and probes that skill out of them),
    learns the device, takes it to the habitat and searches with it until the search works.
  - **Windows** are opened once a turn at most: a window with nothing to do in it is escaped, and
    opening it again straight away would loop with no turn passing.

  - **Past the computer goal** it goes to the earliest event whose place it knows: clues lead one
    event back at a time, and the events before it often share the place (event 12, the parasite's
    removal, and 11, the alien's study, both happen in the same lab). There it reads the papers, and
    when none is about it walks to the area's clue spots, since a lab lays new papers only on spots
    on screen and out of sight. Papers and clue spots are desk and bench cells nobody stands on, so
    it walks beside them (a walk onto one fails, and until 2026-11-07 every one did: the bot only
    ever read papers lying on the floor), and it picks spots no AI within five cells can see, as
    each turn in view there grows that AI's alertness. It searches with the computer again while someone known is left to
    research, and hunts an event NPC the search placed, unless the NPC belongs to a later event. A
    gun (agents, soldiers, police) rules an NPC out too while the earliest placed event can still be
    worked: every NPC of the start event is an agent, and a bare parasite attaching to one was shot
    run after run. Before that event they are hunted all the same, being the only way on: events 10-8
    have agents alone, and 10 no place to read papers in. It goes on until FIND_SHIP, the soak's goal.
    A bare parasite in a habitat with no one to take leaves by the hatch to find a host.
  - **Left to chance**, a goal run never leaves its host: a random "leave host" walked a bare
    parasite into a lab's guards.

  Wherever the goal policy has no opinion, the random policy picks. Each run prints the turn it
  reached each milestone on, and the soak tallies them. **Measured** (2026-11-07, seeds 1-40, the
  soak's tutorial seeds):

  | milestone | reached | turns min / median / max |
  |---|---|---|
  | INVADE_HUMAN | 37/40 | 7 / 16 / 33 |
  | LEARN_SOCIETY | 22/40 | 68 / 95 / 169 |
  | ENTER_SEWERS | 20/40 | 83 / 115 / 171 |
  | TRAVEL_EVENT | 20/40 | 91 / 128 / 173 |
  | LEARN_CLUE | 13/40 | 109 / 185 / 281 |
  | LEARN_NPC | 9/40 | 109 / 251 / 430 |
  | EVOLVE_ORGAN | 22/40 | 47 / 92 / 136 |
  | GROW_ORGAN | 19/40 | 80 / 119 / 250 |
  | EVOLVE_MICROHABITAT | 16/40 | 85 / 147 / 270 |
  | CREATE_HABITAT | 16/40 | 85 / 150 / 274 |
  | USE_COMPUTER | 6/40 | 128 / 293 / 354 |
  | PROGRESS_TIMELINE, FIND_SHIP | 0/40 | |

  Most of the losses are deaths before LEARN_SOCIETY: until then a city cannot be left (the sewer
  hatch cannot be learned yet), and the police that witnesses call kill the host. Fleeing alerted
  police outright measured worse (9 → 4 of 40): they stay alerted, and the bot stops progressing.
  Past LEARN_NPC the losses are the same deaths, in the long stretches spent in cities looking for
  a host with a device.

  **The timeline runs** (`timeline:<start>:<seed>:<steps>`, from the `habitat-computer` fixture) play
  the same policy on from USE_COMPUTER, so their seeds skip the early deaths. Each seed runs twice:
  as is, and with `+learn_event_11` (the console learns event 11 whole), so the chain past the lab
  runs even when the lab ends the run; the soak tallies the two apart (`timeline+11`). Measured on 30
  seeds each (2026-11-07): 7 plain runs completed event 11's note (PROGRESS_TIMELINE, turns
  337-751), and one run of each kind found the ship, through the agents of events 10-8. Before the
  bot walked beside desk papers, none completed the note: a paper about event 11 gives a clue
  towards its note about one time in five and the whole note one in thirty, so a run needs 10-20 of
  them. The lab's guards still end nearly every run, often after killing the host first.

  **Tried in the lab and measured no better** (30 seeds each, against 7 PROGRESS_TIMELINE and runs
  ending at a median turn 487 / 454):
  - stepping to the neighbour cell seen by the fewest alert AIs: 6, 453 / 400, and two runs stuck;
  - a bare parasite taking only a human no other AI watches: 5, 480 / 405 (longer walks starve it);
  - changing hosts at energy 30 instead of 20: 7, no change.

**The endgame** (`endgame:<start>:<seed>:<steps>`, from `s3` and `s31`) plays on from the ship found
to the end of the game:
- **The ship.** Each part a host carries goes into its own slot (part N in slot N, `installPart`),
  and the next is picked up where it lies (a lab table is worked from beside it). Then
  `startShip`, and `enterShip` where the ship hides.
- **The mission** is in a corp area, behind an office door the mission locks; a smiler carries the
  keycard. A smiler pulls a parasite back until it is chatted to full consent. So the host is chatted
  to full consent first (affinity 75 is needed), then the smiler, picking the actions that answer its
  need (`ChatConst.needActions`, what Analyze tells a player). Then the parasite steps into the
  smiler and learns the card. Abduction and intel invade the target (intel probes it too).
  Liquidation hits it the keyboard way: T, rotate to it, Enter, `a`.
- **Back aboard:** `enterShip`, which ends the game.

  Measured (2026-11-07, seeds 1-20 of each start):

  | milestone | reached | turns min / median / max |
  |---|---|---|
  | STEAL_SHIP | 40/40 | 1 / 64 / 220 |
  | ENTER_SHIP | 40/40 | 2 / 65 / 221 |
  | MISSION_ABDUCTION | 3/40 | 95 / 215 / 225 |
  | MISSION_LIQUIDATION | 2/40 | 120 / 170 / 170 |
  | MISSION_INTEL | 4/40 | 35 / 138 / 256 |
  | MISSION_SUCCESS_GO_SPACESHIP | 5/40 | 112 / 165 / 226 |
  | FINISH | 5/40 | 112 / 165 / 226 |

  The losses are in the corp area. A mission that calls the law freezes its alertness at 100 and
  shuts the exit, and the office's security guard shoots. Waiting at the locked office for a smiler
  measured worse (0 of 20), because the guard has longer to shoot. An abduction never got its target
  back aboard: all three that invaded it (s3 seeds 8 and 18, s31 seed 8) lost it on the walk out, a
  corp executive of 6-10 health under the fire of guards the mission's law call alerted. The random
  steps a failed walk hands over no longer probe it on the way (a probe costs the host health), which
  changed none of the three; getting it out alive is the guarded-area problem of the lab runs.

**The cult policy** (`cult:<start>:<seed>:<steps>`) plays from a cult made by console on the `s1`
host (`s1+cult_stage_level1+cult_give_resources`, no preset starts one) and from three cult fixtures (the cult
base, the rival base, cult8):
- **The window.** Each action is tried once a turn. It funds a running ordeal first (`spend.*`).
  On odd seeds it then starts a new one through Initiate and its submenus. Even seeds leave the
  members free, because a communal ordeal locks the members a profane ordeal needs. Followers are
  not called in, for the same reason.
- **The turns.** Cult turns, one in ten, are waited out.
- **Profane missions** are taken to their area: the marker area of the map, or the habitat under
  one, through `enterMissionArea`. A Persuade target is chatted to full consent; a Kill target is
  hit.
- **Forma** is left with its own key, because Escape opens the main menu over it.

  Its milestones are the cult's own: ORDEAL (a communal ordeal running), PROFANE (a profane ordeal
  come up), MISSION_AREA, PROFANE_DONE (a profane ordeal over, done or failed: the gate). Measured
  (2026-11-07, 20 console seeds and 3 of each fixture):

  | milestone | reached | turns min / median / max |
  |---|---|---|
  | ORDEAL | 17/29 | 1 / 1 / 1116 |
  | PROFANE | 17/29 | 11 / 112 / 1206 |
  | MISSION_AREA | 3/29 | 123 / 201 / 302 |
  | PROFANE_DONE | 4/29 | 212 / 1296 / 1306 |

  The losses are the console cult's s1 host, which police kill in its first city. Few runs reach a
  mission area.

## Suites

| suite | runs | checks |
|---|---|---|
| `smoke` | one run over N seeds in one process | a new game lands in an area; Wait passes turns; one seed saves the same twice, and its hash matches across processes |
| `fuzz` | `new`, `sandbox` (the sandbox scenario), `mods` (every mod in `parasite/dev` on), the 11 console stage presets (`s1`..`s31`) and the console cult × seeds | random play; after every step: no throw, no `UI.onError` alert, the invariants, not stuck (300 steps with no turn) |
| `compat` | every fixture save | it loads through `Game.load` (old saves too), then 200 fuzz steps |
| `roundtrip` | `new`, the presets and every fixture | play a little, save, load, save: the two saves must match field for field |
| `continue` | the 11 presets and the console cult × 3 seeds (quick: `s1`, `s2`) | random play to step 30, on to the first quiet step (no walk, region trip, repeated action or window under way), save. Then 100 steps on a second seed, and save. A fresh process loads the quiet save and plays the same 100 steps: the two last saves must match |
| `loc` | `fr`, `de` and `pseudo` × the new games and presets (quick: `fr` and `de` from `s1`, `pseudo` from `s2`) | random play in that language (`loc:<code>:<start>:<seed>:<steps>`, served to Loc by `host.lang`), then its English twin (`loc:en:…`): the two saves must match, apart from the log, because a save holds English keys only. The soak lists the strings a run met with no translation |
| `endgame` | `s3` and `s31` × seeds (soak only) | the goal policy to the end of the game; fails when no run reaches FINISH (`--reach FINISH=1`) |
| `l2` | `tests/saves/l2-*` (a level 1 cult before Metamorphosis I) × `--count` seeds (default 3), `--steps` cap (default 6000); explicit `--suite l2` or `make l2` only | the balancing bot, id `l2:save/<fixture>:<seed>:<steps>`: plays to both rivals wiped, the game over, the cult dead or the cap, with the game's INFO roll lines on. Prints `@milestones`/`@reach <NAME> <turn>` (PHASE1_START, LIBRARY, PHASE1, HABITAT, PHASE2, REVEALED_1..3, RAZE, RAID_IN, ALTAR_DOWN, WIPED_<rival info id>, WIPED_ALL, REBIRTH, DEFENSE_LOST, LOST_<reason>) and `@stat <kind> <key> <value>` lines (kind `run`: outcome, steps, turns, rebirths, money/power/res at start and end, members_end, `rival_combat`/`rival_noncombat` info ids; one line per fight under kind `raid`/`defense`/`strike`/`heresy`/`library`, keys `<rival info id>_<field>`, library plain: turns, host_hp_lost, hosts_lost, rebirths, members_in, members_lost, kills_ours, kills_theirs, won, outcome (won/lost/fled/open), `dmg_<who>` / `kill_<who>` (the damage dealt to the enemy and the kills, who = player, member, custos, turret; `AI.onDamage` wrapped on the prototype by the harness, no game code) and `soaked_custos` (the enemy's damage the custodes took), for a defense `foe_steps` / `foe_steps_inline` (each step an attacker stands, and those of them on a working turret's firing line), and for a raid altar_turns and waves). `@stat prep<N> <key> <value>` when the Nth base defense begins, a rival's or the Group's team (`defense group_*`): turrets, turrets_working, turret_levels, ribwalls_working, way_tiles / way_inline (the tiles on a shortest walk from the arrival exit to the heart, and those of them on a working turret's line), broken, caldarium, custodes, organs, members, free, armed, armored, bought, recruited, built, mended, money, combat, flesh/blood/bone, heart_hp, heart_level, pressure, turn, one `ordeal_<class>` per running ordeal with the members it holds; `prep<N> won` when it ends. Exit 0 on `WIPED_ALL`, 4 otherwise (tallied, never failed); an invariant break or throw fails as everywhere. `@stat defense <rival>_heart_hp_lost` / `_custodes_lost` (before the `outcome` line that closes the fight), `@stat run money_p2|power_p2|res_p2` (the purses at PHASE2), `@stat spend <money|power|stock>_<bazaar|research|cull|heresy|recruit|other|forma>` (what the cult paid, read from the purses step by step; `stock_forma` is the base stockpile spent while Forma is open) and `@stat econ combat_t<N>` / `money_t<N>` (sampled every 200 turns after PHASE2). `--report` writes, per fixture: the funnel (runs reaching PHASE1, PHASE2, first defense won, REVEALED_3, RAZE, WIPED_<combat rival>, WIPED_ALL, and where the rest ended), defenses by index (fought, won, attacker, turns, heart HP / members / custodes lost, the `prep<N>` numbers beside it), fights by kind and opponent (n, win rate, median and p90 turns, host HP, hosts, rebirths, members, kills), the economy (purses, spend by purpose, combat resource over time), then an appendix with the flat tables (outcomes, milestone turns, rivals, every numeric stat). `@stat group priority_t<N>` (the Group priority every 100 turns), `team_level` / `team_priority` / `team_turn` / `team_timeout` (when a team forms), `defense_team_level` / `defense_team_size` (at a Group defense) and `src_<caller>_calls` / `_pts` (what changed the priority, by caller: `raisePriority` and `changeOnlyPriority` are wrapped on the instance by the harness, no game code; the report's Group table). `--raw FILE` dumps every run's `@stat`/`@reach` lines, to check the tables against. `make l2` then runs `make report`. A gate: `--reach l2:PHASE2=N`. The policy is `src/test/BotL2.hx` (`Bot.l2Goal` delegates): Phase I (summon armed members, fight the librarian from an armed member's shotgun, book, stairs), Phase II (habitat, ritual on the most open cell at least 8 steps from every habitat exit), then the loop against the COMBAT rival: pay heresies and research (power before money), prepare the base before every defense (Forma: a Nidus, a turret, a second Nidus, turrets to four, each on the tile and facing whose line covers most of the attackers' way in from the exit they arrive by (never on it), never walling off the habitat's exit, a step with no tile left for it skipped rather than waited on; Nidus focus on the scarcest stock; the heart and broken organs mended, a Caldarium and custodes, turrets upgraded to level 3 above a heart's mending; BazaarNet rifles then kevlar for the unarmed followers; Seek the pure for a combat follower), start research and a cull only while the base pressure is under 12 and annul an unpaid one from pressure 22 so the followers are free for the defense, research the rival to revealed 3, cull it once, raze it once the free members are rested, then the same for the other rival; rest in the base habitat with the armed members called in (a Base Defense is fought there); every fight in a mission area is mustered (armed members summoned, the best ridden), then enemy by enemy and the altar last. The leader is never fought with or left in a hot area. `--log N` prints the last N game-log lines of a failed or `--run` run |
| `cult` | the console cult × seeds, the cult fixtures × 3 (soak only) | the cult policy; fails when no run sees a profane ordeal over (`--reach PROFANE_DONE=1`) |
| `tutorial` | new games × seeds (twice the seeds in the soak), the GOAL policy | works through the tutorial, the timeline and the habitat to `--goal`; the suite fails when fewer runs than `--reach` reach a gated milestone (default one run each for LEARN_NPC, CREATE_HABITAT and USE_COMPUTER; quick, TRAVEL_EVENT). The soak prints each milestone's reach and min/median/max turns |
| `timeline` | the `habitat-computer` fixture × seeds, as is and with event 11 learned by console (soak only) | the GOAL policy on from USE_COMPUTER, to PROGRESS_TIMELINE and FIND_SHIP, tallied apart (`timeline`, `timeline+11`); fails when no plain run completes event 11's note (`--reach timeline:PROGRESS_TIMELINE=1`; measured 3 of 20). The event-11 runs have no gate: one of 20 finds the ship |
| `scenario` | each scripted scenario in `src/test/Scenarios.hx`, once (quick cut too) | its own start (a preset or fixture plus `+` console commands), steps through the player's entry points (`Bot.pressAction`), its own asserts, then the invariants. One scenario per entry point of a lifecycle event in [`docs/relations.md`](../docs/relations.md): **a new entry point gets one**. Today: the AI death row (`ovum-leader`, `ovum-member`, `expiry-member`, `organ-npc`), NPC hosts (`npc-reenter`, `npc-discovered`), a region-map save (`region-load-organ`), the base defense (`defense-leader-dies`, `defense-wave-gone`: a vanished wave comes again, none once the team is gone), the base exit (`base-leave-custos`), the base's Forma and economy (`base-build`, `base-tend` with the defense organs' levels, turret rotation and sight lines, `base-custos` with the custodes' stats, healing and stun resistance and a stun rifleman's pistol, `base-economy` with the Nidus focus, the Cadaverum drain and the heart repair), a raid on the base (`defense-rival`: the rival's armed attackers walk to the heart, its bodies go to Cadaverum; `defense-timeout`: an unanswered defense ends the game), a team ambush turning on the base (`ambush-base-turn`), the rival cults (`rival-lifecycle`: generate, strategic turns, growth, research, raid, wipe with loot, no replacement; `rival-raid`: the False Altar's garrison by tactic, the leader at the altar, altar health by roster, a combat rival's waves, a win after the leader's death, a ward and a snare hitting only the player's side, a Pharaonic Slumber eye sleeping its foe, a Blooded Mask feed healing and hardening one wounded alert defender only; `raid-leader-dies`: the cult leader the player rides dies inside a raid, the parasite drops out and razing the altar still wins the raid; `heretical-ordeal`: a non-combat rival's heresy, its three ways out and its failure; `rival-strike`: the communal strike that shrinks a rival's roster), a summoned cultist's organs (`summon-organs`), the first metamorphosis (`phase1-library`: the mission points at the library, the librarian's elder sign burns through the host and keeps the parasite off, the library holds the player in until the book is carried, and leaving with it completes Phase I and leaves the library on the region map; `phase1-held`: the book held when Phase I would open, no ordeal; both start from a save older than the library, so they also cover `RegionGame.ensureLibrary` on load), the second metamorphosis (`phase2-outside`; `phase2-ritual`: three stages pinned to the habitat across a save, then the base, clear of a biomineral growth and never over the player, and two rivals), a team ambush meeting the base (`ambush-base`), a load during a habitat fight (`load-habitat-fight`), a despawned attack target (`despawn-target`), a calm AI in plain sight leaving past 20 tiles and staying nearer (`despawn-distance`), a Kill target that stays and keeps its mark (`kill-target`), a member's death in a profane ordeal (`ordeal-member-dies`), host effects on the region map (`region-effects`), a rebirth from inside a host (`rebirth-region`, `rebirth-area`; `rebirth-mission`: a death inside a raid area is reborn at its sewer exit, the garrison stays, the ovum pays a level), a missed player attack costing one action point like a hit (`miss-cost`) no job name in two job blocks (`job-names`), an AI killed by another in the same pass taking no turn (`ghost-turn`: a follower ordered to attack, killed first, leaves no id on its killer's enemies) a follower ordered out of the area dropping the order when the parasite attaches (`leave-attach`), a follower told "Leave us!" in a habitat walking out through its exit in plain sight (`habitat-leave-followers`) and the player leaving a habitat with a member of its cult in it (`habitat-leave-with-follower`) |

**Seeds vary the setup:**
- the difficulty is `1 + seed % 3`;
- one random run in four sets it to 0 instead, so the bot answers each Difficulty window itself;
- odd seeds play with the gray INFO lines (`extendedInfo`) off, as a player has them. A debug build
  defaults them on.

**The slowest step** of each run is printed, and the soak lists its five worst (`[test] slow
step`). A step over 1.5 s fails the run set (`[test] TOO SLOW`, `SLOW_MS` in `tools/test.mjs`),
about three times the worst measured: 450-570 ms (2026-11-07), the first entry into an area on an
old save, which generates it.

testmod's `bad*` ids are rejected on purpose, so the runner does not count those rejects as alerts.

**Invariants** (`Bot.check`), which check only rules the code already implies. Their source is the
Invariants table in [`docs/relations.md`](../docs/relations.md): a rule added there goes in here
when it is cheap to assert, and the table's "asserted" column says which ones are.
- no NaN in player health, energy and ap, `group.priority`, cult money, area alertness, AI health
  and energy;
- AI health and energy at most their max, every AI inside the area;
- host state: a host, `hostID` its id, and the host in the area's AI list; attached state: an
  attach host flagged `parasiteAttached`; parasite state: neither;
- every `enemies` id of an AI (the carried host aside) an AI in the area;
- every cultist in the area has its member record (`Cult.onRemoveAI` throws without one);
- the id counters (`RegionObject`, `AIData`, `AreaObject`, `NPC`, `Mission`, `CultBaseOrgan` `._maxID`) above every
  live id, cult rosters, custodes and every cult's missions included, and mission ids unique; a load
  restores them, and three of them it did not (fixed);
- an active cult has members; every haeresis names a rival info the game has; an ordeal locks only live members; the base area exists; a base
  defense id points at a live mission; in the base area, the custodes records and the custos AIs
  match;
- base stock, stored bodies and pressure never negative, stock under the stockpile cap, stored bodies under the Cadaverum slots and custodes under the Cauldron slots (broken organs counted: they keep what they hold); every organ's health in 0..max and level in
  1..max, a non-heart organ broken exactly at 0 health, one heart, no two footprints on one tile; in
  the base area, every organ tile has its `base_organ` object and every such object a live organ;
- no dead AI in the area, no AI id twice, no NPC as two AIs; the attack target an AI of the area;
- group priority in 0..100, a team of 1..maxSize members at a distance in 0..150;
- `messageList` within its cap of 100;
- no log line written since the bot started looks unfilled: `null`, `undefined`, `NaN`, `[object`, or
  a brace (a value missing from a `T()` template prints `null`; a template that does not parse keeps
  its braces). INFO and DEBUG lines are skipped, because they are built by hand;
- the player inside the area;
- no goal both current and completed.

They run after every bot step, once before the first (a load's counters and links are checked
before any play), and after the roundtrip's load.

**Continue** catches what roundtrip cannot: state that play reads and a save drops, such as a
static counter a load does not restore. Roundtrip compares the save it just loaded, so it never
plays on. Both halves reseed `Math.random` and start a new bot on the second seed. The second half
plays with the first half's profile. New games are left out, because random play ends them before
step 30. Cult mission ids are not compared. They are never looked up, and a load restarts their
counter from the missions it finds, so a mission made after a load can take another id (still
unique). Measured 2026-11-06: 24 of 39 sampled runs compared, all identical.

**Roundtrip ignores** `messageList`/`hudMessageList` (a load logs "Game loaded from slot N.") and
`visRev` (the renderer's sightline counter, which a load bumps). It reports each changed path once,
with ids folded (`_list.N`, `_ai[]`), and writes both saves to `tests/out/roundtrip-*-{a,b}.json.gz`.

## The terminal version's test

`tools/tty-test.mjs` boots `bin/tty.js` on a pretend terminal in a folder of its own (`tests/out/tty-<pid>`, removed
at the end), loads a fixture and reads the drawn frames: every window opens at the right size, Tab reaches its
buttons, keys, a click on an action, a click that walks, the name shown over somebody, a picker's choices, the sound
commands (to a pretend sound window), the ambience of every kind of area (needs the installed game's sounds, skipped
without them; `--show SOUNDS` lists what plays), and no exception in the log. On the map: what blocks the way looks so
in every kind of area, windows and fences run along their walls, a cell never seen is blank, the memory of an area
survives a save and goes on leaving, how far a host and a free parasite see, a paralyzed host, the people outside a
tower, the region's terrain and highway, its path going with the mouse, a key ending a clicked walk, speech gone after
800 ms, the watcher message's three blinks, and that every effect shows and ends. `tools/box.sh tools/tty-test.mjs
--size 80x24 --lang ja --save <fixture>` picks the screen, language and save; `--show UISTATE_CULT,HUD` (or `all`)
prints the frames as text, `--color` with their colour codes, and `--show MAP` (or an area type) the whole map of
every kind of area. A save made with mods uses the dev install's.

## When something fails

A failure prints:
- the run id and the step;
- the replay line (`make test args="--run fuzz:s21:11:1000"`);
- the bot's last 30 steps and the last 8 log lines;
- a save of the state one step before, played again in a fresh process:
  `tests/out/fail-<id>.json.gz`.

To look at that state in the game, gunzip it over a slot (`parasite/save03.json`) and load it from
the Saves window.

**The same bot plays the live game** through the debug console:
- `bot run [steps] [random|goal]`, `bot step`, `bot stop`;
- `bot check` (the invariants, now);
- `bot seed [n]` (a new game on seed n's world).

It runs one step per two turn animations and stops on the first broken invariant or throw. A seed
gives the headless run's world but not its play, because the renderer draws from the same
`Math.random` between turns; the failure save is the exact state. See
[`docs/debug-surface.md`](../docs/debug-surface.md).

**Known failures** are listed in `tests/known.json`: `{ "match": ["substring", ...], "todo": "where it
is filed" }`. Each failure line of a run is matched on its own, and a run counts as known only when
all of its lines match. Known runs are reported but keep make green. Each one is a TODO.md entry
under "Found by the headless tests". When it is fixed, delete the entry here and in TODO.md.

## Fixture saves

`tests/saves/<what>-t<turns>-v<game version>.json.gz`, packed with `make fixture`. **Old saves matter
most**: compat and roundtrip load every one of them on every soak. When a case is tricky or slow to
set up, make it a save the same way. `make fixture name=<what> slot=<NN>` packs
`parasite/saveNN.json` with the current version stamped. Then add its row below.

Most of them were made with the `chainsaw` and `pickpocket` mods on. **A fixture run loads the mods
its save names** (`_activeMods`), from the dev install's `parasite/dev/<id>`, where each example's
`make` puts it (`examples/*/`, `make testmod`). `tools/test.mjs` lists them for `host.mods.list`, a
node loader hook serves `mod://`, and the boot awaits `ModLoader.load` as the menu does. A newer mod
version than the save's raises the game's own "different mod set" prompt, which the harness answers
with *load anyway*. New games and presets run with no mods. **A mod missing from `parasite/dev`
is left out**, and the four saves holding pickpocket content (*needs pickpocket*) then fail to load.

A goal run can make one too: `--save-at GOAL` writes its game the moment it reaches that goal,
already gzipped, to copy into `tests/saves` under the same naming.

The version is the one in the save when it carries one (0.19, 0.20 wrote it as `version`).
Otherwise it is *inferred* from the save's date against the `src/VERSION` history.

| file | version | format | turns | where | covers |
|---|---|---|---|---|---|
| `city-cult2-t44-v0.19` | 0.19 (stated) | 0.19 | 44 | city, host | early cult, two members |
| `region-cult4-t58-v0.20` | 0.20 (stated) | 0.20 | 58 | region | cult of four |
| `region-cult-full-t58-v0.20` | 0.20 (stated) | 0.20 | 58 | region | full cult |
| `region-cult-full-weapons-t58-v0.20` | 0.20 (stated) | 0.20 | 58 | region | full cult, armed |
| `region-cult-full-max-combat-t62-v0.20` | 0.20 (stated) | 0.20 | 62 | region | full cult, max combat |
| `habitat-cult-base-t108-v0.21` | 0.21 (inferred) | 2 | 108 | habitat | cult base, three cults |
| `region-cult-rival-base-t234-v0.21` | 0.21 (inferred) | 2 | 234 | region | rival cult base |
| `city-chainsaw-mod-t18-v0.22` | 0.22 (inferred) | 3 | 18 | city, host | chainsaw mod content |
| `corp-t30-v0.24` | 0.24 (inferred) | 3 | 30 | corp area, host | corporate building |
| `city-parasite-t3-v0.24` | 0.24 (inferred) | 3 | 3 | city, no host | the very start |
| `region-corp-cult1-t17-v0.24` | 0.24 (inferred) | 3 | 17 | region | cult of one, by a corp |
| `city-medium-parasite-t336-v0.24` | 0.24 (inferred) | 3 | 336 | medium city, no host | long game |
| `city-medium-cult8-t1116-v0.24` | 0.24 (inferred) | 3 | 1116 | medium city, host | late game, cult of eight |
| `military-base-cult8-t1116-v0.24` | 0.24 (inferred) | 3 | 1116 | military base | late game |
| `military-base-cult8-t1156-v0.24` | 0.24 (inferred) | 3 | 1156 | military base | late game |
| `military-base-t147-v1.0` | 1.0 (inferred) | 3 | 147 | military base | *needs pickpocket* |
| `military-base-t155-v1.0.2` | 1.0.2 (stated) | 3 | 155 | military base | *needs pickpocket* |
| `facility-cult4-t162-v1.1` | 1.1 (inferred) | 3 | 162 | facility | *needs pickpocket* |
| `region-facility-parasite-t158-v1.1` | 1.1 (inferred) | 3 | 158 | region, no host | *needs pickpocket* |
| `habitat-computer-t265-v1.1` | 1.1 (made by the tests) | 3 | 265 | habitat, host | the timeline past USE_COMPUTER: the goal bot's game at that goal (`--run tutorial:SCENARIO_ALIEN_FIND_SHIP:6:4000 --save-at GOAL_USE_COMPUTER`) |
| `l2-strong-t1-v1.2` | 1.2 (stated) | 3 | 1 | region, host | the L2 bot's strong start: `cult stage level1-max` (exactly one level 3, re-rolled until so) + a microhabitat, saves NOOB |
| `l2-lean-t1-v1.2` | 1.2 (stated) | 3 | 1 | region, host | the L2 bot's lean start: `cult stage level1` (5 members) + one follower raised to level 3 + a microhabitat + the followers armed at random from BazaarNet (`CultStage.equip(false)`: a melee weapon each, a gun on 4 of 4, no armour), saves NOOB |
