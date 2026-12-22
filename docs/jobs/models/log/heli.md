# `heli`: kit `military`, the parked utility helicopter (worker `w-heli`)

- **Files (store):** `military/kit/heli_shape.py` (the skin as rings of points, shared by mesh and paint), `heli.py` (mesh), `heli_sheet.py`
  (paint), `heli_views.json`, `_heli-uv.json`, `_heli-pack.json`; `textures-src/military/Unused/heli.png`, 2048 px, 128 px a unit.
- **Read off the ref:** side view 0.02394 units a px along (box length from the blade ahead to the tail rotor's tip) and 0.02426 up; front and
  rear 0.0243 across; top 5% short across. Rotor's middle y -2.5, body half width 2.24 (shipped glb 1.70: the ref draws it wider in all
  three views, inside the box), skids' outer edge 2.43 (shipped 2.26). Corner views solve at az 42.1 el 25.7 (50.8 px a unit) and az 222.6
  el 27 (51.6), the body to 10 px, rotor tips and stabiliser off by up to 45 (the drawings have perspective).
- **The fixed length** (24.124) leaves 9.56 for the blades along the body against 10.23 across: the one blade is set down 6% shorter there.
- **How it is built:** 29 rings from the nose to the boom's end; each is a section of 16 points a side (ridge, spine's edge and foot, shoulder,
  flank, belly corner, keel) whose corners are round on the cabin and sharp on the boom. The nose's rings are bent as the top view draws the
  screen. Every point carries the flat's own direction. Lines are painted by position in the side view's own pixels.
- **Own look, before round 1:** flank an octagon from ahead (the cockpit's side windows stand in a plane of their own now); specks like measles;
  hood squeezed on the sheet (projected along the wrong axis); screen edges wavy between the mesh's columns; black box round the stabiliser's
  root; box fronts inked over; housing's rear too broad. 6,592 triangles brought to 5,476. All fixed.

## Round 1: 36 to fix, 6 nits

Nose and glass
- Chin windows: seam at a quarter of the width, chips broken off there, too wide and square. Sides and front now read the same noise at |x|; outline redrawn narrower and taller with a pointed upper outer corner.
- Tone step at the screen's lower outer corner, wavy step across the door: crease of the door's ledge softened, noise shared by both charts.
- Door's front seam ended in open paint: now starts at the window's lower corner.
- Nose seams stopped short, cross seam too thick, sill stubs: seams run down to the cross seam; every joint is now measured along the surface, so it keeps its width where the skin turns away.
- Gutter line ended in a blob: runs round the roof's corner under the screen's top.
- Screen panes: wider, top edge drops less.
- Skylights: level ovals as seen from ahead, laid out by the roof's own slope.

Housing and exhaust
- Upright intake missing: the front faces of the side boxes were wound inward and so not drawn. Turned; the build now prints an error for any two faces wound against each other (the kit's `inside_out` does not see it).
- Louvres cut by the roof: raised, green strip under them. Double line at the foot: one line on the real joint.
- Rust in mid panel: thin streak along the corner by the exhaust. Soot: longer, darker, streaky, no break at the folds.

Rotor
- Blades too thin from the side: 0.066 to 0.082. Tail rotor's tips shortened. Metal darker, worn edges brighter, gaps near black. Hub cap: dome with four lugs and a bolt.

Tail
- Stabiliser: chord to px 924, root line follows the boom's side, panel outline closes, small chips at corners and edges only.
- Fin: stands on the spine's flat top, joint where the two really meet; foot wider from behind; cap seam straight, rivet off the line.
- Boom's end: rounded without ridges. Spine's foot seam runs from the cabin joint to the tail.
- Tail end faces were at half density (texel_off 4): own chart, 0.

Gear
- Cross tubes thicker, drop in a round quarter arc from the belly's outer corner, line and shade where they enter, foot clasps the skid. Skid's front ends higher, rounded.

Paint
- Rivets round on the surface everywhere; specks in mid panels removed; rivets only along joints; no large blotches on the belly.

Nits: tail rotor's shaft short and grey, skid ends rounded, aerial neutral grey, cover on the housing has a rim, thin seam meets the one above. Blade's edge wear cut down.

After: tris 5472, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0.

## Round 2: 20 to fix, 8 nits

- Skid fronts were a pipe elbow: now a sweeping curl, tip leaning ahead; rear ends with a thicker cap.
- Skylights egg-shaped: shorter, less lean. The ref's views exclude one another here (upright from above, level from ahead); written into `agreed`.
- Chin windows: top edge nearly level, squarer front corner; chipped rim all round, one scratch at the top edge.
- Door lines jogged at the crease under the windows: the flank now leans out evenly, no ledge. That also took away the dark patch with hard edges beside the screen (shading of the twisted faces there).
- Gutter line runs on under the lip over both screens. Centre seam runs down the post between them.
- Rust: duller, one streak that fades out; the tint on the housing's rear face is gone.
- Soot: one stain over the spine, its sides and the roof, and ahead along the housing's foot; the blotch on the housing's corner reduced to its foot.
- Louvres at the ref's size (24.5 px high); the roof beside the boxes lowered so that the boxes reach down to it.
- Step beside the sloping front: joint runs its whole height and over the back; no edge light there.
- Cover and fairing apart by a strip of green, cover longer.
- Fin: straight leading and trailing edges down to the base.
- Boom's end: a clear end face behind a crisp edge with a light line.
- Dark patch under the boom: contact shade of the fin and the housing fell through onto the belly (one mask's name used twice in the painter). Fixed; the belly is even now.
- Belly's cross lines meet the side's lines beside the front legs.
- Legs and skids in one grey, light along the tubes' tops; legs thicker.
- Smudges on the roof: large noise taken off everything that looks up or down.
- Door handle: green, inside its plate.
- Nits: run-off streaks nearly gone; chips follow the stabiliser's edges, more wear on the fin and the yellow tips; tail rotor's shaft grey; intake slot with a green border; exhaust thinner, tapering; metal lighter, light runs on the mast, plain sloped flange; rudder's joint ends in a hook on the boom.

After: tris 5344, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0.

## Round 3: 12 to fix, 7 nits

- Tail rotor's shaft hung in the air: a small green gearbox stands on the fin's cap and holds it, joint line at its foot.
- Soot broke off on straight edges: the painter's distance helper only reaches 4 px past an outline, so the field was cut there. The soot has its own field now: dark under the pipe, rays out over spine and roof, ahead along the housing's foot.
- Skylights lemon-shaped: drawn as a clean oval in a plane leaning 40 degrees between the front and the top view, taller.
- Legs: oval in section (thin from ahead, wide from the side as drawn), a flared foot that lands on top of the tube.
- Skid curl: a J as in the side view, tip nearly upright.
- Skids darker than the legs, light broken line along the top, worn bright underneath and at both ends. The ref wants this in three views; written into `agreed`, as round 2 asked for one grey.
- Chin windows: dark outline, thin unbroken pale rim, strongest above, three fine scratches.
- Body too clean: narrow chips along the roof's edge, screen's foot, sill and boom's edges; short scratches and dark nicks beside the joints.
- Rudder's joint runs unbroken over the spine's side to its hook. The ring joint no longer crosses the spine's top alone.
- Boom's end: one flat face behind one edge; the fin's shade that made the dark triangle ends before it.
- Housing's corner: one thin line; the sloping front narrower at its back, so the box's own face shows.
- Nits: flange plain with an upright rim. The pale band on it was the collar's edge light: two rings of one turned part lay on the same place of the sheet. Every ring has its own place now, on the hub as well. Aerial flat-sided on a square foot; cover plain dark; fairing greyer; more contrast on hub and mast; screens' upper edge flatter. Stabiliser's depth stays with the side view (in `agreed`).

After: tris 5380, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0.

## Round 4: 12 to fix, 7 nits

- Pillar twice too wide, screens too small: measured again off the ref (glass corner at 231, 1051 and 266.5, 985; mine stood at 225). The nose's bent rings moved there, the door's glass plane a little further in; panes 60 px high.
- Screens' upper edge: parallel to the lip. The side view lets it fall 9 px, the front view draws it level; side view kept, in `agreed`.
- Light on the screens: follows the bent frame and has soft edges, no crooked polygon.
- Door seam began with a hook: in the ref it runs up the pillar to the gutter. One line now, from the gutter to the belly.
- Soot: one soft grey-brown stain instead of rays; the spine's steep side takes less, so no hard border at its foot.
- Housing's foot: the roof's own painted line did not lie on the real joint any more. One line, taken from the true distance to the roof.
- Rotor's clamp blocks are short cubes at the discs' rim, the round column shows between them; black bands gone.
- Spine's foot line thins out ahead of the fin.
- Underside: rivets along joints and edges, chips on its corner, lengthwise oil streaks, dirt behind the joints, a few scratches. A first try with chips all over read as speckle and was taken out.
- Scratches: fewer, of different length, each by a joint, a handle or an edge.
- Nits: thin wear on the lip, most at its corner; chin windows chipped along the top and bottom edge; skids even grey; thin line at the legs' feet; fin with a small curved foot ahead; stabiliser's corners scuffed. Exhaust stays with the side view (in `agreed`).

After: tris 5408, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0.

## Round 5: 11 to fix, 8 nits

- Clamp blocks hung free of the drum: a narrower neck ties each to it, the lower disc raised up to the blocks. The drum still shows between them.
- Housing's rear corners hung down as teeth: its foot reached out over the falling roof. Foot drawn in towards the exhaust, straight joint line.
- Soot: one dark stain under the pipe that goes out in streaks over the spine's edge, the roof and along the housing's foot.
- Lip, shoulder and boom edges: a thin bright line with few nicks instead of blobs.
- Chin windows: fine broken rim all round, a branching scratch from the upper edge.
- Gutter: one line round the roof's corner, its corner point lies on the skin now.
- Door's front line jogged at the post's foot: the foot stood 8 px inside the door there. Nose's flank narrower (as the front view has it), post's foot further out; the line keeps its width.
- Specks on the band under the sill: gone.
- Fin: leading edge straight to the joint, a curved fairing under it that belongs to the boom, as drawn.
- Stabiliser: bare patches at the outer corners, chips along the tip.
- Door windows from ahead: turned in. The front and the top view differ by 10 px here, the model stands between them (in `agreed`).
- Nits: chin windows narrower; boom one even green; its end rounded; blade edges darker; hub's dome higher with bigger lugs; skids worn bright at both ends and underneath; cracks round the mast's flange.

After: tris 5468, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0.

## Round 6: 8 to fix, 8 nits

- Soot asked for as streaks in round 5, as one soft smudge now: soft and continuous, darkest under the pipe, only its outer edge a little streaky. The hard triangle beside it was light, not paint: the spine's edges turned sharp at the housing already; they do so further aft now.
- Shade along the housing's side ended in a cut rectangle: it reached further than the painter's 4 px margin. Kept inside it.
- Hub's cap too tall: low as in the front and side view (round 5 had asked for the corner view's dome; now in `agreed`).
- Stabiliser's corners: thin light edge with a few chips, no blob.
- Fin's foot: the fairing takes the spine's own light, no facets; joint closes round the front.
- Tone step on the post: the normals turned within 4 px there; the turn has more room. Door's line runs through.
- Rear belly and boom's underside: lengthwise dirt only under the cabin (seen from behind it stood as blocks), half the rivets.
- Rust: one run from the rivet to the rear edge.
- Nits: chin rim mostly unbroken; chin windows and the nose's flank narrower; light line runs on to the boom's end; tail hub larger; one tight line at the stabiliser's root; short thick ticks round the mast's flange; light rim on the pipe, a few scuffs on the skids.

After: tris 5468, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0.

## Round 7: 9 to fix, 8 nits

- Tail hub too big (round 6 had it too small): radius 0.305, between the side view's and the rear view's.
- Boom's end: a clear, slightly domed face behind one crisp lit edge; the shoulder's light line meets that edge and stops.
- Pale band on the fin's back above its foot: the fairing's own normals reached onto the back face. Not any more, one tone down to the tail.
- Soot: blotchy and grey, darkest under the pipe, trailing ahead along the housing's foot, fine streaks only faintly at the edge.
- Rust: three streaks that meet at the pipe's edge, a stain round them and along the rear edge.
- Roof joint at the big door: two lines lay 0.7 px beside each other. One line, rivets moved out of it.
- Boom: joint through the latch crosses the deck and the ridge, a second one crosses the deck ahead of the stabiliser.
- Row of pale dashes under the sill: gone.
- Skids: one continuous light line along the top that follows the tube round its bend; loose smudges gone.
- Nits: housing wider at its foot; cover with a crisp rim and a soft tone; chin panes even; latch as a tray with a bar; no black line under the lip's middle, rivets there; softer joint under the gearbox; stabiliser's corners worn a little more.

After: tris 5468, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0.

## Round 8, the last: 5 to fix, 6 nits

Fixed after the round and looked at in the review's own renders; no critic has seen them.
- Soot: one cloudy stain without streaks; it crosses the spine's edges and the boom's joint unbroken.
- Rust: darker, thinner, goes on round the housing's rear edge onto the narrow face about the pipe.
- Joint through the latch runs over the spine's side wall as well.
- Line under the lip: the whole width again, thinner towards the middle (round 7 had asked for it to go).
- Stabiliser: chips brightest at the corner, running out along both edges.
- Nits done: aerial's foot narrower, ticks only behind the mast on one side, fewer scratches on the roof.

Left, on purpose:
- Boom's end is a clear face with a crisp edge. Rounds 3, 5 and 7 wanted that, rounds 4 and 8 a softer end; the rear corner drawing shows the edge.
- Gearbox is a small block with bevels, the drawing has a rounded hump.
- Light on the screens bends a little where the screen bends, seen from the side; straight from ahead.

Final: PIECE heli-hand tris 5468, 20.451 x 24.124 x 9.000, holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0. Eight rounds: 36, 20, 12, 12, 11, 8, 9, 5 faults, $7.71.
Exported heli-hand.glb and heli-review.blend.
