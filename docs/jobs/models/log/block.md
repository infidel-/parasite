# `block` (kit `sewer`), worker `w-block`

- **Files (store):** `sewer/kit/block.py` (mesh), `block_sheet.py` (paint, from 3D position), `block_views.json`, `_block-uv.json`;
  `textures-src/sewer/Unused/block.png`. No tracked file but this log.
- **Read off the ref:** side view 289 px a unit along, 272 up (drawn 6% low for its length); end view 289 and 284; top view 289 along, 263
  across. Large view: its edges run as at az -46.5, el 31.5, about 402 px a unit, depth drawn about 10% short. Box, silhouette of the break,
  its rim on the front, chips, hollow (0.57 x 0.29, corners 0.055) and bar (height 0.362, radius 0.03) are the drawing's.
- **Mesh:** cast body and break are one closed skin; the bar is a second one sunk into it. The break is a net of 56 lumps over a traced shape,
  between four rim lines; each lump is a part with its own patch on the sheet. Eight chips, an arris 0.006 wide, core corners of four steps,
  five ribs. 864 triangles (ceiling 900 for this piece, raised from 700 by the controller).
- **Paint:** drips, damp line, mud line, slime, pits, rust, the break's large stones and its light and dark lumps are traced off the side and end
  views; between those the lumps are cells in space, and about half of the pebbles are strewn. None of it follows the mesh's edges. Back
  and right side: marks of the same kinds, listed by the way round the walls.
- **Own look, before round 1:** pits round, soft and far too many; stones blue, not grey; the stone in the front missing; bar and rust too
  orange; mortar frayed like torn paper; the break's foot cut off at its corners; damp in the core in upright bands. All fixed.
- **Round 1**, 698 triangles, $0.70, 18 to fix, 5 nits. Fix: foot's back corner not broken back; break's outline too even; paint drawn out on steep
  slopes; mortar looks double-exposed; bar 12% thin; its ribs wide and orange; the break hides the bar's root from the side; rust run zigzags;
  mud a level band; mud like crazy paving; brown stone cut off by it, pebble missing; stones behind stop at the edge; rim line like piping;
  a chip too many behind; core's damp in columns; damp behind all humps; bare patches cut at the underside's edge; torn flecks at the foot. Nits:
  slime's tail; stones' dark outline; bar's end in two halves; top too clean; right chip wide. **All taken.** Causes: flat triangles were shaded
  under lumps with other outlines (the light now turns softly between triangles, the lumps are the paint's, each one tone); marks were laid
  along one axis (they lie in the surface's own plane now); the break's charts were seen from three sides only (26 charts now, each seen
  square on). Net redrawn, rim crumbled by paint, stones laid over the mud, foot 0.07 back at its back corner.
- **Round 2**, 684 triangles, $0.61, 18 to fix, 4 nits. Fix: underside's patches clipped; pits sliced by the hollow's rim; wall beside the hollow
  thin; no pale lip on the broken top edge; foot skewed; outline still even; seam drawn twice; paint streaked; lumps like torn shards; mud on the
  break a wash; bar's ribs thin stripes; its end blank; a glow round its foot; rust blurred; core's damp missing; pits all one diamond; stones
  teal; arris a trim line. Nits: chips neat; pale stripe through the damp; slime flat; brown stone sharp. **All taken** but the chips' shape.
  Lumps are strewn over the break's own skin now (a point each, three sizes), so they are compact, and mud takes whole ones; rust, core
  damp and seam are traced or lie on the mesh's edge, which got ten points more. **A bug of mine:** the break's charts were packed in a
  set's order, another one every build, so a render could wear a sheet painted for the last layout. Fixed order; checked stable.
- **Round 3**, 700 triangles, $0.45, 17 to fix, 5 nits. Fix: seam's light line runs off onto the wall; lumps cut along a ruler; a clean lump on
  the ground; the break a flat wall with patches on it; spikes in the outline over the bar; slivers beside the bar and at both margins; lumps
  like a cell pattern; stones' tops smeared; one squashed; socket a disc; ribs wide, orange; streaks on the shaft; chips pale; arris in dashes;
  slime see-through; one bare patch cut below. Nits: top clean; violet clouds; bar's end; rust hard; foot sawn straight.
- **Controller, after round 3:** the broken end as one job: profile and foot first, blunt lumps that fit, a patch per facet along its own normal,
  painted and modelled seam one line, a light lip 0.02 to 0.04, lumps on through the mud. Ceiling 900 for this end, cap 6.
  **Done for round 4** (874 triangles): the break is a net of 57 cells over the traced shape. A lump's middle stands out, its joints lie back, it
  has a light and a dark plane, is a part of its own and lies on the sheet along its own normal; slate and brown stones are lumps too; the
  rim splits where a joint meets it. The painter takes joints and seam from the mesh's edges and frays them by one field both sides
  read. Outline: steps out at 0.51, 0.4 and 0.26, then nearly straight. All 17 taken with it.
- **Round 4**, 874 triangles, $0.49, 13 to fix, 6 nits. Fix: mud breaks at the front corner; seam straight in its lower half; foot a smooth skirt;
  mud follows the lumps' edges; large stones a quarter too big; pebbles of slate missing; dark smears; paint misses the brown stone's edge;
  streaks on steep facets; chips all alike; arris a strip; slime bright; one bare patch cut below. Nits: halo at the bar; rust run short; ribs;
  pits behind large; top clean; mud soft. **All taken** but the rust run from the side. Mud has a scalloped line of its own, the front's height at
  the corner; small lumps go first along the foot; the lump nearest to each drawn pebble is slate; the patch below got
  another seed, which was the wrong field (see round 5). Joints that met an arris's end left a hole: they go to its corner now.
- **Round 5**, 900 triangles, $0.67, 16 to fix, 5 nits. Fix: slime a see-through smear; four slate stones in one mass; foot's far corner a spur;
  no clump at the top far corner; a folded wedge over the mud; a needle at the left edge; two stars of joints; seam painted beside the mesh's
  edge; top front corner one smooth lump; a shard along the top edge; arris in dashes; stones on the back like stickers, the front's too;
  grain in strokes on steep planes; rust a cut-out; a straight line below. Nits: cracks like worms; chips' rims even; one chip narrow;
  one stone flat; bar's end brown.
  **The line below** is the edge of the mud's dark cloud (noise 53), which runs straight there. Round 4 changed the bare patches' noise (57) and
  took it for settled without measuring. The clouds under the block are soft and frayed now.
  **Done for round 6** (886 triangles), all 16 and three nits: the net is picked by score out of some 260 (needles, folds, stars of joints, stones
  that fold), a joint next to a point of the rim meets it there; rim lines step at the front corner, bulge at the far top corner, foot
  back at both corners; slate stones only where no other stone touches; small pebbles lie whole on one plane; paint keeps to the mesh's
  seam; no stones behind, the front's ends at the seam; grain weaker on steep planes; arris one line; slime solid; rust thins out.
  Left: bar's end stays brown (large view), chips' shape.
- **Round 6, the last**, 886 triangles, $0.60, 14 to fix, 4 nits. Fix: a horn at the top far corner; foot runs to a point; stone over the bar too
  wide, two planes only; brown stone wider than tall; grey stone not read as one; pebbles alike; cracks and tones off the planes; grain in
  strokes; the front's stone a decal; mud on the break flat; rust short; the right edge's chips without a light lip; arris too even; the break's
  line behind straight. Nits: wear on the back edge stops; slime's rim; collar at the bar; bar's end brown.
  Taken after it (864 triangles, a new net): all but three. **No critic has seen that state**, only my own look.
- **Not taken:** grain in strokes: the sheet is stretched 1.09 times on average over the break and 1.32 at worst (measured on round 6's layout),
  the strokes are planes seen nearly edge on; its contrast there is down to a third. The front's stone touches the break: round 5 asked for that,
  round 6 for a strip between (side view against large view). Bar's end brown, after the large view.
- **Closed at the cap of 6: no clean round.** Critics $3.52, worker $15.65 up to round 6. To fix, by round: 18, 18, 17, 13, 16, 14.
  `PIECE block-hand tris 864 1.029 x 0.491 x 0.700 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** one mesh, one image, 864 tris, x +-0.5145, y 0 to 0.7, z +-0.2455. The shipped one at that height: 1.029 x 0.7 x
  0.491. No placement number has to move.
- **Left:** lumps larger than the smallest drawn (triangles); brown stone still about as wide as tall; a few needle planes at the front edge of
  the break; foot's front corner pointed.
- **Images:** `/tmp/parasite-review/sewer-block/final/`. `sewer/block-review.blend` holds old and new. No `make`, no game check.
- **Controller, after round 6:** one more pass, paint only, cap 7: with joints painted on the mesh's edges the break reads as cut crystal.
  **Done for round 7**, mesh untouched (864 triangles, layout's checksum the same): the lumps are cells in space (0.066, with some of 0.044 and
  0.026 among them) that take no notice of the mesh, their outlines nibbled by two noises, four close greys, light and dark ones where
  the drawing has them; the planes' own contrast is a third of what it was; large stones have the drawing's outlines, nibbled, two or
  three tones; 23 or so pebbles of uneven size; rust thinner, in streaks; the light on the chips' lips in pieces; no plane shading at
  the top front corner, so its needle is gone. A first try with a stronger fine warp tore the lumps to shreds.
- **Round 7, the last**, $0.47, 12 to fix, 6 nits. Fix: a pale sliver at the top front corner; large stones two-tone stains; the grey one a blot; the
  pale slab right of the bar in scraps; lumps small and busy; lumps drawn out toward the front; no dark lumps at the front edge; rust a block
  under the bar; its tail short, kinked; chips' rims missing; specks on one chip; a wear strip over a chip. Nits: mud hides the lumps;
  pits like diamonds; brown stone at the foot sharp; bar's end; the hollow without pits; underside without grit.
  Worked in after it, paint only: cells 0.094 with fewer small ones; the drawing's light and dark lumps laid whole over them; stones with the
  drawing's outline as seen from the end and four planes that meet at a point; rust parted into runs, 5% longer; a line on the chips' lips
  with a few gaps; no wide wear on upright corners; the sliver in the wall's colour; the nits but the bar's end.
  **No critic has seen that state**, only my own look.
- **Closed at the cap of 7: no clean round.** Critics $3.99, worker $17.97 up to round 7. To fix, by round: 18, 18, 17, 13, 16, 14, 12. Mesh as after round 6.
- **Left:** toward the front lumps still look drawn out in the side view (planes seen nearly edge on); rust shows short from the side and bends
  with the planes; the sliver's shape is still in the mesh; faint straight edges where planes meet; bar's end brown.
