# `spaceship`: kit `scenario-a`, the landed saucer (worker `w-spaceship`)

- **Files (store):** `scenario-a/kit/spaceship_shape.py` (numbers and outlines, shared by mesh and paint), `spaceship.py` (mesh),
  `spaceship_sheet.py` (paint and glow map), `spaceship_views.json`, `_spaceship-uv.json`, `_spaceship-pack.json`;
  `textures-src/scenario-a/Unused/spaceship.png`, 2048 px; glow map `scenario-a/spaceship-hand-emissive.png`.
- **Height 6.263, not 5.5** (the controller's answer): the ref's rim is 616 px for 12.762 units, dome's top to feet 302 px. The front corner
  view agrees. The controller moves `h` in the game. `compare` and `blend` blow the shipped ship up to that height, 14% larger than it stood.
- **How the ref was read:** every view flattened onto the disc's own surface as a map of angle against radius. The top view draws 17
  panels (the shipped ship has them too), the four others about 12: top view kept, in `agreed`, with the controller's yes.
- **How it is built:** the disc is one closed skin; its upper side is a triangulation in plan round 22 outlines, lifted onto the profile, each
  hole with a frame, walls and a floor. The door's hole in the belly runs into a closed lit room; the ramp goes in through it. Legs, lamps and
  bars are one each, set down many times.
- **Lit parts:** each in a patch of its own that the packer treats as a solid rectangle; the painter lights it 32 px in. It checks that every
  corner of a lit face lies on lit ground (0 off).
- **Own look, before round 1:** 8,722 triangles brought to 7,924; the seam's dark line came out scalloped (radius against a 64-sided ring: the
  painter counts it as the mesh does now); bars' sockets beside the bars; hinge plate with wings, now two round lobes; ramp's beams ended in
  blocks on the round plate, now they run out on it; confetti of scratches thinned; two pairs of flush faces on the rails.

## Round 1: 18 to fix, 7 nits, $0.90

- Ramp's beams ran over the round plate's ring: they end at its outer edge now. Belly showed through a gap between two treads: the door's rear
  edge dips under the deck.
- Door frame stood out of the belly's outline: 0.055 down to 0.020. Black wedge beside it: that was ink on its inner side, which takes the room's light now.
- Lit room: one flat amber, no darker side (it made a hard diagonal).
- Handrails thicker and a little steeper; the front view's start halfway up the door is impossible with the side view's (in `agreed`).
- Amber lamps: smaller housing, set out along its axis so that its whole ring stands clear of band and rim. No painted glow anywhere.
- Bars in the vent centred; bars on the band flush; seams of band and belly on the same angles; ribs and circle on the plate gone.
- U-shaped line at the back: a true curve. Lines two texels wide at their borders (they stair-stepped).
- Outline: vents' frames 0.008 high instead of 0.032, cyan lamps nearly flush. The mesh's kink moved from the band's edge (r 5.755) to r 5.54, so
  that a lamp lies on one flat ring; everything on the belly stands on the mesh's own profile now.
- Hinge: two lugged plates with the barrel visible between them. Knee: a crisp light line over the lower inset, which runs down to the collar.
- Nits taken: longer front bars, vents 7% longer, flatter cyan ovals, the rim's short line fades in, frame in one tone, thin lines between treads.

After: tris 7932, all gates 0.

## Round 2: 8 to fix, 7 nits, $0.85

- Hinge: rounder and shorter lugs, a block behind the drum up to the hull, drum in bronze with two collars; the disc alone is grey.
- Amber speck outside the frame's corner: the frame's inner-light rule reached its outer side. Light beside the top tread: the deck is wider
  than the gap now, curbs and walls close on it.
- Door head sagged in the middle: lintel, opening and dark plate keep one distance from the axis, so they are level from ahead.
- Frayed line on the seam: the light line ends before the step, the dark one begins before it.
- Amber lamps: shallow, tilted nearer to the band's own slope (33 degrees) and 10% taller than wide, so they still look round from ahead.
- Door's reveal: the frame's inner side stands 0.18 deep in the room, brown-amber.
- Nits taken: thin groove round the dome, smooth treads, narrower curbs, muted slits, wider rings round the cyan lamps, no seam inside the
  legs' seats. Left: the amber lamps sit 2 px of the drawing low, or their housing cuts into the rim (round 1).

After: tris 7976, all gates 0.

## Round 3: 5 to fix, 10 nits, $0.73

- Boards too deep: ten and a short one instead of eight. The views disagree (front eight, corner and top more), written into `agreed`.
- Hinge open between the lugs: the block wears the drum's bronze, its collars and a barrel's light, and closes up to the hull.
- Outer lug stood off beside the disc: 0.065 shorter; the hinge sits 0.03 lower, so the disc clears the hull.
- Seam between the panel deck and the outer ring too heavy: the step is 0.016 high instead of 0.030, the dark line half as wide.
- Amber lamps stood off as drums: they lie in the band's own slope (48 degrees) and stand 0.04 out. Their oval's long way is the one a look from
  ahead shortens, so they are round from there and somewhat long from below.
- Nits taken: the two panels with bars are 0.085 deep instead of 0.150, so the bars stand clear of the lower frame; upper bars fan out; deck runs on
  to the plate; short line off the vent; trim less violet, dome as light as the hull; hairline at the collar's foot; joint lines over the whole curb;
  cyan lamps 2% larger. Left, with the reason in `agreed`: dark belly ring all round (side and front views), dome's width (between the views).
  Left: the band's left bars seen edge-on from the front corner; they lie flat on the band, as agreed after round 1.

After: tris 7984, all gates 0.

## Round 4: 5 to fix, 9 nits, $0.77

- Amber lamps' housing too thin: 0.272 round a lens of 0.183 (1.5 times; the drawing 1.6), with a fine amber line round the lens. More does not fit:
  the housing now reaches from the band's lower edge to the rim.
- Round plate was a flat slab: it bulges down as a shallow bowl, its lowest point 0.073 deeper.
- Highlight over the lower sleeve floated: it is a cap on the sleeve's upper edge now.
- Arm ran into the collar's lip: the arm narrows downward and ends in a dark neck.
- Dent in the plate's ring beside the ramp: ring and belly lay 0.004 apart there and cut each other. The ring's edge hangs 0.024 under the belly.
- Nits taken: feet 9% and collars 6% taller, hub disc in the arm's grey, side seam on the slit's line, forward cyan lamp 1.7 degrees further from the
  seam, calmer dome, no line on the ring's flat. Left: rounder panel corners (triangle ceiling), front panel 0.06 off the seam (its frame
  would run into the step), rail set on the jamb (the ramp is one straight plank, see `agreed`).

After: tris 7984, all gates 0.

## Round 5: 1 to fix, 8 nits, $0.74

- Dome too clean: 520 fine strokes that follow it round, 46 dark nicks, 70 light ones, as the top view draws it.
- Nits taken: joint of the ramp's end cap runs down the outer side; cyan lenses 9% flatter; belly seam moved 2 degrees off the lower front lamp;
  slits' frames near the hull's tone with a thin outline; recess walls lighter, one line less on the floors; brighter light edge on the seams and
  the arch; pale spot of the amber lamps in the middle as seen from ahead. Left: the round plate's width (the view from below draws it so).

After: tris 7984, all gates 0.

## Round 6: 1 to fix, 9 nits, $0.83

- Door frame a cold flat grey against the warm rails: the rails' brown and gold edges on it, a thin dark joint where a rail ends in it.
- Nits taken: strokes on the dome shorter and without rings round its top; twice the scuffs on the belly; no soft halo round frames and collar, only
  the thin line; recess walls lean in 0.050 instead of 0.028 and are shaded by their depth (by the outline it left a jag in the vents' round ends);
  upper bars nearly upright; lens bulges a little more; rail 0.013 narrower, so its end stays inside the frame.
  Left: front panel's 0.06 to the seam (round 4), lower front lamp's tilt (it lies flat on the belly there; the drawing cheats it upright).

After: tris 7984, all gates 0.

## Round 7: 5 to fix, 7 nits, $0.88

- Frames of the upper panels open along their inner edge in a level view: they rose 0.024 over 0.082 and turned edge-on there. 0.008 now, as the vents.
- Panel and vents by the rim bit into the outline as bare black: the frame's light band folds 0.05 down over the outer wall, so the far side shows it.
- Black speck on the rim: not in the model. The free look a minute earlier, of the same mesh and sheet, differs from the round's render in those 26
  pixels alone. A fault of that one render; nothing changed for it.
- Foot of the door frame a stack of steps: rail nearly as wide as the curb (0.523 to 0.667), frame a little wider, all on one line.
- Edge wear in dashes: the lines on frame, rail and curb are wider and hardly broken.
- Nits taken: joints under the ramp at the treads' own places, dome's strokes fainter, crosspiece at the knee in the arm's paint.
  Left: amber lamps' size (band's height), lower lamp's tilt, front panel's distance to the seam, round plate's width (rounds 4 to 6).

After: tris 7984, all gates 0.

## Round 8: 3 to fix, 8 nits, $0.84

- Frames by the rim doubled: that was round 7's light band on the outer wall. The wall is the hull in shade there, fading downward, without a line; it
  still closes the rim from the far side.
- Black surround of the lamps off centre: the band was laid out as a rectangle, its quads are trapezoids, and the left and right half split them along
  other diagonals, so the paint shifted by up to 0.1. It is rolled out as a cone now, in five pieces a side, the lip apart.
- Foot of the doorway: amber beside the treads ends in a dark gap; the posts are 0.140 wide instead of 0.172 below, and stay behind the rails.
- Nits taken: round plate runs on from the belly's slope without a step; edge lines weaker and less even; rim's highlight half as wide; legs' seats
  0.11 shorter. Left: lower bars parallel (top view), front panel's distance to the seam (round 4), scratches over seams.

After: tris 7984, all gates 0.

## Round 9: 2 to fix, 7 nits, $0.87

- Lower front cyan lamps too thin: that pair is 1.28 times as wide along the slope as the ones on the band.
- Belly seam missed the side leg's seat: seams at 80 and 99 degrees instead of 76 and 91, the second on the leg's own line.
- Nits taken: collar under the dome flares by 0.14 instead of 0.07 and its light band has a height; amber lamps 0.01 higher, housing 3% larger;
  the feet's upright rim 0.112 instead of 0.135. Left: panel corners (triangle ceiling), front panel's distance to the seam (round 4), dark zone's
  edge 0.2 high, wear at the knee.

After: tris 7984, all gates 0.

## Round 10, the last: 2 to fix, 7 nits, $0.78

- Handrails nearly as wide as the beam under them: 0.118 on a beam of 0.165 (72%), a ledge shows on both sides; frame 0.152 above, 0.130 below.
- Two belly seams pinched together behind the side lamp: 95 and 107 degrees instead of 99 and 106; the first still ends in the leg's seat.
- Nits taken: no amber beside the boards, seams cut through the rim's highlight, side seam level with the slit, belly and soles lighter, boards greyer
  and darker towards the door. Left: the tone edge on a foot's top.

These last changes were checked in the free look only: the ten rounds are used up, the critic has not seen them.

## End

tris 7984, 12.762 x 12.762 x 6.263, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0. Ten rounds, $8.19; never two clean ones in a row.
To fix by round: 18, 8, 5, 5, 1, 1, 5, 3, 2, 2.
