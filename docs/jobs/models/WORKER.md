# Generated models redone by hand in Blender (worker brief)

**Status: six pieces at once, one worker each. Your session's name is `w-<piece>`: build THAT piece, in its section below, in
the review loop, to its end. Report, then hold.**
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
Two lamps are accepted; this is what it took. Don't wait to be told again.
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

### `w-lamp-post`: kit `facility`, piece `lamp-post`, 500 tris (shipped 2,434), 5 rounds
The research compound's own mast, along its kerbs and through its park. The ref shows it whole, its head from above and from
below, and its foot.
- Box 0.601 x 1.334 x 5.9. The game hangs things on it: the mast stands at y +0.374, the head reaches forward (-y) to -0.667.
- Mast: square, 0.31 wide at 1 up, 0.25 at 3, 0.20 at 5.3, on up to 5.9; base plate 0.60 square at the bottom, its back at +0.667
  (so 0.586 deep, or centre it a hair forward; the box rules). A cable hangs off the mast higher up: keep its faces plain.
- Head: 0.375 wide, level, from y -0.667 to about 0, its underside at 5.60 and its top at 5.83; short arm and bolted bracket to
  the mast. The light hangs at y -0.354, 5.6 up: the panel lies over it.
- One flat light panel in the middle of the head's underside, large, even dark border. Emissive map
  `facility/lamp-post-hand-emissive.png`: the panel only, flat (157, 180, 212), by the bleed rule.
- Charcoal steel, clean, a little dirt at the foot, no rust. Ribs on the head are modelled. In the whole view the ref shows a
  sliver of light at the head's side: a slip, the panel is underneath only.

### `w-lot-tyres`: kit `facility`, piece `lot-tyres`, 1,460 tris (shipped 4,865), 5 rounds
Three worn tyres stacked in the compound's car park. The ref shows the stack, its side, its top.
- Box 1.352 x 1.352 x 1.2, each tyre 0.4 high, outer radius 0.676, waist between two about 0.62, hole radius 0.39 at the lips
  and wider inside. The middle one sits a touch off centre, inside the box.
- Real lathes: tread band, shoulder, bulging sidewall, bead lip, and the inside of the tyre as far as one can see down the
  hole. At least 28 sides, smooth. The shoulder's tread blocks: paint them by angle and radius on both sides of the shoulder
  edge, and notch the silhouette only if the triangles allow.
- `city/kit/tyres.py` is another tyre of ours: look at its lathe if it helps, share nothing with it, sheet included.

### `w-car`: kit `facility`, piece `car`, 3,500 tris (shipped 9,773), 10 rounds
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

### `w-drum`: kit `sewer`, piece `drum`, 800 tris (shipped 4,826), 5 rounds
An old 200-litre steel drum in a sewer corner. The ref shows it whole, its side, its top.
- Box 1.228 x 1.228 x 1.8, round; rims at top and bottom and two hoops, as drawn. Lid sunk under the top rim, two bungs on it.
- At least 24 sides, smooth round, hoops and rims with real thickness. The dent in the middle band is modelled, shallow.
- Dull blue-green paint, rust from under the rims, at the hoops and round the bungs, runs straight down, a tide line of silt
  round the foot. All of it by position round the drum: no seam where the sheet's ends meet.
- The facility has drums of its own (`drum-*-hand`): share nothing with them.

### `w-crates`: kit `sewer`, piece `crates`, 1,200 tris (shipped 4,818), 7 rounds
A plastic crate stacked on another like it. The user: "crates we can probably do one and then stack".
- ONE crate, 600 tris, built and painted once with the whole sheet, placed twice: the lower square to the front, the upper
  turned about 54 degrees (or that + 180, to show another side). Design: the ref's upper crate, slots at the short ends,
  latches on the long sides, two ribs a side. The ref draws two slightly different ones; that goes into `agreed`.
- The stack stays inside 1.655 x 1.646 x 1.65, no corner further than 0.858 from the middle (it stands in a corner of two walls).
- Slate-blue plastic, scuffed edges, mud from the foot up and in the lid's corners. No rust: the brown in the ref is dried mud.

### `w-cable`: kit `sewer`, piece `cable`, 1,200 tris (shipped 4,891), 5 rounds
A coil of heavy cable flat on the sewer floor. The ref shows it whole, its side, its top.
- Box 1.296 x 1.277 x 0.24, ties included; nothing further than 0.664 from the middle.
- Two layers of three turns, each tube about 0.115 thick, laid close but not evenly; one outer end cut square with four copper
  cores; two cable ties. Tubes with 6 to 8 sides, smooth, and enough steps round that the ring reads as a circle (28 or more).
  Leave out faces nobody can see: a tube's side against its neighbour, the underside of the lower layer (`buildlib.check`
  counts holes, so close what you cut, or sink one part into another).
- Dark charcoal rubber, not black, with the thin faded yellow stripe running ALONG the cable unbroken; scuffs on top, silt in the
  gaps. The stripe goes by distance along and angle round the tube, so give the tubes charts that run along them.

## Later
Sewer `bags`, `block`, `bricks`, `pipe`; `humvee`, `tank`, `heli`, `plane`; `spaceship`; trials of `bush-bramble` and the corp
`plant`. Briefed here when their turn comes.
