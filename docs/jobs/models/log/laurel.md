# `laurel`: kit `wild`, the low wild laurel (worker `w-laurel`)

- **Ceiling:** 1,500 tris, 1,900 from round 2 on (the controller), 6 rounds. Box 2.2 x 1.9 x 1.1.
- **Files (store):** `wild/kit/laurel.py` (mesh), `laurel_shapes.py` (leaf outlines, read by mesh and paint), `laurel_sheet.py` (paint), `laurel_views.json`,
  `_laurel-uv.json`, `_laurel-pack.json`; `textures-src/wild/Unused/laurel.png`, 1024 px. No tracked file but this log.
- **Read off the ref:** top view 184 px a unit, the box's middle at px 1323.7, 498; front view 184 px a unit from about 6 degrees up, the foot at 570, 753; side
  view 176 px a unit (1.72 deep); the corner view solves roughly at az 12, el 15, 157 px a unit. The front view has the highest rosette left of the
  middle, the corner and top views right of it (in `agreed`).
- **How it is built:** eleven rosettes, each traced off the top view leaf by leaf: its middle, the tips of five to eight lit leaves and of one to seven shaded
  ones below; heights follow from how steeply the rosette leans. A leaf is one closed lens, top and underside sharing the outline (8 to 12 triangles),
  three outlines, 163 leaves. Dark leaves inside, rooted on the nearest limb. One trunk that forks low, nine limbs of 3 to 5 sides, five toes.
- **How it is painted:** a leaf once a tone, on its own drawing, worn by many; two small teeth a leaf in paint. Bark by way round and along, wound.
- **Own look, before round 1:** leaves too broad low down, like maple; lower leaves floating; rosettes too flat; poles straight from the ground; rows of
  small painted cuts looked stamped (two larger soft ones a leaf now); a lit leaf's tip dipped under the tier below.

## Round 1: 13 to fix, 2 nits, $0.41, 1,498 tris

- Holes between the rosettes, trunk open from above: 27 dark leaves inside instead of 17, one tier round the stem of the highest rosette.
- Limbs straight poles, square elbow, roots like shards: every limb bends twice and stays thick into the leaves; four broad toes; forks start along the parent.
- Yellow leaves off their hub, torn by the leaf below, slivers and a loose vein through the leaves: they start at the hub, and `apart` bends every two leaves
  that cross away from each other, tip up and tip down, until none does (27 pairs before, 0 after).
- Two equal peaks: the right one lower. The top leaning back, flicking up: hub 0.08 further to the front, less lean.
- Lower ring apart from its rosette: it starts on the stem just under the hub. Low left rosette 0.11 further out. The low one at the side less steep.
- Bark zigzags at bends, breaks at joints: half the winding, dark forks.
- Nits taken: shaded leaves sink to near black at the foot; yellow almost to the base.
- The controller's: leaves hung like a palm's. All rosettes flatter by a third.

## Round 2: 14 to fix, 4 nits, $0.33, 1,874 tris

- Back and right side end high above the ground: those rosettes stand 0.06 to 0.10 lower, seven low dark leaves behind and at the right.
- See-through from the front: six dark leaves hang behind the trunk. Trunk open from above: two more over it, two low in front.
- Top rosette tipped like a wing: nearly level, 0.06 lower. Its stem a needle: two rings more, a bend, thick to the hub.
- Leaf rear ends cut off flat: leaves that point away from the front arch half as much.
- Lower whorls beside their stem: they sit on it, 0.05 under the hub.
- Forks like sticks laid on: a fork's first ring is thin and lies on its parent's middle line. Foot 1.5 times too wide, slabs: trunks a quarter thinner, slim toes.
- Limbs straight: five and six bends in the two trunks. Bark in chevrons and stripes: short soft marks at half the contrast.
- Nits taken: shaded leaves rounder; yellow ones a fifth shorter, two on one rosette, none on another; outer rosettes a step darker; quieter midribs.
- Paid for with three-sided limbs at the back and plainer leaves on the outer rosettes.

## Round 3: 11 to fix, 3 nits, $0.44, 1,900 tris

- Top stem bare for half the plant: its middle tier hangs 0.1 lower, two leaves hang in front of it. Two whorls like stacked umbrellas: 0.022 apart, not 0.05.
- Holes at the left edge and between the front rosettes: a dark leaf each. Second rosette too high: 0.065 lower.
- A dark whorl beside its limb: every inner leaf's foot is moved onto the nearest limb's middle line (`rooted`), so none can hang in the air.
- Low limbs 1.7 times too thick, straight: a third thinner, rise, dip and rise. Trunks: a bend every 0.08 near the foot, swelling at the forks.
- Trunks meet in a hard seam, grain crumpled there: a dark cleft painted on both, quieter grain at the foot. Twig stuck on: it leaves along the limb.
- Toes: five, two to each side and one behind, no splinter in front. Slit under a hub: every other leaf starts a hair higher.
- Nits taken: painted teeth softer, none on yellow; yellow leaves where the ref has them. Left: half yellow leaves (one sheet place more).

## Round 4: 10 to fix, 4 nits, $0.43, 1,892 tris

- Leaves kites with long spikes: the outline's points moved towards the tip, a tenth broader, so ovals with a short tip. No triangle more.
- Still see-through, crown on a pole: the inner leaves are 1.28 times as broad and turned a little to the front; the crown's middle tier 0.1 higher; three
  more at the right edge.
- Trunks pushed through each other: one trunk now, the second grows out of it 0.04 up. Low limbs an even arch, no V, twig beside them no longer crosses.
- Holes in the hubs: leaves start a little past the hub. A leaf through another near the hub: the lower tier nearly unarched, `apart` looks closer in.
- Yellow leaves too large: a third shorter, a fifth narrower.
- Nits taken: painted teeth fainter, each its own size; toes thicker, foot narrower. Tips below the foot: none is, the camera's height draws them so (in `agreed`).

## Round 5: 13 to fix, 3 nits, $0.32, 1,900 tris

- A stem like a peg in the fork: it leaves the left limb higher up now, the fork is open. Two dark leaves across the fork: gone.
- Lower left limb ends as a stump, limbs beams: both low ones a quarter thinner, tapering, a rise and a dip.
- Grain breaks where a branch starts: it fades out there. Toes like loose cones: they start 0.08 up inside the trunk and are lit with its round.
- Crumbs at the hubs, ribs that don't meet: leaves start 0.004 past the hub, not 0.030; the ribs join in one point.
- Leaf tips to one side: the shaded outline evened out. Central rosette too high and crowded: 0.06 lower, the right one 0.05 further right.
- Holes: a leaf each between the crown and the upper left rosette, right of the crown, between the two in front. Crown's under-leaves like a tent: 0.06 higher.
- Nits taken: inner leaves a little smaller; yellow leaves green up to a third.

## Round 6, the last: 9 to fix, 2 nits, $0.38, 1,892 tris

- Fix: the crown's stem looks cut off where leaves cross it, its elbow hard; trunks too thick and straight; toes flat plates, foot 308 px for 267; a leaf lies across the
  low right limb; crown an umbrella from behind; holes between rosettes from above; the far right rosette only half a one; a yellow leaf short of its hub.
  Nits: a bare thin stem at the left from the side; some upper tips look chopped.
- **Worked on after the round, seen by me only, no critic since:** the crown's stem stands 0.07 further right and bends less, so it is seen down to the foot; both trunks a fifth
  thinner; toes a sixth narrower, shorter, with grain; the leaf off the low limb and into the gap between the front rosettes; one leaf behind the crown's stem; an upper leaf on the
  far right rosette; yellow leaves start higher.

## End

- 6 rounds, faults to fix 13, 14, 11, 10, 13, 9, **none clean**; critics $2.31, all in all $13.44 to the end of round 6.
  `PIECE laurel-hand tris 1900 2.200 x 1.900 x 1.100 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left, and why:** wedges of ground between the outer rosettes from above, and some leaves edge-on from the side (a leaf costs 8 triangles, none are left); teeth: one or two a lit
  leaf in the mesh, the rest faint paint; toes are three-sided and still pointed; limbs bend in short straight pieces; from behind the crown stands clear of the rest.
- **Off the ref on purpose** (in `agreed`): crown left of the middle as in the front view; 1.1 high where the front view draws 1.02 at that width; 1.9 deep where the side view draws
  1.72; rosettes seen flat from the side; no dark line round a leaf.
- **Checked on the exported glb:** 1,900 triangles, 4,809 vertices, x -1.088 to 1.112, height 0 to 1.1, z -0.981 to 0.919; the foot stands within 0.03 of the box's middle. One mesh, one
  material, one image, no emissive map. The vertices are many because every face has normals of its own. No `make`, no game check.
- **For the merge:** nothing changed in shared files. General, all in `laurel.py`: `apart` (leaves that run through each other are bent apart until none does), `rooted` (a leaf's foot on
  the nearest limb), a leaf as a lens of 2n - 2 triangles for n outline points.
- **Images:** `/tmp/parasite-review/wild-laurel/final/` (`SHIPPED-left-new-right-game.png` and `-iso.png`, `BELOW.png`, every sheet of the final state); round 6's own in `06/`.
  `wild/laurel-review.blend` holds old and new.
