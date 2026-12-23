# `bare-tree`: kit `wild`, the leafless twisted tree (worker `w-bare-tree`)

- **Files (store):** `wild/kit/bare-tree.py` (mesh), `bare-tree_sheet.py` (paint, `draft` for a quick look), `bare-tree_views.json`,
  `_bare-tree-uv.json`, `_bare-tree-pack.json`; `textures-src/wild/Unused/bare-tree.png`, 1024 px.
- **Read off the ref:** front and side view 75 px a unit from 10 degrees up, the trunk's foot at px 578, 822; top view 66 px a unit across. The
  four views don't show one tree: the front view is followed limb by limb and twig by twig, the top view gives the depths, squeezed to
  the box's 4 units (all in `agreed`).
- **Ceiling:** 1,900 triangles.
- **How it is built:** one skin. The trunk is six rings of 16 corners, four thick strands turning in it. Below, every second corner is the crest of
  a root and the one between is the hollow it shares with the next. Above, the last ring parts into four loops round a middle point, each the
  foot of a main limb. Branches grow out of holes cut in a face of their parent; twigs under 8 pixels of the drawing are tubes whose foot stands in
  the parent, and so is the mound of moss. The knot's foot is the trunk's own skin.
- **How it is painted:** each corner carries its place in its limb's own frame. The strands are one numbering and one length from the roots' tips through
  the trunk into the main limbs, so lines cross both joints; they part round the knot. The crotch has bark of its own, across all four limbs.
  Moss by position, shade by rays from each corner. The level equals the drawing's: front view mean 84 68 56 in both.
- **Own look, before round 1:** 2,744 triangles at first, thinned to under 1,900; furrows looked like contour lines (now lines along the limb);
  root tops and limb feet stood out as cut ends (now sunk into the ridge they grow from); the knot was a box from the side; everything
  7% too bright.
- **Round 1**, 1,866 triangles, $0.53, 23 to fix, 3 nits. Fix: limbs, roots and twigs show cut ends where they stand in one another (nine faults of this
  kind); a post in the crotch; the knot a barrel from the side, its opening short, its ring smooth; two main limbs straight where the ref has
  elbows; the middle limb thin; a bare skirt between the roots, roots cones, second toe stuck on; moss a level belt, blurred, a pyramid
  on top; bark in pinstripes at the sides, blank higher up, grooves wide and soft.
  **Done for round 2, the mesh built anew as ONE SKIN:** the trunk's top ring parts into four loops round a middle point, each the foot of a main
  limb; branches grow out of holes cut in their parent's faces; roots share their hollows; the knot's foot is the trunk's own skin. Only
  the thinnest twigs are cones of their own. Elbows read off the ref again. Paint: flat plates between thin cracks, moss in ragged patches.
- **Round 2**, 1,902 triangles, $0.34, 21 to fix, 3 nits. Fix: a hard seam where the limbs sit on the trunk and another over the roots, every
  bark line stops there; trunk one smooth column, no thick strands; a stray wedge beside the knot; smeared crotch; moss flat blobs, too little on
  the left, a sliver in front of the crotch and a bib behind; the opening a diamond, no depth, bark not flowing round it; five branches whose
  foot shows on the face of the limb; twigs needles; bends stiff; lines like piping at the elbows; bark blurred on the limbs; front roots
  start as cones, second toe a spike. Nits: straight trunk outline, knot too near the limbs, moss specks.
  **Done for round 3:** the strands are one field from the roots' tips through the trunk into the limbs (both seams take their numbers
  from the trunk); every second hollow is deep and wide; branches leave to the side the ref shows, their feet plain; knot rounder and lower,
  its wall seen; moss in tufts, more on the left; last piece of each twig thin; more elbows in the two left limbs; toes alike. Into `agreed`: a
  twig has one or two bends and ends in a point.
- **Round 3**, 1,898 triangles, $0.39, 14 to fix, 3 nits. Fix: the seam where the front limbs sit on the trunk; the twist missing above the
  knot; a zigzag edge round the root collar; the crotch a flat green web; a pasted band round the knot; its ring a closed even frame; twigs
  that start as flat fins; a cut stub on a twig; the tall right limb's fork the wrong way round (branch in front, limb behind); the left
  limb's elbow folded, seen from behind; moss on the left in blobs; moss on the roots in round patches; smeared bark lower left of
  the knot; second toe a bare cone. Nits: two blunt root tips, outer left limb too thick at its end, one hair-thin twig.
  **Done for round 4:** one length runs through roots, trunk and limbs, as one turn already did, and nothing is blurred or
  stopped where they meet; the strands turn evenly up to the limbs and on along them; the crotch's back corner lower, less moss on it; the ring
  flatter, its outline broken, split at the top; twigs under 8 pixels stand in their parent at their own thickness, from a point inside it where
  the parent is thin; the right fork turned round; the left elbow rounder, its branch from the straight piece below; moss runs out of the
  trunk into the gaps between the roots and down the left edge; two like toes; lower root tips.
- **Round 4**, 1,888 triangles, $0.37, 14 to fix, 4 nits. Fix: limbs sit on the trunk like a lid; many thin lines where the ref has a few
  thick strands; the crotch's middle bare, with a crease; outer left limb without its S; twig feet like pegs, tone step (two places); the right
  fork's side limb starts bare; knot ring thick left, thin right, a flap at the top, lines run into it; moss beside the knot one solid
  diamond; none under the left limb; two loose specks; moss cut off straight on the roots; seams at the root collar; gaps between the
  front roots too shallow. Nits: inner and outer left limb overlap the other way; no wall seen in the hollow; long even lines on
  the right limb; soft bark round the knot.
  **Done for round 5:** the loops the front limbs grow from hang lower on their outer side and the limbs' first ring is further out, so
  that they flare out of the trunk; four strands stand out of the mesh where the paint has them, finest lines rarer and shorter;
  strands part round the knot; the crotch has bark of its own, curling round its middle over all four limbs; the left limb's S off the
  drawing; twigs widen to their foot and share the parent's tone there; ring as wide on the right as on the left; moss laid out
  spot by spot off the front view, bark relief showing through; hollows between the roots further in.
  Not done: the overlap of the two left limbs. The top view has the outer limb in front of the inner one, and depth is read off it.
- **Round 5**, 1,876 triangles, $0.49, 16 to fix, 3 nits. Fix: a zigzag edge where the front limbs leave the trunk, lines stop at it; the same
  step over the roots; the crotch pinched to a point; a bare patch under the knot, its streaks against the twist; the knot from the right a
  black plate with no far rim; its ring without an edge low down; twigs with dark pointed feet; one laid across its limb; the right
  fork butted on; a smear where the low left branch leaves; moss in the crotch flat; moss on the left two blobs; on the roots a
  flat patch over root and hollow alike; limbs' lines short dashes; roots straight cones, one blunt; the back limb a straight bar.
  Nits: two twigs without a fork at their end; sawtooth on a few lines; the knot's opening not pointed at its top.
  **Done for round 6:** the seams had one cause: the main limbs' turn was counted from each corner's slanted place and not from the trunk's
  ring, and the roots' strands stood off by the trunk's own turn there; both now meet the trunk's lines. A twig's foot, inside its parent, counted as
  shaded: it takes the parent's light now, which was the dark foot. Strands run across the crotch from the left limbs into the right ones;
  fibres turn with the strands; knot rim further out on the left, its opening pointed; the right side limb leaves in line with its
  parent; a mound of moss as a mesh of its own in the crotch; moss on the roots' backs in tongues; roots with a knuckle, a drop and a turned tip;
  the back limb bent twice; the low left branch's first piece longer (it folded against its slanted hole: that was the smear); the two
  twigs fork.
- **Round 6, the last**, 1,890 triangles, $0.39, 17 to fix, 3 nits. Fix: no strand crosses in front of the left limb, the crotch is a V with chevrons;
  the two left limbs overlap the other way; the right fork's joint, bark stops there; the middle limb's foot a blank funnel; twig
  feet show as small blocks; crotch moss too large; all moss a stain with specks, no lobed clumps; moss on the right roots breaks at edges;
  webs between the roots; two blunt root tips; lines squeezed at the trunk's edges; strands without volume; knot rim too high at its top; the hollow
  flat, no lit wall; the middle limb too thick above the crotch; a corner under the right limb; a sawtooth on one groove. Nits: moss down
  the left too narrow; twig ends straight needles; the hollow not warm.
  After the round, at no cost in triangles: both root tips pointed; the rim's top lower, its wall on the right seen from the front, the hollow
  warmer; the middle limb about 8% thinner at its foot; the mound smaller, moss more solid; the crotch's strands run slanted. **No critic has seen that
  state**, only my own look.
- **Closed at the cap of 6: no clean round.** To fix, by round: 23, 21, 14, 14, 16, 17. Critics $2.51, all $18.53 to the end of round 6.
  `PIECE bare-tree-hand tris 1890 5.936 x 3.900 x 6.500 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left:** the drawing's strand that crosses in front of the left limb is paint only, the four limbs part side by side; the outer left limb stands
  in front of the inner one, as in the top view, the front view has it the other way; bark fades out for a short way at the thick forks; feet
  of some thin twigs show an edge close up; twig ends are plain cones; flat webs between the roots; moss has no leafy outline; lines crowd at
  the trunk's left and right outline; one groove under the left limb has a stepped edge close up. The strands' volume and rounder forks need more
  triangles, not more rounds.
- **Checked on the exported glb:** 1,890 triangles, x +-2.97, y 0 to 6.5, z +-1.95, one mesh, one material, one image, no emissive map. The shipped one: 588
  triangles.
- **Numbers that move:** none by intent, the box's middle is at 0 and the height is 6.5. But the shipped glb as it lies in `old/wild` measures 5.02 x 3.35, not
  the brief's 5.7 x 4, and is not centred; the new crown is so 18% wider than that file. The trunk stands 0.13 left and 0.15 in front of the box's middle.
- **Images:** `/tmp/parasite-review/wild-bare-tree/final/` (`SHIPPED-left-new-right-iso.png`, `-game.png`, `CLOSE-below-knot.png` with the view from straight
  below, every sheet of the final state). `wild/bare-tree-review.blend` holds old and new. No `make`, no game check.
- **For the shared files**, all in `bare-tree.py` and `bare-tree_sheet.py`: `Tree.hole` and `Tree.tube` (a branch grown out of a face of its parent), `Tree.mend`
  (a face its strip squeezes gets a chart of its own), `raster` (carries any number per corner to the texels) and the pooled `main`. For other
  trees: a corner buried in the parent has no sky, so shade there has to be taken from the parent or the twig's foot turns black.
