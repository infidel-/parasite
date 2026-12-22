# Generated models redone by hand in Blender (worker brief)

**Status: three pieces at once, one worker each (`spaceship`, `plant`, `bush-bramble`). Your session's name is `w-<piece>`: build
THAT piece, in its section below, in the review loop, to its end. Report, then hold.**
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

### `w-humvee`: kit `military`, piece `humvee`, 5,800 tris (shipped 9,971), 2048 px, 8 rounds
A parked military light utility 4x4: wide and low, four doors, a cargo bed under a canvas cover. The ref has six views: two from
above the corners, and side, front, rear and top drawn straight on. Trace those four, check on the other two. It draws one
vehicle, but its views may differ by a few pixels: the side view leads for lengths and heights, the front for widths.
- Box 4.958 (x, mirrors included) x 9.233 (y, tow hooks included) x 4.2 (lifting eyes on the roof included), forward -y, wheels
  on the ground. The height is the ref's own (the shipped one is 3.8; the controller moves the number in the game). The shipped glb at 3.8: body half width 2.10, tyres' outer face 2.23, bonnet's top 2.4 at the nose to 2.75 at the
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

### For the three big ones (`tank`, `heli`, `plane`)
- The ref has six views: two from above the corners; side, top (nose left), front and rear drawn straight on. Trace those four, check on
  the other two. I measured them: they fit the box to 2% (the plane's top view draws its span 4% short: the box wins).
- 2048 px, symmetrical mesh, both sides may share their place on the sheet if no wear crosses the middle; what is seen from above gets
  its own. Like parts (wheels, blades, links, engines) are one, built and painted once, placed many times.
- They are large, so a sheet gives fewer px a unit than a prop's: about 60 to 120. Frame close-ups in the views file at 3 units or more
  (`plane`: 5), and put the sheet's density in `agreed`. Give the density to what the player sees: from above and in front.
- Parked, switched off: nothing glows, no emissive map. No text, star or number. Muted olive drab as the ref draws it, never lime.
- Clean, large, true surfaces: the user's complaint about the old ones is melted, lumpy plates. Panel lines are thin, even and
  straight; wear is sparse, fine and soft-edged. Smooth normals across round parts, hard ones at real edges, no shading patches.
- Thin things (aerials, rails, blades, flap fairings) are closed solids with real thickness, seen from below as well.

### `w-tank`: kit `military`, piece `tank`, 7,000 tris (shipped 29,975), 8 rounds
A parked main battle tank with a wedge-fronted turret.
- Box 5.434 (x) x 15.039 (y, gun included) x 4.9 (aerials included), gun straight forward to -y, tracks on the ground. Shipped glb: hull
  from y -3.8 to 7.5, turret from -0.6 to 6.4, turret's top 3.4 to 3.8, sight 4.2, gun's axis 2.89 up, hull half width 2.70.
- **Flat armour plates with crisp worn edges**; round only the gun, hatches, wheels, aerials.
- **Tracks:** the links break the outline at front, rear and foot (modelled pads or notches), the run sags as the ref draws it, and is closed
  all round. Seven road wheels a side with dark gaps between them, drive wheel with teeth, idler; the skirt hangs in front of their tops.
- Modelled: mantlet, gun with its sleeves and a hollow muzzle, hatches, sight with its glass, rail rack (bars you see through), tow hooks,
  lamp boxes, mudguards, engine grilles' frames. Painted by position: slats, panel lines, bolts.

### `w-heli`: kit `military`, piece `heli`, 5,500 tris (shipped 9,436), 8 rounds
A parked utility helicopter on skids.
- Box 20.451 (x, rotor) x 24.124 (y) x 9.0 (tip of the tail rotor), nose to -y, skids on the ground. Shipped glb: main rotor a level cross at z
  about 7.6, its middle at y -2.3, reach 10.23, one pair of blades along y; cabin from y -10.2 to 0, half width 1.70 (skids 2.26), roof
  5.1 to 5.6; boom z 1.8 to 3.95 at y 1.8, 2.4 to 3.95 at 6.3; stabiliser half width 2.6 at y 7 to 9; tail rotor on the pilot's LEFT.
- **The body is one smooth rounded skin** (the car's way: a function traced off side, front and top), the boom growing out of it without a step,
  the engine housing set on it with a crisp foot. Windows lie in it, framed, not on it.
- One main blade, placed four times: a flat plank with thickness, a cuff, a yellow tip band. A hub with depth, not a disc: the ref's stack
  of plates, four arms, bolts. Tail rotor with two blades standing as drawn.
- Skids are round tubes, bent up in front, on two arched cross tubes that run into the belly. Exhaust hollow and dark inside, soot behind it.
- The rotor covers the cabin from above, but the camera sees the body between the blades: don't save on the roof.

### `w-plane`: kit `military`, piece `plane`, 6,500 tris (shipped 189,544), 8 rounds
A parked twin-jet transport with a high wing and a T-tail.
- Box 28.002 (x, span) x 26.975 (y) x 9.0, nose to -y, wheels on the ground. **Its outline from above and what stands near the floor are used by
  the game** (walkable cells, contact shadow), so keep to the shipped glb: fuselage half width 1.79, wheel fairings 3.2 at y -4.6 to 1.4; wing from
  y -3 to 1.2 at the root, tips at -0.9 to 1.0; engines at |x| 5.4 to 7.5, y -5.97 forward, z 2.2 to 4.5; tail from y 8, tailplane half width
  4.93 at y 10 to 13.4, z 8.0 to 9.0; the belly 0.95 up. Below 1.75 nothing stands outside |x| 2.35 (wheels) or behind y 5.8.
- **One smooth round fuselage** (the car's way: a function traced off side, front and top), upswept tail, nose cone of the same skin in dark; the wing
  runs INTO its top with a clean root. Wings are true aerofoils, thin at the tip, straight edges, slightly drooping as the front view draws them.
- Engines round (28 sides or more), hollow: ring, fan with its blades painted and a modelled cone, dark hollow exhaust; pylons run into the wing.
- Modelled: flap fairings (four a wing), wheels one by one, nose leg, fairings, small caps on wing and tail tips. Painted: windows, doors, flap,
  aileron, rudder and elevator lines, ramp's outline, hatches.
- It stands in a hangar and the camera looks down on it: wing tops, spine and tailplane are what the player sees.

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

### Trials: `plant` and `bush-bramble`. One attempt each: if it isn't better than the shipped one, that stays
**The game draws every material SINGLE-SIDED**, so a leaf needs a face for its top and one for its underside (back to back is fine; tell the
gates what `buildlib`'s header says about it). Leaves are a few shapes built once and placed many times, each turned, tilted and sized
its own way, folded along the midrib; no leaf floats, each has its foot on a stalk. Three or four leaf paintings on the sheet, not one.
No alpha: the outline is the mesh.

### `w-plant`: kit `corp`, piece `plant`, 2,500 tris (shipped 4,206), 1024 px, 5 rounds
A potted fiddle-leaf fig in an office. The ref: from above the front corner, front, side, top.
- Box about 1.40 x 1.44 x 3.0, pot on the ground, trunk in the middle; the height is exact, the width within 5%.
- Pot: a true round cylinder (24 sides or more, smooth), rim with thickness, groove, saucer, soil below the rim. Trunk forks into branches.
- Some forty leaves: large broad paddles, big ones low and outside, small ones on top, overlapping into one full egg-shaped head,
  as full from the back as from the front. The outline is what sells it: no straight-edged diamonds.
- Leaves fresh mid green in three tones, undersides paler, midribs pale; pot warm ochre.

### `w-bush-bramble`: kit `wild`, piece `bush-bramble`, 2,000 tris (shipped 4,894), 1024 px, 5 rounds
A low sprawling bramble in the woods; hundreds stand in one area, so the ceiling is hard. The ref: above, top, front, side.
- Box about 2.86 x 2.84 x 1.0 (exact height), crown in the middle on the ground; nothing further than 1.6 from the middle.
- Some sixteen canes from one tight crown, arching over and down all round, with clear gaps. Smooth even tubes, three or four sides
  are enough this thin, tapering to a point; thorns sparse, two or three faces each. Tips that come down end ON the ground.
- Clusters of three leaves on the outer two thirds of each cane, enough that it reads as leafy from the game's camera, which looks down.
- Canes reddish brown, greener outside; leaves mid green, clearly lighter than the canes.
