# `bags`: kit `sewer`, five tied refuse sacks (worker `w-bags`)

- **Files (store):** `sewer/kit/bags_shape.py` (where each sack stands, its outline, its folds: read by both), `bags.py` (mesh),
  `bags_sheet.py` (paint; `draft` paints four times as fast), `bags_views.json`, `_bags-uv.json`; `textures-src/sewer/Unused/bags.png`.
- **Agreed with the controller:** ceiling 1,800; every sack its own place on the sheet (330 px a unit), undersides shared.
- **Read off the ref:** large view az 38, el 20, 355 px a unit; front view 250, top view 229.5. Large and front view are drawn about a
  tenth taller for their width than the box. The three views draw different folds on the same sacks, each turned to its own viewer.
- **How it is built:** the folds are outlines traced off the large view, cast back onto each sack (its direction round the sack, its
  angle over the belly); the sides no view shows get dealt ones. The painter fills them, the mesh stands out where they are light.
- **Own look, before round 1:** gap between the floor sacks (they are fuller now and flattened where they meet); tuft a star, then
  mirrored; knots half sunk in the body; dust in round blobs; mud in level dashes (noise in a turned frame); corners' feet hidden.
- **Round 1**, 1,772 triangles, $0.50, 15 to fix, 4 nits. Fix: right tuft crumpled; tufts and knots too close under the top sack; tuft
  roots leave a notch in the knot; front tuft 40% low, top one a fifth; lobes cut through each other; lobes end paper-thin; knots plain and
  thin, their lower edge a saw; corners at the foot too small; shoulders like tents; hard inner corners between the front sacks; dust
  like stickers; the hem's mud flat; undersides all alike. Nits: grain and lit fold edges, a smear under the knots, bright pixels,
  mud pinkish. **All taken.** The tuft is a solid fan now, a front edge and a higher back edge, so the lobes have ends; the sack's
  skin stops inside the knot; dust runs along the pleats in grains; each underside has its own place.
- **Round 2**, 1,772 triangles, $0.42, 15 to fix, 5 nits. Fix: top tuft small; lobes three blocks, not one gathered fan; side lobes cut the
  knot's rim; knot an open ring from above; its slant missing; a black ellipse under it; no neck drawn up into it; a sausage of a fold on
  the top sack; dust in combs, and in round spots behind; a gap in the mud; the hem's mud like wood grain; a slit between the front
  sacks; the back sack's light shoulder a shard; undersides one plate. Nits: corner flaps, tufts alike, a straight shoulder, mud
  drops, grain. **All taken** but the opening seen from below (in `agreed`: round sacks in a square leave one). The fan's root is
  a point now, over the knot; knots have ten sides and a slant of their own; the skin rises to a neck.
- **Round 3**, 1,780 triangles, $0.46, 13 to fix, 5 nits. Fix: a black shadow on the rear left sack (my own shade, gone); top tuft without its lean, its
  middle lobe short; five tufts alike; side lobes without pleats; a hard corner on the top sack's shoulder; one fold stamped on every
  back; a dust patch cut along a fold; dust in round blots behind; knots flat below and wide; necks a smudge, not creases; mud stretched
  on the corners' flaps; front left corner small. Nits: knots' light, blue flecks, a dark plane, grain, tufts thin. **All taken:** lobes of
  own length and width per sack, two of the five mirrored; three kinds of belly fold; dust behind by rule, on light folds.
- **Round 4**, 1,780 triangles, $0.52, 9 to fix, 6 nits. Fix: tuft without webs between the lobes; right tuft too big; a side lobe in front of the knot
  from the left; knots on the sacks like stones; two folds cut off upright (left sack's shoulder, a dark one on the right); folds behind
  all alike; dust behind in stripes; mud drawn out at the right edges. Nits: corners sharp, no mud rim from above, knot angular, hem
  brown, undersides soft, light folds wide. **Taken:** webs wider and set back, middle lobe narrower and rounded; the neck rises into the
  knot; a fold that leaves the drawing's outline runs on to a point; folds behind of uneven width and length, some forked.
  Not taken: the corners' height, the rim from above, the knot's sides (no triangles left).
- **Round 5, the last**, 1,790 triangles, $0.53, 10 to fix, 3 nits. Fix: middle lobe domed, not flared; lobes' faces dark; folds start short of the
  knot; knots flat in the front view; hard inner corner and slot between the front sacks; front sack's left shoulder sharp; a step in the
  top sack's outline; the left corner's ear stuck on; mud and dust drawn out at the turned-away edges; dust behind in blotches. Nits: undersides
  alike, right sack's lower half dark, corners seen from above.
  Worked on after the round: lobe flared to a flat top, its light wedge three times as wide, faces lighter; folds run up to the knot; knots
  higher; sacks roll into each other more softly; pleats a quarter lower; corners blend over a wider stretch of the edge; dust behind on
  the shoulders only. **No critic has seen that state**, only my own look.
- **Closed at the cap of 5: no clean round.** To fix, by round: 15, 15, 13, 9, 10. Critics $2.43, all $11.42 to the end of round 5.
  `PIECE bags-hand tris 1790 1.227 x 1.210 x 1.000 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** 1,790 triangles, x +-0.6135, z +-0.605, height 0 to 1, furthest point 0.725 from the middle (limit 0.732), one mesh,
  one image, no emissive. 318 px a unit on the bodies (the corners' flaps cost 12 of the first 330).
- **Left, and why:** the front view still shows a corner where the inner shoulders turn down, and knots with a level lower edge: a band
  more on each sack and rounder knots would take about 200 triangles over the ceiling. Mud at the edges that turn away looks drawn out: that is
  foreshortening, the sheet has one scale there. The corners stick out as seen from above, where the ref has none, because its other two
  views draw them. The undersides are plain dirt. A bit of dust still lies mid-wall on the back of the top sack.
- **Off the ref on purpose** (in `agreed`): lower for its width than drawn; folds, dust and tufts after the large view only; the opening
  between the four sacks from below; the rear left sack's shoulder beside the left tuft.
- **For the shared code:** `traced` / `unproject` (outlines drawn on the ref, cast onto a round body) and `outside` (distance to an outline on
  it) in `bags_shape.py`. A `draft` switch on the painter (`q=1`) makes a look four times as fast.
- **Images:** `/tmp/parasite-review/sewer-bags/final/` (every sheet, `CLOSE-below-belowside.png`, `ISO-` and `GAME-shipped-left-new-right.png`).
  `sewer/bags-review.blend` holds old and new. No `make`, no game check.
