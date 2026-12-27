# Repository Guidelines

## Build targets (root Makefile)
- `make` / `make game-debug`: `cd src && make electron`
- `make testmod`: `cd examples/testmod/ && make`
- `make main`: `cd electron && make`
- `make loc-probe` / `make loc` / `make loc-build` (`lang=fr`): translate the string catalog with Claude and build `electron/lang/<lang>.json` — see `docs/localization.md`
- `make entities`: rebuild `app/img/entities128.png` (the 128 px art of every `Const.HD128` frame, region map marks included) from the original kra/png art and the generated sheets — after any change to those sources
- `make test`: the headless game tests' full soak (bots play the real game logic under node); `cd src && make` runs their quick cut on every build. They run on the laptop yuggoth through `tools/box.sh`, NEVER on this machine unless the user says so (`make TEST_HOST=`). `make fixture name= slot=` packs a save as a test fixture — see `tests/README.md`

## Where the rest of it lives

This file holds only what has to fire when nobody asked for it: build commands, project rules, code
style, and the guards below. Everything else is a doc, pulled in when the task starts.

| doing this | read this first |
|---|---|
| any 3D render change | [`docs/3d-render.md`](docs/3d-render.md) — the index; append [`docs/3d-changes.md`](docs/3d-changes.md) after |
| changing how ANY area is generated or laid out | [`docs/area-gen.md`](docs/area-gen.md) — the block tree; **run `make gen` instead of launching the game** |
| inspecting or driving the running game over CDP | [`docs/debug-surface.md`](docs/debug-surface.md) — skill `live-debug` |
| testing on WINDOWS 11 — pushing a build to the test laptop (`ssh yuggoth`) | [`docs/test-box.md`](docs/test-box.md) — the dev box is Win10 |
| releasing a build to Steam (`make steam-upload`, steamcmd, depots, the `staging` beta) | [`docs/steam-release.md`](docs/steam-release.md) |
| a new prop, texture or decal; "we need new images" | [`docs/3d-models.md`](docs/3d-models.md), [`docs/3d-textures.md`](docs/3d-textures.md) — skill `3d-art` |
| a new or redone PROP WITH A SHAPE: modelled in Blender off a ref, a critic judging (**the default route**) | [`docs/3d-models.md`](docs/3d-models.md) § The default route — skill `3d-art`; the workers' brief is [`docs/jobs/models/WORKER.md`](docs/jobs/models/WORKER.md) |
| BUILDING that thing out of quads instead of a glb — a fitting, a box, a run | [`docs/3d-geometry.md`](docs/3d-geometry.md) — the per-FACE texture split, the 0..1 aspect lock, wiring and warm |
| dressing or enhancing a 3D area | skill `3d-enhance` |
| generating or baking a SOUND (fal-sfx MCP, `make sounds`) | [`docs/sound-gen.md`](docs/sound-gen.md) — every new sound gets a bake-off; never touch shipped sounds |
| adding or changing ANY player-facing text, translating it, or importing a translation review | [`docs/localization.md`](docs/localization.md) — `T()`/`N()` markers, placeholder syntax, nouns |
| a headless test failed, or adding a test, a suite or a fixture save | [`tests/README.md`](tests/README.md) — replay by run id, `tests/known.json`, the fixture version table |
| running a controller + Sonnet worker loop (`tools/loop/start-worker.sh`) | [`docs/worker-loop.md`](docs/worker-loop.md) |
| adding or changing a GAME MECHANIC (AI, cult, ordeals, missions, base, evolution, ovum, region, habitats, group, items…) | [`docs/relations.md`](docs/relations.md) — lifecycle events × listeners, copies, invariants, neighbour ideas |

**A NEW FINDING GOES IN THE DOC, NOT HERE.** This file went 1.7 KB → 61 KB in six months and 75% of
that was two sections that are now docs. One line here when it must fire unprompted, the numbers and
the war story there. A rule nobody can act on without opening the doc anyway belongs in the doc.

## Where the files live (no symlinks)

**The repo holds no symlinks** (they trigger permission prompts in new sessions). The out-of-repo folders sit at the full paths in the tracked [`env`](env) file, which the Makefiles `include` and the tools read through `tools/env.py` / `tools/env.mjs`. The docs keep the short names:

| name in the docs | env key | what |
|---|---|---|
| `parasite/` | `BUILD` | the electron dist, `/mnt/c/infidel/parasite-v42.1.0-win32-x64` (saves, `dev/` mods, `mod-sdk/`) |
| `app/` | `BUILD` + `/resources/app` | where `make` stages the game |
| `textures-src/`, `models-src/`, `sounds-src/`, `ai-src/` | `TEXTURES_SRC`, `MODELS_SRC`, `SOUNDS_SRC`, `AI_SRC` | the asset store on Yandex Disk |
| `ObsidianReports/` | `OBSIDIAN_REPORTS` | where `make report` copies `reports/` |

- **The Yandex paths hold a SPACE** (`/mnt/c/YandexDisk/PC LIGHTSTAR/...`): quote them in every shell command and Make recipe, never pass one through a Make function, never point `rm` at them. A short name is NOT a folder in the repo any more — `ls app/` finds nothing; `python3 tools/env.py` prints the real paths. The CLI tools (`propstat`, `pix`, `patch`, ...) still take `app/…`/`models-src/…` arguments and resolve them.
- `fal-sfx` and `runware-trellis-2` write into `SOUNDS_SRC`/`MODELS_SRC` through the project-scope entries in [`.mcp.json`](.mcp.json); change a path in both files.

## Project rules

- **Deferred work lives in [`TODO.md`](TODO.md)** — read it before starting work in an area it names; add an entry when a known issue is left for later, remove it when done.
- **A RELEASE NEEDS A LOCALIZATION CHECK FIRST.** When the user asks for a release (any `steam-upload`, `steam-demo-upload` or itch push, staging or live): run `python3 tools/loc/extract.py --strict` (untranslated strings and missing nouns per shipped language), translate what it lists (`make loc lang=<code>`), and REPORT what was missing and what was updated before uploading. Never pass `allow-stale=1` unasked. Steps in [`docs/steam-release.md`](docs/steam-release.md).
- NEVER detach HEAD! NEVER!
- **NOTHING GENERATED OR DERIVED EVER GOES INTO GIT** — no texture or model drops, bakes, glbs, baked sounds or pedia renders, however small. They live in the asset store (`textures-src/`, `models-src/`, `sounds-src/`, `ai-src/`) and the dist (`app/`), all outside the repo (paths above). Only the manifests that say how each file is made (`art/*.json`) and the old hand-made sources already in `assets/` (fonts, interface) are tracked. A derived file is made in the store by its bake, and a one-off gets its command recorded beside its manifest entry.
- NEVER sweep stray .md files (review reports, notes, scratch docs) into commits unless directly asked; check `git status` for them before `git add -A`, or stage explicit paths.
- ALWAYS run tests at the end of each task: cd src/ && make
- When changing persisted game data structures, ALWAYS verify Saver/Loader savegame compatibility (both serialization and load behavior, including old saves when relevant). Note that you should ask whether it is needed when planning (there might not have been a release yet)
- **After changing anything player-facing (gameplay, UI, controls, areas, AI behaviour), ASK the user whether the pedia articles in [`src/const/PediaConst.hx`](src/const/PediaConst.hx) need updating** — name the articles the change touches. Do not edit them unasked.
- **Planning or reviewing a game change: run it past [`docs/relations.md`](docs/relations.md)** — name the rows it touches and give a block with its Neighbours (*must update*: correctness; *could update*: ideas), the **invariants offered** that would let it touch fewer neighbours, and its **web delta** (edges added/removed). Prefer the variant with the fewest new edges; a storm of related edits only when unavoidable, and say why. Ask before editing a neighbour. A new entry point, listener, copy or invariant updates its row in the same commit.
- **When adding a NEW pedia article, tell the user it most likely needs an image** (`img:`, a 2560×1440 jpg in `app/img/pedia/`) — say whether an existing one fits or a new one has to be made.
- **When adding, removing or changing a cult ordeal (`src/cult/ordeals/`, the lists in `src/cult/Ordeals.hx`), update [`reports/cult-ordeals.md`](reports/cult-ordeals.md)** — its row: name, required members, power/money cost.
- **After updating anything in `reports/`, run `make report`** — copies them to the Obsidian vault (`OBSIDIAN_REPORTS` in `env`), overwriting the older versions.
- **Every commit of a GAME change also adds its line to [`changes.md`](changes.md), in the same commit** — under the current version (`src/VERSION`, newest version first), in `### Changes` or `### Fixes`, as `- <tag>: <description>`, the list kept sorted. Tags: ai, art, audio, boot, mods, game, console, cult, region, debug, perf, render, ui — add one if none fits. One line per player-visible change, not per commit: group related commits. Tooling, docs and release commits stay out. **Keep each line SHORT — what changed in a few words, never how** (no inventory of effects, parts or sounds). **SECRETS stay out:** content the player is meant to discover (the sewer summoning portal, the choir of discord) is never named — write `-redacted-` (`- art: -redacted- in the sewers cult mission is now 3D`).
- When modifying AI logic, see if additional ai traces are needed
- **When adding new game math (a roll, a formula, a modifier, a rule that charges or skips a stat change), ASK whether it should be exposed under `game.config.extendedInfo` and how** — `game.info(...)` / `game.infoChange(...)` print the gray `INFO` lines in the log only while that flag is on.
- **NEVER conclude the game is not running from a WSL-side port check.** The Electron app runs on the WINDOWS HOST and its CDP port is reached across the WSL boundary (`172.18.208.1:9300`), so `ss`/`lsof`/`netstat` inside WSL see nothing however open the game is. The ONLY test is `mcp__chrome-devtools__list_pages` or `node probe.mjs`. See [`docs/debug-surface.md`](docs/debug-surface.md).
- **SAVEGAMES ARE SCRATCH — load, teleport, generate areas, overwrite slots, all without asking.** They are a test fixture, not the user's progress, and a verification that needs a save is worth more than the save. Say afterwards what changed. Note that the autosave is not a restore point you can rely on: `Main`'s `beforeunload` flushes a FORCED autosave (throttle bypassed), so `make reload-load` writes whatever state you just made over slot 0.
- **PARK THE GAME WINDOW WHILE ITERATING: `host.restore()` before driving it, `host.minimize()` when done, every time and without being asked.** It is the user's foreground app, not a workbench to leave open. Minimised costs nothing — evals and screenshots both still work and return current frames; only TIMING is invalid down there. `bringToFront` does NOT un-minimise. See [`docs/debug-surface.md`](docs/debug-surface.md).

## Code style (Haxe)

- Use two-space indentation, brace-on-newline, and avoid trailing whitespace. in general, follow the existing code style of the file and repository.
- **Player-facing text goes through `T('…')` (shown now) or `N('…')` (saved or compared: translate at display with `Loc.tr`)** — never a bare literal, never glued from pieces: a sentence with values is ONE template with `{placeholders}`. See [`docs/localization.md`](docs/localization.md).
- Lines without text should NEVER have whitespace.
- When adding new functions, always add short comment with summary of what it does on top, first letter should be lowercase
- When generating code, comment each large block with a short summary, first letter should be lowercase
- NEVER write var x = new Array<...>(), just write var x = []
- When writing if statements with multiple conditions, format each condition on a new line for better readability
- Multi-field object literals (options args, typedef instances, 3+ fields) are ALWAYS multi-line: `{` opens the block, each field on its own line, trailing comma, `});`/`};` closes. Never pack fields several-per-line.
- REFACTOR OVERLY LARGE ARG LISTS into a single options `typedef`. Past ~5 positional args — and ALWAYS when adding one to a signature already at that size — stop and convert instead of appending: a call site of bare `0`s and `true`s is unreadable and silently mis-orderable. Put the typedef in its own file named `<Thing>Opts.hx` next to its consumer, comment EVERY field on its own line, and say in the typedef's header comment which signature it replaced. Mark a field `@:optional` only when callers genuinely omit it (a lone call site wanting every value = keep them all required). See [`render/particles/PaintOpts.hx`](src/render/particles/PaintOpts.hx) (replaced 16 positional args) and [`render/particles/ProjectileOpts.hx`](src/render/particles/ProjectileOpts.hx) (replaced 10).
- NEVER pack multiple statements onto one line. No inline `{ a; b; }` blocks, no `if (x) { y; return; }`. Each statement on its own line, brace-on-newline (opening brace indented on the next line, body inside). A single-statement body may stay on its own line unbraced. This applies everywhere — guard clauses, loop bodies, self-check blocks, ternary arms.
- Method comments should ALWAYS start from the line start (no indentation)
- When creating variables or method names that have "id" in their name, use ID (e.g., memberID instead of memberId, getMemberID() instead of getMemberId()). Note: This applies to variable and method names only, not object properties like <object>.id which remain lowercase.
- When updating most of the code, keep changes compact: avoid introducing unnecessary temporary variables, redundant conditionals, or extra formatting helpers unless the existing code already requires them. Temporary variables are fine if they shorten the code or are reused.
- All enum values should be in ALL_CAPS_SNAKE_CASE (e.g., `enum ActionType { ATTACK, DEFEND, HEAL }`).
- stop unnecessary defensive checks. Prefer invariant-driven code for internal data structures and hot paths; only add extra null/bounds/type guards at real trust boundaries (user input, save/load migration, external APIs) or when existing local code already uses that guard pattern.
- for newly introduced internal data contracts (generatorInfo, mission hints, etc.), ALWAYS use explicit typed `typedef`/class fields. DO NOT use `Dynamic` unless the source is truly untyped external input.
- for metadata written and read by code introduced in the same change, DO NOT add migration/alias parsing helpers (`parse*` scaffolding, legacy key remaps) unless explicitly requested.
- keep fallback logic minimal and behavior-focused: allow `null`/missing optional fields, then fall back to existing gameplay behavior.
- compatibility shims are allowed only for real pre-existing persisted formats already in production saves; otherwise reject over-defensive parsing.
- any `Dynamic` usage in game logic MUST have an inline comment that states the trust boundary and why typed data is not possible.
- in `parasite-mod-sdk/externs/`, ALWAYS comment EVERY field and EVERY function of every typedef/extern (one-line summary above the line; first letter lowercase). Externs are the mod author's primary documentation surface — uncommented fields ship as silent API to third parties.

## Render & art authoring guards

The rationale, the measurements and the traps behind each of these are in the docs above. These are
here because they have to fire BEFORE anyone knows a doc is relevant.

- **Before generating any prop, texture or reference image, open the doc** (or invoke `3d-art`). Do not work the pipeline from memory — every parameter in it was fitted to a measurement.
- **"we need new images" / "new images" means GENERATE them with the gpt-image MCP tool** (not "the user will supply them"). Treat it as an instruction to run `generate_image`/`edit_image` yourself. Default to 1k (`gpt-image-latest`, model `gpt-image-2.6-sunburst` on every call, `quality: "high"`; the servers default to flare, so pass it) and never ask; `mask`/`markup` edits re-draw every pixel (see `docs/3d-textures.md`); append a canonical style string from `art/textures.json` VERBATIM to every gen/edit prompt — **`style` for a SURFACE** (tiling texture, decal, sprite) and **`style_prop` for an OBJECT** (any model's reference image, i.e. anything that becomes a glb). They differ in one clause and it is the one that matters: `style` says "very dark and muted desaturated palette", which is right for a wall and is how 9 of 38 props shipped grey, a green tree canopy and a bottle-green bin among them.
- **BULK ART GOES THROUGH THE BATCH API (`tools/imgbatch.py`): half price, usually back in under an hour, often within 20 minutes** (24 h is only the API's limit). Once a kind of image has a pilot the user accepted from the live MCP tools, OFFER to batch the rest of that kind; never batch a bake-off, a first-of-kind, or an image whose next step needs this result. Unfetched batches sit in `textures-src/_batches/`: check there at the start of any art task. See [`docs/3d-textures.md`](docs/3d-textures.md), *Batch*.
- **ASK which route before generating a BATCH of textures: ONE PACKED SHEET or separate images?** Four 512 tiles fit in one 1k gen (`"crop": [x,y,w,h]` in `textures.json`, several labels one source) at a quarter of the cost, and drawing them side by side CHANGES THE ART — measured: it fixed a cardboard chroma three solo rolls could not reach. It also roughly doubles tiling wrap error and cannot serve an aspect-locked 0..1 face or an alpha cut. Never default to either — the trade is the user's, so say what each buys and ask. Numbers in [`docs/3d-textures.md`](docs/3d-textures.md).
- **A BOX IS NOT A PROP — and the real test is SILHOUETTE vs SURFACE.** Axis-aligned slabs (kiosk, bench, cabinet, low wall) get EMITTED as geometry ([`render/facility/FacilityGeom.hx`](src/render/facility/FacilityGeom.hx)); anything whose read is a stripe, a rhythm or a material gets a TILING TEXTURE; only a real silhouette earns a glb. Measured: guard booth **7,431 tris → 34**, boom barrier **3,098 → 22**, both also `propstat` REJECTs as glbs.
- **MODELS NEEDED: ASK WHICH ROUTE FIRST** (2026-12-24), once per set, before any ref or worker: the Blender loop, TRELLIS, or Meshy, with the price and time of each for that set and which one you recommend. Never pick silently.
- **The route to recommend for a prop with a shape is BLENDER: ref → build script → critic loop** (2026-12-24: "it should be our default one"). TRELLIS is for flesh and organs and for "quick or cheap". A worker never passes its own model; `tools/loop/review.py` judges it. Name the price when proposing ($9-34 of worker a piece, 30 min to 3 h), and fit `sat` + `baseColor` in the game at night. Steps: [`docs/3d-models.md`](docs/3d-models.md) § The default route.
- **An emitted thing takes ONE TEXTURE PER FACE, not one per object** — a front, a side and a top are three different surfaces, and one sheet over all of them puts book spines on a bookcase's top and cardboard boxes in steel. Everything that follows from it (when a face maps 0..1 and the aspect lock that costs, reading the geometry off the art, the value/lift rules, wiring and warm) is in [`docs/3d-geometry.md`](docs/3d-geometry.md) — **open it before emitting geometry**, not after.
- Object/AI visual effects (flames, glows, auras, hit sparks tied to a world entity) must be FRONTAL-facing (fixed yaw, leaned back by `Sprites.TILT`, like the actor sprites) so they stay coplanar with and glued to their source from every camera angle — NOT camera-facing billboards. Camera-facing is only for free transient FX with no world anchor (loose embers/impact sparks). See `render.particles.Sparks` `flameQuad`/`glowQuad` (frontal) vs `streak` (camera-facing).
- Animation timing: every timed anim derives from [`render.RenderConfig.BASE_MS`](src/render/RenderConfig.hx) (base one-turn duration) as a plain multiplier (0.5×/1×/1.5×…), advanced each frame by `dtMs * ANIM_SPEED / BASE_MS` and scaled by the global `ANIM_SPEED`. NEVER hardcode milliseconds — a new anim's duration is `BASE_MS * <mult>`. (bullets etc. bypass and use raw dt.)
- **Anything standing on an interior floor gets its contact shadow from `FacilityDetail.ground(m, FacilityGroundOpts)`** — floor field, a halo on any masonry it backs onto, and a floor pool under small things, one call (once per RUN, not per unit; pass the ROOM cell, never derive it from world coords). Never bare `ContactMask.prop`: that is the floor half only, and the wall half is what kept getting reported.
- **Warm every new glb path in `View.hx`'s `Models.get` promise chain**, one entry per material variant it will ever draw (`SOLID`/`GHOST`/`HULL` each compile their own program), or it compiles on first area entry instead.
- **TO CHANGE ONE DETAIL ON ACCEPTED ART, EDIT, THEN MERGE THE ORIGINAL BACK (`tools/patch.py`).** Every edit re-draws the whole image, `mask` and `markup` included (1–3% of pixels unchanged). The merge keeps the edit only where the detail changed: 96–97% byte-identical. The recipe is in [`docs/3d-textures.md`](docs/3d-textures.md), *Non-destructive detail edits*.
- **ASK before extending the debug surface.** A new or extended hook (`window.__*`, a debug key, a HUD readout, a trace) is permanent instrumentation in shipped game code — say what it would expose and why, and ask. Frame it as PERMANENT and documented, never throwaway. Reading the existing hooks needs no ask.

## Console commands (`src/console/`)

- A new console command is **THREE edits, not one**. Miss any and it half-works:
  1. the handler + its routing branch (`src/console/<Group>.hx`, e.g. `Cult.hx`);
  2. its line in that group's **help block** (the `arr.length == 1` listing);
  3. its node in the **completion table** — `src/console/ConsoleCompletion.hx` (e.g. `cultSubs`, shared by the `cu`/`cult` aliases). Skip this and the command works but autocompletes nothing.
- Command aliases (`occasio`/`occ`) are routed in the handler, but only the **primary** name goes in the completion table.
- Args are declared in the completion table as `slot` nodes (`{ lit: 'br', next: [ { slot: '[amount]' } ] }`) — keep the slot names identical to the help line's.

## 3D render changes: read the index + append the log

- [`docs/3d-render.md`](docs/3d-render.md) is the index: measurement rules, standing notes, open leads, and a verdict table with one row per experiment ever tried. **READ IT BEFORE proposing or starting any render change.** It is kept small on purpose — do not grow it beyond its table rows.
- [`docs/3d-changes.md`](docs/3d-changes.md) is the append-only log holding the full write-up of each entry. Find one by grepping the change text from the verdict table. **APPEND to it after trying anything** (including failures — those are the valuable entries), and add the matching row to `3d-render.md`; an entry with no row is invisible.
- **Entry shape: ~25 lines** — what changed, the measured numbers, the trap, the verdict. **Settled outcomes only**: no `IN PROGRESS`, no `pending`, no `TODO`, no "checked X and it was clean" narrative. If it is not settled, it is not an entry yet. When a new entry invalidates an old one, mark the old heading `> SUPERSEDED by <heading>`.
- `3d-changes.md` is capped: when it reaches ~2600 lines, `git mv` it to `3d-changes-<YYYY-MM>.md` and start a fresh one. The verdict table is what survives rolling, so the row matters more than the body.
- **Measure, never infer.** `calls=` in the `[street-render]` trace is the only draw-call number; the scene dump (`9`) is an INVENTORY, not a draw list (measured: 1616 visibleDrawables → 435 calls). The rest of the measurement rules live in the index.
