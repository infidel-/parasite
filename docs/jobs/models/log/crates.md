# `crates` (kit `sewer`), worker `w-crates`

- **Files (store):** `sewer/kit/crates.py` (mesh), `crates_sheet.py` (paint, from 3D position), `crates_views.json`, `_crates-uv.json`;
  `textures-src/sewer/Unused/crates.png`. No tracked file but this log.
- **Read off the ref:** upper crate turned 53.5 degrees (top view; the large view says about 59, the shipped glb 54); lids 1.41 x 1.15 and
  1.296 x 1.126; heights from the side view as shares of a crate's 0.825 (lid 0.142, band to 0.243, latch 0.105 to 0.203).
- **Mesh:** each crate one closed skin of nine rings, eight ribs, a latch plate with a modelled pocket before an opening 0.062 deep; the
  lower crate has a plate on all four sides, the upper a slot in the rim at its short ends, as drawn.
- **Own look, before round 1:** a third of the mud taken off and its grain made finer; pits, chips and the arris's wear cut down;
  mud painted under the shade, not over it; openings and slots given round corners, paid for by the upper crate's foot arris.
- **Round 1**, $0.65, 21 to fix, 4 nits. Fix: ribs stand out too far, their feet like pegs; plates thick and proud of the lid; pockets square, the
  lower ones wide, not up to the plate's edge; plates too clean; slots a quarter narrow, their inner corners sharp; lower long side's ribs
  too close; sunk floor's corners tight, a broken line there; arris wear wide, blurred, beaded; the band's wear upside down; wall corners
  without a face and its two edges; rib edges unworn; mud off the sunk corners, all along the rims, in blotches on the sides,
  stair-stepped at the foot, broken at the bottom edge; shade ends ragged. Nits: plates' top corners; openings black; scratches; flecks.
  All taken but the plates' back corners (no triangles). Ribs are wedges now, their backs meeting their fronts inside the lid: 64 triangles
  saved, which pay for rounded pockets, slots and sunk corners. Plates flush, band 0.019 in, ribs 0.013 out. Mud runs are peaks by the
  place in plan, noise reads a turned frame, shade ends straight. Sheet density 212 to 201 px a unit.
- **Round 2**, $0.58, 8 to fix, 6 nits. Fix: arris wear wide and smeared; wear at the corners like teeth, alike on every one; ochre beads down the
  wall corners; slots octagonal; plates' outline square at the top; band stands half as far over the wall as drawn, the lid too far
  over the band; sunk floor too deep; scratches in steps. Nits: upper foot's mud unbroken; lower's piled in the middle; ribs mottled
  evenly; mud soft and flat; pocket floor brown; plate a hair outside the lid.
  All taken: band 0.0165 in, wall 0.052; floor 0.025 deep; slot corners cut 0.008; plates' corners cut right through, paid for by two-step
  wall corners; wear lines one to two texels wide; mud lodges at ribs and corners, has pits and a crisp edge.
- **Round 3**, $0.79, 10 to fix, 6 nits. Fix: arris wear soft and blocky; shade under lid and band too thin at the upper crate's end; plates
  a hair proud; plate without a worn line and a shadow below; upper ribs bare; runs down the lid's and the band's corners dim; mud on a wall
  corner's face higher than beside it; its edge lines over the mud, wide; upper foot's mud unbroken, rib feet brown; lid mud a soft
  speckle. Nits: slots narrow; pocket's double line; lower sunk corners too round; few pits; scratches; a speck at a notch.
  All taken: plates 0.0015 behind the lid's face; shade 0.036 and 0.058 deep; lines give way to mud; lid mud from a pushed noise, so it
  has arms; slots 0.05 wide; the lower floor's corners 0.034. Asked the controller whether the sheet may be 2048 px.
- **One crate, placed twice** (the user's change, after round 3; cap 7). The drawing's upper crate: 588 tris, slots at both short ends, a latch on
  both long sides. Lid 1.296 x 1.130; the lower one square, the upper turned 53.13 + 180 (a 3-4-5 turn: `check` rounds normals to 0.01, and at 54
  it reported two pairs that aren't there), so the back shows in front above. The sheet goes from 199 to 306 px a unit, slots and pockets get a
  step more in their corners. Painter: the same fields and numbers without the second crate's; no shade on the lower lid; front and back
  worn differently. Views: those fitted to the drawing's lower crate are gone, one of a wall corner and one of the ribs are new.
- **Round 4**, $0.58, 7 to fix, 5 nits. Fix: the corners' lighter face without grain; mud a straight-sided block on it; its lines run into the
  band's shade; two thin lines there where one strong one is drawn; arris over the latch hardly worn; ribs' edges too; no shade under lid
  and band seen from the short end. Nits: shade black, not navy; bluer near the foot; no dark grime there; sunk corners' mud alike; runs
  down the lid alike.
  All taken but the blue near the foot (the paint is one colour there; it is the brown beside it). Shade is navy and deeper on the short
  ends, where the ledge hides the first of it.
- **Round 5**, $0.67, 4 to fix, 5 nits. Fix: grime streaks like teeth; mud on the walls stops at the ribs; arris over the latch smeared; the
  corner's streak wide and stepped. Nits: shade dark; it slants at the corners; runs alike; ribs' edges faint; the plate's top edge dull.
  All taken: grime fades upward, ribs take the wall's mud height, a finer noise (0.0075) breaks the arris, the streak swells slowly and
  stays under a fifth of a rib's width, the plate's top edge is rubbed pale.
- **Round 6**, $0.52, 2 to fix, 5 nits. Fix: the arris's line has teeth across it; the corner's streak ends blunt over the mud. Nits: the plate's top
  edge a clean slab; an end wall of the opening flat grey; rib feet muddy; mud high on the short end; band 1.5 times too far in.
  All taken but the last: the pocket's floor needs 0.01 to the band behind it (`coplanar`), so the band stays 0.018 in. Chips lie along
  the edge now, the streak thins into flecks from a third of the height down, mud 15% lower.
- **Round 7, the last**, $0.55, 2 to fix, 5 nits. Fix: the shade under the band steps at the wall's corner; pale blotches on a rib's flank. Nits:
  the plate's top blotchy; chips on the arris over the latch long; pocket tall in its plate; rib feet brown; mud stops at the foot's edge.
  All taken after it: one depth of shade all round (0.042 and 0.064), wear on a flank only at its very edge, chips a third shorter, the
  pocket's lip 0.010, less mud on the ribs, mud round onto the underside. **No critic has seen that state**, only my own look.
- **Closed at the cap of 7: no clean round.** Critics $4.34, worker $8.93 up to round 7. To fix, by round: 21, 8, 10 | 7, 4, 2, 2 (from the bar on: one crate).
  `PIECE crates-hand tris 1176 1.612 x 1.645 x 1.650 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0` (588 a crate)
- **Checked on the exported glb:** one mesh, one 1024 image, 1176 tris, x +-0.8059, y 0 to 1.65, z +-0.8225, furthest corner 0.825 from the middle.
- **Off the shipped box:** 0.043 narrower across (1.612 for 1.655), centred, height exact. A turned lid fills both widths only if it is square; the
  drawing's is 1.15 to 1.18 to 1. No placement number has to move.
- **Left:** band 0.018 in where the side view has about 0.012 (the `coplanar` gate); the opening's and the plate's corners are cuts of one or
  two steps; crates taller for their width than drawn (box and height are fixed).
- **Images:** `/tmp/parasite-review/sewer-crates/final/` (`old-new-iso.png`, `old-new-game.png`: shipped left, new right; `CLOSE-frontbelow-below.png`: from
  straight below; every sheet of the final state). `sewer/crates-review.blend` holds old and new. No `make`, no game check.
