# `lot-tyres` (kit `facility`, worker `w-lot-tyres`)

- **Ceiling:** 1,200 tris, 1,460 since round 3 (the controller).
- **Files (store):** `facility/kit/lot-tyres.py`, `lot-tyres_sheet.py`, `lot-tyres_views.json`, `_lot-tyres-uv.json`;
  `textures-src/facility/Unused/lot-tyres.png`. No tracked file but this log.
- **Build:** one closed lathe over all three tyres: down the outside, under, up the bore. What the tyres hide of each other isn't
  there. 28 sides outside, 14 in the casings. Shaded by hand-set normals.
- **Read off the ref:** all views at az 0; large view el 37 (top part 39.6, front 35: it has perspective), side el 0, top el 90. 36 slots.
- **Own look, before round 1:** shoulders were chamfers, a hairline round the top, casing band polygonal, slots stopped at the
  sidewall's edge. Triangles moved from the tread's middle and the lowest casing to the upper tyre's shoulder.
- **Round 1**, $0.50, 11 to fix, 5 nits. Fix: groove one flat stripe; mud cut off at its rib; worn shoulder airbrushed; lower
  tyres' slots 15% short; far rim's shoulder and slots hidden; bulge too high; bead's inner ring faint; grain streaky; ring line
  stepped; rubber light and mauve; streaks under the lips. Nits: middle tyre narrow and 0.01 off; slots flat; scuff small; scratches
  too few; underside clean.
  All taken: widest ring half way up, upper shoulder flatter, groove with two dark lines and dirt, mud over the ribs, the wear a
  tint that keeps the grain, slots 0.1 deep; the rest in paint.
- **Round 2**, $0.52, 7 to fix, 7 nits. Fix: a rust mark cut off at both lines of the bead's ring; bottom tyre's scrape small and
  white; groove's floor dark in blocks; the lower tyres' worn band loses its edge; the upper one's blotchy; streaks under the lip;
  top sidewall's grain in dashes. Nits: lower tyres not darker; lower slots thin; bead line thick; ribs too clean; middle scrape;
  square specks; a mud patch faint and off its place.
  All taken, in paint: no dirt in the sunk ring, scrapes tan and larger, groove even, the band even with one unbroken edge, plain
  shade under the lips, the top's marks drawn out along the radius, ribs nicked.
- **Round 3**, $0.52, 9 to fix, 6 nits. Fix: shoulders one flat cut; slots kink on it; groove's second dark line missing; upper tyre's
  mud a flat blob; mud's edge in stair steps; slots' inner ends square; underside without slots or wear, a hard ring round it; top
  blurred, specks drawn sideways (my stretch of round 2); ribs in dashes. Nits: slots short of the outline; line under the slots
  thin; rubber cool; hole wide in the large view only (the ref's two views differ); 34 slots, not 36; rings in the hole kinked from below.
  Paint, all taken but the last nit: those rings are drawn to read round from above. The first two need five more rings
  (1,456 tris): asked, and the controller raised the ceiling to 1,460. Every shoulder has three steps now, fitted to the ref's outline.
- **Round 4**, $0.50, 8 to fix, 5 nits; shoulders and slots not faulted any more. Fix: light dashes along the join of shoulder and sidewall;
  upper tyre's mud a blurry blob; the middle one's nearly gone; paint soft and blocky close up; worn band's edge soft, no flakes under
  it; tread light and brown, near the shoulder's tone; no bead or rib low in the hole; a dark line across the sunk ring. Nits: ribs
  clean; slots perfect capsules; scuffs weak; casing brown; underside's band uneven.
  All taken: one normal across that join (and at the foot), no chips on it; mud by the ref's own colour, denser; chipped edge with flakes;
  neutral rubber; bead, shade and rib painted for the lowest tyre; slots blunt and chipped. Softness: a 2048 sheet asked for, the controller
  keeps 1024 (272 px a unit, the accepted lamps have 247). Edges one texel wide instead, grain per texel, close-ups spanning 1.0, and a line in `agreed`.
- **Round 5, the last**, $0.50, 6 to fix, 5 nits. Fix: mud fills the groove; patches larger and more solid than drawn; worn band's edge ragged; pale
  grey flakes under it like peeling paint; the top's pits in clusters; its white cuts faint. Nits: streaks in the second tyre's undercut;
  fibres on the shoulder's rim from above; rings in the hole wavy and cold from below; rubber light, few reddish flecks; contact shadow thin.
  All six fixed after the round, in paint: groove stays dark, patches smaller and broken, edge even, flakes small and brown, pits one to
  a cell of a ring grid, cuts stronger. Of the nits: undercut, flecks, contact shadow. **No critic has seen that state**, only my own look.
- **Closed at the cap of 5: no clean round.** Critics $2.54, with the worker $9.47 to the end of round 5. To fix, by round: 11, 7, 9, 8, 6.
  `PIECE lot-tyres-hand tris 1456 1.352 x 1.352 x 1.200 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** 1,456 tris, x and z +-0.676, y 0 to 1.2. No emissive map. No `make`, no game check.
- **Left:** 28 sides, so moulded lines bend a little at each facet close up; rings in the hole look wavy from below (drawn to read round from
  above); fibres on the shoulder's rim from above; the middle tyre's big mud patch is fainter than drawn (round 4: too faint, round 5: too
  solid, the last state lies between); the lowest tyre's bead in the hole is paint, not shape.
- **Images:** `/tmp/parasite-review/facility-lot-tyres/final/` (`SHIPPED-left-new-right-iso.png`, `-game.png`, `BELOW.png`, every sheet of the final
  state). `facility/lot-tyres-review.blend` holds old and new.
