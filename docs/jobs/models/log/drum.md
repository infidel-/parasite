# `drum` (kit `sewer`, worker `w-drum`)

- **Files (store):** `sewer/kit/drum.py` (mesh), `drum_sheet.py` (painter), `drum_views.json`, `_drum-uv.json`;
  `textures-src/sewer/Unused/drum.png`.
- **Read off the ref:** side view 161.2 px a unit: wall radius 0.600, rims and hoops 0.614; rims 0.05 high; hoops at 1.205 to 1.258
  and 0.633 to 0.687; top rim 0.05 wide, lid 0.04 under it. First view solves at az 0, el 33, 243 px a unit (drawn 2% taller
  than its width allows). The two lid views disagree on the bungs by up to 0.06: built half way.
- **Mesh:** 24 sides, one closed skin (both rims, wall, lid), two hoops, two bungs, 688 triangles. The dent is 12 points on three
  columns of the wall, its normals taken from the dent's own formula, which the painter shares.
- **Paint:** the front's rust runs, stains, worn patches and scratches are listed off the ref's side view as (angle, height); the
  back gets marks of the same kinds. All by position, so the wall's strip has no seam.
- **Own look, before round 1:** specks far too many and in rows; rust like icicles; hoops too pale; black band over the foot rim; a
  zigzag line at the bungs' feet; foot rust a solid band; the shade under the hoops hidden by the hoops; the dent's right end hard.
- **Round 1**, 688 triangles, $0.55, 15 to fix, 7 nits. Fix: hoops square; no second lip under the bands; the light's border on them
  wobbles; a brown line beside every contact shadow; rust breaks at the top rim's crease; brown stretch inside the rim; rims too
  clean, foot rim grey, not blue; the lid's dirt off centre; its rust spot full of holes; the mound over the lower hoop in
  pieces; rust thin at the far left and right; the column at the far right thin; foot rust unbroken in front; the dent a line, not
  a hollow; dark chips one blob. Nits: small bung wide; bungs plain; V mark; scratches dull; silt murky; specks even; two pale dots
  behind. **All taken.** The ceiling went to 800 (controller): hoops have a crest now, five points on a half circle, 784 in all.
  Dirt round the lid, the dent's shade and light and the chips are read off the ref; the rims' rust follows the profile over its edges.
- **Round 2**, 784 triangles, $0.64, 10 to fix, 9 nits. Fix: saw-tooth where the rim's inner edge meets the lid; lid too deep; rim one
  soft pipe, its top narrow; the dent's edge torn, its light a cloud; chip on it big; foot rust right of the front a block; a dark
  bar at the far left; dark chips blobs; a clean stretch of rim over a run; rust on rim and hoop cut straight. Nits: double line
  under the bands; crests unworn; stars round the bungs lopsided; spot's arms thick; V mark, scratches, flake; rust blotches;
  paint smooth; a pale blade behind.
  **All taken.** Causes: lid and rim touched on the sheet (the lid's chart is drawn in by 6% now, so each bleeds its own
  colour); the noise's grid ran along the drum's axes (taken in a turned frame now). Lid at 1.769, rim 0.055 wide and level.
- **Round 3**, 784 triangles, $0.51, 7 to fix, 11 nits. Fix: top rim's outer face flat, its corner square; the lower hoop clean between
  two rusty patches; foot rust in stumps, the joint bare between them; drips too thick; the flake under the rim wide; dark patches
  with square notches; no pale scratches at the far left. Nits: the crease soft on its left; chip on it; line under the
  bands; crests; rust one brown; silt soft; scratches broken; heart mark large; flecks at the big bung; bungs' ridges; underside soft.
  **All taken.** The rims' outer edges are drawn in to 0.6085, so the corner is round at no cost; a band is rusty where a run starts on it.
- **Round 4**, 784 triangles, $0.51, 8 to fix, 7 nits. Fix: top rim 18% short with a tall black gap under it; its front two thirds
  rust; foot hoop brown, its worn edge lost; the lower hoop still clean under the big patch; a straight line down the dent's left
  end; scratches like ribbons; bungs' ribs too strong; a straight cut in the rust on a hoop behind. Nits: second line under the hoops
  loose; a pale leaf behind; the lid's contact line wide; no dirt at its front left; stars round; foot strip gaps; the dent's shade short.
  **All taken.** The hoops take their rust from the wall's patches; the dent's light is mostly paint now (normals at half strength).
  Rust's share, ref against built: rim top 0.52 / 0.44, rim face 0.44 / 0.38, hoops 0.37 / 0.47, wall 0.14 / 0.13; mean colours within 6 of 255.
- **Round 5, the last**, 784 triangles, $0.52, 4 to fix, 8 nits. Fix: hoops and the rim's front too rusty; stars round the bungs large
  and thin-rayed; foot rust starts too far right; the drip left of the dent broken off its hoop. Nits: crease hard at its right; the dark
  column unbroken; runs with necks; a scratch in two; rust cut along a scratch behind; a pale chip on rust; the underside's rust
  stops at the ring; the rim's rust stops at its inner edge.
  All worked on after the round: hoops at 0.35 rust (ref 0.37), in flecks along the crest; stars smaller; the foot bank from 0.45 rad; drips
  whole; rust eats the pale marks; it runs on down the rim's inner wall. **No critic has seen that state**, only my own look.
- **Closed at the cap of 5: no clean round.** To fix, by round: 15, 10, 7, 8, 4. Critics $2.73, all $12.23 to the end of round 5.
  `PIECE drum-hand tris 784 1.228 x 1.228 x 1.800 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left:** the lower hoop is only speckled between the mound on it and the wide run under it (rounds 3 and 4 wanted it rusty, round 5
  wanted less); on the underside most of the plate's rust still stops at the ring; outlines are 24-sided, seen on the lid's rim close up.
- **Checked on the exported glb:** 784 triangles, x and z +-0.614, y 0 to 1.8, one mesh, one image, no emissive; no texel belongs to two charts.
- **Off the ref on purpose** (in `agreed`): bungs and rust spot between their two drawn places; no painted-in side shading.
- **For the shared files:** `pl.run` hangs for good when `paint` raises in a pool worker (seen once: an int overflow); painting a few
  thousand points in one process first shows the error in a second. `Texels.noise` squares up on level and upright faces:
  a turned frame (`TURN` in `drum_sheet.py`) cures it. `dots` there gives sparse round specks.
- **Images:** `/tmp/parasite-review/sewer-drum/final/` (every sheet of the final state, `ISO-` and `GAME-shipped-left-new-right.png`,
  `CLOSE-below-belowside.png`). `sewer/drum-review.blend` holds old and new. No `make`, no game check.
