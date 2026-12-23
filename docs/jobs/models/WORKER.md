# Generated models redone by hand in Blender (worker brief)

**Status: `spaceship` and five trees, one worker each (`spruce`, `oak`, `bare-tree`, `snag`, `street-tree`). Your session's name is
`w-<piece>`: build THAT piece, in its section below, in the review loop, to its end. Report, then hold.**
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
Eighteen models are accepted; this is what it took. Don't wait to be told again.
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
- **The game draws no back faces.** `inside_out` counts single faces wound inward too now: the car shipped with holes between its spokes.
- `pl.Packed(..., grid=8)` on a 2048 sheet packs in one minute instead of eight. `review.py` stops when the mesh's layout changed after
  the paint (one humvee round was wasted on that): build, paint, then review.
- The sheet's paint is judged in the game at about 0.6 of its level, the controller's number; paint what the ref shows.
- `buildlib.check` rounds normals to 0.01, so a gap a few thousandths wide on a turned part reads as closed: look.

### `w-spaceship`: kit `scenario-a`, piece `spaceship`, 8,000 tris (shipped 99,983), 2048 px, 10 rounds
The landed alien saucer, on a podium in a hangar and later in the wild. The ref has six views: from above the front, from above the
rear, straight from above (front down), front, side, and from below the front.
- Box 12.762 x 12.762 x 6.26 (the ref's own height; the shipped one stands 5.5, the controller moves the number), front to -y, feet on the
  ground. **The disc is a true circle 12.762 across, its axis the middle of the box**: the
  shipped one was out of round. The ramp's tip stands at y -6.15, just inside the rim, as the side view draws it, because the podium's
  deck is 6.2 in radius; the ref's top view shows it 0.6 further out: that goes into `agreed`. All feet inside radius 5.6.
- Turned surfaces, smooth: the rim is a crisp edge of 64 sides or so, dome and ring 32 or more. No facet and no shading patch on the disc.
- Modelled: the ring of recessed panels round the dome and the vents near the rim (real recesses with walls and a raised frame), the dark
  band under the rim, the doorway with its inside walls, the ramp with rails and treads, five legs (hinge, two struts, knee, round
  foot), the round plate below with its ribs, lamp frames. Painted: panel lines, scuffs. Like parts are built once and turned.
- **The lit parts are matched by hue in the game** (`src/render/world/ObjModels.hx`, `lamps`), so this piece has an emissive map, `glow` in `paintlib`, of
  two flat colours and nothing else: AMBER e0c23c on the doorway's inside walls, the two round lamps and all the slits; CYAN 56c8e0 on the twelve
  hull lamps. No third colour, no gradient, no soft edge that mixes the two; black everywhere else. The brief's rule on
  lit cells holds (32 px inside their rectangle), and no amber place lies next to a cyan one. On the base sheet they are painted as the ref has them.
- Lamps on the shipped ship, (x, z up, front distance): cyan (3.1, 2.4, 4.0) (4.9, 2.8, 3.3) (5.9, 2.6, 0.1) (4.9, 2.4, -2.5) (4.0, 2.7, -4.3) (1.0, 2.7, -5.7)
  and their mirrors; amber lamps (1.25, 3.04, 5.34), slits (2.67, 2.98, 5.06), the front slot (0, 3.69, 4.69). Where the ref differs, the ref wins.
- Hull violet-blue, as light as drawn; no white glint anywhere. The game camera looks from above and in front.

## The trees
The game's trees are turned shapes: a ball on a stick, stacked paper cones, bent pipes. They are rebuilt from new refs. Each ref has four
views in a row: from above the front corner, front, side, straight from above. **The views show one tree but differ in detail:
the front view leads for the outline, the top view for the spread; say in `agreed` what you settled.** The examples to read first are
`corp/kit/plant.py` (leaves, both sides, wear per leaf) and `wild/kit/bush-bramble.py` (tubes along curves), with their logs.

- **The game draws every material SINGLE-SIDED and has no alpha here: the outline is the mesh.** What is flat (a bough, a leaf clump's
  shell) needs a face for its top and one for its underside.
- **Foliage is built from a few parts, placed many times**, each turned, tilted, scaled its own way: a CLUMP is a shallow domed shell
  whose edge is cut into big pointed leaves (the ref draws them large), two or three layers of it overlapping, with a darker shell
  below, some 80 to 120 triangles; a BOUGH is a long folded spray with a saw-toothed edge, some 16 to 24, underside included. Three
  or four paintings of each on the sheet, not one. The saw teeth and leaf points that make the OUTLINE are mesh, the rest is paint.
- **Shade a crown as a crown:** the leaves' normals lean away from the middle of their clump (`shade`), so a clump is lighter on top and
  darker below and no single face goes black. Paint the same: light on top, dark inside and underneath, so that clumps read apart.
- Open gaps where the ref has them: limbs are seen running INTO the crown, and every clump or bough has its foot on a branch.
- Trunks and limbs: round, tapering, six to eight sides, smooth; a fork grows out of its limb without a step or a gap. Bark runs along the
  limb (its furrows follow the curve, not the world), no seam. Root feet flare and end ON the ground, z 0.
- As full from the back and the sides as from the front. The camera looks down from high up (18 to 55 units), so the top view matters most.
- Dozens stand in one view at worst, so the ceilings hold. 1024 px sheets, 6 rounds each. Colours as the ref has them, not darker.
- The game puts the middle of the BOUNDING BOX on the cell: keep the trunk's foot within 0.5 of it, sideways and deep.
- The height is exact, the widths within 5%. `models-src/old/<area>/<piece>.glb` is the tree yours replaces, at its height in the game.
- `compare`'s light makes leaves look glossy; judge on the review sheets.

### `w-spruce`: kit `wild`, piece `spruce`, 2,600 tris (shipped 824)
A wild spruce. 7.5 high, about 3.6 across. Nine or so uneven whorls of separate drooping boughs, tips turned up, dark gaps between the whorls with
the trunk showing, a thin leading shoot, dead stubs under the lowest boughs. From above: a star of boughs in layers.

### `w-oak`: kit `wild`, piece `oak`, 3,000 tris (shipped 800)
An old oak in leaf, also in the research compound's park. 9.5 high, 8.2 across (the ref a touch narrower). **No leaf below 3.1 up: the player
walks under it.** Flared foot at most 3.6 across, four or five crooked limbs, some sixteen clumps, uneven outline, open underside.

### `w-bare-tree`: kit `wild`, piece `bare-tree`, 1,900 tris (shipped 588)
A leafless twisted tree. 6.5 high, about 5.7 x 4. Four main limbs, each forking twice or three times down to some fifty pointed ends; elbows and
kinks as drawn; the hollow knot is modelled, moss painted by position. Thin twigs have three sides, limbs six. The twist shows in the bark.

### `w-snag`: kit `wild`, piece `snag`, 1,600 tris (shipped 400)
A dead broken trunk. 5.6 high, about 2.9 x 2.5. The crown of splinters is modelled, round a dark hollow with a floor; the split down the side is a
real groove; bark plates stand off the bare wood by a small real step at their main edges; five broken limbs with splintered ends, one long
one forked; two shelves of fungus. Pale bare wood against dark bark is what it reads by.

### `w-street-tree`: the CITY kit (no `kit=`), piece `street-tree`, 2,800 tris (shipped 1,944)
Downtown's young street tree. 4.93 high; **its cast-iron grate is 1.85 square, flat on the paving, 0.04 high, and its middle is the
middle of the box** (it lies in the paving's joints), crown about 2.0 across. Grate slots are painted, the soil sits a little lower. Slim
trunk, a wooden stake with one black tie, five rising branches, some twelve clumps. Output `city/city-street-tree.glb`, sheet
`textures-src/city/Unused/street-tree.png`. Leave the old `city/kit/tree.py` and `city/city-tree.glb` alone.

## Later
`birch`, `pine`, `fern`, `juniper`: four plants the game doesn't have yet. Briefed here when their turn comes.
