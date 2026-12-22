# Generated models redone by hand in Blender (worker brief)

**Status: five pieces at once, one worker each (`car`, `bags`, `block`, `bricks`, `pipe`). Your session's name is `w-<piece>`:
build THAT piece, in its section below, in the review loop, to its end. Report, then hold.**
(The controller updates this line.)

**Controller:** session `models` (`ListAgents`, `SendMessage`). You are the worker: read `docs/worker-loop.md` § Worker
first. The controller makes every paid image, drives the live game and commits. **You never use CDP** (no
`mcp__chrome-devtools__*`, no `make reload`), never call an image or 3D generator, never touch git state.
**The one tracked file you write is your own log, `docs/jobs/models/log/<piece>.md`.** `LOG.md` is the lamps' history: its
last entry (`street-lamp2`) shows what a good run and a good report look like.

## Goal
Nineteen TRELLIS/Meshy models are redone as hand-built Blender models: cleaner, far fewer triangles, same place and
size in the game. The user judges each group by eye in Blender and in the game. They have rejected hand models before
for being **too simple** (flat colours, shared sheets, minimal triangles), so detail comes first and the triangle
ceilings are ceilings, not targets.

Out of scope, don't touch: the sewer portal, habitat growths, the underground lab, cult organs, haeresis lairs.

## What the user is known to want
Seven models are accepted; this is what it took. Don't wait to be told again.
- **Close to the ref in every view**, proportions first. They overlay it in their head and zoom in on single faces.
- They turn the piece over: from straight below, from above, from behind. No hole, no unpainted side, no lazy back.
- Joints: one part runs INTO the other, at the place the ref draws. No gap, no step, no part riding over another.
- Fixings are low, dark, and rusty at the foot only if the piece rusts. Nothing "too high and too light-gray".
- Rust, dirt and chips cross edges without a break and start where water, hands or wheels would start them.
- Corners the ref draws round are round. Round things look round: enough sides, and shaded smooth.
- A lit panel is one flat even field: no lines, facets or frames across it, in the middle of its part, large.
- **Not too dark.** The paint is as light as the ref draws it; I only ever darken it in the game.

## The kit
`models-src/city/kit_build.py` (read its header, then `models-src/facility/buildlib.py`'s, then `docs/3d-models.md`
§ Hand-modelling in Blender over MCP: every rule there was paid for). One module per piece, `build(t)` returning
`p.done()`. `models-src` is `MODELS_SRC` in `env`; the path has a space, so quote it everywhere.

Run it headless through `tools/loop/blender`, never `blender.exe` itself and never the `blender` MCP (~7 s a run). Six
workers share this laptop: that script lets three Blenders run at once and the rest wait, so a run may sit for a moment.

    K='C:\YandexDisk\PC LIGHTSTAR\Projects\Parasite\Assets\Models-src\city\kit_build.py'
    tools/loop/blender --background --factory-startup --python "$K" -- [kit=<area>] <run> ...

- Area kits: `facility`, `sewer`, `military`, `scenario-a`, `wild`, `corp`. City is the default and takes no `kit=`.
- Modules: `models-src/<area>/kit/<name>.py`. Output: city `city-<name>.glb`, the rest `<name>-hand.glb`.
- Runs: `turn <name> <out>` (front-right and back), `compare <name> <out>` (the shipped model left, yours right, from
  the iso and the game camera), `export <name>`, `blend <out.blend> <name>[@art] ...`.
- No `@art` on these pieces: one sheet each, `textures-src/<area>/Unused/<name>.png`.
- The shipped glbs are kept in `models-src/old/<label>.glb`. Never write there.
- Output paths must be Windows paths: `wslpath -w` of a folder in your scratchpad.
- FORWARD is Blender -y, which is the game's +z. World units, half a metre each.

## Rules for every model
- **THE REVIEW LOOP, for every model.** The first lamp came back from the user with four faults its worker and its
  controller had both passed: you can't judge your own model. So the judging is a command, and it isn't yours:
  1. Once per piece, solve the ref's camera and write `models-src/<area>/kit/<name>_views.json` (format in the header of
     `tools/loop/review.py`): one entry per view the ref draws, a zoomed one per detail in it, and a close-up of every
     joint, every worn part and every side the ref hides. `models-src/city/kit/street-lamp2_views.json` is the example.
  2. `tools/loop/review.py <kit> <name>[@art] --look`: the renders beside the ref, for your own eye. Free, as often as
     you like. Read the sheets and fix what you see before you pay for a round.
  3. `tools/loop/review.py <kit> <name>[@art]`: a round. A fresh critic that knows nothing of your work lists the faults,
     `fix` or `nit`. Takes a minute or two: run it with a 10 minute timeout.
  4. Write the round to your log (its number, a line a fault, what you did), fix EVERY `fix` and each `nit` that is cheap,
     go to 2. "Can't be seen from the game camera" is no reason to skip one: the user zooms in and inspects single faces.
     A `fix` you think is wrong: say why in the log and, if the ref proves you right, add it to `agreed` in the views.
  **It ends at two rounds in a row with no `fix`, or at the cap: 5 rounds for lamps and small props, 10 for vehicles and
  the ship (the user's numbers; the gate holds the one in force).** Until then a hook sends you back to work when you try
  to stop. Zero on the gates below is where the loop starts, not where it ends.
- **The judgment is made on Blender renders.** No game shots.
- **The ponytail plugin's rules (laziest solution, shortest diff) don't apply here.** This is art: do the full version.
- **Gates, all of them:** `holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`. A nonzero one is not finished.
- **Same height, footprint, front and centre as the shipped glb**, so no placement number moves. The game scales by
  height and centres on the bounding box, so a stray part that widens the box shifts the whole model. If a number has
  to move, say so in the report; don't edit it on your own.
- **The controller wires, converts and moves files:** `art/models.json`, `make models`, the paint's level in the game, the old
  sources. You leave all of that alone, and run no `make`.
- **A lit rectangle bleeds.** The game samples both maps wrapped and mipped, so a cell on the sheet's left edge picks up
  glow from the right edge, and a neighbour picks it up across the border. The emissive map is lit only 32 px or more
  inside its rectangle, and the lit faces' UVs sit inside that. (`street-lamp`: orange hairlines on the hood.)
- **Textures are painted by script, and WEAR IS PAINTED IN 3D.** Lay the piece out first: every face that shows rust,
  chips or streaks gets its OWN place on the sheet (no two faces share one), at one density for faces that meet. Then
  bake a position map and a normal map off the built mesh (rasterise the UV triangles in numpy: texel -> model x, y, z),
  and drive all wear from those: 3D noise at the texel's own position, times distance to the thing that causes it (a
  bolt's foot, a plate's edge, a rivet, a joint where water sits), and streaks that run down -z from it. Then rust
  crosses an edge without a break, because both faces read the same field. Never paint wear per rectangle. Pad every
  island 8 px outward. Drawn details (a door, hinges) go by position too.
- **Its own texture per model.** Never borrow another model's or another area's sheet.
- **Ceilings (tris)** are in your piece's section. Detail first; stay under.
- **Shared files are read-only:** `kit_build.py`, `buildlib.py`, `paintlib.py`, `tools/loop/*`, the finished lamps, other workers'
  pieces. Something missing in them goes into your own module; name it in the report, and I merge what is general.
- Comments in modules: what the piece is, where each cell of its sheet goes, the measured numbers. No job history.

## The pieces
Refs are `models-src/<area>/ref/<piece>-src.png` (the `-1`, `-2` files are the two takes; use the one without a number). Every
number is measured on the shipped glb at its height in the game: `models-src/old/<area>/<piece>.glb`. Paint with
`models-src/facility/paintlib.py` (its header explains it; `city/kit/street-lamp2.py` and `_sheet.py` are the worked example).
1024 px sheets. Report: the `PIECE` line, each round's list, what is left and why, the shipped model beside yours, one view
from straight below, and `models-src/<area>/<piece>-review.blend` with old and new side by side.

### `w-car`: kit `facility`, piece `car`, 4,200 tris (shipped 9,773), 10 rounds, check in after 6
A parked compact hatchback. The ref has six views: two from above the corners, and side, front, rear and top drawn straight on,
so trace those four and check on the other two.
- Box 3.412 x 7.488 x 2.8, mirrors included, forward -y, wheels on the ground. It fits a parking bay, so the box is exact.
- Body half width 1.55 at the waist, 1.24 at 2.4 up, 1.08 at 2.7; roof highest about y +1; bonnet's top 1.60 at y -3, 2.11 at -1.5;
  tail 1.97 high at y 3.4. Wheels touch at y -2.19 and +2.46, outer face at x 1.52, radius about 0.55.
- **No aerial:** it would stand over 2.8 and shrink the whole car. Put that in `agreed`.
- Parked, switched off: headlamps unlit grey glass, tail lamps dark red. No emissive map. No text on the plates, no badge.
- The body is one smooth skin: no facets on bonnet, roof or doors, a crisp crease only where the ref has one. Shut lines, seals,
  grille slats, handles, lamp glass by position; mirrors, wheels, spoiler lip, wheel arches, bumper steps modelled. Wheels sit
  in dark arches with a gap. The underside is one plain dark pan, closed.
- Perfectly symmetrical mesh. Both sides may share their place on the sheet (the one exception to "own place"), if no wear
  crosses the middle; bonnet, roof, front and rear get their own. If 1024 px is too coarse for the shut lines, say so
  early with `--ask`: a 2048 sheet is possible.

### What the first five props taught (their logs are in `log/`)
- **Two like things are ONE thing built and painted once, placed twice.** The whole sheet goes to one, so it is twice as sharp,
  and turned it reads as another (`sewer/kit/crates.py`: 21, 8, 10 faults as two crates, then 7, 4, 2, 2 as one). Parts that
  share their place on the sheet share their wear, so keep mud and damp that depend on the FLOOR off a part that is also
  used higher up, or give the floor ones their own copy. Say in `agreed` where the ref draws them different.
- Outlines give a cheap model away first: 24 sides pass on a drum, a ring wants 28 to 32.
- Close-ups in the views file frame at least 1 unit, or the critic calls a good sheet soft. 250 to 300 px a unit is good.
- `paintlib` has new ones: `q.grit` (fine grain without strokes), `q.dots` (sparse round specks), `spark`; a failing `paint`
  now stops with its error. `q.noise` squares up on level and upright faces: turn its frame (`TURN` in `drum_sheet.py`).

### `w-bags`: kit `sewer`, piece `bags`, 1,500 tris (shipped 4,481), 5 rounds
Five full refuse sacks, tied: four on the floor in a square, one on top. The ref shows the heap whole, its front, its top.
- Box 1.227 x 1.21 x 1.0, tuft of the top sack included; nothing further than 0.732 from the middle.
- One sack, or two shapes at most, built and painted once and placed turned; about 300 tris each. The four on the floor may share
  one that has the mud, the top one needs none low down. Sacks press on each other: sink them in, flatten where they touch,
  no air between, no belly poking through a neighbour.
- Soft: smooth shading, a plump body wide at the floor with two pinched corners, a drawn neck, a knot, a small ruffled tuft with
  real thickness or two-sided faces. The big folds from the neck over the shoulders are MODELLED (ridges in the rings) and
  painted along the same lines; the small ones are paint. An outline of straight bits is the thing to avoid.
- Dark charcoal with a cool tint, not black, not violet. Dried brown-grey mud on the lowest fifth.
- The city has bags of its own (`city/kit/`): look how they are built, share no texture.

### `w-block`: kit `sewer`, piece `block`, 700 tris (shipped 3,197), 5 rounds
The broken half of a hollow concrete block. The ref shows it whole from the broken side, its long side, its broken end, its top.
- Box 1.029 (x, steel bar included) x 0.491 x 0.7; the bar and the broken end point to -x, as in the shipped glb; nothing further
  than 0.557 from the middle of the box.
- True flat cast faces with a small worn bevel, one hollow core with rounded corners right through (its walls are modelled and
  painted, open below too), chips cut out of the edges as the ref has them.
- The broken end is the piece's face: a real broken surface of large angular planes, flat shaded, bulging as the side view
  draws it, stones painted in by position; crisp where it meets the cast faces. No noise-displaced mush.
- The bar: ribbed steel, 8 sides, closed end, sunk into the break, rust stain under it.
- Warm mid-dark grey. Damp stains, mud round the foot, a little slime low on one side.

### `w-bricks`: kit `sewer`, piece `bricks`, 1,300 tris (shipped 4,659), 5 rounds
A low heap of broken bricks and concrete lumps. The ref shows it whole, its front, its top: place the pieces by the top view.
- Box 1.626 x 1.495 x 0.45, loose chips included; nothing further than 0.926 from the middle.
- A few parts placed many times, turned and tipped: one whole brick, one or two broken ones, the one with three square holes
  (modelled, dark inside), three or four concrete lumps, two chips. Each part has its own place on the sheet; show other faces
  of it each time so no two look stamped. Mud in the gaps goes by place in the heap, so either give the lowest pieces their
  own copies or let the low mound under the heap carry it.
- The heap must stand: every piece rests on the floor, the mound or another piece, sunk in a little. None floats, none
  stands on a corner. A low dark mound of dirt and grit under it closes the gaps, its edge ragged and thin on the floor.
- Flat faces, hard edges with a tiny worn bevel on the big pieces, rough snapped ends.
- Bricks dull dark red, clearly red; concrete warm mid-dark grey; old mortar on some faces.
- `islands` counts loose pieces: sink the chips into the mound's edge or into the floor line as `buildlib`'s header allows, and if
  the gate still reads more than 1, report the number and why.

### `w-pipe`: kit `sewer`, piece `pipe`, 800 tris (shipped 5,890), 5 rounds
A short broken length of concrete sewer pipe on its side. The ref shows it whole, its side, its broken end from behind.
- Box 0.787 x 1.457 x 0.8, collar towards -y (forward), broken end towards +y; nothing further than 0.815 from the middle.
- Round: 28 sides or more, smooth, wall of even thickness, open right through, the inside modelled and painted. The collar is a
  wider ring with a square step and a crisp edge, chips cut out of it.
- The broken end: a few large jagged teeth, cut through the wall's whole thickness, flat shaded, stones in the break by position.
- It lies on the floor: collar and the pipe's far end both touch it (tip the axis by the little that takes).
- Cracks from the break along the pipe, faint casting rings, damp streaks straight down from the top (down in the WORLD, round
  the pipe), mud and slime along the side on the floor, a dark sludge line along the bottom inside. No seam along it.
- Grey-brown mid-dark concrete.

## Later
`humvee`, `tank`, `heli`, `plane`; `spaceship`; trials of `bush-bramble` and the corp `plant`. Briefed here when their turn comes.
