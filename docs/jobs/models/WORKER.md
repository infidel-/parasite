# Props modelled by hand in Blender (the standing worker brief)

**Status: no piece is open. Nothing to do; hold.**
(The controller updates this line.)

**Controller:** session `models` (`ListAgents`, `SendMessage`). You are the worker: read `docs/worker-loop.md` § Worker
first. The controller makes every paid image, drives the live game and commits. **You never use CDP** (no
`mcp__chrome-devtools__*`, no `make reload`), never call an image or 3D generator, never touch git state.
**The one tracked file you write is your own log, `docs/jobs/models/log/<piece>.md`.** `LOG.md` is the lamps' history: its
last entry (`street-lamp2`) shows what a good run and a good report look like.

## Goal
A prop is built by script in Blender off its ref: clean, few triangles, the size and place the game expects. This is the
game's default route for anything with a shape (`docs/3d-models.md`, first section, has the controller's half). The user judges
each piece by eye in Blender and in the game. They have rejected hand models before for being **too simple** (flat colours, shared
sheets, minimal triangles), so detail comes first and the triangle ceilings are ceilings, not targets.

## What the user is known to want
Thirty models are accepted; this is what it took. Don't wait to be told again.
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
  **It ends at two rounds in a row with no `fix`, or at the cap: 5 rounds for small props, 6 for plants, up to 10 for
  vehicles and ships (the gate holds the one in force).** Until then a hook sends you back to work when you try
  to stop. Zero on the gates below is where the loop starts, not where it ends.
- **The judgment is made on Blender renders.** No game shots.
- **The ponytail plugin's rules (laziest solution, shortest diff) don't apply here.** This is art: do the full version.
- **Gates, all of them:** `holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`. A nonzero one is not finished.
- **Same height, footprint, front and centre as the shipped glb** (a new piece: the numbers in its section), so no placement number moves. The game scales by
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
- **Paint first, export second.** The glb carries the sheet as it was at the export; the dogwood went out with an old one.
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

### What the five finished trees taught (`log/spruce.md`, `oak.md`, `bare-tree.md`, `snag.md`, `street-tree.md`)
Read the log and the kit file of the one nearest to yours first; take its helpers over instead of writing them again.
- **None of the five got a clean round; faults went from about 18 to about 13.** What the critic keeps finding is needle and leaf detail
  that the triangles can't hold. Spend rounds on outline, gaps, light on top and dark below, and joints; let fine teeth be paint.
- `wild/kit/oak.py` `shell`/`finish`: leaf clumps as copies of a few shapes, one painting each. Three shells a clump read fuller from
  the side than two. `wild/kit/spruce.py` `across`, `whole`, `Patch`: a toothed bough with its underside, a chart from an outline.
- `wild/kit/bare-tree.py` `Tree.hole`, `Tree.tube`, `Tree.mend`: a branch grown out of a face of its parent, no seam.
- **Paint bark by the point on the tree, not by the face** (`along`/`bark` in `oak_sheet.py`, `around` in `snag_sheet.py`): grain runs over
  joints and doesn't smear, kink or zigzag.
- A twig's foot buried in its parent counts as fully shaded and comes out black: give it the parent's shade.
- Dark inner boughs or domes close the wedges of background between tiers; budget some 20 triangles each from the start.
- The game's night takes a lot of light away: paint at the ref's level, never darker.

### What the four new plants taught (`log/birch.md`, `pine.md`, `fern.md`, `juniper.md`, and `plant.md`)
- `fern` and `juniper` ended best (7 `fix` each): few kinds of part, clear gaps, an outline that no ball or cone would give.
- **No dark line round a leaf.** The user sent the potted fig back for it: a drawn rim reads as an outline shader. A leaf stands off the one
  below by its tone (light on top, dark below), never by an ink edge, even where the ref draws one. Put that in `agreed`.
- The lowest and innermost leaves are painted a step darker than the top ones.
- The birch's clumps read as palm tufts: a clump is an uneven rosette of leaves of different lengths, not a star of equal ones.
- Paint the ref's colours. The controller takes the saturation down in `art/models.json`, for every model.

**The two sections below are done, kept as the pattern for a new one.**

### `w-laurel`: kit `wild`, piece `laurel`, 1,900 tris (replaces the round bush, 390 or so)
A low wild laurel. 1.1 high, about 2.2 x 1.9. Some eleven rosettes of long pointed leaves, clearly different in size, leaning outward and
overlapping, two standing higher off the middle, the outer ones hanging nearly to the ground; dark gaps between them, short crooked stems from one
foot running into them; a few yellowish leaves. An uneven lobed mound, never a ball, and from above never a circle.

### `w-dogwood`: kit `wild`, piece `dogwood`, 1,900 tris (replaces the upright bush)
A wild red-stemmed dogwood. 1.55 high, about 1.9 x 1.6. Some nine thin crooked dark red canes spread from one foot like an open fan all round, bare and
clearly seen over the lower half, some forked once; at their ends some twelve small leaf clumps set apart at different heights, two of them russet;
one cane stands higher than the rest, off the middle. THE RED CANES SHOWING THROUGH are what it reads by, also from above.

`models-src/old/wild/<piece>.glb` is the old bush at its old height; the dogwood is meant to come out higher than that one.
