# `bricks` (kit `sewer`), worker `w-bricks`

- **Files (store):** `sewer/kit/bricks_shape.py` (every piece and its place, numpy alone; shared by mesh, paint and a layout check),
  `bricks.py` (mesh, packing), `bricks_sheet.py` (paint), `bricks_views.json`, `_bricks-uv.json`, `_bricks-pack.json`;
  `textures-src/sewer/Unused/bricks.png`.
- **Read off the ref:** top view 175 px a unit across, 172 deep, fits the box; front view 189 (a sixth too low for its width). Large view
  solves at az 35.4 el 42.4, 273 px a unit over its front pieces, 250 over the whole. Brick poses (place, yaw, both tilts) fitted to their
  corners in all three views. The large view lacks brick A and lump C1; the front view lacks brick piece T: top view holds.
- **Mesh:** 10 bricks, 7 lumps, 4 props under tipped bricks, 8 clods, 14 chips, all closed convex solids, on a mound with an edge like a blade.
- **Off the brief:** no part is placed twice. Packed by true outline instead of boxes, the sheet gives every piece its own place at
  about 325 px a unit, so mortar, mud and shade can follow the heap. Undersides half of that, the mound three quarters.
- **Own look, before round 1:** pits like a leopard's coat; mortar off its edges; the mound like cobbles; top brick on one post; worn edges
  too even; underside too dark. Reworked.
- **Round 1**, 1,242 triangles, $0.58, 17 to fix, 8 nits. Fix: top brick on two smooth posts; brown stones without grain; mound like crazy
  paving, its rim thin and straight; no broken bites in the rims of lumps and bricks; far too many round pits; the concrete's stones
  large, overlapping discs; the back right lump's ridge does not fork; the small brick at the right without its upright corner; the
  three-cornered brick a wedge, its mortar a stripe; mortar stops at the rim; the front right brick a quarter narrow; streaks on a side;
  edges outlined in chalk; the big lump's top cut short. Nits: square and far left brick small; wear reddish and even; holes black; clean
  feet; a chip's underside wears the mound's paint.
  **All taken.** 15 bites are modelled (`bite` in `bricks_shape.py`), paid for by plain undersides; one broad lump under the top brick; five
  stones on the mound's edge; the mound is dark earth with single stones. Causes: the streaks were shade from too few directions (32
  now, near things count more); the chip's paint was a fault in my packing (the inside of a hollow outline counted as free).
- **Round 2**, 1,170 triangles, $0.68, 18 to fix, 4 nits. Fix: one huge boulder under the top brick; that brick perched too high over the rest;
  big lump a tall pyramid; the bites V-shaped wedges, all alike, one a framed diamond (five faults); far left piece a plain box;
  holed brick on a plinth; mound a flat texture with few real stones; two or three parallel lines on the bricks' arrises; streaks on
  the right-hand sides; salmon frames round the holes and blobs between them; dots on the top brick; clean feet; two undersides
  flicker. Nits: mound's edge straight; two bricks touch; a speck in the mortar; chips tall.
  **All taken but one.** The bites are stepped, shallow stretches now, nine of them, none on the top brick; flat stones piled under it;
  the rest of the heap raised towards it; nineteen real stones in the mound; an arris is one line; every foot stands a hair apart from the
  next. Not a fault: the streaks are those faces seen almost edge-on, the low views show their grain is even (into `agreed`).
- **Round 3**, 1,256 triangles, $0.54, 7 to fix, 8 nits. Fix: the flat stones under the top brick a tangle, seen from behind; a pedestal, seen from
  the front; back right lump's fork still lacks its left branch; pale lines break into teeth; big lump's front left edge unlit, its facet as
  light as the top; front brick's end leans in and ends in a spur; the ground a blurry print of pebbles. Nits: brown stones too proud;
  chips evenly rimmed; a comb of wear on the square brick; front right brick not tipped; the left brick's break one scoop; pits ragged;
  no corners in the holes; one clean foot.
  **All taken.** A bank of dirt carries the top brick, and the other tipped ones; the front brick's low end is upright (`plumb`); lines are
  never drawn sharper than a texel, which was the teeth; the ground has larger, flat stones at more density.
- **Before round 4**, own look: pale lines still beaded (two texels soft now); the dirt bank behind a blank dark wall (stones on its sides);
  light blobs on the brown stones; the comb of wear.
- **Round 4**, 1,244 triangles, $0.70, 12 to fix, 5 nits. Fix: the bank a narrow pillar, the top brick's ends in the air; slivers of half-buried stones;
  lumps outlined by a soft line of one width; bright ticks down an upright edge; lines still beaded in three places; bricks' arrises an even
  trim; small brick at the right framed in wear; far left piece still a box; pits round dots; the big lump's stones too many and too
  regular; chips all the same framed pyramid; front right brick off the floor. Nits: the middle lump's chip shallow; mortar's saw
  teeth; the top brick's mortar short; ground dark; clean feet.
  **All taken.** The beads sat where a rim was a cut between two charts: a face that touches the top folds out from it now. Wear has one rule:
  bright on the top face's rim alone, broken, and gone 0.015 down a corner. The bank is as wide as the brick; four buried stones left out.
- **Before round 5**, own look: the concrete's stones painted grey blotches on the top brick (its mask left out); a stray mortar dot.
- **Round 5, the last**, 1,216 triangles, $0.55, 7 to fix, 5 nits. Fix: the bank a flat pillar from behind; its painted stones drawn out on steep
  sides; the ground's stones pale paper scraps; bricks' upright corners unworn; wear on the front bricks a straight stripe with square ends; the
  shard at the right has four corners; dark stains on two lumps too big and ragged. Nits: holes' walls alike; brick sides clean; the back
  bricks' long edges too straight; the far left break a bright zigzag; the right lump's ridge broken off.
  All taken after it but parts of three nits (below): three stones heaped against the bank; the ground's stones worked out in space (`cobbles`),
  close-packed and dark; wear runs a third of the way down a brick's corners and thins out at its ends; the shard is pointed; round
  stones in the concrete; gouges on the sides; a break in the top brick's edge. **No critic has seen that state**, only my own look.
- **Closed at the cap of 5: no clean round.** Critics $3.05, worker $13.24 up to round 5. To fix, by round: 17, 18, 7, 12, 7.
  `PIECE bricks-hand tris 1282 1.626 x 1.495 x 0.450 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** one mesh, one 1024 image, 1282 tris, x +-0.813, y 0 to 0.45, z +-0.7475, furthest 0.917 from the middle.
- **Off the brief:** every piece has a shape of its own, none is placed twice: the drawing's pieces are all different, and wear, mortar and shade
  follow the place. The price is density, 304 px a unit.
- **Left:** the bank behind the top brick is still steep, partly hidden by its stones; the holes read shallow from the large view's side;
  the back left brick has one break where two are drawn; the far left break keeps its pale line.
- **For the shared files, if wanted:** packing by true outline (`Packed` in `bricks.py`, a quarter more density than boxes); `dots` with its random
  numbers drawn once a cell (five times as fast); charts that fold a top face's neighbours out from it, so no worn rim lies on a cut.
- **Images:** `/tmp/parasite-review/sewer-bricks/final/` (`old-new-iso.png`, `old-new-game.png`: shipped left, new right; `CLOSE-below-belowside.png`:
  from straight below; every sheet of the final state). The pale patches in the two old-new images look like `compare`'s glossy
  studio light: they move from view to view, and the same faces are brown in `CLOSE-game-back.png`. `sewer/bricks-review.blend` holds old and new. No `make`, no game check.
