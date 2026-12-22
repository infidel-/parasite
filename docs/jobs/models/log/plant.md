# `plant` (kit `corp`, worker `w-plant`)

- **Ceiling:** 2,000 tris, 2,500 since before round 1 (the controller), for leaves at the back and in the middle seen from above.
- **Files (store):** `corp/kit/plant.py` (mesh), `plant_sheet.py` (painter), `plant_views.json`, `_plant-uv.json`;
  `textures-src/corp/Unused/plant.png`. No tracked file but this log.
- **Read off the ref:** front and side view 215.5 px a unit from 14 degrees up; pot radius 0.322, rim at 0.646, groove at 0.12, fork at
  1.4. Top view 229 px a unit. The first view is the front view's leaves over a pot seen from 33 degrees up, its pot 8% taller.
- **Mesh:** a leaf is one closed lens, top and underside sharing the outline (32 tris), so no hole and no back face. Three outlines, each in
  two or three tones. Front leaves are traced off the front view, the back ones off the side view, with depth set by hand; the rest
  fill the back, the sides and the middle. A scratch script lists leaves that run through each other.
- **Own look, before round 1:** undersides poked through the tops (now the same triangles on both sides); stalks like thorns; back thin and
  soil in plain view from above (11 leaves more); jagged line inside the rim (rim and soil have a chart each now); a dozen leaves
  crossed each other (one short cut left).
- **Round 1**, 2,424 tris, $0.48, 18 to fix, 6 nits. Fix: saucer 1.5 times too tall, soil too deep (both misread by me); leaves without a waist;
  two leaves crossing; no bud; stalks like thorns; brown star in the middle from above; outline from above ragged; thin from the
  side; gaps in front; folded pale triangles; a leaf edge-on; one behind the top leaf; top leaf dull; stem thick; fork hard; bark
  soft; brown smudge at the leaf feet. All worked on: groove at 0.083, soil at 0.616, new outlines, a bud, feet snapped to the limb.
- **Round 2**, 2,338 tris, $0.44, 12 to fix, 5 nits. Fix: bark cut off at the fork; limbs too steep; bud too large; pale folded leaf lost, its
  stalk ragged; stalks like pegs; thin from the side; top leaf edge-on; pale undersides inside the head; no waist; a second fork
  seen from above; outline. All worked on: stalks taper into the midrib, a bud of its own, a lighter tone for the top leaf, dark undersides inside.
- **Round 3**, 2,394 tris, $0.61, 14 to fix, 7 nits. Fix: no bark patches under the fork; gaps in front and from the side; blades edge-on; no pale
  folds; back leaves too light; leaf feet torn; bud a disc; two leaves folded sharp; a second stem beside the first; the fork lopsided
  from the side; its joint; a blunt limb end; brown spikes from above. All worked on: two limbs on the diagonal instead of four, so the
  fork is a V from the front and from the side; darker inner leaves; the blade flat at its foot.
- **Round 4**, 2,482 tris, $0.53, 12 to fix, 5 nits. Fix: fork too low and thick; a leaf through the right limb, a green shard on it; one leaf
  through another; bark at the fork; gaps from the side and in front; the pale leaf; the drooping leaf; outline from above; stem thin and
  dark; a twig without a leaf. All worked on; the dark leaves are 14% broader, the pale leaf has a tone of its own.
- **Round 5, the last**, 2,494 tris, $0.58, 12 to fix, 5 nits. Fix: thin from the side; gaps in front; undersides in two hues; blunt leaf tips; tubes at
  the fork; teeth at the feet of the front leaves; trunk's stub and steps at joints; bud a chip; the dark leaf at the right too large; the
  drooping one a spike; two leaves at the upper left; one hanging too low from the side.
  After the round, at no cost in triangles: undersides one hue, rounder tips, a thinner trunk tip, the bud on a point, and the five leaves moved or
  resized. **No critic has seen that state**, only my own look.
- **Closed at the cap of 5: no clean round.** To fix, by round: 18, 12, 14, 12, 12. Critics $2.64, all $11.79 to the end of round 5.
  `PIECE plant-hand tris 2474 1.400 x 1.420 x 3.000 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left:** from the side the head is more open than drawn and the limbs show (more leaves need more triangles); small notches at the feet of
  some front leaves; limbs meet the trunk as tubes, with a seam close up; leaf outlines are 12 to 16-sided; three pairs of leaves
  touch along 0.04 to 0.06 near their feet; a sliver of the pot's rim shows from straight above.
- **Checked on the exported glb:** 2,474 tris, x +-0.70, y 0 to 3.0, z +-0.71, one mesh, one image, no emissive map. The shipped one: 4,206.
- **Off the ref on purpose** (in `agreed`): the four views place single leaves differently; the front view leads.
- **Images:** `/tmp/parasite-review/corp-plant/final/` (`SHIPPED-left-new-right-iso.png`, `-game.png`, `CLOSE-below-belowhead.png`, every sheet of
  the final state). `corp/plant-review.blend` holds old and new. No `make`, no game check.
- **For the shared files:** `Kit.wear` and `finish` in `plant.py` let many parts wear one chart (`paintlib.finish` writes every face to the
  layout); a check for leaves that run through each other is in `/tmp/claude-1000/s/061415273925/scratchpad/lay.py` and would suit `buildlib`.
