# `street-tree`: the CITY kit, downtown's young street tree (worker `w-street-tree`)

- **Ceiling:** 2,800 tris, 3,400 since before round 1 (the controller), for rounder clumps and single leaves.
- **Files (store):** `city/kit/street-tree.py` (mesh), `street-tree_sheet.py` (painter), `street-tree_views.json`, `_street-tree-uv.json`,
  `_street-tree-pack.json` (the packing's outcome); `textures-src/city/Unused/street-tree.png`, 1024 px.
- **Read off the ref:** front and side view 148.5 px a unit from straight ahead; trunk at x -0.057, stake at (0.126, -0.057), 2.18 high, tie at
  1.84 to 1.915, first fork at 2.45. The first view solves at az 42, el 26.7, 141.8 px a unit, with the tree 5% taller for its grate.
  Unprojected to a plan it gives the grate: hole 0.43 in radius, 36 slots from 0.52 to a square of half width 0.82.
- **Tried for the crown, before round 1:** (1) five leaves from one point over a dark skirt cut into points: stars over bats' wings; (2) three
  whorls a clump, each one closed shell with a toothed edge: 10 tris a leaf, but paper umbrellas from the front; (3) single folded
  leaves laid like shingles on a dome round each clump's axis, rows of 4, 6 and 5: reads as the ref. Kept.
  The midrib point the controller agreed to is not in it: the dome gives the roundness, and the triangles went into leaves and teeth.
- **Round 1**, 3,346 triangles, $0.60, 19 to fix, 10 nits. Fix: limbs end as cut prisms on the trunk (three places); leaves without a
  heart's foot and teeth; leaves a quarter too large and too few; crown pulls in too early below; a notch in the side view; holes into the
  crown; top a single leaf edge-on; bare stem under the top; side clumps edge-on; middle of the front clump open, a leaf through its neighbour;
  the same from above; green chips; branching heavy and simple; two twigs end bare; side of the grate dark; its edge wear blurred.
  Nits: grate corners, slot depth, stones all alike, rim stepped, trunk's foot, stake's bevel, tie flat, bark flakes long, too little
  dark between the clumps from above.
  **Done for round 2:** a dark painted dome inside every clump instead of the third row of leaves; hearts' feet, leaves an eighth smaller, five on top;
  a 14th clump; the lower clumps further out and down; two small leaves at the top; limbs rise inside the trunk and leave it at a slant, lit as it is,
  thinner, three twigs more; all leaves of a row lean the same way round, so none cuts its neighbour; clumps lean towards the front or the
  back by turns; grate edge, slots, stones, foot, bevel, tie and flakes painted or cut anew. Fine teeth: not to be had at 8 to 10 corners a leaf.
- **Round 2**, 3,306 triangles, $0.47, 14 to fix, 8 nits. Fix: holes in the clumps' middles; limbs end blunt inside the crown (three
  places); twig stuck on; lowest limbs kink at the fork; bark not carried across the joints; crown too open; side outline juts out at the
  upper third; leaves angular; top leaves fuse into one flat star; the step from the bright row to the next too hard; outer leaves edge-on;
  soil gravelly; grate's wear in dashes, corners sharp. Nits: grate's face too clean, stake's and trunk's foot, wood heavy, bark flakes
  small and hard, tie flat, no stalks on the clumps, a green scrap.
  **Done for round 3:** the leaf's curved, toothed outline is painted inside a plainer cut one, the rest dark as a shadow under its edge;
  leaves longer and narrower, tips bent down (the same triangles split another way); every leaf turned about its midrib like a louvre, so
  that those at the crown's sides show a face; a green stalk in the middle of each clump; eight dark domes round the trunk; second row
  lighter; front clump drawn in, lower ones out; limbs curve out of the trunk, taper more, plain bark on both sides of a joint;
  soil, edge wear, corners, grate's face, tie, bark painted or cut anew. Paid for by one corner less on each second-row leaf.
- **Round 3**, 3,370 triangles, $0.60, 16 to fix, 5 nits. Fix: crown pinched under the top clump; lowest right clump too far out and too bright;
  a clump over the grate's corner; dark margin round the painted leaf; leaves narrow, no side lobes; stiff thorns for stalks; clumps copies
  of one another; edge-on strips in the side view; leaves through leaves; blunt limb ends; a hard line across a limb; bark blank at the
  forks; soil a mosaic; grate speckled; its side paler than its top; shadows on its underside. Nits: slots seen in two notches from
  above, a line where the lowest limbs join, lower left limb bare, screw holes flat, stake's grain dark at its top.
  **Done for round 4:** leaf cut anew with a waist before the tip, so side lobes stand in the outline, painted right up to its edge;
  every clump has its own number of leaves, size and seed, the seed picked by a trial of 150 each for least leaves edge-on from six sides,
  least crossings, nothing over the corners; thin bent stalks on five clumps, a low bud in the rest; three low clumps in shaded tones;
  eleven filling domes; lowest right clump in; limbs thinner, their last stretch lit as a rod; bark flakes through the forks; loose
  clods in earth; plain iron with a thin worn edge, sunk screw holes. Two lines to `agreed`: the grate's side (the drawings differ, the
  first leads) and its underside (never seen).
- **Round 4**, 3,364 triangles, $0.61, 15 to fix, 5 nits. Fix: second-row leaves cut square at the foot; dark chips at leaf corners; crown too wide
  at the bottom of the side view; clumps seen from the side as flat plates; top clump tilted; limbs and trunk end blunt; limb bases as
  flaps on the bark; trunk too thick above the fork; lowest limbs don't fork; inner domes with straight edges, cutting over the trunk;
  clumps open in the middle; bright leaves deep inside; grate's wear blocky; clods too far apart. Nits: trunk's foot, ring line and pits on
  the grate, long drips in the bark, a sliver.
  **Done for round 5:** second-row leaves run to a point at the foot; no painted teeth or margin, a light rim along the cut itself; tips bent down by
  0.4 of the length; the top row's feet cross over the clump's middle; top clump nearly upright; low clumps drawn in; domes inside painted dark to their
  middle, undersides dark, moved off trunk and limbs; trunk thinner above the fork; one ring more in each lowest limb's foot, lit as
  the trunk there; their twigs start lower; wear, clods, pits, ring line and bark painted anew.
- **Round 5**, 3,352 triangles, $0.57, 14 to fix, 4 nits. Fix: a limb through a leaf's face; a twig stabbed into a leaf; twigs that end bare; steps where twigs
  leave the limbs; right limb's base a wedge on the trunk; big second-row leaves blunt; top a single spike; front clump bulges in the side
  view; the domes' painting repeats from below; a filling dome shows as a pleated cone from above; a bare dark patch in the back;
  edge-on spikes under the crown; stalks crumpled; no trunk to be seen under the top clump. Nits: a hole beside the trunk, trunk's foot,
  soil too tight, tie a slab.
  **Done for round 6:** the trial of seeds counts wood as well, and shifts each filling dome until none cuts a limb; stalks gone, and
  for their triangles two more leaves at the top and five on the back; domes flatter; second-row leaves with a deeper waist; front clump in;
  twig ends thinner; no painted side shade or flakes on the trunk where limbs leave it; clods a little apart.
- **Round 6**, 3,370 triangles, $0.48, 13 to fix, 7 nits; the cap. Fix: twigs that look cut off; the trunk not read as one stem up to the top clump;
  scraps of leaves through leaves in the middle of clumps; a leaf cut by a dome below the top clump; leaves angular; leaves wide and flat in the
  side view; its outline a ball with a cap; gaps between clumps in the front view; plan square, two clumps over the corners; too
  little mid green; the domes' painting repeats from below; trunk's foot; bark plain round the fork.
  **After it, seen by me only, not by the critic:** the two clumps drawn in, all four screw holes free; domes a step lighter; leaf rims
  fainter; band at the trunk's foot smaller; rings and floors in the screw holes.
- **End: at the cap, NOT at two clean rounds.** 19, 14, 16, 15, 14, 13 to fix; critic $3.33 in all. `PIECE city-street-tree tris 3370
  2.000 x 2.000 x 4.930 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`. Glb read back: same triangles and box, one material, one 1024 px sheet.
- **Left, and why:** leaves angular, clumps apart, little mid green: some 160 leaves at 12 or 16 triangles are the budget; more or rounder leaves need
  more. Side outline: the clumps follow the front view, the drawings differ. Repeats from below: one painting for all domes, and the game looks from
  above. Scraps and the cut leaf: leaves and domes do cross. Bark at the fork: flakes there were a fault in rounds 2, 4 and 5, plain bark in 3 and 6.
  Soil went the same way (3, 4 and 5).
- **For the shared files, if wanted:** `packed` (charts and shared rectangles through one search); `leaf`, `core` (a closed leaf from an outline, a dark dome
  that fills a clump); `street-tree_seeds.py` (trial of seeds against edge-on leaves and crossings).
