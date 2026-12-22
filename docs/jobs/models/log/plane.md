# `plane`: kit `military`, the military base's parked twin-jet transport (worker `w-plane`)

- **Files (store):** `military/kit/plane_shape.py` (tables and functions, shared by mesh and paint), `plane.py` (mesh), `plane_sheet.py` (paint),
  `plane_views.json`, `_plane-uv.json`, `_plane-pack.json`; `textures-src/military/Unused/plane.png`, 2048 px.
- **Read off the ref:** side view 0.02916 units a px along, 0.02943 up; front and rear 0.0298; top 0.0304 across the span, 0.0279 across the
  body. It is drawn after the shipped model: laid over its outline, every view fits to 2 or 3 px. The views disagree on two things: the
  top view has the tailplane 0.7 units further forward than the side view (and the shipped glb), the front view has the roof 3% higher.
  Corner views solve at az 42 el 26.5 (40.3 px a unit) and az 222.5 el 25 (40.8), to 5 to 12 px.
- **How it is built:** the body is stations of one half section (roof, belly, half width, widest height, two corner powers, all tables along y;
  the ends run over the root of the distance from the tip, so they come out round). The wing's middle piece is part of that skin: a flat
  shoulder out to the wing's root, blended in at the front, a step at the back. Wing and tailplane are ribs of one aerofoil. Everything turned
  is one shell. Each face carries its own place on the sheet, unrolled along the surface.
- **Own look, before round 1:** stains like camouflage; a black band at the wing's root (the wing came out of the shoulder at a flat angle: its
  corner is tight now); cockpit panes drawn in the front view ran to rags on the flank (each is drawn in its own plane now); stern pointed; ink
  filling the corners at the fairing and the pylon (measured against the real skin now); lip and throat too bright.
- **Round 1**, 21:21 to 21:24 UTC, 6,498 triangles, $0.95, 20 to fix, 9 nits. Fix: wing's middle piece a square box from the front; its rear end a raw
  step with a web down to the windows; panels across it left open; a window nicked by that web; no wedge fairing before the wing's root; root line
  swells; cockpit's middle panes a fifth too big, side panes climb; roof ring twice too long; engine lip a third too wide; fan too deep; pylon
  40% too long, its outline clumsy, its rear part a bare grey spike; tip joint doubled; tip caps not worn; edge wear blotchy; no dark line along
  the wing's front; highlight broken at the fin's bend; ramp and ring line on top of each other on the belly.
  **All taken.** The middle piece rises over a flat wedge in front and goes back into the round body under the wing's rear edge, so the web is
  gone; the wing runs on inwards under it and what crosses the two (root line, panels) is painted over both by one function. Panes take x from
  the front view and height from the side view, where the row is level. Nits taken: glass, nozzle ring, caps' shape, fin's line, axles.
  Into `agreed`: the ramp seen from behind.
- **Round 2**, 21:41 to 21:44 UTC, 6,498 triangles, $0.97, 20 to fix, 10 nits. Ten of the twenty are the wing's middle piece again: torn patch
  where two skins cross, loose arc and crumpled wedge in front, split root seam, kinked and offset panel lines, seam too far out, creased
  facets behind. The rest: second pane too wide; nose cone 8% large; service panel bends; long belly line stops short; tip caps a third too
  high, their wear blocky, a black notch at the joint; loose line on the fin; ticks at the pylon; cowl's rear rim twice too thick; nose doors
  too deep.
  **All taken.** The body's skin no longer forms the middle piece: it is a plain round body whose roof goes down under the wing, and the wing
  is one flat surface from tip to tip. Root line, panels and front edge are the wing's own paint. The wedge in front and the tab behind are
  two small solids. That gave 200 triangles back. The belly line runs to the ring line and on as the ramp's edge, dark below it all the way.
- **Round 3**, 6,462 triangles, $0.73, 12 to fix, 8 nits. Four on the wing's root: spiked wedge in front, notch in the roof's outline, tab
  hanging free behind, loose line and smear under it. The rest: tailplane 17% too narrow and its front edge bent; side panes too long; nose
  leg's stay ends in the air; ramp has no front corner, its line steps seen from behind; loose line on the fin; wheel fairing's inner rear
  corner open.
  **All taken.** Wedge and tab are gone: the body's shoulders get squarer towards the wing and rounder again behind it, so the wing's front edge
  comes out of the skin and its underside sits on it, as the ref's rear view draws. The windscreen's section is a little peaked, with which
  front and side view agree on the panes to a pixel. Ramp and nose panel are drawn along a curve in space. The fairing's floor turns up into
  the belly at both ends and its contact line is computed. Nits taken: rear edge line, mirrored stains, pylon's foot and width, tip lines,
  streaks, fin's light line. Into `agreed`: where the tailplane stands.
- **Round 4**, 6,478 triangles, $0.79, 17 to fix, 7 nits; no part missing or misplaced any more. Paint with hard ends: dark rectangle on the
  belly, lens on the stern, notch under the wing's rear root (masks read the facets' normals). Root: no fairing in front, line hooks over the
  edge, roof panels' ends only drawn. Wing's front face too thin; edges without chips; tip caps' ends plain pale. Panes: row curves the wrong
  way, second pane 15% wide, V from above. Hump too near the ring line. Contact lines too thick at the wheel fairings and the tailplane. Nub on
  the ramp's line. Green flecks on the nose leg's stay.
  **All taken but the V** (into `agreed`: side and top view disagree). Masks go by the true round body's normal. The wing's section is blunt
  and hangs lower under its edge line. The roof panels end in two small rounded blocks; the fairing in front is a painted panel, a modelled
  one read as a spike twice. The belly's cloudy stains are gone, since its halves share the sheet. Ramp's outline closed by one curve across.
- **Round 5**, 6,494 triangles, $0.94, 11 to fix, 7 nits. Dark paint spills over the ramp's rear corners; roof panels' end blocks stick out
  twice too far; posts between the panes uneven, front pane reaches too far; tip caps' wear a dotted ring; chips on the flaps' hinge
  instead of the rear edge; pale patch inside the root line; smudge under the wing's rear root; fairing in front reads as a leaf; body too
  boxy, 7% too wide under the wing; engine 0.16 units too far forward.
  **All taken but the engine** (its front is a number of the brief; into `agreed`). The body's sides lean in above the widest line, by 9.5% at
  the roof. The wing's hidden first rib starts further back, so the wing leaves the roof where both lie flat. The fairing is open towards the
  wing, light above and shaded under. Nits taken: spinner, cowl's rear rim, bay outline, wheel openings, line across the fin's rear face.
- **Round 6**, 6,494 triangles, $1.06, 7 to fix, 10 nits. Fairing in front of the wing's root twice too long, its upper line open; dark line
  under the wing's front edge a sawtooth; tip caps square slabs from above; tip joint doubled; line on the fin's rear stops at the corner;
  roof panels' front line short of the root line.
  **All taken.** The front edge's line lies on the upper side's place, which is denser, and the underside went from 0.60 to 0.68 of the sheet's
  density. Tip caps are lenses. The wing's end face stuck out of the cap in front: that was the second line. Nits taken: hump narrower, chips
  finer, caps' ends rubbed, fin's rear corner, stay's foot, wheel openings clear of the cross line. Left: roof crown and body width (half
  width 1.79 is the brief's), fin's height (box), pylon over the wing's rear edge, pylon's foot.
- **Round 7**, 6,494 triangles, $0.97, 4 to fix, 7 nits. Ramp's outline 12% short, with a hook at its rear end; two joints across the wing's front
  strip that only one corner drawing hints at; front end of the pylon's foot ragged; tyre grooves kink at every facet.
  **All taken.** The ramp runs to the ref's px 852. The pylon's front end stands proud of the cowl over its whole width. Tyres are plain.
  Nits taken: fin's foot lines, nozzle rim (was painted over), spinner's light, streaks on the cowls' upper half.
- **Round 8, the cap**, 6,494 triangles, $0.83, 4 to fix, 8 nits. No dark piece under the nozzle; fan too deep behind the lip; root line stops
  short on the wing's front face; nose bay's plate wider than the gap between its doors.
  **All four done after the round, judged by my own eye only.** Nits taken: door's step mark, wider nozzle rim.
- **End**, 6,498 triangles, 90 px a unit, all gates 0, box 28.002 x 26.975 x 9.000. Eight rounds, $7.24; 20, 20, 12, 17, 11, 7, 4, 4 to fix. Not
  ended by two clean rounds, but by the cap.
- **Left:** the middle panes' lower edges bow up a little from the front, and the row is a V from above (the ref's views disagree); from the
  front the roof is flat across the wing's middle; from behind the pylon stays under the wing's rear edge; a faint pale sliver inside the
  root line in front; the root line is thin on the lower half of the wing's front face; grain a little stretched at the stern; no critic saw
  the last four fixes.
- **In my own modules, general enough to share:** a coarser packing grid (`Packed.GRID` 8: minutes to about 40 s on 2048 px), a draft switch
  (`_plane-draft`), lines measured to a curve in space (`run3`), masks by a round body's true normal (`round_normal`).
- Files: `military/plane-hand.glb` (checked: 6,498 triangles, one mesh, one material, 2048 px sheet, nothing emissive), `military/plane-review.blend`,
  sheet `Textures-src/military/Unused/plane.png`.
