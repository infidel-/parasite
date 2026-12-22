# `humvee`: kit `military`, the base's parked light utility 4x4 (worker `w-humvee`)

- **Files (store):** `military/kit/humvee.py` (mesh), `humvee_sheet.py` (paint, all by position; `draft` skips the double size),
  `humvee_views.json`, `_humvee-uv.json`, `_humvee-pack.json`; `textures-src/military/Unused/humvee.png`, 2048 px, 168 px a unit.
- **Box: 4.958 x 9.233 x 4.2, not 3.8.** The ref is drawn a tenth taller for its length than the old box in all six views. Asked the
  controller before building; the ref's own proportions were chosen, so the height in the game goes to 4.2.
- **Read off the ref:** side view 0.01843 units a px along, 0.01834 up; front view 0.01864, rear 0.01843, top 0.0184 across, 0.018 along.
  Corner views solve at az 43.2 el 27.6 (60 px a unit) and az -136.6 el 26.3 (70), to 3 and 5 px. Front and rear views draw all below
  the windows 6 to 10 px lower than the side and corner views: the side view was followed.
- **How it is built:** one closed prism off the side view's outline (arches, bonnet, cab), the rest closed parts sunk into it: roof, mask with
  seven real slots, rail, canvas, bumpers, frame, axles, fittings. Built as a half and mirrored; only the wipers stand one by one.
  A tyre has 22 lugs whose notches are cut at the outer shoulder and run out to nothing further in; the inner shoulder is notched too.
- **Own look, before round 1:** a mask that should have stopped at the grille tinted wings, doors and glass (a distance of "far" read as "over
  the edge"); folds twice too dark and ragged; tread blocks small in wide grooves; sill dust like flames; every chamfer lit twice, so
  the chamfers went; mask too proud from the side; bumper dirt like camouflage; tiny bright dashes from neighbours on the
  sheet (margin 7 px now). All fixed.

## Round 1: 16 fix, 8 nits ($0.31), 4,912 triangles

- **Dotted black and white line under the rear hem; black tabs and specks elsewhere:** the faces nobody should see shared a patch of the sheet
  with coloured parts. They have a patch of their own, one flat dark colour.
- **Tread modelled in the outer row only, grooves to points:** asked for more triangles; the controller allowed 5,800. Channels at the
  outer shoulder now run straight and full width, the inner shoulder has notches, the painted gaps lie on both.
- **Tyre too pale in the blocks, too dark in the wall, black ring between:** the two greys brought together, the ring gone.
- **Front lip ends upright past the arch:** ends on the arch's slant.
- **Crease band in patches; ragged gap at its rear corner:** one strip; the wing's shading turns evenly, so its triangles no longer show.
- **Black crack between bonnet and grille; lip's top nearly black:** joint closed; the lip's top is painted as body.
- **Mirrors sharp, arm hanging free:** corners rounded all round, arm runs into a bolted block.
- **Catches short and thin, shackles spiking through their pins:** longer and thicker, with foot plates; bow ends inside the pin, heads rounded.
- **Sill mud like lace, paint too clean, cowl covers pale:** fine dust; chips along lines and edges; the covers are modelled.
- **Axle arms stepped, arches in two blacks:** arms leave the block at its lower corner; the frame reaches above the arches.
- Nits done: strap shadow, hem, canvas walls straight, rail's end, wipers, eyes, lamps, bumper step.

## Round 2: 11 fix, 7 nits ($0.75), 5,800 triangles

- **Rear shackle thick in the bend, thin in the legs:** the legs were half sunk in the bumper. Both bumper faces 2 to 4 cm further in.
- **Lifting eyes and catches pinched at a bend:** each ring of a bent rod now stands on the line that halves the bend.
- **Front eye's foot over the roof's edge:** 5 cm further back.
- **Canvas folds as flat leaves, two of them run together:** each fold is sharp on one side and fades to the other; the two are apart.
- **Yellow spread over the wing:** only the strip on the crease is yellow.
- **Mirror arm hangs and slants:** short stub, elbow, level run in to a plate on the pillar.
- **Hub's ring double:** painted ring and modelled ring on one radius.
- **Seams starting from nothing beside the canvas and at the front pillar:** both run up to the roof's band.
- **Wipers over the roof's band:** end on the window's frame, wider at the top.
- **Cowl covers too tall, shadow on the crease:** lower, further in, no bright outline, shadow only on the bonnet.
- Nits done: catches, lip closed to the grille, darker tread blocks with lit edges, chips at the front edge, sill's broken edge, buckles.

## Round 3: 19 fix, 4 nits ($0.67), 5,800 triangles; a round wasted

- **My mistake:** after the paint I moved the shackles by 3 mm and the bumper faces by up to 4 cm and did not paint again. The charts were
  laid anew, so the critic saw a sheet that belonged to another layout, and 12 coplanar pairs. About 15 of the 19 are that: lamps,
  mirrors, lip, bumper ends, slots, ledges and buckles in each other's colours. The review now starts only when the gates are
  zero and the sheet was painted for the layout the mesh has.
- **Real ones done:** rear bumper's face clear of the shackles; buckle's light frame; folds fade at both ends; eyes squarer;
  wipers of nearly even width; tread lower at both shoulders by 4 cm, so the tyre is round from the front.

## Round 4: 8 fix, 10 nits ($1.01), 5,800 triangles

- **Slot between canvas and cab:** the canvas leans forward to the top, as drawn, and its front touches the cab.
- **Rear bumper flush with the tail:** 4 cm further out; the shackles still clear it by more than half their rod.
- **Shackle legs butted under the pin:** the bow's ends widen to eyes and the pin goes through them. Paid for by the pin's modelled heads,
  the domes of the small lamps and one side of the mirror arm; the total stays at 5,800.
- **Bonnet's rear corner, yellow smeared before the screen:** the wing's seam lay half on the cab, now wholly on the wing; the yellow strip runs to the end.
- **Roof eyes as open arches in a black smudge:** closed loops with a bar at the foot, a thin contact line.
- **Lip square against the grille:** its foot falls to the grille's bottom corner. Its height follows the side view (see the setup).
- **Canvas fold cut off at the ridge:** tapers into the corner.
- Nits done: two front folds deeper, folds drawn with finer curves, grey in the tread's gaps, darker shackles, plain straps, fewer flecks and
  longer scuffs, catch's rear bend. Left: 22 lugs against 20 (the triangles are spent), the mirror's pad (front and rear views have the level arm).

## Round 5: 7 fix, 8 nits ($0.86), 5,800 triangles

- **Shackle eyes like hourglasses, one pin torn:** each eye is a short round collar on the pin's own axis; the bow leans out from under it.
- **Strip under the wing too tall from the side:** its foot at the grille showed below it. What faces down is painted as the arch's dark.
- **Bonnet's rear corner a spur over the pillar:** the wing's edge now leans in to the cab's wall; its last piece is mapped from the side.
- **Yellow band bends and runs along the edge:** dead straight, it leaves over the wing's edge as in the top view.
- **Marker's black rim over the nose edge:** the lens stands out 3 cm, amber on top, a dark ring from the front.
- **Hub a tall drum:** 3 cm high instead of 6.5.
- **Slit between rail and cab:** the rail starts at the cab's wall.
- Nits done: rail wider at the rear, front bumper less deep, more wear, cowl plates out to the edge, second fold drawn to a point and all folds
  paler, the canvas's front face plain. Left: the tyre's outline. Round from the front and notched from the side can't both be had without more triangles.

## Round 6: 9 fix, 8 nits ($0.92), 5,800 triangles; 5,788 after it

- **Wing's rear corner in wedges, crease kinked from the front:** one cause. The fold ran on along the wing's edge to the screen and left a sliver
  of slope and two at the pillar. The fold now ends where it meets the flank's edge, dead straight from above and nearly so from the front;
  the flank's last piece leans in to the cab. The bonnet has a flat middle panel between its hinge lines and falls off outside them. Paid for by
  the headlamps' domes.
- **Tyre a plain polygon from the side:** the shoulder blocks stand 4 cm over the middle row, so the gaps are open. The price is a square
  shoulder from the front.
- **Marker's wall half black:** amber all round, 14 sides.
- **Slit beside the grille frame, black box under the lip:** the frame's chamfer was painted as its hidden side; the lip's underside
  lies in the plain dark patch and has no light edges.
- **Bumper too low:** 2.3 cm taller. **Folds mottled above the hem:** the hem's dust no longer climbs on them. **Seams stop short of the
  sill:** they run through the dust to the edge.
- Nits done: shackles 4 cm longer, axles 10 cm higher and neutral grey, roof panel wider, screen's post plain, sliver at the rail.
  Left: hub ring's sides, the bonnet's lines bending where its slope does, streaks under the rear bumper (seen from below only).

## Round 7: 6 fix, 10 nits ($1.04), 5,788 triangles

- **Shoulder flares outward:** round 6 wanted open gaps in the side view, this one a round shoulder. One more point in every gap gives both: the
  blocks fall 5.5 cm to the outside and the outline stays notched. Paid for by the rim's two edge rings made one.
- **Middle row flat:** stays paint. Real blocks cost about 880 triangles, over the ceiling. The tread now takes the light of a plain round
  tyre, so the channels' ends no longer cut the painted blocks. Put on the list of what is agreed.
- **Roof seams miss the panel's corners:** left behind when the panel was widened; they start in the corners, with a light edge.
- **Wedge under the windscreen:** the bonnet's rear edge is level to 1.5 cm.
- **Pale sliver and stub at the bonnet's rear corner:** the small triangle there belongs to the flank now, the seam ends under the edge.
- **Folds loose in open cloth:** they start in the canvas's corners, firm on both sides.
- Nits done: hem's colour, bonnet seams lighter, cowl covers flatter and further out, side marker nearer the nose, arch border thin, pins
  shorter, shade round the mirror's pad, glass streaks darker.

## Round 8, the cap: 8 fix, 6 nits ($0.74), 5,788 triangles

**The loop ended at the cap, not on two clean rounds.** Six of the eight were small and safe; they were done after the round, checked by
me on the renders and by the gates. **The critic has not seen them.**
- **Hub off the middle, bolts hidden by the lip:** dish 3 cm shallower, all eight bolts show in the corner view.
- **End of the strip under the wing:** parallel to the arch's edge, 1.1 cm behind it (nearer, the two faces lie in one plane).
- **Wing's seam starts in the middle of the panel:** runs up to the bonnet's edge.
- **Folds too dark and hard:** a fifth paler, the lower side softer.
- **Bumper lost against the far tyre's inner wall:** the wall is a third darker.
- **Nick in the edge of the middle blocks:** the channel's end is shallower. Smaller, still there close up.

**Left, both for triangles:**
- **Gaps between the shoulder blocks are V-shaped, not square slots with a flat floor.** Square ones cost 2 to 4 triangles a gap, 88 gaps: 180 to 350.
- **Shackle eyes and pins meet in jagged lines:** six-sided bars run through each other. Rounder and joined: about 60 a shackle, 240 in all.
- Nits left: thick bar of the roof eyes, 7 cm bevel at the canvas's rear top, dark slab under the wing strip, axle block shorter than drawn.

## Result

`PIECE humvee-hand tris 5788 4.958 x 9.233 x 4.200 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`. Shipped: 9,971 triangles.
Critic $6.29 in all. `military/humvee-hand.glb`, `military/humvee-review.blend`.
