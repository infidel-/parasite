# `spruce`: kit `wild`, the wild spruce (worker `w-spruce`)

- **Ceiling:** 2,600 tris, 6 rounds. Box 3.6 across, 7.5 high.
- **Files (store):** `wild/kit/spruce.py` (mesh), `spruce_sheet.py` (paint), `spruce_views.json`, `_spruce-uv.json`, `_spruce-pack.json`;
  `textures-src/wild/Unused/spruce.png`, 1024 px. No tracked file but this log.
- **Read off the ref:** all four views at 96.4 px a unit, front and side level (el 0), the foot at px 575 and 961, y 858; the top view's
  axis at 1341, 493. The first drawing is the front turned by about 35 degrees with its boughs redrawn.
- **How it is built:** 58 boughs in eleven tiers, each placed by foot height, way, reach and tip height read off the views. A bough
  is one closed skin over a bent midrib: upper side folded down like a roof with an ear a tooth, lower side straight across from edge to
  edge, so it costs 26 to 54 triangles. Eight outlines, shared by the copies; hanging sprigs and barbs are tetrahedra. A bough seen
  from the side turns its near half down 17 degrees.
- **How it is painted:** each outline in its own frame (along the midrib, across): twigs slant forward, light at teeth and tips, dark
  gaps at the rim for the small teeth the mesh leaves out. The trunk by position. Slivers of a lower side whose place on the chart is a mere
  line lie in two plain patches, or their texels would be stretched.
- **Own look, before round 1:** tips like fish tails (teeth got smaller towards the tip, deep notches); lower sides folded over (now the
  way across with the fewest turned triangles); short crown boughs ended in flags; tree too thin from the side (blade hangs 43 to
  50 degrees); twice too bright from above; 69 boughs were too many, 58 are left.

## Round 1: 18 to fix, 4 nits, $0.37, 2,594 tris

- Broken or plain texture on whole crown boughs: the painter saw only the first copy's faces, without those laid into the patches. A chart is
  now its kind's whole outline, whatever the copies wear of it.
- Shoot bare too far down, its twigs paddles, no light star from above: thinner shoot, six barbs, eight small light sprigs of a kind of their own (`h`).
- Outline of few big teeth: dark slits in the paint at the rim cut each tooth into tufts (rest in `agreed`: triangles). Tips narrower.
- Sprigs like icicles, herringbone on them, one afloat: fewer, leaning, broad strokes, rooted deeper in the blade.
- Dead twigs coming out through boughs: moved to where the trunk is bare, shorter; thicker at the root, a splinter at the end.
- Trunk covered: one bough in front a tier, the others turned aside; the lowest front one is gone.
- Gaps between tiers: ten steep dark boughs near the trunk (`i`).
- Inner halves too dark: lighter feet on `a`, `b`, `d`; front boughs' tips turn up less, so they don't fold into a knot.
- Nits taken: bark in plates with a dark outline, a plain cut under the trunk. Left: lines where boughs cross each other, from below.

## Round 2: 16 to fix, 2 nits, $0.42, 2,596 tris

- One plain bough at the back: a short outline stretched to twice its size, so every face went to the plain patch. It wears the right kind now, and
  `build` prints which boughs lose upper faces that way (one or two slivers each).
- Star and two twigs at the top pale and flat: kind `h` has two teeth a side and the boughs' own paint.
- Zebra bars on narrow tips: a slit reaches a third of the way to the midrib at most. Lower sides wear the same twigs, duller, lighter at the tip.
- Boughs like pleated cloth: broader and shorter patches of light, fewer strokes, a clearer midrib, inner half teal, light outside.
- Crown too thin from the side, a notch at 3.3 up, gaps: three crown boughs at the back, two more tiers' fillers, blades 10% broader, a front
  bough at 3.44. Trunk six-sided, separate hanging twigs gone (one long tooth a side instead), which paid for it.
- Top view: long front bough and dark lower tiers. The first contradicts the front view's bare trunk (in `agreed`), the second by paint.
- Bark: finer upright plates, softer edges. Stubs a fifth shorter, blunt; the one that came out through a bough is gone.
- Black slits at the boughs' feet no longer cut into the trunk.

## Round 3: 18 to fix, 4 nits, $0.43, 2,598 tris

- Trunk 30% too thin half way up (I had read it at two places only): radii off five heights now, a flare without a kink.
- A bough over the bare trunk in front: turned aside, its curl reversed, so that it starts away from the trunk.
- Streaks like a palm leaf: every twig is a spray of its own now, light in front, dark behind, with a light lobe at its end; twigs unevenly spaced.
- Comb of dashes on crown boughs: uneven depth and spacing. Crown boughs have three points on the midrib and a larger last tooth.
- Back boughs blunt, gaps beside the trunk: inner boughs broader, with teeth and light tips, turned to the diagonals so that they fill both views.
- Pale slivers and flat triangles from below and between teeth: the patches are nearly as dark as shade; no slits on lower sides.
- A tip poking through a lower bough: that inner bough is shorter.
- Bark: long branching furrows between plates. Stubs: the missing ones added, a dark ring at the root.
- Shoot: eight barbs, thicker; its two side twigs a quarter shorter; brown runs into green over half a unit.
- Front boughs too dark inside: lighter shade at the foot of `a`, `b`, `d`. From above: a light star.
- Nits taken: side view's long bough up to 3.34. The skirt a tenth shorter in front: the bare trunk again (in `agreed`).

## Round 4: 15 to fix, 4 nits, $0.55, 2,598 tris

- Kites at the ends of crown and inner boughs: a notch behind the tip there too, one midrib point less. Paid for by a back bough, two inner ones and
  a sprig of the star.
- Streaks like combed straw: each twig is made of tufts, one over the next, light at the end and dark where the one before covers it.
- Wavy bands across narrow tips: twigs lean further forward towards the tip, the slits fade there.
- Dark wedges under crown tips: lower sides of the short kinds go light from half way out.
- Front boughs with crumpled tips, one a lopsided flap: a bough that points at the viewer doesn't turn up any more; the front one at 3.5 stands
  square before the trunk.
- Crown stacked with bare stem between: its boughs start 0.09 higher and are broad from the foot; one inner bough more beside the trunk.
- Shoot bare from the side: barbs to all four sides. Black cut edge at a bough's foot: a narrow foot that starts as brown twig.
- Bark: fewer loops, thinner cracks. Upper left stub out of the leaves. Darker feet for the view from above.
- Nits taken: no grey stem between shoot and bark; trunk 6% thinner low down.

## Round 5: 8 to fix, 5 nits, $0.47, 2,598 tris

- Gaps in the upper third: two inner boughs more at 5.7; two middle boughs there wear the short kind, which paid for them.
- Short boughs chopped off: the last tooth is half as large and stays behind the tip.
- Needles like feathers, round drops in rows: tufts of uneven length with ragged ends, half the contrast.
- Flat dark wedges between teeth: lower sides are the upper side's paint at 0.62 instead of 0.46, the patches have strokes of their own.
- Brown collar at the boughs' feet: they come out of dark green shade.
- Bark like a planed board: short cracks that break off, a light edge beside them, deeper at the foot; the dotted line is gone with the second field.
- From above: `a`, `b`, `c`, which are only used low down, stay dark for the inner 60%.
- Dark triangles at the back: not found as loose parts, every shell reaches the trunk; lighter lower sides.
- Nits taken: the stem is green down to 6.4, twigs on the shoot broader at the foot. Left: the stubs' ends, more needles on the shoot (triangles).

## Round 6, the last: 12 to fix, 6 nits, $0.42, 2,598 tris

- Fix: front boughs narrow bibs; gaps beside the trunk; streaks; plain lower sides at the big teeth; light lines from below; bark loops at the foot; dark
  cut ends at the boughs' roots; two top twigs thin at the foot; a flat teal piece of stem; tiers don't separate from above; skirt short in front;
  a stub showing as a chip.
- **Worked on after the round, seen by me only, no critic since:** a bough that points at the viewer hangs 20 degrees flatter, so it is a broad
  spray; twigs at the top broad at the foot; stem in the shoot's green; furrows at the foot upright; the lowest front bough reaches 1.96 and stands
  further round to the front; the upper middle front boughs longer; the stub moved to bare trunk; tufts shorter with more contrast; roots less black.

## End

- 6 rounds, faults to fix 18, 16, 18, 15, 8, 12, **none clean**; critics $2.66, all in all $10.30 to the end of round 6.
  `PIECE spruce-hand tris 2598 3.592 x 3.422 x 7.500 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Left, and why:** wedges of background between the tiers in the upper half (a dark inner bough costs 22 triangles, none are left); outlines of
  four or five teeth a side, finer tufts painted; from above the tiers are a third lighter than drawn and separate less (one chart serves
  boughs at any height, so the paint can't know what lies above it); lower sides show between big teeth; lines where boughs cross, from
  below; a few long furrows close up; stubs without a swelling; eight barbs on the shoot.
- **Off the ref on purpose** (in `agreed`): the views place boughs differently, the front view leads; no bough hangs before the bare trunk, so the
  skirt is a little shorter to the front; long teeth instead of hanging twigs.
- **Checked on the exported glb:** 2,598 triangles, 3,555 vertices, x -1.832 to 1.761, height 0 to 7.5, z -1.778 to 1.644; the trunk stands
  0.04 and 0.07 off the box's middle. One mesh, one image, no emissive map. The shipped one: 824 triangles, 3.3 x 3.3. No `make`, no game check.
- **For the merge:** `across` (the lower side of a toothed outline without folded triangles), `whole` with `Patch` (a chart that is an outline, not
  one copy's faces) and `scrap` (slivers into a plain patch) are general; all in `spruce.py`.
- **Images:** `/tmp/parasite-review/wild-spruce/final/` (`SHIPPED-left-new-right-game.png` and `-iso.png`, `BELOW.png`, every sheet of the final
  state); round 6's own in `06/`. `wild/spruce-review.blend` holds old and new.
- **After the end, the controller's word:** ceiling 2,730 for six more dark inner boughs (`i`) under the tiers above 3.4, nothing else touched; no critic round.
  `PIECE spruce-hand tris 2730 3.592 x 3.422 x 7.500`, all gates 0. Against the state before: no pixel lost in eight views, none outside the old
  outer outline, the top view's outline identical; open background between the tiers above 3.5 down 20% in front, 16% from the side.
