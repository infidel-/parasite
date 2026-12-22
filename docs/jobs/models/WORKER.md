# Generated models redone by hand in Blender (worker brief)

**Status: one piece, `humvee`, worker `w-humvee`: build it, in its section below, in the review loop, to its end. Report, then
hold.**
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
Twelve models are accepted; this is what it took. Don't wait to be told again.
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
Refs are `models-src/<area>/ref/<piece>-src.png` (the `-1`, `-2` files are the takes; use the one without a number). Every
number is measured on the shipped glb at its height in the game: `models-src/old/<area>/<piece>.glb`. Report: the `PIECE` line,
each round's list, what is left and why, the shipped model beside yours, one view from straight below, and
`models-src/<area>/<piece>-review.blend` with old and new side by side.

### What the finished pieces taught (their logs are in `log/`)
- **The worked example for a vehicle is `facility/kit/car.py`, `car_shape.py`, `car_sheet.py`, `car_views.json`**, and `log/car.md`, whose
  rounds list what a critic finds on one. Read them before you lay out yours.
- **Two like things are ONE thing built and painted once, placed twice.** The whole sheet goes to one, so it is twice as sharp,
  and turned it reads as another. Parts that share their place on the sheet share their wear, so keep mud and damp that depend on
  the FLOOR off a part that is also used higher up. Say in `agreed` where the ref draws them different.
- Outlines give a cheap model away first: 24 sides pass on a drum, a ring wants 28 to 32.
- Close-ups in the views file frame at least 1 unit, or the critic calls a good sheet soft.
- A shut line that passes a round corner or a lip is painted in ONE view over whatever lies under it, or it kinks at every
  chart's edge. A line along a chart's edge comes out in beads: fold the neighbour out, don't cut there.
- Mesh columns and rows stand AT the edges of drawn things (a lamp, a plate, a window), never through their middle.
- Dirt is fine and soft-edged. Large blobs read as camouflage, and an even speckle as noise.
- `paintlib` has `Packed` (packs charts by true outline, a quarter denser than boxes; its search is kept in a json), `q.grit`
  (fine grain without strokes), `q.dots` (sparse round specks), `spark`. `q.noise` squares up on level and upright faces: turn its
  frame (`TURN` in `sewer/kit/drum_sheet.py`). A `draft` switch on the painter makes a look four times as fast.
- `buildlib.check` rounds normals to 0.01, so a gap a few thousandths wide on a turned part reads as closed: look.

### `w-humvee`: kit `military`, piece `humvee`, 5,000 tris (shipped 9,971), 2048 px, 8 rounds
A parked military light utility 4x4: wide and low, four doors, a cargo bed under a canvas cover. The ref has six views: two from
above the corners, and side, front, rear and top drawn straight on. Trace those four, check on the other two. It draws one
vehicle, but its views may differ by a few pixels: the side view leads for lengths and heights, the front for widths.
- Box 4.958 (x, mirrors included) x 9.233 (y, tow hooks included) x 3.8 (lifting eyes on the roof included), forward -y, wheels
  on the ground. The shipped glb: body half width 2.10, tyres' outer face 2.23, bonnet's top 2.4 at the nose to 2.75 at the
  screen, roof about 3.62, wheels touch at y about -3.3 and +2.9, belly 0.9 up. Where the ref differs inside the box, the ref wins.
- **It is a flat-sided thing, not a car:** true flat panels, crisp folds with a small worn bevel, straight lines. No smooth skin.
- **Wheels:** one, built and painted once, placed four times. Big and chunky: the tread blocks break the OUTLINE, as the ref draws
  them from the side and the front (modelled notches at the tyre's shoulder; the grooves between them may be paint). Deep dish,
  ring of bolts, dark open arches with a gap all round, and what shows through under the body (axle or a plain dark pan) closed.
- **Canvas:** its broad soft folds are modelled a little, enough that the outline isn't a box, and painted along the same lines; it hangs
  over the bed's edge with a hem, held by the straps and buckles where the ref has them. Smooth shaded, cloth and not plate.
- Modelled: mirrors on arms, tow hooks (rings you can see through), bumpers, lifting eyes, bonnet catches, hinges, wipers, the window
  recesses, the slots of the nose. Painted by position: shut lines, bonnet grille's slats, handles' recess, panel lines, seams.
- Parked, switched off: headlamps unlit grey glass, markers dull amber, tail lamps dark red. No emissive map. No text, no star.
- Symmetrical mesh. Both sides may share their place on the sheet if no wear crosses the middle; everything seen from above gets its own.
- Colour as the ref: clearly olive green, bonnet and roof the same green as the doors, canvas browner. Dust along sills, arches, tyres.
- The game camera looks from above and in front: bonnet, screen, roof and canvas are what the player sees. A net hangs over it at 6.4.

## Later
`tank`, `heli`, `plane`; `spaceship`; trials of `bush-bramble` and the corp `plant`. Briefed here when their turn comes.
