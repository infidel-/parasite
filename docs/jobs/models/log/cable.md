# `cable` (sewer), worker `w-cable`

- **Files (store):** `sewer/kit/cable.py`, `cable_sheet.py`, `cable_views.json`, `_cable-uv.json`; `textures-src/sewer/Unused/cable.png`.
- **How it is built:** one closed skin over the outline of all six turns (upper outer, middle, inner; lower outer, inner; a flat
  underside), so nothing hidden is modelled and nothing is open. 32 steps round for the outer and middle turns (28 to round 5), 22 for the inner
  ones. The cut end is a step in that skin: the lower outer turn comes round once and tucks in behind its own first section.
- **Read off the ref:** whole view and top view look from the same side (az 0), at el 32 and el 80. Turns at about 0.585, 0.475
  and 0.37 from the middle, uneven: gaps with silt at the sides, the inner one tucked under the middle one at the front. Ties at
  -46 and 134 degrees, cut at -56. The side view draws both ties on the front and no cut end: a slip, in `agreed`.
- **Own look, before round 1:** pits and specks like confetti, stripe kinked at every step (on the tops it now follows the true
  circle), silt too wide, cut face seen too thin (turned out 18 degrees, as drawn), buckles too big.
- **Round 1**, $0.53, 14 to fix, 4 nits. Fix: buckle window a deep hole; buckles 15% big and sharp; stub too long; a dark sliver
  over the cut; the tucked turn ends in a wedge below; silt too wide; silt in two tones along its fold; silt hairy; a scuff in
  the silt's groove; scuffs solid shards and too many; pits and specks everywhere; stripe too clean; stripe smeared; rubber too light.
  Nits: strap stiff; back buckle too far out; strap's lower corners; dirt blocks below.
  All taken. The grooves on top have one normal for both tubes; the underside is drawn as one cable wound inwards.
- **Round 2**, $0.40, 10 to fix, 5 nits. Fix: a flat dark filler between the tucked turn and the one above (three images, three
  faults); the turns drawn below don't join at the tie; strap stands off at the cut; strap's flanks hang into the grooves; silt
  blotches repeat; silt spiky by the front buckle; chips like stitching; stripe changes width at the bend. Nits: buckle
  sides blotchy, frame flat, silt a little wide, scuff blurred, rubber light and grooves soft.
  All taken: over the tucked turn the groove is real now, two round tubes with the upper one's underside showing, and the
  crevice by the cut is open to the floor; the strap is a thin band 0.004 off the tubes.
- **Round 3**, $0.50, 8 to fix, 4 nits. Fix: jagged black notch below, beside the cut; the inner turn's groove breaks off below;
  straps bridge the grooves with black wedges; buckle's shadow square; silt stops short of the front tie; silt ends blunt;
  brown wear smeared on the middle turn; a hard step in tone over the cut. Nits: hairlines by the silt, cores apart, strap's
  lower corner, ties' contour.
  All tried: strap bent in at the waist outside, shadow by the buckle's own outline, wear smaller and sharper.
- **Round 4**, $0.40, 10 to fix, 7 nits. Fix: strap off the cable; back buckle over an open groove; dark patches by the ties; notch
  below; turns below don't join; silt wide; silt streaky by the front buckle; stripe's sharpness uneven; scrapes in stacks; strap's
  lower corner. Nits: cores big, upper turn over the cut, strap narrow, buckle octagonal, nicks on the inner stripe, rubber
  smooth, a dent where the lower turn bends in.
  All tried: both ties cross the turns in the middle of a step now (at a corner they stood off), the strap is 0.057 wide and 0.007
  thick, scrapes no longer line up from row to row.
- **Round 5, the last**, $0.52, 8 to fix, 4 nits. Fix: black wedge beside the cut; strap off the cable; angular shadows by the ties;
  silt a smooth ribbon; silt streaky by the front buckle; flanks too clean; the middle turn tapers away below; stripe's sharpness
  uneven. Nits: dashes below, streaks under the upper turn, back buckle deep, middle scuff cut off.
  Taken after the round: both cables run on round behind the cut before the crevice closes; below, the outer turn passes over the
  middle one, no stripe there; no ink line along the straps, only a soft dark; silt crumbly; scuffs and scrapes on the flanks; chips
  softer. **No critic has seen that state**, only my own look.
- **State after round 5, before the controller's two points.** To fix, by round: 14, 10, 8, 10, 8. Critics $2.35; $10.57 with the worker to round 5.
  `PIECE cable-hand tris 1200 1.297 x 1.278 x 0.240 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **The controller's two points** (ceiling 1,400, cap 6): straps on the cable, and a rounder outline. The strap now goes over the
  crown of each turn with a dip at each groove, round both layers outside and round both again in the hole, 20 points a tie. The outer and
  middle turns have 32 steps.
- **Round 6, the last**, $0.42, 8 to fix, 4 nits. Fix: strap zigzags over the grooves; silt in chevrons by the front buckle; black
  wedges beside the cut from below; too many pale scuffs on the flanks; silt in the hole thin and short; upper outer stripe too
  high; back buckle deep; front buckle too far in. Nits: strap narrow, no dark edge; silt by the back tie hidden; stripe
  soft, unevenly chipped; buckle's slot blurred.
  Taken after the round: dip a third shallower, strap 0.061 wide with a dark edge; silt finer, each tube its own grain; the gap
  beside the cut less black; fewer scuffs, brown on the flanks; silt in the hole wider and longer; stripe lower;
  back buckle 0.007 shallower, front one 0.006 further out; slot sharper. Not taken: the silt by the back tie. **No critic has seen that state**, only my own look.
- **Closed at the cap of 6: no clean round.** To fix, by round: 14, 10, 8, 10, 8, 8. Critics $2.77.
  `PIECE cable-hand tris 1392 1.295 x 1.277 x 0.240 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** 1,392 tris, x -0.647 to 0.649, height 0 to 0.24, z -0.638 to 0.639. Furthest point from the middle 0.661.
- **Left, and why:** the critic wants the strap taut with no dip, the controller asked for a little one: it is kept, shallow. The
  silt by the front buckle still looks hairy from low along the groove, a very flat angle on few texels. From below, the gap
  beside the cut is still a dark angular notch. The back buckle's foot still shows in the groove from the hole's side. The outline
  is still faintly angular close up: 8 triangles are left, a step costs about 24.
- **Off the ref on purpose** (in `agreed`): stripe unbroken, lower turn tucked in behind the cut, underside flat, no painted-in light.
- **For the shared code:** two rows of different counts joined (`zipped` in `cable.py`), and marks scattered along a ring without a
  seam (`marks`, `along` in `cable_sheet.py`). The preview's light adds about a tenth to what looks up, so a colour read off the
  ref comes out too light on tops.
- **Images:** `/tmp/parasite-review/sewer-cable/final/` (every sheet, `BELOW-and-ABOVE.png`, `ISO-` and `GAME-shipped-left-new-right.png`).
  `sewer/cable-review.blend` holds old and new. No `make`, no game check.
