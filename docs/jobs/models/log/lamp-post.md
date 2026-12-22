# `lamp-post` (worker `w-lamp-post`)

- **Files (store):** `models-src/facility/kit/lamp-post.py` (mesh), `lamp-post_sheet.py` (paint), `lamp-post_views.json`,
  `_lamp-post-uv.json`; `textures-src/facility/Unused/lamp-post.png`; `models-src/facility/lamp-post-hand.glb`,
  `lamp-post-hand-emissive.png`.
- **Read off the ref:** cameras: head az 43.1 el 34.5, below 39.1/-33, foot 37.7/31, whole 40.8/34. Head 0.375 x 0.72, seam at 46% of
  its height, six slots at a pitch of 0.046; panel border 0.056; mast tapers evenly from 0.345 to 0.14; bracket 0.09 long, as
  high as five sixths of the head; door 0.22 x 0.52 from 0.325 up.
- **Own look, before round 1:** three passes. Mast top and cap a tenth too wide; slots too black (now shallower and wider);
  dust first unseen, then in brown blotches that read as rust (now a thin film with fine grit); head corners angular (three
  segments now); edges too dull; door high.
- **Round 1**, $0.65, 11 to fix, 7 nits. Fix: bracket steps out too far from the arm; its bolted sides should read as plates with a
  dark joint; its bolts plain grey; cap overhangs twice too far; dark frame round the panel a fifth too thin; panel flat;
  head's rim light wide, blurred and missing on the far edges; it breaks up at the corners; keyhole short; and soft;
  the mast's edge light runs clean through the dust. Nits: dust smeary; plate bolts' sides black; the plate's upright corners too
  light; bracket squat; its bolts too far forward; mast blotchy; plate's underside plain.
  All taken but the flat panel, which is the brief's (now in `agreed`): the arm just touches the bracket, 0.005 smaller; both
  rims lie in one strip with the head's sides; panel border 0.062 all round; plate's underside painted.
- **Round 2**, $0.69, 1 to fix, 8 nits. Fix: no shadow on the mast under the bracket. Nits: bracket's side 11% squat; cap thick and
  still wide; base plate a tenth thick; slot field narrow; keyhole small and soft; fine grain smeared in slanting strokes; every
  bolt outlined alike; front face violet, right one green.
  All taken; the strokes come from `paintlib`'s quick cell hash, so this painter has a fine noise of its own (`grit`).
- **Round 3**, $0.64, 3 to fix, 8 nits. Fix: the bracket's bolts are cut off by the mast's corner; plate bolts' light rim on some edges
  only; dust in worm-like strokes. Nits: dust pale on the plate; bracket near the cap; edge light gone at the foot; no fine grain;
  door face violet; keyhole thin; no dark ring under the plate's bolts; slots' ends square.
  Taken: smaller, flatter bolts with a corner to the mast; the sheet laid out again, the foot with the door and the plate at 365 px a
  unit, the plain mast at 182 (a third ring, paid by a ten-sided lock); dust is a thin film with round specks, more where it is
  thick. Left: the bracket's height, which goes with the head's (in `agreed`), and the slots' square ends (no triangles).
- **Round 4**, $0.55, 1 to fix, 4 nits. Fix: the dark joint between bracket and mast thins out downwards and the bracket's light line
  runs into the mast. Nits: a step in the mast's edge light above the door, where two charts meet; dust ochre, and as thick at the
  far corner as at the front one; steel a touch green; keyhole soft.
  All taken but the keyhole, which has all the texels the density gate allows; the plain mast is at 211 px a unit now.
- **Round 5, the last**, $0.59, 3 to fix, 5 nits. Fix: arm and bracket 15% narrow for the head; dust climbs beside the door; at the back
  the dust on the mast stops dead at the plate. Nits: dust even and ochre; rim light faint on the head's far edges; upright corner's
  light weak; shadow under the cap wide; keyhole soft.
  Fixed after the round, all but the keyhole: arm 0.126 wide, bracket 0.136 (a tenth wider: the mast is only 0.141 there); dust
  ends below the door and runs on over the joint, one measure for mast and plate, dark dirt in it. The wider bracket's shadow broke
  the mast's edge light; fixed too. **No critic has seen that state**, only my own look.
- **Closed at the cap of 5: no clean round.** To fix, by round: 11, 1, 3, 1, 3. Critics $3.12, $11.17 with the worker to the end of round 5.
  `PIECE lamp-post-hand tris 500 0.601 x 1.334 x 5.900 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** 500 tris, x +-0.3005, y 0 to 5.9, z +-0.667, head on the +z side; its packed sheet is the painted one.
  Glow one colour (157, 180, 212), 34 px inside its patch, on two triangles, their UVs 6 px inside the lit part. Panel 0.25 x 0.60,
  border 0.062, level at 5.60, over the light's place.
- **Off the brief's numbers:** the mast is 0.166 wide at 5.3, not 0.20 (the shipped glb measures 0.166 at 5.2); it stands at y 0.370, not
  0.374; the plate is 0.594 deep.
- **Left:** keyhole soft at very close zoom (no more texels under the density gate); slots' ends square (no triangles); bracket nearer
  the cap than drawn, with the head.
- **For `paintlib.py`:** `Texels.grain` overflows (int32) at seeds of about 26 and up; its cell hash and `noise`'s show slanting strokes in a
  fine grain. `spark`, `grit` and `dots` in `lamp-post_sheet.py` don't, and are general.
- **Images:** `/tmp/parasite-review/facility-lamp-post/final/`: `OLD-LEFT-NEW-RIGHT-{iso,game}.png`, `CLOSE-headbelow-headtop.png` (left half:
  straight below), every REF and CLOSE sheet. `models-src/facility/lamp-post-review.blend` holds old and new. No `make`, no game check.
