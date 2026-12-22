# `tank`: kit `military`, the base's parked main battle tank (worker `w-tank`)

- **Files (store):** `military/kit/tank_shape.py` (every number, read by mesh and paint), `tank.py` (mesh), `tank_sheet.py` (paint),
  `tank_views.json`, `_tank-uv.json`, `_tank-pack.json`; `textures-src/military/Unused/tank.png`, 2048 px.
- **Read off the ref:** side 50.7 px a unit along and 51.4 up, front 50.1, rear 50.3, top 50.6: all fit the box. Corner views solve at
  az 42.3 el 24.4 (47.4 px a unit) and az 223.2 el 26.0 (47.2), to 10 px (they have perspective).
- **How it is built:** closed flat-sided solids that run into each other. Like things are one, placed many times on one place of the sheet
  (`Sheet.same`: a copied face takes the first one's UVs, the painter never sees the copies): 7 road wheels and the idler a side, 43 links a
  side, horns, rails, posts. What is buried shares one dark patch. 141 px a unit.
- **Own look, before round 1:** turret's foot poked out under its edge; pads too small, too much black; dust coarse; the hatches' sight
  blocks boxy; rails lost against the box; top too light, sides too dark. All fixed.
- **Round 1**, 6,962 triangles, $0.86, 17 to fix, 5 nits. The renders wore the draft sheet of the build before (the final paint was still
  running): the blotched wheel backs come from that. Fix: no plate beside the tracks; deck seams miss the side's; shading triangle on the
  turret's rear flank; box's lip over the gap; sight's front box; no struts in the rack; its end posts too far in; saw teeth; mud stops at the
  belly's edge; wear in clumps, one fleck adrift; step beside the front plate; black stub behind the lamps; side latches bare; wheel backs
  blank; hairline over the rear plate; a stray line on the roof.
  **All taken but the step** (the side view draws the deck's edge at 2.05 where the front view draws the front plate falling to 1.77: in
  `agreed`). A plate stands down each flank beside the track; seams of deck and side share one place; the turret's rear flank is one plane now
  (its four corners weren't); the gap before the box is dark to its edge; blunt teeth, none where deck or skirt hides them; mud goes on
  round the belly's edge; wear is a tan stretch of the lit edge itself, and chips read only their own part's edges (the fleck came from the
  mantlet's buried one). Nits taken: slots as a strip between two lines, dust in patches, flatter sight blocks, hatch clips. Left: the
  mudguards' height (side view against front view, in `agreed`).
- **Trap:** a face marked smooth drops out of the painter's list of sharp edges (`paintlib.finish`), so plates blended over a slight bend lost
  their lit edges. They are marked smooth only after the layout is written (`last` in `build`).
- **Round 2**, 6,994 triangles, $1.04, 7 to fix, 7 nits. Fix: sight blocks too long; the outer ones off their frames' middle; seam behind the
  mudguard loose; black wedge between turret and box (the box's front end wore the dark patch); the sight's front box in the middle and
  proud; teeth missing in plain view; no dark gap between skirt and deck from above. Nits: mud in two blotches; the gun's slots end
  short; the front plate's ends black; drive hub large; panel line kinked; two stripes on the gun; edges without real chips. **All taken.**
- **Round 3**, 6,970 triangles, $1.09, 9 to fix, 9 nits. Fix: open slot between front plate, mudguard and lamp; mud stops at the belly's
  edge; single scratches look stamped (they were my answer to a nit of round 2: gone); the sight's front box in front of its glass; the gun's
  slots twice too wide; the undercut's rear end too steep; clamp inside the outline from ahead; clamp without a bracket; the rack's end posts
  inside the bend. **All taken but the outline** (front and rear view against top and side view: in `agreed`; it stands 0.1 further out).
  Nits taken: hubs domed, bolts over the mud, slimmer aerial feet, the small hatch's three pads, no rust in the sheltered seam behind the
  roof, lamps and hooks between the two views' heights.
- **Round 4**, 6,970 triangles, $1.05, 5 to fix, 6 nits. Fix: tan band in the shade behind the wheels (my answer to round 3); top link cut off
  by the hull; the deck grilles bend over the deck's fold; lamp housings 25% tall, a wedge behind; notch at the mantlet's corner. **All
  taken:** the path runs level under the hull now, drive wheel 0.05 lower and a little smaller; the fold lies inside the grilles. Nits taken:
  recess under the lamps closed, mud on the flanges' slopes, uprights where the rails meet the box, the big hatch's ring in pieces, glass
  without the diagonal. Left: the clamp's folded plate.
- **Round 5**, 6,986 triangles, $1.02, 2 to fix, 6 nits. Fix: dark wedge beside the rear plate (the flank plate ended 0.1 before it); a black dart
  where the step beside the front plate dies out. **Both taken**, and the nits: sliver under the lamp, slimmer clamp, hatches with a square
  lip and their blocks out on the rim, the loader's box upright, mud on the flank plates' ends, a ring round the headlamps' glass.
- **Round 6**, 6,994 triangles, $0.89, 5 to fix, 5 nits. Fix: mud on the flank plates cut off in a straight line (round 5's answer had no fade); no
  worn line along the turret's lower edge (the painter skips edges against a `foot` face: painted by position now); the sight's front box too
  big and off to one side; the shoes fan apart round the bends (a shoe's length grows with the bend now); a pale cross line on the side deck
  that starts nowhere. **All taken**, and the nits: both edges of the mantlet's face, darker flank plates, the lug leans, a fainter roof line,
  bolts in the rear plate's lower corners.
- **Round 7**, 6,994 triangles, $1.00, 4 to fix, 5 nits. Fix: a sheared shoe where the track turns over the drive wheel (round 4's answer flattened
  the bend: the wheel is smaller now, the shoes go round it on one circle); the rear upright gap stops short of the roof's edge; the clamp's
  recess is an outline across an unbroken edge; the sight's fitting too small (round 6 found it too big). **All taken:** the notch takes the
  worn edge round it and leaves the flank alone, the fitting is a block with a clip beside it, inside the foot's outline. Paid for with the
  gun's 16 sides instead of 18. Nits taken: handle and hinge lugs on the sight's back, a latch on the loader's box, no rust on the mantlet,
  mud on the flank plates' edges and inner sides, a rounder shackle. In `agreed`: whole shoes over the drive wheel, where the drawing has none.
- **Round 8, the cap**, 6,994 triangles, $0.85, 1 to fix, 5 nits. Fix: the cross seam on the rear side deck and the one on the flank under it
  don't meet at the edge. **Taken after the round, seen by me only, by no critic:** both at y 6.60 now. Nits taken the same way: a cross
  seam on the side deck that the top view doesn't have, the rear gap in the turret's flank thin above the hung plates, no chips on the
  mudguards' inner edge. **Left:** the drive wheel 14% smaller over its teeth than drawn (tried at 0.475: the teeth come out through the gaps
  between the shoes, and a larger bend leaves no room under the fender); the flank plates 0.105 thick instead of about 0.065 (they close the
  slot between front plate and mudguard, round 3).

**The loop ended at the cap, not on two clean rounds.** Faults to fix by round: 17, 7, 9, 5, 2, 5, 4, 1. Critic: $7.80 in all.
Two pairs of rounds contradict each other, each on the ref's own disagreeing views: the shoes over the drive wheel (4 against 7) and the
fitting before the sight (3 and 6 against 7).
