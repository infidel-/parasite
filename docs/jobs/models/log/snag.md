# `snag` (kit `wild`, worker `w-snag`)

- **Files (store):** `wild/kit/snag_shape.py` (the numbers off the ref, no Blender), `snag.py` (mesh), `snag_sheet.py` (painter),
  `snag_views.json`, `_snag-uv.json`, `_snag-pack.json`; `textures-src/wild/Unused/snag.png`, 1024 px. No tracked file but this log.
- **Read off the ref:** front view 126.3 px a unit from 14 degrees up, side view the same from 12, corner view at az 28, top view about 80
  degrees up in perspective. Front and side agree on the trunk and the crown to 0.05; they don't agree on where the limbs point.
- **How it is built:** the trunk is a flat map (way round, height). Bark, plates and splits are outlines on it, traced in the ref's own
  pixels and brought onto the map; the map is cut into triangles along them (Blender's constrained Delaunay), each region stands at
  its own height and walls join the steps, so trunk, crown, hollow and roots are one closed skin with real steps. Limbs and fungus run into it.
- **How it is painted:** on the same map, so grain follows the wood down the trunk and out along a root; walls share one strip.
- **Own look, before round 1:** tubes inside out; pale dashes on the split's edge (its floor has a chart of its own now); bark drawn on every
  limb; limbs' ends stuck into the hollow; a seam down the back; roots too bulky.
- **Round 1**, 1,598 tris, $0.47, 17 to fix, 5 nits. Fix: fungi small and too far right; great limb a peg; broken ends like stars; foot too
  narrow; roots pale; seams and wide bands on the roots; bark's hem smeared; plates' ends sawn off on the outline; second split too
  broad; main split's width; a step in it; scraps by the upper right stub; long limb's bark a tint, its foot sticks out; hollow's edge
  soft; fork. Nits: upper right stub high; a plate's top level; smooth plates; flat fungi; a lone moss patch.
  **Done for round 2:** all but the smooth plates. Roots rise higher and arch, three fibres more between every two on them; bark ends in whole
  scales over the roots; plates thin out at their points; the great limb starts on the front right and swings back, as the side view has it.
- **Round 2**, 1,590 tris, $0.45, 15 to fix, 3 nits. Fix: great limb and upper stub plugs; the great limb climbs too steeply; the fork's step in
  tone; roots a closed skirt; a brown triangle and a smudge on two front roots; the split jogs sideways where the second one leaves it;
  a strip in it ends square; plates' ends sawn; level tone breaks at plates' tops; broken ends flat; bark under the great limb
  scrambled; splinters too broad; fungi pointed like a prow; right outline too straight. Nits: smooth plates on the wood, blots in the hollow, moss.
  **Done for round 3:** all. Roots arch off the ground with their undersides open; crown has 44 corners instead of 35 (two back plates went for
  it); the second split starts clear of the first; bark thins out along its upper edge and beside the split; bark laps over every stub's
  foot; the great limb leaves the trunk at a grazing angle.
- **Round 3**, 1,594 tris, $0.36, 17 to fix, 4 nits. Fix: roots still a skirt; the foot flares in a kink; grain crosses the roots like contour
  lines; pale patches along triangle edges; a dark spot on the bark; second split doesn't reach the first; great limb stuck on; its end too thin,
  two long points; end faces like stars; fork's seam; the peak a board from the side; bare inner splinters; dark patches with straight
  edges; plates' ends square on the outline; left outline plain; no torn bark at the right shoulder; moss cut along edges. Nits: stubs' prongs
  long, no bark standing off the long limb, comb-like hollow edge, colours too light.
  **Done for round 4:** all. The causes: the grain's warp was stronger than its own run (halved, and less on roots); moss is placed in space now;
  bark streaks ran on past the scales' ends; normals weren't shared over a root; both splits are one outline; roots start at the trunk's
  wall; plates swell early and thin out; seven shards of bark stand off the two large limbs; back plates moved to the left outline.
- **Round 4**, 1,578 tris, $0.53, 15 to fix, 6 nits. Fix: foot flares in a kink; hem between the front roots too low; great limb a plug; shards on
  the limbs look stray; long limb's bark cut off straight; fork's grain; two broken ends; inner splinters bare; bark ends square round the
  crown; two dark points beside the crown missing; front plates plain lozenges; split wide above the great limb; smeared paint at the
  front left foot; moss stops at the trunk. Nits: root grain, long limb thick, elbow spike, paper-crown edge at the back, a black chip, pale wood even.
  **Done for round 5:** all. Ridges of the roots swing out ahead of their flanks, the hem is 0.05 off the floor; the great limb surfaces gradually;
  shards off the limbs, four stand beside the crown instead; bark has no thickness along its torn upper edge; front plates keep more corners.
- **Round 5**, 1,558 tris, $0.39, 15 to fix, 5 nits. Fix: pale wood ends in a smear above the front roots; zigzag shards front left; grain
  crosses the roots; great limb a cut-off block; the pale fringe above it a comb, with drips over the split; its end has no end grain; split too
  wide above; dark shoulder right of the crown missing; shards at the crown stray; a splinter breaks in colour; plates' ends square on the
  outline; moss in equal blobs; bark ends straight over the right roots; grain kinks at the front foot. Nits: a chopped splinter, the hollow's fringe, the
  lower left stub, the long limb's heel, the shelves' ends.
  **Done for round 6:** grain is counted from the place in space and, on a root, from its own middle line, not from the map stretched
  over the faces (that was the smear, the zigzags and the kinks); the front roots keep the trunk's pale wood; bark runs out on the roots in points and laps over
  every limb's foot; fringe and shards gone, bark climbs the right splinters in paint; ends show rings and cracks; split narrowed;
  plates thin to nothing at the point, two more on the outlines; moss in long patches; one rim corner out, one lowered; shelves have a nub.
- **Round 6** (the cap), 1,572 tris, $0.37, 14 to fix, 3 nits. Fix: bark garbled above two roots; great limb's and long limb's feet blunt; fork a wedge;
  left flank bald; pale strip too narrow; split begins low and wide; fungi V-shaped; broken ends closed caps; a flap by the crown square; a pale patch
  with a straight edge; foot an apron between the front roots; grain washed out at the foot; moss cut along the ridge. Nits: hollow from the side, bark
  points beside the crown, dark root tips.
  **Done after it, seen only by me, no counted round:** pale strip and the straight-edged patch (one bug: the root's colour went on at every
  height off the front), fungi flat again (they lose the nub), garbled bark, root tips lighter, moss patches larger, less fading of the grain at the foot.

## Closed at the cap: 6 rounds, none clean, $17.71 with the critic

`PIECE snag-hand  tris 1572  2.938 x 2.470 x 5.600  holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`. The glb: 1,572 tris, one mesh, material and
image, nothing emissive, stands on 0.

**Left, and why.** The limbs' feet meet the trunk as tubes with bark painted over the joint, and the fork is a second tube: welding them into the skin
needs the trunk's map cut round each foot. The front foot is an apron with the roots short below it, and the left flank has fewer plates than the drawing: 28 triangles
are left, a plate costs some 25. Broken ends are shallow. The split starts under a plate, wide. The flap by the crown still ends square from the right.
The sheet is stretched where the foot swings out (l 0.5 to 0.8), so slanting grain is soft there: a chart of its own would cure it.

**For the shared libraries.** Grain counted from the place in space (`around`, `root_frame`) and not from coordinates laid over the faces; `Texels` with a second raster
for the painter's own frame (`dom`, D1 to D3); outlines on a flat map cut into one closed skin (`Shell`); `thinned`.
