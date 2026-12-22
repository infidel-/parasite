# `bush-bramble`: kit `wild`, the low sprawling bramble (worker `w-bush-bramble`)

- **Files (store):** `wild/kit/bush-bramble.py` (mesh), `bush-bramble_sheet.py` (paint), `bush-bramble_views.json`, `_bush-bramble-uv.json`;
  `textures-src/wild/Unused/bush-bramble.png`, 1024 px.
- **Read off the ref:** the top view is 185 px a unit across and 178 along (it draws the depth 4% short of the box), the crown at px 1147, 258;
  front and side views 232 px a unit; the view from above the front solves at el 24. The four views don't show the same plant: the
  top view is followed cane by cane, the others for height and character (in `agreed`).
- **How it is built:** 18 canes from the crown and 15 branches, each a line of top-view pixels with a height at each point, run through a
  smooth curve and cut into straight pieces where it bends most; three-sided tubes, a flat side up. 44 leaf clusters, 112 leaves:
  closed roofs over the midrib of six, five or four corners (8, 6, 4 triangles, upper and lower side each with a face). Thorns
  are tetrahedra (4). The mesh module gives the canes whatever the rest leaves of `LIMIT` 1,990.
- **How it is painted:** each cane has a strip of its own, painted in its own frame (along, across, up), so bark runs along it and olive lies on
  top; four paintings of a leaf's upper side and two of the lower, smaller ones for the third leaf, all shared by the placed copies.
- **Own look, before round 1:** canes inside out; olive and leaves a tenth too bright (now measured against the ref); leaves ivy-like, as
  their bases overlapped; needle tips; a hole in the middle of the crown.
- **Round 1**, 1,988 triangles, $0.52, 12 to fix, 7 nits. Fix: crown half as wide as drawn; a low cane's foot off the crown; branches start as
  cut-off sticks; tight bends one hard corner; hanging canes dead straight; canes at the back end in mid-air; canes turn green too
  early; undersides a dark band; leaf undersides grey; clusters merge at the base; smallest leaf a stub; thorns too few. Nits:
  thorns pale; stalks end in a hairline; a cluster without stalk; a short cane missing; two loops not closed; tips bent.
  **Done for round 2:** a low stump between feet that stand wider; branches start inside the parent, slanted and thinner; rings placed
  by how much a piece turns, not only by how far it is off; hanging canes swing out at the foot; `B`, `D`, `H`, `J`, `K`, `A` come down at the
  back; colours; leaves of a cluster at least 74 degrees apart; thorns 46 to 54, the rest into `agreed` (the brief wants them sparse).
- **Round 2**, 1,988 triangles, $0.58, 19 to fix, 5 nits. Fix: the stump shows as a hub; base narrow; one arch and two front canes
  fold in a corner; hanging canes straight; five loops of the top view not closed, a branch missing; a branch's cut end shows;
  colour jumps at joints; canes two-toned round the tube; three canes turn green at the wrong place; dark and light leaves
  mixed in a cluster; leaves kites; small leaves without a point; leaves edge-on from the side; one hidden by its cane. Nits:
  jagged collar, thin at the crown, hatching on the leaves.
  **Done for round 3:** the tube stands with an edge up, so a bend seen end-on is no flat cut and the bark shades round; canes `C`, `E`,
  `L`, `Q`, `W`, `X` end inside the cane the ref joins them to, new branch `QB`; bark turns green along the cane, at a place read off the ref for
  each (`GREEN`), a branch starts in its parent's colour; stump low, canes thicker at the foot, four in the middle; a cluster has one hue, yellow
  green at the tips; leaves widest at a quarter, lighter rim, no hatching; clusters are shallow cups (tried first: all leaves in one plane
  leaning outwards, which showed the back ones edge-on).
- **Round 3**, 1,988 triangles, $0.45, 13 to fix, 5 nits. Fix: three canes green too early, two branches red too long; a branch lies across a
  leaf; hue of four clusters; the front cane one straight pole; nothing on the floor at the back; ends of two loops stick out of the
  cane they run into; foot of the crown ragged; the single leaf in the top loop missing; the cluster on the drooping tip without
  a stalk. Nits: far left hook square; canes a little thin; crown nearly black; one long bend in a single corner; thorns at stalks.
  **Done for round 4:** `GREEN` again off the ref; deep green clusters listed one by one (`DEEP`); `P` stops at the leaf's point; `Z` and `B` drop first
  and run out along the floor; ends of loops thinner and sunk; feet nearer together, stump under them; the leaf and the stalk added; canes
  7% thicker half way; crown lighter; thorns keep 0.06 clear of stalks and branches. Not done: the long bend (no triangles left).
- **Round 4**, 1,990 triangles, $0.41, 11 to fix, 5 nits. Fix: leaves of a cluster still run together at the foot; thorns through leaves in
  three places; leaves over their own cane on the inner right one; the end cluster of the long right cane covers its tip; free
  ends needles; front cane a straight pole; three arches turn over in one corner; the front left cane folds beside the crown; canes
  cut through each other at the crown; side view empty near the floor. Nits: clusters edge-on; two canes' colours; an end-on bend that
  looks cut; thorns all alike.
  **Done for round 5:** leaves 88 degrees apart (80 for the third), a little narrower at the foot; thorns slide along their cane until 0.06 clear of
  leaves, stalks and branches, in three sizes, redder at the foot; free ends blunt; `Z` (front) and `C` (back) are low canes now, 0.3 up, which
  fills the side view and takes the pole away; a piece's turn weighs more when the rings are placed; colour turns over a longer
  stretch; clusters moved clear. The end-on bend is a bend, checked: every shell is closed. Not done: canes cutting through each
  other at the crown, as they do where eighteen meet.
- **Round 5, the last**, 1,990 triangles, $0.43, 13 to fix, 4 nits. Fix: some arches fold in one corner; hanging ends straight; tip of the
  front cane snaps back; free ends sawn off (round 4 asked for blunt ones); leaves too long and narrow; third leaf too large;
  clusters edge-on from the side; one cane green too early; a twig ends in the air; end of the small loop sticks out; a joint shows its
  cut; crown's roots cut through each other; one cluster turned the wrong way. Nits: a leaf over a bend, thorns large, a colour jump, three
  small leaves missing.
  **Worked on after the round, seen by me only, no critic since:** leaves 0.45 as wide as long instead of 0.37, and shorter,
  third leaf 0.6 as long, cups steeper; ends run out to a third of the cane's width; front tip in one soft bend; twig `P` runs in under the
  leaf; small loop `G` ends inside the arch, red to the end; loop ends sunk; cluster turned; thorns a fifth smaller; `N` olive from the
  start, `O` red for longer.
- **End:** 5 rounds, faults to fix 12, 19, 13, 11, 13, **none clean**; critics $2.39, all in all $10.95 to the end of round 5.
  `PIECE bush-bramble-hand tris 1988 2.859 x 2.843 x 1.000 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left, and why:** bends are corners seen close (29 triangles a cane on average is all there is); long hanging pieces are straight for
  the same reason; roots cut through each other in the crown; thorns about half as many as drawn; the short cane right of the crown and
  three single leaves are missing; clusters still thin in part from straight beside.
- **Checked on the exported glb:** 1,988 triangles, 3,031 vertices, x -1.437 to 1.422, height 0 to 1, z -1.421 to 1.422, furthest point 1.550 from
  the middle (limit 1.6). One material, no emissive map. No `make`, no game check.
- **For the merge:** `thin` (the best rings for a curve at a given price, by turn and distance) and the painter's own frames (a layout that hands
  each part over in local coordinates, so copies share one painting) are general; both live in this module now.
- **Images:** `/tmp/parasite-review/wild-bush-bramble/final/` (`COMPARE-shipped-left-new-right-game.png` and `-iso.png`, `BELOW.png`, every sheet of the
  final state); round 5's own in `05/`. `wild/bush-bramble-review.blend` holds old and new.
