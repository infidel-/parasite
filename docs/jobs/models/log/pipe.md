# `pipe` (kit `sewer`, worker `w-pipe`)

- **Files (store):** `sewer/kit/pipe.py` (mesh), `pipe_sheet.py` (painter, and the teeth and chips the mesh shares),
  `pipe_views.json`, `_pipe-uv.json`; `textures-src/sewer/Unused/pipe.png`.
- **Read off the ref:** side view 202 px a unit: collar radius 0.398, 0.151 long, pipe 0.363, hole 0.3065. Corner views solve on the
  outline at az 40.2 el 32.3 (310 px a unit) and az 219.5 el 34.5 (170). Cracks, drips, teeth and chips read off the views unrolled
  round the pipe. The side view has this side's marks about 25 degrees further round than the first view: built to the first (`agreed`).
- **How it is built:** one closed skin, a tube with its hole, in bands between lines of points round it (36 corners); a chip or a tooth is a
  line that dips. The break has three lines (outside, ridge, inside), flat shaded. Tipped 1.6 degrees so collar and break both stand on the floor.
- **Own look, before round 1:** teeth too shallow, wall thin at the break; pores like a leopard's; damp in blots, not runs; mud twice too
  high; cracks thick; stones like biscuits; slime lime green. All fixed.
- **Round 1**, 794 triangles, $0.69, 16 to fix, 8 nits. Fix: mud too low in the corner views; half the bottom chip clean; chips clean wedges,
  the two on the left big V bites; broken faces blurry; collar's back edge lost; teeth and notches shallow; spikes at the bottom
  of the break; mud stops at the break; damp in blots; runs short and few; a cut in the damp along the top; pits like a leopard's;
  sludge high; crack stair-stepped. **All taken.** Causes: the half chip was a wrong angle test; the break's strip is at 1.2
  of the density now, in two halves, unrolled by its true widths; skin flakes off raggedly round chips and break (`torn`); runs grow
  out of one damp band. Nits taken: chip's sliver, blue line round the sludge, inner rings, lightness. The hole has 34 sides, which paid for the chips.
- **Round 2**, 772 triangles, $0.53, 9 to fix, 7 nits. Fix: damp one spine along the whole top; break's lower third thin and smooth; teeth
  fold over each other right of the top and at the upper left; bottom chip streaked; lower left chip ends in a spike; slime like camouflage;
  mud low by the collar in the first view; upper right chip's facets arranged wrongly. **All taken.** Causes: each thin triangle of a
  chip had its own light (now lumps by position, `rubble`, pale at the outside); the ridge fell too steeply from tooth to notch; the
  slime's noise was round, it is stretched along the pipe now and sits just under the mud's edge. Nits taken: cracks open into their
  notches, fewer lines on the break's folds, collar muddy below, nicks in the edges, sludge quieter.
- **Round 3**, 772 triangles, $0.66, 14 to fix, 4 nits. Fix: slime up to the bare edge; mud and slime smeared lengthwise (round 2's cure went too
  far); sludge a smear; a clean wedge on the floor inside at the break; notches shallow again; cracks don't open into them; bottom teeth a row
  of small spikes; broken faces there stretched; flat strips beside the break; upper right chip's white face; chips streaky; collar's back
  edge wide and dashed; its left chip clean from behind; damp like splats. Nits: hairline by a ring; collar clean; mud on its face; concrete soft.
  **All taken.** Cause of all the stretched stone: the break and the chips were unrolled by a formula. Each is a strip of triangles,
  so it unfolds exactly: `Charts.unfold`, in pieces of 40 degrees. Notches wide with flat bottoms, bottom teeth fewer and blunt.
- **Round 4**, 764 triangles, $0.68, 11 to fix, 6 nits. Fix: chips dark, not pale with one dark face; chips streaked; their sides ruler-straight;
  teeth missing at the lower left from behind; needle triangles along the inner edge at the top; the stone's grain in streaks; the skin's edge
  at the break blurred; damp only in spindles; no contact line behind the collar from the front; its left chips clean from behind; sludge
  without flow. Nits: slime scattered below, sludge high at the left, cracks end in wedges, no light on the cracks' lips, collar's back
  edge too clean, a cold tint by the mud. **All taken** but the tint (the sheet is warm there, it is the contrast with the mud).
  The streaks are steep faces seen end on, the sheet itself is even: grain a third weaker. Skin flakes round all four chips.
- **Round 5**, 768 triangles, $0.59, 5 to fix, 5 nits. Fix: sludge now long streaks; cracks stop at the pale rim; straight borders on two chips; damp
  in slabs; a folded face by the top tooth. Nits: stone spotted, bottom of the rim calm, upper crack short, stone smudged onto the
  face, curled mud specks. **All taken** with the controller's list (stone pale and crisp, chips that end inside the ring, more teeth;
  ceiling 1,000, cap 6): three chips are real ragged hollows now (`SPALLS`), the hole's edge has a point for each of the ridge's, so no
  needles, eight more teeth low on the right, stones by position (`rubble`), cracks drawn over the flaked skin.
- **Round 6, the last**, 936 triangles, $0.66, 9 to fix, 8 nits. Fix: runs too wide and short, no band on top; front stain filled; the dark of the
  upper right chip crosses a facet; lower left chip not through to the hole; left teeth like a saw; a smooth pale stretch right of the
  top crack from behind; clean stone beside deep mud; round brown discs; crack mouths blurred. Nits: stones like paving, borders beside
  the cuts, face bare, joint soft, no chip on the collar's top, a row of dashes, sludge's outline, stone pink.
  Worked after the round: runs narrower and longer, dark by whole facets, teeth uneven, a dark recess by the crack, mud onto the break, specks
  small and broken, crack mouths thinner, stone greyer, pits on the face, a crisp joint line. **No critic has seen that state**, only my own look.
- **Closed at the cap of 6: no clean round.** To fix, by round: 16, 9, 14, 11, 5, 9. Critics $3.81; $13.38 with the worker to round 6.
  `PIECE pipe-hand tris 932 0.787 x 1.457 x 0.800 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** x +-0.3935, height 0 to 0.8, z +-0.7285, one mesh. Furthest point from the middle 0.8147.
- **Left, and why:** the lower left chip ends inside the ring (the controller's word) where the ref takes it to the hole; the ref's small chip on
  the collar's top, drawn in the back view only, isn't there; in the side view the mud stands about twice as high as drawn, since the two
  corner views draw it near the middle (`agreed`); steep broken faces seen end on still look a little streaked.
- **Off the ref on purpose** (in `agreed`): tipped 1.6 degrees onto the floor; marks as in the first view, not the side view; two cracks on top.
- **For the shared files:** `rubble` (3D cells with their border, crisp stones) in `pipe_sheet.py`; `zipped`, `lens` and `line` (lines of points round a
  tube, notches as dips) in `pipe.py`. A strip of triangles must go through `Charts.unfold`, never a formula. `kit_build`'s `compare` crops a
  piece longer than wide: its span reads the width only.
- **Images:** `/tmp/parasite-review/sewer-pipe/final/` (every sheet of the final state, `ISO-`, `GAME-`, `BACK-shipped-and-new.png`,
  `CLOSE-below-belowside.png`). `sewer/pipe-review.blend` holds old and new. No `make`, no game check.
