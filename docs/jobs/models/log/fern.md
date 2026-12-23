# `fern`: kit `wild`, the large forest fern (worker `w-fern`)

- **Ceiling:** 1,300 tris, 1,500 from round 3 on (the controller), 6 rounds. 0.95 high, about 2.3 across. New piece, nothing shipped.
- **Files (store):** `wild/kit/fern.py` (mesh), `fern_sheet.py` (paint), `fern_views.json`, `_fern-uv.json`, `_fern-pack.json`;
  `textures-src/wild/Unused/fern.png`, 1024 px. No tracked file but this log.
- **Read off the ref:** front and side views 170 px a unit from 8 degrees up, the foot at px 559.5 and 973.5, y 746; the top view 166 px a unit,
  the crown at 1330.5, 542.5. The first drawing solves roughly at az -25, el 25, 150 px a unit (front left: the dead frond leads).
- **How it is built:** seventeen fronds, each traced along its midrib in the top view with heights off the front view; a frond is one closed skin
  (upper side with an ear a tooth, lower side straight across, 66 to 74 triangles), seven outlines shared by the copies, the midrib's points
  put where that frond bends. A frond seen from the side turns its near half down. Crown: one skin with a pointed rim of eleven scales, four upright
  sheaths. A coil is a drum in the band's own spiral outline, its spiral painted; its stem grows out of its open end.
- **How it is painted:** leaflets counted by the mesh's own notches, two to a tooth; the crown's scales in rows by the way round and up its profile.
- **Own look, before round 1:** arches kinked (midrib points now go where it bends); pot-shaped crown with blurred scales; spiral too small;
  paint blotchy and a tenth too bright; slivers at the last tooth.

## Round 1: 13 to fix, 4 nits, $0.42, 1,294 tris

- Coils: a disc stuck on a stalk; loose line end; stalk 35% too thick and straight. The stem now shares the coil's last four points, the line starts
  between the two, stem thinner with an S.
- Tips a plain kite with stamped marks: real teeth down to 0.86 of the length, a bare thin tail, small painted leaflets, one even light there.
- Dead frond brown too early: green to 0.45, its rib too.
- Crown a bulb, collar like thorns, blurred cap with a star, seam: widest at 0.10 now, eight broad scales leaning in, cap in nine rows of even scales.
- Stalks with cut ends on the cap: they start lower and rise steeper. Tip through the frond below: raised, the lower one sunk.
- Dark shards at the front fronds' feet: bare stalk to 0.165, blades narrower there.
- Nits taken: one more midrib point for the six front fronds; coils further back; painted cuts dark green, not black; a plain cut under the crown.

## Round 2: 11 to fix, 5 nits, $0.38, 1,298 tris

- Crown: collar like stuck-on shards, bulb outline, chevrons and a seam on top, stalks ending bluntly on it. Now one skin: foot, belly, a zigzag rim
  that is the top row of scales, a low cone inside it the stalks come out of; ten scales a row, painted to the mesh's own rim.
- Coils: seam at the stem (one colour and the same normals there), spiral a closed drawing (broad, fewer turns, opens into the gap beside the stem).
- Tips bare (teeth to 0.89), outer halves straight (the last piece steepens), the dark back frond chopped (rises to its tip now, as drawn).
- Dead frond browns leaflet by leaflet. A long toothless first edge: small first tooth.
- Nits taken: stems 15% thinner, grain on the cut below. Left: tall coil 3% high (the height is the brief's), leaflets that touch the next frond.

## Round 3: 11 to fix, 5 nits, $0.44, 1,300 tris

- **Ceiling raised to 1,500 by the controller**, spent in its order: a rib point more on every frond (7 or 8), a tooth more a side (6 or 7), 12 scales round.
- Coils: the groove stopped at a step; the band draws in earlier now, so the groove runs out into the open gap. Both stand further back, stems too.
- Crown top a paved rosette, a pot with a lid: scales in a spiral, points inwards; the cone inside comes up to the rim; the belly stands out as a
  lip that breaks the outline; dark sockets where the stalks come out.
- Upper right frond broke at its bend: traced with two points more. Left short frond's tip in the one below: 0.055 higher.
- Floating dashes in the blades: gone (side veins); lines run from the rib to the notch; cuts softer. Tips droop more.
- Left: bare stalks above the crown, underside of the crown.
- My own error: the view from above the corner was solved from the front right; it is drawn from the front left.

## Round 4: 10 to fix, 4 nits, $0.50, 1,500 tris

- Crown (five of the ten): barrel outline, a ring of tall blank plates, slits in the middle, smooth from above, soot at the stalks. Reshaped: the rim's
  tips flare out and are the widest point, inside them a steep cone up to a point at 0.246; rows evenly spaced; larger scales on top; sockets
  thin and light. The dead frond's root goes in deeper with it.
- Coils: groove broken at the stem's corner. The band's end and the stem's top have one width, the groove's dark runs on down the stem's inner side.
- Thin bare stalks: twice as wide, green on their sides, dark red brown at the foot, the first leaflet nearer the crown.
- Tails: teeth to 0.92. Crest of the light front frond: fronds that come forward keep both halves alike.
- Nits taken: brown ends on the dead frond's green leaflets. Left: coils flat from the side, lines that kink at a mesh edge; the coil's height is
  the brief's (in `agreed`).

## Round 5: 7 to fix, 4 nits, $0.37, 1,500 tris

- Crown an open bowl with a low mound: rim lower (0.122), inside it a steep band up to 0.184 and a pointed top at 0.262, so it tapers from the
  widest place up; the top's scales in rings that grow outwards, a bud in the middle. Eleven scales round, which paid for the sheaths.
- Nothing between the stalks: four upright red brown sheaths at the front. Stalk ends almost black: lighter.
- Coils: the thin second stroke beside the stem is gone, the groove runs into the dark of the stem's inner side.
- Front crests a crease: those fronds are flatter (11 degrees), so the crest is no tent. Leaflet lines with elbows: one curve from rib to notch.
- Nits taken: back fronds fold more (32 degrees), dead brown even, rib to the tip, root ends on the cut below.

## Round 6, the last: 7 to fix, 3 nits, $0.43, 1,498 tris

- Fix: crown's upper scales broad and blunt, few tips in its outline; its top a symmetrical rosette round a blank star; small pebbles underneath; front
  fronds sag before the tip, seen from the left; inner leaflets at the front crests bunch into shards; the groove ends square at the stem; stalks run
  into the scales without a socket. Nits: sheaths too red and plain; border of the dead brown; tall stem's corners.
- **Worked on after the round, seen by me only, no critic since:** top scales in rings of eleven, longer, no two points alike, with shadows, two rings
  of five in the middle; root ends below twice as large and fainter; the last piece of a frond steepens evenly; the groove runs on in the dark
  of the stem's inner edge; sheaths in the crown's brown.

## End

- 6 rounds, faults to fix 13, 11, 11, 10, 7, 7, **none clean**; critics $2.54, all in all $10.70 to the end of round 6.
  `PIECE fern-hand tris 1498 2.279 x 2.267 x 0.950 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left, and why:** at the front crests the inner leaflets, seen end on, still overlap as slivers (worst on the light one right of the middle); the crown's
  scales are a fifth wider than drawn, its outline has eleven tips; stalks go into the crown without a scale over their feet; the tall stem's bends are
  corners close up; coils are flat from the side; the last tenth of a frond is bare; from below, leaflets of two neighbours touch at the feet.
- **Off the ref on purpose** (in `agreed`): the top view leads for the plan and the fronds' colours, the front view for heights and the crown; a frond hangs
  before the crown in the front view; coils look to the front, not up as the top view has them; the back fronds stand high.
- **Seventeen fronds, the dead one among them,** as the top view draws them; the brief says some eighteen.
- **Checked on the exported glb:** 1,498 triangles, 1,838 vertices, x -1.119 to 1.160, height 0 to 0.950, z -1.114 to 1.152; the crown stands 0.02 off the
  box's middle both ways. One mesh, one image, no emissive map. No `make`, no game check.
- **For the merge:** `bends` (where n points keep a run of straight pieces nearest to a curve) is general; in `fern.py`.
- **Images:** `/tmp/parasite-review/wild-fern/final/` (`SHIPPED-left-new-right-game.png` and `-iso.png`, whose left is only the old bush kept for the
  tool; `CLOSE-below-belowside.png`; every sheet of the final state); round 6's own in `06/`. `wild/fern-review.blend` holds both.
