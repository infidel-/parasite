# Models job log

One entry per iteration: phase, files, what changed, what was checked. Newest last.

## Phase 0: setup (controller)
- `models-src/city/kit_build.py`: `kit=<area>` for six more areas, `old()` + `compare` against the shipped glb,
  `blend`, `<name>@<art>`, `inside_out` in the report line. Checked with `turn bollard` only: 364 tris, holes 0, coplanar 0, islands 1,
  inside_out 0, texel_off 2 (the same on the unpatched kit: the bollard's own). `compare` and `blend` run too; `kit=`
  and `@art` not run yet.
- `models-src/old/`: the nineteen shipped glbs in scope, as built.

## Phase 1: lamp refs (controller)
- Two takes each of `street-lamp` and `street-lamp2`, sunburst high, edited off grey renders of the shipped meshes
  (`models-src/city/ref/street-lamp*-src-{1,2}.png`), $0.25. The user picked take 2 of both; copied to `street-lamp-src.png` and
  `street-lamp2-src.png`.

## Phase 3: generated sheet (controller)
- `textures-src/city/Unused/street-lamp-gen.png`: sunburst high, $0.07, painted over a drawn layout
  (`models-src/city/kit/street-lamp_layout.py`). Its rectangles' edges measure within 1 px of the plan.

## Phase 2: dead files removed (worker)
- **Files:** `art/models.json`, `src/render/RenderConfig.hx`, `src/render/facility/Facility{Style,Ground,Deco,Work,
  Debris,Kit,Roof,Area,Warm}.hx`; comments only, on the controller's OK: `src/_FittingKind.hx`, `tools/propstat.py`,
  `tools/models.mjs`.
- **Fourteen models:** manifest entries, `MODELS` rows (`lab-trolley` had none) and built glbs gone. The eight
  switches gone, the `true` branch kept (`FacilityKit` `yaw0` 0). `EXTRA` names `TOILET_PATH` and `CHAIR_PATH` in the
  same two slots. The hand models' notes no longer point at a removed entry or flag; tri counts in the `MODELS`
  comments are now read off the built glbs (bin 668, cone 392, dish 888, drums 636, toilet 652, chair 1,344).
- **Six orphan glbs** deleted from the build. `library/books` had no source glb to move.
- **Moved to `Unused/`:** 25 files in `facility/`, 1 in `cave/`, 3 in `city/`, 1 in `military/`. `sewer/drum*` stays.
- **Checked:** no removed key, label or flag left in `src`, `tests`, `examples`, `tools`, `parasite-mod-sdk` (its
  gitignored `externs-generated/` is stale until regenerated). One prose mention of `facility/trash-bin` left in
  `art/textures.json` `_style_doc`. Every manifest `src` exists and every label is built.
- **Seen, not touched:** `habitat/preservator`'s `emissiveSrc` file is missing from `models-src/`.
- **Build:** `make` in `src` passes: 77 runs, 0 failed; loc-test ok. The haxe server on 6000 was down; the worker's
  session runs one now. Not looked at in the live game.

## Phase 3: `street-lamp`, two arts (worker)
- **Files (store):** `city/kit/street-lamp.py` (mesh), `city/kit/street-lamp_sheet.py` (paints the sheet and cuts both
  emissive maps, 6 s), `textures-src/city/Unused/street-lamp-painted.png`, `city/city-street-lamp-{gen,painted}.glb`,
  `city/city-street-lamp-{gen,painted}-emissive.png`, `city/street-lamp-review.blend`. No tracked file but this log.
- **Mesh:** 500 tris, 0.771 x 2.180 x 6.400, both arts: holes 0, coplanar 0, islands 1, texel_off 0, inside_out 0. Post
  0.820 behind the box's centre. Glass centred 0.600 in front of it, z 5.593 to 5.953: the light's 5.6 is just inside
  its bottom.
- **Rounds:** 5 of mesh, 3 of paint. Hood and glass came down in height (first pass taller than the ref); a fourth bend
  segment paid for by the collar's bevel; rust and edge wear cut to about a third of the first painting.
- **Checked on the exported glbs:** every face stays 3 px inside its rectangle (17 did not before the last round); only
  the five panes (10 tris) touch the glass; the emissive maps are black outside it.
- **Off the ref:** hood about a third taller and glass deeper than drawn, so that the glass reaches the light at 5.6
  under an arm at 6.3; the glass bars are dark, as the sheet plan has them, where the ref's are dark amber.
- **To fit when wired:** `propstat` samples 73/85/94 (gen) and 79/90/98 (painted), brighter than 46-52; it suggests
  `baseColor` 0.30 and 0.27. Not looked at in the live game; no `make` run (the brief says none).

## Phase 3, fix round: the glow bleed (worker)
- **Emissive maps:** both lit over 544..991 x 544..863 only, 32 px inside the glass rectangle. The panes already lay at
  625..911 x 625..783, 80 px clear of that edge, so their UVs stay.
- **Mesh UVs:** nothing nearer than 8 px to the sheet's x = 0 (`WRAP`). The hood's arrises moved from `hoodtop`'s left
  edge to its right one; the collar's four rivets turned up to 4.4 degrees to stay on the drawn ones.
- **Checked on the exported glbs:** both arts 500 tris, all gates 0, same box and bulb, every face 3 px inside its
  rectangle. The painted sheet is unchanged. Not looked at in the live game.

## Phase 3: first build rejected by the user (controller)
- Live, slums: light and cone on the glass, broken and flickering lamps right, hairline bleed fixed. Then the user found:
  the arm over the hood, the framed glass (wants the old thin bowl, no lines), bolts too tall, light and clean, rust
  that breaks at every edge. All four were visible in the close-ups the worker and the controller had passed.
- The brief now has the critic loop with a stop rule, and wear painted by 3D position. Generated sheet dropped.

## Phase 3: `street-lamp`, second build (worker)
- **Mesh rewritten:** arm into the hood's back at half its height (6.228), hood top 6.4 the highest point; the shipped
  lamp's bowl; bolts 0.022 high (0.045 before); six low rivets; post an octagon with a corner to the front, as drawn.
- **Sheet rewritten:** `street-lamp.py` packs a place of its own for every visible face at 256 px a unit and writes
  `_street-lamp-uv.json`; `street-lamp_sheet.py` rasterises it to point, normal and part, and paints all from 3D fields.
- **Round 0 (own look):** rivets are spikes; chips and plate rust far too heavy; the bend's paint steps per segment;
  corner chips read as beads; rivet rust reads as lollipops; base too tall; collar and post thin; chips are almonds.
- **Round 1 (own look):** ink rings round, the post octagonal, a gap between; ink under rivets lost to rust; hood,
  cabinet and neck corners less worn than the ref; bolt pools too wide and one flat orange.
- **Critic loop** (10 rounds at most, two empty lists end it). The painter first took 114 s a run, now 13; a render of all
  views 15 s.
- **Critic round 1**, 19:06 to 19:09 (critic 79 s, 91k tokens), 21 faults: plate rust too heavy and hard; cabinet tapers
  too little; bend faceted; arm shows narrow bands, the ref two broad faces; glass narrow for the hood; hood skirt 15%
  deep; no step in the post at the collar; no contact line under it; its underside leopard-spotted; double line on its top;
  chips cut off by the post on the neck; smeared slivers on narrow post faces; rust breaks at a plate corner; rivets
  faceted, clean, haloed; paint too coarse; faces too alike in tone; near hood corner hardly worn; no seam at the arm from
  the front; post chips faint; collar rim weak; hinges long and blocky.
  Left: the glass's width, which is the user's number (0.52).
- **Fixed after it:** post and arm a hexagon (two broad faces from the ref's side; its tris pay for a 7-segment bend), a
  step in its width inside the collar; cabinet tapers to 76%; hood skirt 9% lower (lip 6.08 to 6.15); rivets wider and
  lower; plate rust thinner and see-through; contact dark under the collar; grain at texel size; wear kept off the post's foot.
- From here `tools/loop/review.py` judges, and its count starts at 1. `street-lamp_views.json`: anchors moved to the new
  heights; added to `agreed`: the fixed box and post, dark bolts, the parallel camera, the slip on the drawn cabinet.
- **Round 1**, 14:12:41 to 14:14:18 UTC, $0.50, 10 to fix, 9 nits. Fix: neck too wide for the cabinet; collar's rust has
  no peaks on the ref's side; post under it nearly clean there; a run cut at a post corner; rivets unalike; arm and upper
  post bare; hood's front corner too little worn; its left corner in specks and a bar; plate rust stops at a corner; plate's
  top edge without bare metal. Nits: speck at the post's foot; collar 10% tall; neck should taper; no chips on the lower
  post and low on the cabinet; a blob under its top; a lone chip on the hood; lock flat; grain streaks on level faces.
  All taken: runs and chips now stand at listed places (the ref's own on the sides it shows), read by angle or in plan.
- **Round 2**, 14:17:17 to 14:19:08 UTC, $0.51, 3 to fix, 7 nits. Fix: rust spokes on the collar's underside; stain under
  the collar stops at a post corner; chip outlines in square steps. Nits: collar wide for the post; its drip blunt; post
  nearly at the neck's edges; cabinet a bit tall and upright; front edge not worn low; a heavy square chip on the rear left
  edge; bolt tops rusty with an oval ring. All taken: peaks kept off the underside, the stain goes all round, chip edges a
  texel wide; collar 0.146, cabinet top 0.80, hex bevel on the bolts.
- **Round 3**, 14:21:17 to 14:22:59 UTC, $0.48, 9 to fix, 7 nits. Fix: ledge round the neck half as deep as drawn; door 9%
  short, its right edge upright, its upper hinge low; arm and post show three faces, the drawing two, with the edge at 56%;
  rivets turned 8 degrees; a ring-shaped chip on the hood; cabinet chips too big and hard. Nits: post thin; rust spots on
  the plate's top edge without a cause; an arrow-shaped chip; wide shadow at the cabinet's foot; rivets angular; no rust
  under the collar's rim on the left; hinges and lock flat.
  Taken: post and arm are SQUARE (as on the shipped lamp; its edge falls at 56% from the ref's side), the tris saved go to
  seven-sided rivets and two hinges as geometry; collar turned 7 degrees; the rest in the paint. Left: the post's width
  sits between the drawing's base (0.125) and its head (0.155), which don't agree.
- **Round 4**, 14:26:48 to 14:29:04 UTC, $0.56, 10 to fix, 9 nits. Fix: hood's back slope too shallow (the drawing's top sits
  back); post's corners razor-sharp, its foot drawn round; rivet heads clean over rusty rings; a block-shaped chip on the
  hood's front corner; stain under the collar broken at a corner, its shadow a hard band; rust patch at the rim without a
  source; bolts too near the plate's corners; bolt tops read as sockets; plate rust in even steps. Nits: wear small at the
  cabinet's front corner; neck clean; taper; plate 12% thick; lock low; hinges square; crease line unbroken; rim rust thick;
  smeared patches on the plate's edge.
  Taken: hood inset 0.125 in front, 0.05 behind (the shipped lamp's own numbers are 0.16 and 0.055); post a square with broken corners; the
  hinges painted again and the rivets low cones, to pay for it; the rest in numbers and paint.
- **Round 5**, 14:32:48 to 14:34:38 UTC, $0.50, 5 to fix, 8 nits. Fix: rivets end in a point; collar 18% too tall; lock too
  near the door's edge; right side of the plate clean under its bolt; left side has half the rust drawn. Nits: a third
  facet down the post and arm; hard lines at the cabinet's and neck's foot; a drip on a post corner; rust over the rivet
  heads; weak rim; ruler-straight hood corner; thin chip at the cabinet's corner; two arm chips alike.
  All taken: rivets have a wall and a flat face again; only the post's two front corners are cut, which pays for them and
  leaves the arm's top edge crisp, as drawn; collar 0.13 high.
- **Round 6**, 14:36:48 to 14:38:17 UTC, $0.46, 3 to fix, 7 nits. Fix: plate rust ends dead on the front corner; post's
  section wrong (two hard edges in front, none behind, foot drawn round); two rivet faces blotched with rust, their ring
  clean. Nits: joint shadows end square; hexagonal rivets; no gap line and a thin drip under the collar; hood's side chip
  fat; cabinet's corner chip heavy; door narrow at the top; collar a little low.
  All taken but the rivets' outline (no triangles for rounder ones; they got the light rim): the upright post has four round
  corners, shaded soft, and runs square into the bend; the step hidden in the collar went to pay for it.
- **Round 7**, 14:43:06 to 14:45:07 UTC, $0.62, 4 to fix, 8 nits. Fix: the post's foot and its seam at the collar should be
  one even arc; the rust on the collar's rim stops at the edge; a rust tongue cut at the plate's corner; the hood's rear
  corner chip tall on one face, thin on the other. Nits: arm 10% narrower than the post from the front; no crisp line down
  the post; drip long; side rivets grey; hexagonal rivets; hinges and lock flat; cabinet's chips alike; hood's corner line even.
  Taken: section nearly round with the drawing's facet line painted on it, a longer change to the square arm; all noise at a
  corner read the same from both faces; the rest in paint. Left: rivets' outline and flat hinges (no triangles).
- **Round 8**, 14:47:51 to 14:49:48 UTC, $0.60, 6 to fix, 6 nits. Fix: post 10% wider at the bend than at the collar, seen
  from a corner; arm 12% narrower at the bend, seen from above; two rivets orange all over; door tapers twice too much; the
  back's chips are even dots; plate rust breaks at the front left corner. Nits: cabinet's corner chip; low chips wide; rim
  stain on top of the collar; soft line under it; coarse grain; flat hinges.
  Taken: one section from foot to hood, a square with cut corners, shaded round, the drawing's crisp edges painted on it;
  the bend in 5 steps instead of 7 pays for it. The rest in paint. Left: grain, hinges.
- **Round 9**, 14:51:57 to 14:53:47 UTC, $0.50, 2 to fix, 4 nits. Fix: the lower post is 8% wider than the upper, stepping
  inside the collar; the rust on the collar's rim stays on one face. Nits: side rivets light; a thin rust spike at the
  plate's front corner; cabinet's foot 71% of the plate, drawn 75%; hinges and lock flat.
  All taken but the hinges: the step costs 16 triangles, paid by the back, where the two rivets nobody had drawn are one,
  opposite the front pair. The corner's texels were already equal on both faces, height for height; the spike is lower.
- **Round 10, the last**, 14:55:29 to 14:57:08 UTC, $0.48, 2 to fix, 7 nits. Fix: collar 12-15% too low for its width (round 5
  had it 18% too tall); the stain under it stops at a corner of the post, seen from behind. Nits: a loose smudge there; ink
  round the post uneven; rim stain larger than drawn; hexagonal rivets; a clean gap under the front bolt; neck worn only at
  its corners; lock soft.
  Both fixed after the round, and the smudge with them: collar 0.144 high, between the two verdicts; stain wider at that
  corner. **No critic has seen that state**, only my own look at the sheets.
- **Closed at the cap: 10 rounds, never two clean ones in a row.** Critics $5.21. To fix, by round: 10, 3, 9, 10, 5, 3, 4, 6, 2, 2.
  `PIECE city-street-lamp-painted tris 496 0.771 x 2.180 x 6.400 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
  In the glb: x +-0.3855, y 0 to 6.4, z +-1.09. Emissive lights the glass alone, one colour (251, 193, 122), 34 px inside
  its rectangle. Glass 0.516 x 0.536, bottom 5.77, middle 0.655 in front.
  Exported `city-street-lamp-painted.glb`; `street-lamp-review.blend` holds the old and the new one. No `make`, no game check.
  Left: hinges and lock are paint and rivets six-sided (4 triangles free of 500); the bend is 5 steps, a little angular
  close up; the nits of round 10 but the smudge. Leftovers of the first build, not removed: `kit/street-lamp_layout.py`,
  `city-street-lamp-gen.glb`, `city-street-lamp-gen-emissive.png`.
- **Widths in the full view** (px, drawn against built, the lamp's height equal within 1%): plate 307 against 252, 18% narrower;
  hood 363 against 403, 11% wider. Plate: drawn it is 0.66 square; the box's back (1.09) and the post's place (0.82) leave 0.54
  for a square one centred on the post. Across, the box has room (0.77), so 0.66 x 0.54 would fit (8% narrower in this view),
  or 0.66 x 0.60 with the post 0.03 off its middle (4%). Cabinet and neck were scaled down with the plate, by choice: their
  height is not locked. Hood: its width is the box's (0.77); its length, 0.98, keeps the drawn proportions.

## Phase 3b: `street-lamp`, the head from below (worker)
- **Files (store):** `city/kit/street-lamp.py`, `street-lamp_sheet.py`, `street-lamp_views.json`, `_street-lamp-uv.json`; the
  sheet, the emissive map, the glb and `street-lamp-review.blend` made again. No tracked file but this log.
- **Hood:** four round corners through its whole height, radius 0.1 at the lip and 0.06 at the top, two segments each. Normals
  are set by hand: flats stay flat, the corners turn between them. Box, heights and slopes as before.
- **Glass:** a tray in the exact middle of the underside (x 0, y -0.6), 0.57 x 0.72 at the hood, flat bottom 0.46 x 0.59 (0.81 of
  it) at 5.84, corners in three segments. Dark border 0.10 at the sides, 0.13 in front and behind. All its normals point
  straight down, so it takes one even light.
- **Paint:** distances now run to the outlines as built; the painter reads the shaded normals round the corners.
- **Own look, before round 11:** a hairline ridge up each round corner; glass boxy from the front (was at 5.81).
- **Round 11**, 15:09:46 to 15:11:08 UTC, $0.48, 3 to fix, 6 nits. Fix: a dark band on the plate's front face, and its rust gone
  (one cause: the glass's hidden top was larger than the place kept for hidden faces and was painted over the plate); wear on
  the hood's front corner far too heavy. Nits: hood's other corners stamped; six-sided rivets and their uneven rust; stain
  under the collar; rust spot on its rim; bolts near the cabinet; chips on the cabinet's back.
  Taken: the three and the hood's nit. Left: the rest, all on parts the user called ok.
- **Round 12, the last**, 15:12:33 to 15:14:12 UTC, $0.58, 0 to fix, 7 nits. Hood: front corner's chip wide, its line broken half
  way up, the left one's line ends blunt. Elsewhere: collar 10% tall, side rivets, ink round the post, rust at the front bolt.
  The three on the hood fixed after the round: **no critic has seen that state**, only my own look. The other four left, as above.
- **Closed at the cap of 12: one clean round, not two in a row.**
  `PIECE city-street-lamp-painted tris 560 0.771 x 2.180 x 6.400 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** 560 tris, x +-0.3855, y 0 to 6.4, z +-1.09; lit patch 156 px square, 34 px inside its rectangle,
  the glass's UVs at least 5 px inside that; no two charts share a texel. Base, bolt, collar and door views against the build
  the user accepted: no pixel differs by more than 1 of 255 (10 on the door and back sheet). No `make`, no game check.
- **Images:** `/tmp/parasite-review/city-street-lamp@painted/final3b/` (`BELOW-shipped-left-new-right.png`, and every sheet of the
  final state); round 12's own in `12/`.

## Phase 4: `street-lamp2` (worker)
- **Shared code:** `models-src/facility/paintlib.py`, one file for both halves: `Charts`, `loft`, `solid`, `block`, `ngon`, `rounded`,
  `finish` in Blender; `Texels` (noise, distances, edge light, contact), `raster`, `bleed`, `run` under python3. New in it: `finish`
  lists the mesh's sharp edges for the painter, so edge light needs no hand-written distances; stacked patches may be
  rectangles and scaled. The accepted `street-lamp` files are untouched.
- **Files (store):** `city/kit/street-lamp2.py`, `street-lamp2_sheet.py`, `street-lamp2_views.json`, `_street-lamp2-uv.json`;
  `textures-src/city/Unused/street-lamp2-painted.png`; `city/city-street-lamp2-painted-emissive.png`.
- **Read off the ref:** the head leans 12 degrees (the box edges give 12 to 13.6), 0.276 thick, 0.988 long, its seam at 73%; the cabinet
  is six-sided with a corner to the front and its door on the front right face; collars six-sided, 0.408 across, at 4.02 to 4.25 and
  4.78 to 5.01. Base view solves at az 42.5 el 32.5, head at 40.5/31.5, below at 37.5/-20, the whole lamp at 40/26.
- **Own look, before round 1:** ink pools round the post (its cut corners were taken as round), chips too big, streaks on the head too
  heavy, keyhole a blur (hinges and lock now at 1.8 times the density).
- **Round 1**, 15:55 to 15:57 UTC, $0.70, 8 to fix, 7 nits. Fix: contact line at the upper step doubled; arm's crease starts from
  nowhere; blotchy halo round every joint; no shadow band under the collars; run-off streaks cut off hard; keyhole small; hinges
  boxes with cross lines; seam's light line steps at the head's corners. Nits: ring in the lock; lone chips; cabinet's edge
  lines strong; grain furry; arm straight, then bent; upper step wide; ribs wide.
  All taken: hinges are six-sided pins (paid by a ring of the post), the arm is one curve from collar to head, the head's sides lie in
  one strip on the sheet, grain is random per cell instead of smooth noise, chips gone, contact lines thin; the rest in numbers.
- **Round 2**, 15:59:55 to 16:01:35 UTC, $0.57, 1 to fix, 8 nits. Fix: the ribs' far ends stop too far from the head's back. Nits: upright
  above the collar short; shadow under the collars deep; a hard-edged band over the door; streaks on the head and cabinet; rib
  shadows ragged; keyhole blocky; hinges 8% long; steps 7% low.
  All taken but the steps, whose heights (0.13, 0.23) are the brief's.
- **Round 3**, 16:02:13 to 16:04:02 UTC, $0.59, 2 to fix, 7 nits. Fix: streaks down the head's round corners; the lock's dark ring uneven.
  Nits: keyhole soft; rib ends framed; door gap uneven; the post's edge at 55% of its width, drawn at 33%; steps a tenth low;
  smudges at the feet; faint bands on a collar.
  All taken but the keyhole (the sheet has no more texels for it) and the steps (the brief's heights, now in `agreed`). The
  arm's crease lies on a mesh edge now, a corner of the cut, and is painted along the mesh's own steps.
- **Round 4**, 16:05:14 to 16:06:40 UTC, $0.54, 2 to fix, 5 nits. Fix: the lock's wall black, so the disc seems to float from the side; its
  dark ring hidden below by the raised disc, thick above. Nits: ring in stair steps; hinges blotchy; grain slants on the
  cabinet's sides; dark lines at the feet of cabinet and step; collars as dark as the post.
  All taken: the ring is painted on the disc's own front, which is as wide as the ring now; grain is random per texel.
- **Round 5, the last**, 16:07:32 to 16:08:58 UTC, $0.54, 2 to fix, 4 nits. Fix: the arm is eight-sided, drawn square; the lock's disc sits on an
  octagon, so its ring is uneven. Nits: keyhole soft; hinge ends capped; shadow under the collars scalloped; ribs spread 6% wide.
  All taken after the round but the keyhole: over the bend's first five steps the post's section turns from eight-sided into a square one (0.19 wide,
  corners cut 0.02); the lock has twelve sides, paid by one step of the bend (9 now); shadow level, ribs at 0.095.
  **No critic has seen that state**, only my own look.
- **Closed at the cap of 5: no clean round.** Critics $2.94. To fix, by round: 8, 1, 2, 2, 2.
  `PIECE city-street-lamp2-painted tris 500 0.749 x 2.288 x 6.400 holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`
- **Checked on the exported glb:** 500 tris, x +-0.3745, y 0 to 6.4, z +-1.144, panel on the +z side (0.51 x 0.80, border 0.095). Glow one
  colour (255, 250, 191), 34 px inside its rectangle, the panel's UVs at least 6 px inside that; two triangles touch it.
- **Off the ref on purpose** (in `agreed`): ribs centred, collars square to the lamp, panel larger and pale, no painted-in left light;
  cabinet 0.49 wide and steps 0.13 / 0.23 high by the brief, both about a tenth under the drawing.
- **Images:** `/tmp/parasite-review/city-street-lamp2@painted/final/` (`BELOW-`, `HEAD-`, `GAME-`, `FULL-shipped-left-new-right.png`, and every
  sheet of the final state). `city/street-lamp2-review.blend` holds old (turned to face -y) and new. No `make`, no game check.
