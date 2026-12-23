# `pine`: kit `wild`, the wind-shaped Scots pine (worker `w-pine`)

- **Ceiling:** 2,400 tris, 6 rounds. Box 5.4 x 3.3, 9.5 high; the trunk's foot within 0.6 of the box's middle.
- **Files (store):** `wild/kit/pine.py` (mesh), `pine_shapes.py` (the needle shells' outlines, read by mesh and paint), `pine_sheet.py` (paint,
  `draft` for a quick look), `pine_views.json`, `_pine-uv.json`, `_pine-pack.json`; `textures-src/wild/Unused/pine.png`, 1024 px. No tracked
  file but this log.
- **Read off the ref:** 72.8 px a unit in all views; front and side level, the box's middle at px 583 and 979, the ground at 858; the top view's middle
  at 1320, 481; the first drawing is az 30, el 10. In the side view the foot stands 0.82 off the middle; the rule allows 0.6, so the lower trunk is
  moved back by 0.27 (in `agreed`).
- **How it is built:** every limb grows out of a hole in its parent's skin: the parent gets a ring on both sides of the place, one or two of its sides are
  left out, and the limb's first ring is sewn to that edge. No buried feet, no caps; only the 12 thin twigs stand inside their limb. Ten pads:
  one to three lit shells bent over a dome, one or two dark ones close under them whose teeth look out below.
- **How it is painted:** a shell on its own flat drawing, fans of tufts with uneven teeth, ring over ring towards the middle, each with its shadow. Bark
  in the limb's own frame: columns of long plates with ragged lower ends; each column turns from grey to orange at a height of its
  own, neighbours high and low in turn, with grey scraps above that. The orange itself is painted by the point on the tree, so it goes on over the joints.
- **Own look, before round 1:** 2,834 triangles at first; the dark shells floated under the lit ones; plates as noisy cells looked like coastlines
  (now columns); fans like pleated paper (uneven teeth, wavering streaks); raised tufts like horns (a third of the size); a hard line across
  the trunk where the plates' length changed. Levels measured in both halves of the front view: needles 65 85 62 against 51 67 49 in the
  middle, 84 111 87 against 89 115 88 at the top; orange 138 81 42 against 134 79 41; grey 88 73 65 against 87 74 65.
- **Round 1**, 2,388 triangles, $0.36, 17 to fix, 4 nits. Fix: blank patches round the two upper stubs; bark stops at the main fork, and at its
  back; the orange ends at one height at the back and at the right; middle of the trunk too yellow; grey bark like planed boards; raised tufts
  as loose slivers; dark shells as flat panels; needles like a succulent's rosette; side pads cut into the main ones along straight lines; right
  rim of the crown straight; stubs plain wedges with a smear; low stub on a grey shard; two back limbs straight poles; S-bend too weak;
  the branch to the upper right pad starts on top of the big pad. Nits: middle stub too high; upper left limb too high; few twigs; lowest right
  pad narrow.
  **Done for round 2:** a limb wears its parent's bark where it comes out of it (its place on the parent is found from the parent's rings), with a ragged
  border and a fold line; a stub's foot is the trunk's own bark with rings round it; plates a third shorter, more ragged, wider cracks; orange
  scraps on the grey and grey ones on the orange, each with its own height; redder middle; needles in some 100 small sprays of one size, scattered,
  instead of rows of fans; side pads tucked under the main pad's rim; tufts as closed teeth, lit all round; dark shells of the two largest pads
  with twice the points; three splinters with split lines; back limbs with bends; S-bend stronger; the upper right branch goes round the
  back of the big pad; all four nits but the twigs.
- **Round 2**, 2,398 triangles, $0.34, 14 to fix, 4 nits. Fix: hard edges and stopped lines at the main fork's joints; orange and grey part along one
  level line; an orange sliver under the low stub; that stub without a knot; stubs' ends like an open beak; the raised tufts are paper flaps;
  no fine twigs under the pads; branch to the far right pad like a post; lowest left branch joins too low; a twig through the centre pad;
  needles like fur with stray blades in the middle; the pads' lower tier a flat dark band; the top pad too narrow from the side; orange bark
  like planed wood. Nits: right tips a plain wedge; pads close together from above; centre pad hides its branch; a level line at the foot.
  **Done for round 3:** a limb's first ring wears its parent's normals, and all bark is read off the rings, not off the mesh's corners; one plate length
  all the way up (the change of it drew the level line); no grey-orange mix under 2.35; the low stub moved on to the trunk's face; blunt stubs;
  no raised tufts: a crest and a hollow for every lobe of the large shells, twice the points on four dark ones, five straight sprigs; needles in
  tiers of long sprays that all point outwards, light tips, dark feet; dark shells as light as the lit ones along their rim; curling scales and
  flecks on the orange instead of long cracks; top pad a sixth deeper; both branches moved.
- **Round 3**, 2,396 triangles, $0.36, 12 to fix, 8 nits. Fix: pads like tents with one point; the top pad falls into two; open slits between upper and
  lower shells; needles drawn out into streaks on the steep rims; the lower right limb ends on top of its pad; a seam above the fork; the right limb's
  and the centre branch's foot; smeared bark on the lower left limb; long grey strips on the upper trunk; the orange still ends level in front; stubs like
  sawn planks; sharp elbows in the lower left limb. Nits: stubs too flat, two small pads out of place, twigs, scales like a stamp, dark patches at
  the foot, flare too sudden, a sliver of twig.
  **Done for round 4:** domes flatter on top and steeper at the rim; the dark shells follow the curve of the lit one they lie under, one each; the left part
  of the top pad raised; shorter, wider sprays in the two outer rows; the limb goes in under its pad from behind; a branch as thick as half its parent
  or less takes one side of it, not two, so the joints aren't webbed; parent's and child's bark fade into each other; no grey above 6.45 up; whole
  columns keep orange or grey longer than their neighbours; stubs tapered, paler, steeper; softer bends; the nits, but for the twigs.
- **Round 4**, 2,382 triangles, $0.37, 12 to fix, 5 nits. Fix: the orange runs too low and ends in thin outlines round a grey plate; the same as loose slivers
  over the foot; a hard dark band on the foot's left face; the top pad still two domes; the pads' lower edge one straight cut; needles break into shards on
  the steep fronts; the biggest pad ends in a straight line from above; hard joins between two shells; two limbs bent like pipe; the branch behind the
  fork ends blunt; the right limb's first stretch bare; stubs too straight and thick. Nits: top limb straight, bark in the crown too clean, the
  foot flares to one side, the trunk's outline smooth, the top pad narrow from the side.
  **Done for round 5:** every bark column turns from grey to orange at a height of its own, neighbours high and low in turn, no orange scraps on the
  grey; plates at the foot run on into the ground; the top pad's left part raised and moved in, the big one deeper; every lobe hangs its own way,
  notches cut deeper; the dark shells' cells larger; softer bends in the two limbs, the third runs out to a point; flakes gather in the forks, and a limb's bark
  goes on backwards into its joint; thinner stubs with uneven splinters; the top limb in two waves, its twigs spread; an even foot.
- **Round 5**, 2,398 triangles, $0.41, 10 to fix, 5 nits. Fix: pads lit only in their upper half, a band of dark splinters below; the top pad's lower edge straight,
  the upper left pad's end a blunt double corner; the rearmost pad cut off flat; the crown a rectangle from above and the main pad round, not wide; the branches of the
  two rear pads lie across their needles; a twig ends in the air at the right; stubs like thorns; a stamped collar at the upper stub; the orange still ends
  at nearly one height; the bark marks are hooks and ticks, not long flakes. Nits: pads as rosettes, a grey patch too big, elbows, no gap in the low
  right pad, the foot's plates smooth.
  **Done for round 6:** dark shells smaller and no lower than the lit one's rim; normals turned further up, rims painted lighter than the middles; a lobe at each
  end of a pad runs to one point, the others of the middle and large shells have three; the top pad one long shell (3.3 x 2.1) over two low ones; the rear pad turned so
  that a point faces back; limbs and twigs go in under their rims; stubs snapped, two splinters and a notch; grey scraps end short of a stub; a plate's colour goes by the
  height of its own middle (by the texel's it came out striped), all of it higher on the trunk's left; long lens-shaped flakes along the limb instead of the hooks,
  most in the shade and at the forks; the riser an S.
- **Round 6 (the cap)**, 2,384 triangles, $0.52, 14 to fix, 4 nits. No round was clean. Fix: stubs even planks with the same V notch; no collar round their roots, worst on the
  low left one; two thorns by the upper left limb's elbow; twigs straight, not forked; the large right and lower right pads too thin; the rear pad under the top limb too wide and
  flat; the pads' upper outline a smooth arc with a blade at each end; plain dark triangles under the rims; rims cut straight through the needles; pads as rosettes; bark doesn't
  flow through the fork; the branch behind it breaks at its elbow; too many dark slashes; the orange ends in strips, not flakes. Nits: the foot's
  plates, the lowest left pad too far right, the branch behind the fork hidden, no wood through the lower right pad.

## After round 6: one more pass, seen by no critic
Stubs taper and split in three, each its own way; the dark layer under the large right, the lower right and the top pad lower again; the rear pad narrower and deeper; the end
lobes shorter; the branch behind the fork runs straighter; about half the dark slashes, thinner; a thicker riser; the lowest left pad 0.09 to the left. Two pads moved, so that the foot stays
within 0.6 of the box's middle on each axis (0.59 and 0.57; 0.82 across the corner).

`PIECE pine-hand tris 2386 5.363 x 3.174 x 9.500 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
Exported to `wild/pine-hand.glb` (one mesh, one material, one image), `wild/pine-review.blend`. $17.40 up to round 6, the last pass not counted.

**Left, and why.** The outline: 2,386 triangles over 15 lit shells and 11 dark ones, wood included, give two or three points a lobe, so the pads' top line stays smoother than the drawing's and a rim cuts through painted
needles; an alpha cut-out or a higher ceiling would mend it, nothing else will. The rosettes: every shell is one drawing round one node. The collars at the stubs, the forked twigs, the
bark's flow through the fork and the strips of orange are only partly mended. Needles, median green: 73 against the ref's
85 at the front, 99 against 80 from above.
**Off the ref on purpose:** the views disagree with each other; front leads, so the pads' right ends stand nearly in one line from above. The low left stub points left, as in front.
**Worth merging:** limbs grown out of a hole in the parent's skin (`Tree.limb`), bark read off a limb's rings and carried over a joint (`frame`, `bark`), columns of long plates (`plates`).
