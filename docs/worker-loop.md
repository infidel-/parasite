# Worker loops

A **controller** session (the judgment, the review and the user's contact) drives a **worker** session (Sonnet by default,
effort high: reads the source, edits, builds) through a job too long or too mechanical for one context. Adapted from
reaper-control's `docs/worker-loop.md` (its first run: 2026-11-15), with one difference: **here the worker runs in
the repo itself**, so the repo CLAUDE.md, the global rules and the memory all load and the code style holds without
being retyped into every brief.

**Jobs run:** Forma's build UI (2026-11-15, `docs/jobs/forma/`): 4 worker phases, 3 fresh restarts
(at ~109k, ~185k and ~199k), every phase live-checked by the controller. Fix rounds per phase: 1, 3, 2,
2. They went on things the worker can't see without the game: font `size-adjust`, `box-sizing`, the
Enter key reaching a button that `act()` had just focused, and self-lit quads reading above their alpha.

## Setup
- **The job lives in the repo:** a brief per job (`docs/jobs/<job>/WORKER.md`) and a log (`docs/jobs/<job>/LOG.md`).
  The brief holds the goal in the user's words, the spec (a preview path, the game's own strings), the phases with
  their checks, the files the worker may touch, the stop points and the controller's session name. The log holds
  every iteration: the change, the build result, what was checked.
- **The brief's status line names the current phase first:** a fresh worker reads it top-down and would redo a phase
  marked "now" that is long done.
- **Standing rules from another session go in the brief** (a game window's "ask first"), or a fresh worker asks again.
- **The user starts each worker in a pane of their own:** `tools/loop/start-worker.sh <brief> [name]` (name default
  `parasite-worker`), Sonnet unless `MODEL=opus` is in front of it. Never open, split or move panes for them.

## Running
- **Messages:** `SendMessage`, the first line a self-contained summary. A worker started with `--remote-control` has a
  Remote Control twin under the same name: send to the local `[ref]` the refusal lists.
- **No kick message after a start or restart** (2026-12-08: "kick message is not needed"): `start-worker.sh` passes
  the start prompt itself, and the brief's status line names the phase. (reaper-control needed one; this repo doesn't.)
- **The controller reviews every phase before it is committed:** the diff against the brief and the CLAUDE.md code
  style, then the result in the live game. A wrong result goes back to the same worker with the cause and a concrete
  target, not to the user.
- **A review cron (~10 min) only while a worker works:** its log's new entries, the diff staying inside the brief's
  files, the same failure twice. Delete it as soon as the round is with the user ("when you wait for my verdict, you
  need to stop scheduler, otherwise these messages push out the useful ones").
- **One builder, one game driver.** The controller doesn't run `make` while a worker works. The worker drives the
  game over CDP only when its brief says so, and parks the window after; otherwise the controller is the only driver.
- **Paid generators** (image, 3D, sound): never a worker's call; the controller asks the user.

## Work judged by eye: the review gate
Worked out on the hand-modelled props (2026-12-22, `docs/jobs/models/`). A worker asked to "iterate until it looks right"
wrote "very close to ref" at its second render and stopped after 8 minutes; the brief's only pass/fail checks were the
mesh gates, so those became its finish line, and "report, then hold" rewarded handing over. A prompt can't fix that alone:
- **The judge is a command, not the worker:** `tools/loop/review.py` renders the piece beside its ref and starts a headless
  critic that sees the images and nothing else. The verdict file is the script's.
- **The worker can't stop on its own word:** `tools/loop/stop-gate.py`, a Stop hook, sends it back until two rounds in a
  row are clean or the cap is reached. The controller names the pieces: `review.py --gate <kit>/<name> ... --cap N`.
  The user's caps: 5 for lamps and small props, 10 for vehicles and the ship.
- **The job's own settings:** a `settings.json` beside the brief is passed to the worker by `start-worker.sh`: the hook
  above, and `ponytail` off (its "first lazy solution that works" is the opposite of the job). A worker already running
  under an older `start-worker.sh` needs its pane restarted once to get them.
- **Several at once** (2026-12-22, six pieces): one brief with a section per piece, one worker a piece named after it, and the
  controller starts them itself in a tmux session of their own when the user says so:
  `tmux new-window -d -t models: -n car -c $PWD "bash -c 'MODEL=opus tools/loop/start-worker.sh <brief> w-car; exec fish'"`.
  `start-worker.sh` exports `PARASITE_WORKER`, so gate, busy flag and `--ask` are each worker's own; the controller sets a
  gate with `--for w-car`. Each writes its own log file. Blender goes through `tools/loop/blender`, three at a time.
- **What it costs:** `review.py --cost` prints each round's bill, worker and critic, at list price. The first street lamp: $6.95 to the end of round 1,
  $13.67 to round 5, $21.53 to round 10. Rounds 6 to 10 were touches, and two clean rounds in a row never came: each
  fresh critic notices other things.
- **A long context is most of the bill.** At 355k tokens a two-round fix starts fresh (`worker-restart`) on a brief with
  the numbers in it, not in the old session.
- **In the brief:** no "N rounds is normal" (it is read as a target), no excuse built in ("judge from the game camera").

## Fresh workers
- **A worker's context only grows** (reaper-control's reached ~255k and ~561k by a fifth phase), and every call
  resends it. At a phase boundary (committed, the worker holding): `tools/loop/worker-ctx [name]`; past about 100k,
  `tools/loop/worker-restart [name]` (no kick needed). Never mid-phase: the half-done state isn't in the log.
- `worker-restart` writes `/tmp/parasite-worker-restart-<name>` and stops the session; `start-worker.sh` loops on that
  flag and starts it again on the same brief in the same pane. A plain `/exit` ends it. It refuses a worker not started
  by `start-worker.sh` (stopping it would close the pane). `MODEL=opus tools/loop/worker-restart [name]` switches the
  model at that restart (the flag carries it); a loop started before 2026-12-08 ignores it and needs a pane restart.
- A slash command sent as a message (`/clear`) doesn't run in the receiving session: restart instead.

## Git
- **The controller commits**, after its review and the live check: explicit paths, the `changes.md` line, the brief
  and the log. The worker never commits, never stages and never touches git state (no stash, no checkout, no reset).

## Worker
Read by the worker at every start (the start prompt points here).
- You are the **worker**. The brief names the **controller** (find it with `ListAgents`, write with `SendMessage`, the
  first line a self-contained summary). It holds the judgment and talks to the user; you read, edit and build, report
  at the brief's milestones, then wait for its answer.
- Ask the controller when unsure, never the user. A decision the user makes reaches you through the controller.
- Same failure twice in a row: stop and tell the controller.
- Touch only the files the brief lists; a needed file outside them is a question to the controller first.
- Each phase ends with `cd src && make` passing (the build and the quick tests). Report the result as measured,
  failures quoted.
- Log every iteration in the brief's LOG.md: the change, the files, the build result.
- Never commit, stage, stash, checkout or reset: the controller commits after its review.
- Never call a paid generator; never extend the debug surface (a `window.__*` hook, a debug key, a trace) unasked.
- Scratch experiments go in your scratchpad, never in the repo.
