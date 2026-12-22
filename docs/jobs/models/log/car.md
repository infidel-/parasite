# `car`: kit `facility`, the research compound's parked hatchback (worker `w-car`)

- **Files (store):** `facility/kit/car_shape.py` (the skin as one function, shared by mesh and paint), `car.py` (mesh), `car_sheet.py`
  (paint), `car_views.json`, `_car-uv.json`; `textures-src/facility/Unused/car.png`, **2048 px** (asked the controller before building: 1024 gives
  a shut line 2 to 3 px).
- **Read off the ref:** side view 0.0134 units a px along and 0.0125 up (drawn 7% tall for its length, the front, rear and top views fit
  the box); front and rear 0.0133; top 0.0177 along, 0.0172 across. Front wheel at y -2.352 (the shipped glb has -2.19), rear 2.490, tyre
  radius 0.57, arch 0.668. Corner views solve at az -40 el 27 (103 px a unit) and az 142.5 el 24.5 (107), to 5 px.
- **How it is built:** the centre line's outline (side view) and the half width by height (front view) meet in a round edge whose radius
  changes along the car; the outline is bent back towards the sides (top view). Every vertex is dropped onto that skin and takes its
  normal, so no facet shows; lines are painted by position, those along the bent outline on the mesh's own steps.
- **Own look, before round 1:** faces folded along the bonnet's and screen's edge (side points ignored the bend); lamps and rear lines
  drooped to the sides; nose and tail too round; screen edges wavered; mud like camouflage; hatch line broken at the lip; metal bled
  onto the pockets' floors. All fixed.
- **Round 1**, 3,482 triangles, $0.76, 17 to fix, 8 nits. Fix: tail lamps and headlamps wrap too little round the corner; air intake too far
  round, no lip under it; rear glass low; roof lip a slab, not a wedge; seams at the lip's corner broken; shading patch on the pillar;
  hatch line kinked; wipers in pieces; arches ragged at the foot; rear skirt's dirt like camouflage; bumper corners smeared; mirrors
  boxy, their foot hidden; the door's joint missing in the window's corner; pale halo under the windows; bonnet's joint short.
  **All taken.** Cause of the first three: the ends were bent evenly in plan, the ref keeps them flat over the lamps and turns hard
  (a sixth power of the width now). The intake's sliver from straight beside is the ref's own mismatch between top and side view: in
  `agreed`. Nits taken: outlines, slats, tyre rings, grain; left: the tyres' inner shoulder (no triangles for it).
- **Round 2**, 3,488 triangles, $0.77, 16 to fix, 11 nits. Fix: torn joint of mirror and foot, foot too dark; step in the hatch line at the
  glass's corner, its fold too short; hatch's lower edge without corners; seam at the lip; pillar's shading; rear door's line off the
  frame; bonnet's joint over the screen's corner; slivers in the grille's foot; headlamps 15% low, their outline bent; spokes thin;
  highlight on the bumpers' corners; mud weak and grey; wipers' dog-leg. **All taken**, and every nit but the skirts' corners.
  Causes: the bend came in exactly on the bumpers' crease (it does on the step now); a mesh column stood in the middle of the
  headlamp (it stands at its edge now); lines measured in the drawing's plane grew fat where the skin turns away.
- **Round 3**, 3,484 triangles, $0.95, 15 to fix, 8 nits. Fix: lip joint and hatch line apart; dark patch on the rear pillar; bumper
  light's square ends; mud on the doors too heavy, cut off at the sill, even speckle on the front skirt; grain squeezed at the bumpers'
  corners; skirts' corners slanted; wipers' free end missing; mirror's foot too light, its inner edge slanted; headlamp outline's
  sawtooth; bonnet joint too thin from the side; no rail under the side windows, their lower edge wavy.
- **Controller, after round 3** (order of importance; ceiling 4,200 for the outline only, box exact 3.412 x 7.488 x 2.8):
  1. outline polygonal: roof edge from behind and from the front corner, roof line from the side, rear shoulder from above; tyres if any are left;
  2. mud lighter and thinner, carried over the sill; front skirt a faint dusting;
  3. lip joint, pillar patch, mirror foot black, wiper's missing piece, bumper light's ends;
  4. stretched paint at the bumper corners; 5. window rail, lamp outline, if cheap. Line widths a pixel or two off: into `agreed`.
  After round 6: send the images with `--ask`, even with faults left.
  **Done for round 4** (4,154 triangles): six steps in the round edge instead of four, a column more at the shoulders, a station more at
  the roof's front bend, 28-sided tyres; rear bumper turns later, so the skirt is as wide as the tyres from behind; pillar takes the
  flank's normals, weak creases fade out; mud thinner and over the sill; lip joint in one line; wipers' free end; window rail; mirror foot
  black. Into `agreed`: the bumper ends' grain seen from straight beside (foreshortened, one scale on the sheet) and line widths.
- **Round 4**, 4,154 triangles, $0.98, 10 to fix, 11 nits. Fix: roof lip's corner untidy, its shadow wider than the glass; bumper light ends
  in a spear, front and rear; headlamp's side panel doubled; mirrors without contour, 13% short, foot hidden; tail without wear; mud on
  the doors too weak (round 3 said too heavy: now between the two); sill's joint wavers. **All taken** (4,158 triangles). Cause of the
  wavering: the joint ran across loose triangles; a row of points with fixed edges lies under it now, the same under the side windows.
  Nits taken: grille slats, hub, arch lips, skirt's blue, tail lamp's streak. Into `agreed`: tyres 5% narrower (the ref's side view is
  stretched in length), the rear window's corners seen from the game's camera, the floor under the rear skirt. Left: tyres' inner
  shoulder (224 triangles), wipers as paint.
- **Round 5**, 4,158 triangles, $0.87, 7 to fix, 8 nits. Fix: hatch line and lip line don't join; hatch line saw-toothed under the lip;
  headlamp's outer outline saw-toothed; hard bar on the mirror's rim, and ragged pieces; rear bumper's light ends square, in two bands;
  skirt's lower edge one slope (the ref: level sill, rising to nose and tail). **All taken.** Cause of both saw-teeth: the sheet's charts
  were seen flat, so the texels were squeezed where the body turns away; front, rear and rear window are rolled off along the mesh's rows
  now, round the corner to where the side begins. The hatch's joint is one run in space from the roof to the lamp.
  Nits taken: tail flecks, mirror underside, side lens, hub ring, wipers' gap. Left: mirror foot's rounding, roof joints a little short.
- **Round 6**, 4,158 triangles, $0.82, 5 to fix, 12 nits. Nothing of it done yet: this is where the controller wanted to look. **Open list:**
  1. fix: a sliver of the roof lip's end, some 20 px in the close-up, sticks out past the hatch joint onto the pillar;
  2. fix: hatch joint beside the rear window still bends at two mesh rows; the strip to the glass 10 px at the top, 35 at the foot (ref 25-35);
  3. fix: mirror housing's underside climbs to the outer end (the ref: level, then a tight round corner);
  4. fix: mirror's rim over the glass ragged at the top and the outer corner;
  5. fix: rear skirt's lower corners sharp, the ref rounds them (50 px on 95 from behind, 70 px from the side);
  nits: front skirt 15% low and its corners cut; post between grille and lamp tapers; rear bumper light too short; tail lamp's streak beside
  the bend; rear dirt too even; rear window's corners too sharp; window frame's front tip sharp; lip 10% short; bonnet joint's corner at the
  lamp; wipers thin; tyres' inner shoulder; door handles too bright.
- **Controller after round 6**: outline and mud right; cap is round 8. Order: lip sliver and one clean hatch joint to the lamp (it jogs above the tail lamp); skirt corners rounded, rear and front; mirror underside level, rim clean; cheap nits (bumper light longer, rear dirt less even, handles darker, wipers thicker). Length 7.488; up to 4,250 triangles. Then export, compare, from below, review blend, report.
  **Done for round 7** (4,216 triangles, length 7.488 exact): the lip's underside is body colour outside the window, its end closes higher
  up, so no sliver; the hatch joint beside the glass is one plane's cut, straight across the mesh rows, then a soft curve to the lamp;
  both skirts roll under at their lower corners (in the body's half width, `ROLL`), front skirt deeper; mirror swept back less, its outer
  corner tight; the glass's surround one shade, no edge to be ragged; rear bumper light longer, tail dirt in patches, handles darker,
  wipers thicker.
- **Round 7**, 4,216 triangles, $0.77, 5 to fix, 6 nits. Fix: hatch joint stops short of the lamp; its run bends twice; jog and spur at the
  lip's end; mirrors still a cut box; plate folded across the middle. **All taken**, 4,216 triangles. The joint is one run now, drawn in
  one view nearly from the side over whatever lies under it; the spur was two folded faces at the lip's end (end points found by search,
  the faces on a small chart of their own). Mirror's front draws back to the glass at the outer end, like a shell. The mesh row that crossed
  the plate sits under it now. Nits taken: tail dirt finer, front skirt's corners dustier, grille ends slant with the lamps.
- **Round 8, the last**, 4,216 triangles, $0.89, 5 to fix, 11 nits. Fix: strip between grille and lamp a third as wide as drawn; bonnet joint
  kinks above the lamp; hatch joint jogs at the lip seen from the side; strip beside the rear window half as wide as drawn; shadow under
  the lip fades out in mid face. **All five worked on after the round, looked at by me only, no critic since.** Nits taken: rear window's
  corners, window frame's tip, tail lamp's streak, rear skirt's colour, dust along the front skirt, mirror's outer end rounder.
- **End**: 8 rounds, faults to fix 17, 16, 15, 10, 7, 5, 5, 5, none clean; critic $6.81.
  `PIECE car-hand tris 4216 3.412 x 7.488 x 2.800 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left**: a tick of 2-3 px where the hatch joint passes the lip's corner, the bonnet joint's corner above the lamp only softened (more
  shows as a wiggle from the front); lip 10% short, its tip sharp; mirrors a little boxy, their foot a plain stub; door joint bends at a
  mesh row; tyres' inner shoulder and the wipers as agreed.
- **Files**: `facility/car-hand.glb`, `facility/car-review.blend` (old and new), sheet `textures-src/facility/Unused/car.png` (2048),
  `facility/kit/car.py`, `car_shape.py`, `car_sheet.py`, `car_views.json`. Images in `/tmp/parasite-review/facility-car/final/`.
