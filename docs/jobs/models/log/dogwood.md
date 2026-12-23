# `dogwood`: kit `wild`, a wild red-stemmed dogwood (worker `w-dogwood`)

- **Ceiling:** 1,500 tris, 1,900 from round 2 on (the controller), 6 rounds. Box 1.9 x 1.6 x 1.55.
- **Files (store):** `wild/kit/dogwood.py` (mesh), `dogwood_sheet.py` (paint), `dogwood_views.json`, `_dogwood-uv.json`, `_dogwood-pack.json`;
  `textures-src/wild/Unused/dogwood.png`, 1024 px. No tracked file but this log.
- **Read off the ref:** front and side view 223 px a unit from about 2 degrees up, the foot at px 545, 676 and 916, 676; top view 204 px a unit, the foot at
  1325, 519. The side view is 1.31 deep, the top view 1.75: the model takes the brief's 1.6 (in `agreed`).
- **How it is built:** six canes from one foot, three-sided tubes along points traced off the front view (x, z) and the top view (y), each ending in a point
  inside its clump's node; nine forks that start inside a cane; seven short twigs up to a dark leaf. Fifteen clumps (one low at the back), each a rosette in
  three tiers: two or three small light leaves, four domed ones arching out, three or four dark ones below. A leaf is one closed skin, 8, 10 or 12 triangles, its
  underside a fan from the foot. Six outlines, shared by all copies.
- **How it is painted:** a leaf on its flat drawing (midrib, three side veins a side, shade at the foot and along the flanks), seven tones; bark by how far along
  and how far round a cane.
- **Own look, before round 1:** leaves wound inside out; blunt kites, too few of them; bark rings like bamboo; the foot open from above; twigs pierced the dark
  leaves; an empty V in the side view; a clump's leaves ran together into one star (the short ones a tone lighter now, the long ones darker).

## Round 1: 13 to fix, 5 nits, $0.39, 1,486 tris

- Leaves straight kites with long points: round-bellied now, a belly, a tooth and a notch a side, short tip, 12 triangles each (the raise of the ceiling).
- Black slits to the middle of a clump: the bellies close them. Leaves that point away ended square: they bend less.
- Feet cut off and apart, a stub between them: one tight row, no stub. Canes in the middle a bundle: `F` forks off the left russet's cane, `UM` off the
  tall one, as the front view draws it.
- No forks under the clumps, twigs like thorns that end in the air: a twig runs into the midrib of a dark leaf now; no dark leaf hangs before the cane.
- Side view a V, high clumps all at the back (the controller saw it too): depth no longer follows height; a low clump behind `F`, `R` moved back.
- Canes with a flat step or a hook: they rise all the way. Upper left clump 45 px too far right; the two largest clumps ran together from above: set apart.
- Nits: clump tops 2 to 5% too high; green leaves under the russet ones to the left; veins longer, out of the midrib; bark in broad planes; pale chip below.
- Found on the way: leaves of a clump cut through each other (`crossings` in the build lists them): storeys further apart, dark tier lower. The leaves at the back
  bent so little that their cupped sides sank through the underside: the cup follows the bend.

## Round 2: 15 to fix, 3 nits, $0.51, 1,898 tris

- Clumps sparse, narrow, one flat maple leaf from above, the same star six times: three tiers now. Two or three small light leaves stand up in the middle, four
  arch out round them (their top domed over a point of its own), three or four longer dark ones below reach past those. Each clump turned its own way.
- Leaves edge-on as blades, tips cut square: the domed ones show a face from every side; new outlines, shoulders further back from the tip.
- Side view: a hole in the right half, the left piled up: `L` and `B` moved back, `UL` forward, `M` and `UR` apart.
- Canes that hug each other or run as one straight pole: `MR` forks off the outer right cane, `UL` off the outer left one, both as the front view draws it;
  two more bends in the right one; the low back clump has a cane of its own. Forks leave their cane at a narrower angle.
- Foot a flat row, half as deep as drawn: a round bunch of seven feet.
- Forks under the low left clumps, twigs like needles: thicker twigs, their point past the leaf they carry.
- Nits: side veins half as strong, uneven, curved; bark in broad light and dark patches, ticks fainter; forks start wider.

## Round 3: 13 to fix, 3 nits, $0.48, 1,896 tris

- Cane ends and twigs come through leaves or stop short of a clump's middle; the clumps all turned one way, a dark leaf upwards on each: one cause, the dark tier
  took no notice of its cane. Now it stands either side of where the cane comes in, in the gaps of the middle tier, so every clump is turned its own way.
  The last points of the flat canes (`L`, `R`) moved under their node. Six twigs instead of twelve, ending inside their leaf.
- Hub open from above: feet nearer together, wider at the ground.
- Crown leaves edge-on, clumps 11 to 14% narrow: the small ones stand up in a V, the middle ones longer; the upright leans less.
- Dark leaves plain kites: broader outlines of their own with a tooth. Green ones under the russet clumps to the front.
- A leaf that ended on the tall cane; a red dash on a leaf (a twig's point): both gone with the above.
- Nits: `L`'s branch climbs in three pieces; the back cane hides behind the front one; knuckles painted at every bend.

## Round 4: 14 to fix, 4 nits, $0.50, 1,896 tris

- From the front the clumps read as flat propellers, one crown leaf as a stub: the upright leans further to the front (the game's camera stands there), the middle
  leaves arch steeper with more cup, two crown leaves fan out behind and one falls to the front, as the ref draws every clump.
- Dark leaves cut square seen from above, too few: they hang less steeply, shoulders further back; four on the four large clumps.
- A dark leaf of the big right clump over the small one beside it: moved apart, both nearer their drawn place.
- Painted rings read as bamboo (my knuckles of round 3): gone, a soft paler patch on each bend instead.
- `UL` fed by a long branch across an open gap: it leaves the russet clump's cane now, behind it. A twig for the big right clump.
- Green wedge in the right russet clump from above: its green leaf hangs to the front only, two russet dark ones above it.
- Front row in a straight line, two back clumps in line, the side view jammed at the lower left: the front row stands in an arc, `B` and `UM` apart.
- Hub: feet nearer together and darker at the ground. Twigs meet their leaf nearer its foot.
- Off the critic on purpose: the thin cane right of the middle passes before the thick one, because its clump stands at the front (in `agreed`).
- Nits: `F` and `UL` moved; a darker russet tier; crisper side veins, less streaking. Left: canes that meet at the ground (the hub must be closed).

## Round 5: 12 to fix, 5 nits, $0.39, 1,898 tris

- Clumps 26 to 44% too tall, a dark leaf hanging from each like a spear, one over the left cane, one over a neighbour: a dark leaf that hangs to the front is up to
  30% shorter; the large right clump opens to the other side.
- Forks missing under five clumps, too tight under the tall one: twigs for the two low left ones and `UM`, further out along the leaf they carry.
- The two left canes weave through each other from the side: their depths set apart.
- The low back clump on a lone bare cane: it forks off the middle cane. The level branch to the far left clump: it leaves lower and climbs.
- A crown leaf melts into the one below it: the middle tier is in the shade over two thirds of its length, and never in the lightest tone.
- Canes go through a leaf short of the hub: the dark leaves stand further aside of their cane.
- Feet one block: spread to the drawn width, no flare.
- Nits: tall clump at its drawn place; right russet clump's lowest leaf russet, the green one to its left; `UM` and `B`, `F` and `LL2` further apart.
  Left: leaves are flat plates from straight beside, canes straight between their bends (no triangles for either).

## Round 6: 11 to fix, 5 nits, $0.50, 1,900 tris

Done after it, in the final state, which no critic has seen:
- The same star on every large clump from above: the small top leaves of three of the four turn a way of their own.
- Front top leaf too short: 18% longer. Side leaves straight spikes: the middle tier bends a little more (needs another bend, see below).
- Rod to the low back clump: two bends in it. Blunt ends at the forks: a fork starts thinner, inside its cane.
- Nit: the large right clump hung too low: one dark leaf fewer.
- Tried and taken out: a dark floor between the feet to close the hub (it showed as a black wedge from the front and from above).

## End

- 6 rounds, faults to fix 13, 15, 13, 14, 12, 11, **none clean**; critics $2.77, all in all $13.07 to the end of round 6.
  `PIECE dogwood-hand tris 1896 1.900 x 1.600 x 1.550 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left, and why:**
  - Leaves are flat between two bends: from straight beside they turn into thin blades with gaps between the tiers. A rounder leaf costs about 4 triangles more,
    some 400 for the bush; 4 are left.
  - The hub is open from above: the feet stand in a row about 0.2 wide. Feet closer together ran into one block from the front (round 5).
  - The foot is shallower from the side than drawn, and the two left canes still touch there.
  - Forks under the low left, far left, `UM` and large right clumps hardly show from the front; the thin second cane to the low left clump is not built.
  - From below some canes end short of the middle of their clump (far left, far right), and a few twigs show as short thorns.
  - Side view: clumps heaped in one diagonal, two small ones alone at the lower right. Right russet clump about 12% too narrow.
- **Off the ref on purpose** (in `agreed`): the front view leads for outline, heights and canes, the top view for the spread, as they disagree clump by clump; a
  fifteenth clump low at the back; no ink line round leaves; one or two big teeth a side; `MR`'s thin cane passes before the thick one.
- **Checked on the exported glb:** 1,896 triangles, 2,480 vertices, x -0.95 to 0.95, height 0 to 1.55, z -0.80 to 0.80; the foot 0.07 and 0.06 off the
  box's middle. One mesh, one material, one image, no emissive map. No `make`, no game check.
- **For the merge:** nothing changed in shared files. General, all in `dogwood.py`: `leaf` (a closed skin whose two sides share only the outline),
  `crossings` (lists leaves that run through each other), charts shared by all copies of an outline.
- **Images:** `/tmp/parasite-review/wild-dogwood/final/` (`SHIPPED-left-new-right-game.png` and `-iso.png`, `BELOW.png`, every sheet of the final state);
  round 6's own in `06/`. `wild/dogwood-review.blend` holds old and new.
