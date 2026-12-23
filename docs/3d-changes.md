# 3D render changes — running log

Append-only. One entry per experiment, ~25 lines: what changed, the measured numbers, the trap, the
verdict. Settled outcomes only. Every entry needs a matching row in
[`3d-render.md`](3d-render.md)'s verdict table, or it is invisible. Earlier entries are in
`3d-changes-2026-11.md` and its predecessors.

## Cult base: the other ten organs as Meshy 6 cuts (`ObjModel.turns` for the spine turret)

**Changed:** the remaining organs (flesh block, rat nest, crusher, garbage heap, body storage, cauldron,
rib wall, rib gate, spine turret, blood trap) went through the Cor's route. Each source was keyed off
its grey backdrop, re-laid on black and lifted to subject p50 72 (`ref_black.py`), then sent to
`meshy_image_to_3d` with poly_count 100k. That cost $8 for 10 runs, all fired in parallel and all
done in ~10 min. Each run is labelled `cult/base-<name>` in `art/models.json`: the 2x2 organs are cut
to 20,000 tris and the 1x1 ones to 8,000 (a quarter of the screen area), all at tex 1024, error 0.05,
roughness 0.3 and baseColor 0.7 (the rib gate at 0.55).
`ObjModels.cultOrgan()` builds each row: FRONTAL, the Cor's sheen-only `anim`, and for 2x2 organs the
Cor's swell + twist + billow plus `off` [2,2]. The 1x1 bone pieces and the puddle hold still. Their
`_part` keys join the Cor's skip row.

Numbers:
- Meshy returned 790k–1.98M tris per model, each 1 mesh (it ignores poly_count, as with the Cor).
  Albedo luminance was 76–86, against the Cor's 79. Outliers: the rib gate at 103 (bone-heavy, hence
  baseColor 0.55) and the blood trap at 62.
- Heights come from the Cor's ratio of model width to atlas width (8.4 world per 120 px), capped at
  the Cor's 6.2: flesh block 4.3, rat nest 5.8, crusher 5.9, garbage heap 4.8, body storage 6.2
  (capped from 7.9), cauldron 5.1, rib wall 2.6, rib gate 3.2, turret 2.4, trap 1.6.
- Built glbs are 2.8–3.7 MB each.

Traps:
- The body storage's pale hanging bodies sit within 30 of the grey backdrop, so the default key
  (30/50) half-erased them to dark grey. That source keys at 12/18 instead.
- Meshy baked green specks (5.7% of the crusher sheet, mostly in the maw) that the drawing never had.
  `texSrc` is that sheet with hue 60..200 recoloured to dark flesh red at the same luminance.
- The spine turret faces one of four ways. `getModelKey` appends the direction, and one row carries
  `turns` [π, π/2, 0, -π/2], indexed like its keys and added to the yaw in `build()`: one batch for
  all four facings. The Meshy barrel faces +Z (south, toward the camera). Live check: north shows its
  back, east and west point sideways.
- Organs built mid-area appear at once: `buildSelected` → handover rebuild, no reload needed.

**Verdict:** landed. Every organ reads off its drawing. The scale-by-atlas-width rule held live with
no per-organ refit.

## Cult base Cor Nefandum: re-cut by Meshy off `cor-nefandum-3`

**Changed:** after the other ten organs landed, the Cor read different from them. Its drawing
(`cor-nefandum.png`) is plain smooth skin lobes, while the ten are drawn busy. The ref prep was not
the cause: the first Cor ref and the garbage heap ref both measured subject p50 72/71, on black at
1254². The sibling drawing `cor-nefandum-3.png` has the same silhouette, plus veins, cartilage webs
round the eye and maw, and paler skin. One Meshy run ($0.80) off it, keyed and lifted the same way
(p50 75 → 72), now feeds `cult/base-cor-nefandum`. The label keeps its 20k tris, tex 1024, roughness
0.3 and baseColor 0.7. The first cut stays in models-src as `cult-base-cor-nefandum-meshy.glb`.

Numbers:
- Meshy returned 1,103,334 tris in 1 mesh (asked 100k), cut to 20,000 at 52 texels/tri. The glb is
  3.5 MB, dims 8.62 x 7.71 x 6.2 (was 8.35 x 8.05).
- Eye emissive: `--box=-0.13,0.17,-0.14,0.21,0.2,0.9 --key warm --keylo 0.3 --modulate --tint ff0000`
  keeps 188 tris with bleed 0.
- Rebuilding with the map changed no positions or UVs (diffed against the build without it), so a
  mask cut on the first build holds.

Traps:
- This drawing's eye is painted dark red, not lit. The modulated marker came out at R p50 112, against
  192 on the first cut, which would dim the `PropLamps` glow. The lit texels are scaled by 1.71 after
  the bake (no gain flag in `emissive.py`).
- The halo quad's old y 0.63 / z 0.42 sat on the eye's lower rim. The new eye sits at 0.505 h up and
  0.236 h proud (area-weighted centroid of the keyed tris; the box mean said 0.515 / 0.24). The game
  camera pitches 65°, but its ray to an organ 3 rows north slopes ~52° (perspective), so a quad dz
  nearer must rise dz × 1.27. z 0.37 (the body front in reach is 0.316 h) → y 0.675. Fitted live by
  patching `ObjModels.MODELS` rows in memory: `drawCore` reads `core.y`/`z` every frame.

**Verdict:** landed. The Cor now matches the other ten organs' detail level, and the halo sits on the
eye at both the game camera and a close 53° view.

## Cult base organs: a faint heartbeat (`PropFlesh`), the rat nest sunk into the floor

**Changed:** variant A of the flesh-shader bake-off now ships as a new `flesh` column on `ObjModel`,
consumed by `PropGlow` (same hook chain, key suffix `F`, warmed through `patchRow`). Two keys of the
prop's own linear albedo, max'd: a crevice key (luminance 0.012..0.035 falling × redness R/(G+B)
1.3..2.2) and a vein key (darkness against the base map sampled at mip bias 3, 0.35..0.65, × redness
1.2..2.0). They glow 0xff1030 on a lub-dub beat whose phase is the distance from a core (0.8 cycles per
height), so it travels outward. The Cor's core is its eye (0.505 h, 0.236 h proud); the others sit
0.55 h up the axis. It runs on the Cor, flesh block, garbage heap and cauldron at glow 0.04, and on the
crusher and body storage at 0.02 (their whole red interior keys). There is none on the rib wall, rib
gate, spine turret or blood trap, and none on the rat nest. The existing sheen and breath are unchanged.
B, C and D are kept with their GLSL and knobs in `docs/flesh-shaders.md`.
The rat nest: Meshy stood its pit up as a funnel on a narrow stalk, 5.8 tall. At `sink` 0.38 the stalk
is under the floor (the skirt's widest ring is at 0.35–0.40 h). The bone ring, the skull and the mouth
stand around a dark hole at floor level.

Numbers:
- Glow 0.25 in the game flashed saturated red over every root (the R channel of a close shot swung
  up to 250 between frames). At 0.04 it is a faint red tide through the crevices on the beat.
- Rate 0.35 is ~2.7 s per beat (the harness's 0.63 was 1.5 s); base 0.004.
- Cost: frag ~40 ALU plus 1 extra tap of the base map. 132 programs after entry (133 before), and no
  compile at area entry.

Traps:
- PropGlow's fragment blocks are concatenated, and the lamp block opens with `#ifdef`. A block ending
  `}` with no newline puts the directive mid-line, the fragment shader fails to compile, and the Cor
  drew only its halo. The new block ends `}\n`.
- Tuned live without rebuilds: `renderer.properties.get(mat).uniforms.propFleshBeat` is the same
  `{ value }` object the hook registered, so writing `.value` retunes the drawn frame.

**Verdict:** landed. The harness's emissive levels do not transfer: cut them ~15x for these bodies.

## Cult rat nest: a real hole through the floor (`ObjModel.hole`, a discard on the sewer floor)

**Changed:** the sunk rat nest stood over solid floor, which painted over its funnel below the floor
line. A new optional row column `hole` [x, z, rx, rz] (fractions of `h` off the placement) is filled
by `ObjModels.build` into `ObjModels.floorHoles`, 4 world-xz ellipse slots shared by identity. The
sewer/habitat floor material (`SewerGeom.holed`, hooked before `VisionMask.patch`, key `floorHole`)
discards fragments inside any of them. The rat nest also lost its pulse and billow: a hole does not
breathe, and a swelling wall would cross the hole's edge. Only the sheen is left.

Numbers:
- The funnel's cross-section at the floor line (0.38 h), sliced off the built mesh, spans x -0.26..0.26
  and z -0.17..0.57 h, with a narrow front lobe. The ellipse is centred at z +0.092. Fitted just inside
  the walls (rx 0.176, rz 0.2), a grey crescent of floor still showed round the funnel; +30%, then
  +10% three times more (by eye, live) gives rx 0.305, rz 0.347 (world 1.77 x 2.01), past the walls.
- 131 programs after entry, and the warm went 122 → 123 (the patched floor through
  `SewerModel.demo()`). No compile at entry.

Traps:
- Inserting a function above `add` split `add` from its own header comment; it was moved back.
- The ellipse's axes stay world-aligned (ponytail): right for FRONTAL rows. A turned row would also
  need the axes rotated.

**Verdict:** landed. Through the bone ring you see the ribbed funnel down to a black bottom, with no
floor ring and no gap at the edge.

## Cult blood trap: twitching fingers; Cadaverum holds still

**Changed:** the blood trap (a 1x1 organ, held still until now) takes the existing `anim` sway
(`ObjModels.bloodTrap`): amp 0.05, bend 3.0, rate 0.45, strand 4.0, plus the sheen it already had,
FRONT-BACK only: a new optional `PropAnim.swayX` (uniform `propSwayX`, default 1) scales the sway's
local-X half, and the trap takes 0, so on a FRONTAL row it rocks toward and away from the camera. The
body storage (Cadaverum, `ObjModels.bodyStorage`) lost its pulse, its billow and its heartbeat glow
(was 0.02); only the sheen is left. Two row helpers beside `ratNest()`.

Numbers:
- The trap's height profile off the built glb: the puddle fills 0..0.2 h (75% of the verts), the hands
  rise 0.2..1.0 h and spread x ±1.0 h. Weight y^3 gives the puddle 0.008 and the wrists (~0.35) 0.04,
  so only the fingers (0.7..1 h) carry the motion. At h 1.6, a fingertip moves ~0.08 world units.
- Strand 4 cycles per height across x+z: neighbouring hands sit ~1 h apart (a full cycle each way)
  and adjacent fingers ~0.1 h apart (~0.4 cycle), so no two curl together.
- Rate 0.45 ≈ 2.1 s a sway, faster than the organs' breath (5.2 s).
- Live, two frames of the habitat camera: 289 px changed in the trap's crop with the full sway, 105
  with front-back only (depth foreshortens under the ~52° camera), all on the pale fingertips; the
  puddle diffed clean. The warm stayed at 123 programs, with 0 compiles at entry.

**Verdict:** landed. The sway's power-of-height weight is a finger gate for free on a prop whose only
tall parts are fingers.

## Forma footprint ghost

**Changed:** `Badges.drawFormaCursor` drew one reticle on the cursor cell. It now paints one flat
self-lit quad per footprint cell first (`FormaHud.anchorCells()` + `FormaHud.verdict()`, so the
colour comes from the same refusal functions as the chip). The quads are painted through the existing
`sprites.paint` flat path, with cached svg textures, at orders `ORD_MARK - 0.2/-0.1`:
- a valid footprint is a 3px bone outline (`#e9dfc8`);
- a refused one is an alert red outline with a hatch (`#f26a6a`);
- the organ you would tend is a pink outline (`#fd97ff`);
- a picked spine turret adds an arrow above the reticle (`ORD_MARK + 0.1`, quad 1.6 cells) in its
  direction.

Numbers (topbar `dc`, habitat cult base, slot 9, tactical camera): 1x1 tool 64, 2x2 tool 67, tend 64.
That is one call per quad (1-4 cells, plus the arrow and the reticle) and only while Forma is open.

Trap:
- A translucent fill on the self-lit quad reads far above its texture alpha: fill .16, then .08,
  both showed as ~40 % beige slabs over the dark floor. The ghost went outline-only (fill 0), and only
  the refused cells keep a pattern.

**Verdict:** landed. Footprint and refusal now read on the floor itself; translucent fills on the
self-lit mark quads don't work, so use outlines.

## Broken cult organs: a procedural ruin

**Changed:** a broken cult base organ was its intact prop with a red X badge. Now
`BaseOrganObject.getModelKey` appends `_broken` to a broken organ's anchor key, and
`ObjModels.withRuins` adds a twin row for every placing `cult_` row: the same glb, footprint, `off`,
`turns` and `hole`, with `squash` 0.55 (a new `PropPlace.squash`, a Y-only scale about the base in
`Models.instanced`) and `sink` = `sink × 0.55 + 0.04`. Every motion, glow, core and light column is
null. `ruin: true` makes the solid batch a `DEAD` clone (`ObjModels.solidVariant`, used by build and
the sewer, cave and facility warms), and `patchRuin` chains onto solid and ghost: albedo mixed 0.35
toward its luminance, ×0.5, emissive zeroed. `CultBase.refresh3D` rebuilds the props on break, repair,
upgrade and turn. `render.sewer.CultDetail` draws one ruin quad per broken organ from the
`cult/ruin-decals` PACK16 (cell = `RUIN_CELLS.indexOf(type)`), over the rims, fading in over 2 BASE_MS
from the break and dropped on repair.

Numbers (habitat base, all 10 non-heart organs broken):
- The topbar program count stayed at 135 through the break, so the warm covers it. The ruin mesh is
  +1 call (10 quads).
- The sheet came back at 0.0369 linear. At 1.25 footprints, hiding the ruin mesh changed only 8,025 px:
  the prop covers most of a decal sized near its footprint, and the dark art vanishes on the habitat
  floor. Lift 0.7 (0.0844, between the rim's 0.0506 and the splotches' 0.104) and 1.8 footprints (the
  rim's 1.85) make it read as grey patches out from under the heaps.
- Repair restores the tall red prop and drops its ruin decal. The turret prop follows its direction
  on a turn.

Traps:
- The broken ribwall, ribgate and blood trap are walkable, so the player's ghost fades their props.
  The ghost has to be ruined too, which is why the look is a patch on both batches rather than a
  variant on the solid alone.
- The SOLID batch shares the glb template's material, and every patch early-outs on its own mark. A
  ruin row patching SOLID directly would have inherited the intact row's heartbeat, or put its own
  look on the intact row. The DEAD clone carries no hooks.
- pack16.py's first pass pasted at 1.149 (an upscale). `--margin 34` brought it to 1.0.

**Verdict:** landed. One shader patch and one sheet give eleven ruins with no new models. A floor
decal under a prop has to be sized like the flesh rim, not like the prop.

## Cult organ destroy / repair / upgrade animations

`render.particles.OrganFx3D`, a `Particle3D` on the actor layer's list (no new frame hook), started by
`CultBase.fx3D` through `GameScene.organFx` → `View` → `Actors`. It POSES the organ's own prop
instance: every batch on its anchor cell (`ObjModels.placedAt`), solid, ghost and hull, rewritten each
frame from a captured base matrix and restored in `onDeath`; `Models.cull` repacks `matrices[i]` every
frame, so a write there is all it takes. Beats in BASE_MS (150 ms): destroy 8 (shudder 3 with a
0.03-cell jitter, slump 3 to `RUIN_SQUASH` spreading 8 %, settle 2, a 14-drop `BloodDrop3D.burst` and a
dark red `glowQuad` as it gives way); repair 7 (ease-out-back 0.55 → 1, 8 flesh-pink sinew streaks
spiralling in over 4, then a glow); mend = the sinews alone; upgrade 6 (one 15 % swell, crown glow, a
20-ember ring growing 1.5 cells past the footprint). `CultDetail` fades a mended organ's ruin out by
running its grow backwards: start at the end, negative duration, so `cultFade` goes 1 → 0 with no
shader change.

Traps:
- The matrices bake the glb's RECENTRE offset in, so `M · S` scales about the wrong point. Scale in
  world about the base: `T(b) · S · T(-b) · M`, b = placement centre x/z and `floor - sink * h`; S is
  axis-aligned and commutes with the yaw.
- A destroy must not rebuild at the break or the ruin (DEAD material) pops in before the slump. It
  holds the intact model and calls `updateObjects3D` from `onDeath`; a rebuild that lands early (a
  second break) skips `ruin` rows so it never squashes a ruin twice.
- A flat lit ring sprite at floor + 0.03 / 0.12 was swallowed by the raised flesh floor and the
  dark (fragments only); additive `Sparks.streak` dashes read at once. Use additive for floor FX here.
- `ANIM_SPEED` 0.1 to catch frames also slows the model cross-fade (handOver), so a repair's first
  frames look empty at that speed only.

Verdict: landed. Verified live at ANIM_SPEED 0.1-0.12 on the crusher (destroy, repair) and the heart
(upgrade); 64 quick runs green; no new programs (pooled sprite/spark quads).


## Metamorphosis II ritual stage animation

`render.particles.RitualFx3D`, a `Particle3D` on the actor layer's list, started by
`MetamorphosisPhaseII.channel` through `GameScene.ritualFx` → `View` → `Actors` at the player's cell.
Its `onDeath` opens the stage's vision, and with no 3D view running `GameScene` calls that callback at
once (headless tests). One stage is 14 BASE_MS (2.1 s): 16 + 8 × stage cult-pink sinew streaks spiral
in from 1.5 + 0.5 × stage cells and climb over 7. A 4-glow column rises from 0.6 of that and beats
(orange `0xff8a3a` on the third stage, cult pink before). A 36-ember additive ring spreads to 2.5 +
0.5 × stage cells over the last 6. The third stage also throws an 18-drop `BloodDrop3D.burst` as the
sinews meet. Each stage quakes the camera as the sinews meet, at 0.2 × stage of the full
`RenderConfig.QUAKE` (`CameraRig.quake(mul)`, new strength argument).

Traps:
- The first cut (8 + 4 × stage sinews, width 0.06 cell, reach 1 cell per stage) read as a few stray
  dashes at the screen edge. It needed denser, thicker sinews with a closer reach, and a fade-in so
  they don't pop at full radius.
- Sinews behind habitat walls are depth-occluded, so a spiral next to a wall looks lopsided. It is
  still readable, so this was left alone.
- To catch frames, set `RenderConfig.ANIM_SPEED` to 0.06 and take CDP screenshots about 6 s apart;
  reset it to 1 afterwards.

Verdict: landed. Verified live at ANIM_SPEED 0.06–0.15 in the base habitat (stages 2 and 3), and the
stage-1 vision opened after the animation at full speed. No new programs (pooled spark quads).

## Cor Nefandum birth animation

`OrganFxKind.BIRTH` in `render.particles.OrganFx3D`, played by `CultBase.birth` once the last
Metamorphosis II vision is endured. Over 9 BASE_MS the heart's prop is scaled up from nothing with an
ease-out-back on height (overshoots, then settles) while its width swells from 0.3. REPAIR's sinews
and glow come with it, and a full-strength camera quake starts it. `OrganFx3D` now takes an `onDone`
(`GameScene.organFx` calls it at once with no 3D view), and the base's message waits for it.

Traps:
- The heart was INVISIBLE after the ritual. This was not the biomineral growths: its object is made
  inside the `CultBase` constructor, before `cult.base` points at the base, so
  `BaseOrganObject.getModelKey` found no organ and returned `base_organ`. That has no prop, so
  `AreaGame.addObject` skipped the 3D rebuild. Re-entering the area would have fixed it, so it looked
  random. `birth` forces the rebuild.
- The rise must start after the vision closes: played behind the modal window, it is over before
  anyone sees it.

Verdict: landed. Verified live at ANIM_SPEED 0.12: the heart is absent behind vision 3, rises after
it with sinews and glow, and the message holds until it stands. No new programs.

## University library: a shell kind with seven hand-modelled furniture glbs

`render.library` (`LibraryStyle`, `LibraryArea`), the new `AREA_LIBRARY` reading floor (`gen.library`).
The lab's shape: `FacilityGeom` off a `ShellTex` naming library art, no deck, no parapet, no moon, its own
warm rig (the light pools match every kind's, so no program is compiled for the rig itself). New
`Surf` slots `LIB_HALL/LOBBY/STACKS/ARCHIVE` 32-35, `SURF_SLOTS` 32 → 36; the corridor reuses
`Surf.CARPET` with the library's carpet. Art: two PACK4 sunburst sheets (surfaces: parquet, wainscot,
flagstone, carpet; furniture faces: spines, oak, walnut top, card drawers). Furniture is seven Blender
glbs (`models-src/library/library_build.py`, 108-228 tris, `check` 0/0/1, `texel_off` 0), one instanced
batch each, placed off the furniture tiles; contact shadows through `FacilityDetail.ground`.

Measured live (3050, gameplay camera): 18-30 dc and 19-47k tris across lobby, hall, stacks and archive;
library warm 93 programs, 2.7 s.

Traps:
- **The stairs well is a FIT, not a missing floor.** With the well as `Surf.NONE` the corp stairs glb
  stood turned beside a black hole: `CorpArea.objYaw` finds the end wall through two `FIT_HOLE` cells, so
  the well must be `fitOf → FIT_HOLE` over the lobby's floor surf, and the kind needs the same yaw branch.
- **The packed art came back at 38-44 sRGB** (walnut, spines, wainscot) and every piece read black under
  pendants. `lift` gammas 0.67-0.86 put the wood and spines at ~72, the wall at 69, the carpet at 57; the
  model sheets are re-packed off the lifted labels.
- **A pickup on the lectern stood inside it.** `objLift` returns `LibraryStyle.BOOK_Y` on the lectern cell.
- The ambient fill had to go to 7.5 / hemi 2.4: the 5.0-tall stack ranks shade the 1-cell aisles from the
  ceiling pendants, and the vision mask darkens everything past a rank on top of that.

Verdict: landed. Walked the lobby, a hall, the stacks and the archive live; burn and book spawn checked.

## University library, first feedback pass: footprint shadows, aisle lamps, seamless floors, cushions

Reported in game on the first library: catalogue islands with no gap between their rows, a dark patch
in front of every wall bookcase, long unbroken bookcase runs, pendants hanging over the stack ranks,
a visible repeat on the parquet, chairs that merged with it, and halls that were all tables. Fixed:
- **The dark patch was the contact field, not a shadow.** A wall bookcase laid `FacilityDetail.ground`
  over its whole cell (3.6 square) while the case stands 1.2 deep in the wall's margin, so the floor field
  darkened 2.8 units of open floor in front of it. Now one `ground` per RUN over the cases' own footprint
  (`CASE_D` off the slab face, so the halo still finds its wall). Catalogues likewise take their own
  3.6 x 3.4 footprint, and an island's two rows stand at the FRONT of their cells: a 1.2 passage between.
- **Pendants in the aisles**: a lattice point on a `TILE_LIB_STACK` cell steps into the aisle beside it,
  and a pendant with a rank either side loses its across-the-aisle jitter (`LibraryArea.lamps`).
- **The packed floors did not tile** (the PACK4 wrap bullet in 3d-textures.md, ignored): parquet wrap
  7.6/5.9 and flagstone 6.2/5.1 against interior ~3. A herringbone has no exact period to crop to (the
  quadrant's autocorrelation found none across), so: roll the quadrant half a tile, so the old wrap lies
  across the middle and the new one runs through untouched interior, then a sunburst `mask` edit of a
  160 px cross through the middle. **Composite the band back and the joints ghost** (the edit moved
  flagstone joints just outside the band); the WHOLE edit is the tile: 4.0/3.8 and 3.1/3.1, no visible
  repeat at 2x2. Solo srcs now; lifts refitted to the old built means (67.1, 78.9).
- **The chair** wears the small sheet's new cells: shelf-side at `--gain 0.62` (`tools/modelsheet.py`)
  for the frame and the corridor carpet for a seat cushion sunk 0.02 into the seat (276 tris, check clean).

Verdict: landed. Checked live on a fresh 44x32 floor: the island's passage, no patch in front of the
cases, runs of three with holes, cushions reading red on the parquet, lamp pools down the stack aisles.

## University library, second feedback pass: shelf books, decor slots, wall art, lamps, the Necronomicon

Reported: catalogue lids with board gaps, a blurry counter top, an uneven stone floor, carpet running
into the rooms, close-packed bookcases, one book texture on every shelf, no elder sign glow, a 2D book
on the lectern, and no decoration. Changed:
- **Shell**: door cells are flagged doorways (`LibraryStyle.doorways`, a `DoorCell` with no leaves), so
  `floorStrips` splits the floor at the wall line and the opening takes a lintel. The stone is a solo
  4 x 4 regular flag drop cropped 1 px in (its edge joints came back 4 px against ~6): wrap 3.1, lift 1.13.
- **Furniture**: wall bookcases 3.4 wide in their 4.0 cell, so every case stands apart; the counter and
  table tile the shelves sheet's wood every 5.0 units (`buildlib.grid_cut` + `tile_uv`) instead of one
  crop of a 16-unit sheet (32 texels a unit); the catalogue lid wears the carcass wood; chairs get a
  floor pool and +/-10 degrees of hashed yaw.
- **Books** (`LibraryBooks`): one quad per opening between the boards, 6 per case face, off 16 bands of
  `library/shelf-books` (two sunburst drops of 8 bands between dark dividers, cut and stacked 1024 x 2048)
  at a hashed window and mirror. The glbs' fronts are bare wood now.
- **Decor** (`LibraryDecor`, `LibraryWall`): render-only slots off the cell hash, nothing saved. Table
  and counter tops claim lamps and book stacks first (`ClutterSlot`), then 4-7 cut-outs off two PACK16s;
  rare book stacks on case heads; baskets and book piles in the WALL MARGIN of bare cells (a bookcase
  hole, a lobby wall), walkable like a bookcase; pictures off a filled PACK16 and posters (4 x 2, legible
  slogans) on north/east/west walls with bare floor in front, and posters on free rank ends.
- **Glbs** (`decor_build.py`): banker's lamp 80 tris (shade glows off `emissiveSrc`), basket 124, book
  stack 36, all drawn a size up (lamp 1.8 against its built 1.14: at table scale they read as specks).
  The Necronomicon (36 tris, ObjModels `pickup_necronomicon`) is built lying on the lectern's board, ink
  relit green as its emissive, a 0.3 green PropLight; drawn at 1.2x it stands 0.047 lower.
- **Elder sign**: `Actors.elderSign`, a frontal `glowQuad` on the librarian's chest, breathing.

Measured: hall 23 -> 31-33 dc, 18.2k -> 23.9k tris; warm 93 -> 102 programs, in play 103 (the same
one-program gap as before). Nine sunburst gens, ~$0.50.

Traps:
- **Two drops came back half cut**: desk-books at alpha min 62 (cut at alpha > 225, opened 3x3) and
  wall-art with a glow band crossing a seam (alpha > 230, opened 5x5). `pack16.py --fill` flattens each
  cell over its median, which squares a round clock: `--alpha` keeps the cut, `--cellh` packs tall cells.
- **LibraryArea never patched its object props** (`ObjModels.patchRow`): the stairs drew unmasked.
  Patched in `tick` like the facility, and warmed in its three variants.
- The glow first sat on the face: the bust fills the sprite's lower half, so `SIGN_UP` is -0.37.

Verdict: landed. Checked live in a hall, the lobby and the archive, the book placed on the lectern by hand.

## University library, third feedback pass: one book in six covers, catalogue tops, paper posters, Lovecraft, sign burn

Reported: the book stacks were three boxes sunk into each other with cloth page edges; the lamp too big;
the baskets a bright orange; no decor on the catalogues; propaganda on black grounds; too many rank-end
posters; walkable chairs. Changed:
- **Books**: `decor_build.py book()` builds ONE closed hardback, 0.95 x 1.3 x 0.17, 80 tris: a C-section
  cover (two boards over a half-round spine, 6 segments) extruded along the spine, and a page block set
  0.035 in at head, tail and fore-edge, a hair into both boards and the spine's hollow (check: coplanar 0).
  Built six times, one cover each, off `books-sheet-src.png` (sunburst PACK4: TL page edges, six 256 x 512
  covers with blind borders and gilt bands). The spine wears the cover's left strip by `flat_uv` (height
  round, length along) so the gilt bands wrap it. `LibraryDecor.stack` lays 1-3 books (2-3 on the floor),
  each its own cover glb, turn (+/-0.25) and scale (0.9-1.05), on the one below's thickness + 0.002, so no
  two cut into each other. Six batches, one per cover.
- **Catalogue tops**: a stack on 45%, a lamp on 12%, 0-2 papers, claimed on the turned 3.6 x 3.4 top.
- **Posters** re-rolled on PALE CREAM PAPER, the menace kept in the content. Cut as each cell's bounding
  rectangle off the lane grey: a colour key and an outside flood both holed the charcoal inks touching the
  paper's edge. Built 143.6, lift 1.6 -> 114.9 (the wall art sits at 67.6). Rank-end posters 55% -> 20%.
- **Lovecraft**: wall-art cell 14 (the brass plaque) edited to his portrait and pasted WHOLE into the
  sheet; `tools/patch.py merge` kept the plaque's engraved bands through his face (the diff fell under its
  threshold there). Never dealt from the role lists: 4% of hall/stacks/archive picture slots, once a floor.
- Lamp `LAMP_H` 1.8 -> 1.44; basket `sat` 0.5 + `lift` 1.2 (sampled 130/72/19 chroma 111 -> 97/65/52, 44).
- **Sign burn** (`View.playSignBurn`): `BreakShake` takes a config, `RenderConfig.SIGN_BURN` is a 1 x BASE_MS
  jolt at 0.06 CELL with a 0.8 pale-gold flash; the chest glow (`Actors.elderSign`) swells x1.6 and
  brightens x2, falling back over one BASE_MS.

Measured: lobby 42 dc, 24-27k tris (hall 39 dc); warm still 102 programs (103 in play).

Verdict: landed. Checked live in the hall and the lobby; the burn fired by hand on the host.

## University library, fourth feedback pass: lifted prop light, pulsing Necronomicon, muted paper, shaded lectern

Reported: the Necronomicon glowed on the lowest part of its stand, its glow should pulse, the posters and
the books' paper read too bright, and the lectern was one even wood. Changed:
- **The prop light ignored the second floor.** `PropLights` hung every prop light at `floorY + h * y` and
  never added the area kind's `lift`, which `ObjModels.build` already applied to the mesh: the book stands
  1.975 up on the lectern, so its light sat at 0.35, at the base plate. `ObjModels.lift` keeps the kind's
  lift (null where none was passed) and `PropLights` adds it; light measured at y 2.33 after. The shader
  side of `skipSelf` was already right (it reads the instance matrix, lift included), so the book was
  also being lit by a light it thought was elsewhere.
- **Pulse**: `PropLight.pulse`/`pulseRate` and `ObjModels.lightBeat` (squared sine on `PropGlow.uTime`):
  `PropLights` scales the light by it and `ObjModels.cull` the batch material's `emissiveIntensity`
  (the glb's own strength kept in `userData.ei0`), so the ink and its light throb together. The `lamps`
  column was not used: its beat carries a per-instance shader phase the CPU-side light cannot match.
  Book: pulse 0.75, rate 0.4 rad/BASE_MS (~2.4 s), mul 0.3 -> 0.45 for the lower mean.
- **Posters**: `cells` grid 1 cap 0.12 (a whole-sheet LINEAR scale, which holds the print's contrast where
  a steeper gamma crushes it) + `sat` 0.6: p50 152 -> 99, chroma 61 -> 23.
- **Book paper**: `gradeRect` on the page cell alone (1024 map, rect 0..512 x 0..512), scale 0.3 sat 0.6;
  the source page cell is luma 194 against covers 33-67, covers untouched.
- **Lectern**: COLOR_0 ramp from `LECT_FOOT` 0.45 at the floor to full at 2.0 (`library_build.py`, the
  military shelving's carton shading), exported with `bl.export(colors=True)`.

Verdict: landed. Checked live at the lectern: light over the book, ink bright and dim in two frames.
Follow-up: the open book's fore-edges wore the page lines 17 degrees off the edge. It is pitched onto the
board BEFORE the unwrap, and `buildlib.frame` gives a standing face world-up on v, so on a tilted strip
the art turns with the tilt. Its leather and page-edge rects now carry the `edge` flag (rect[7]: longest
edge on u); the fore-edge UVs came back axis-aligned (u along the 1.08 length, v across the 0.12).

## Haeresis lairs: four Meshy false altars, shared ward and snare glbs, sigil + daubs + candles

The false altar raid (`cult.missions.RivalBase`) drew its 2x2 altar, wards and snares as atlas sprites.
- **Altars**: one Meshy 6 glb per rival info (Cultus Ferri, Manipulators, Pharaonic Slumber, Blooded Mask),
  $0.80 each, off sunburst refs propstat-lifted to p50 72 (`--fit 80` where the drop touched the frame).
  Three were edits of their 128 px `cult-base.png` cell; Manipulators (it replaced The Choir Below, whose
  ref echoed Blooded Mask) is a fresh gen. The `cult/base-*` cut (20,000 tris, tex 1024, baseColor 0.7,
  noMR) but no `sat` (the altar's colour is its haeresis) and roughness 0.6. Built split 1.67-1.80x,
  chroma 22-99. `RivalBaseOrganObject.getModelKey` returns `cult_rival_<infoID>` for part 0 and
  `cult_rival_part` (a `skip` row) for parts 1-3; the `cult_` prefix gets `withRuins` twins for free, and
  `RivalBase.refreshOrganObjects` calls `updateObjects3D` on a kill so the ruin shows.
- **Ward and snare**: one glb each, shared by every rival, keys `cult_rival_ward`/`cult_rival_trap`
  (+ `_broken`), `ObjModels.rivalProp(.., big=false)`. **12,000 tris built split 2.0-2.1x (UNDECIMATABLE);
  20,000 came back 1.82-1.86x**, the altars' band. The snare is 3.6x wider than tall: at h 1.4 it was 5.1
  units across a 4-unit cell, h 0.9 puts it at 3.3.
- **Lair** (`render.sewer.RivalLairDetail`, rebuilt with `SewerArea.refreshObjects`): the rival's floor
  sigil (one cell of a transparent 2x2 sheet, cropped at runtime), four shared wall daubings on the
  nearest north/west/east faces (`SewerDetail.face`, uvs pulled into a hashed cell), and four candle
  clusters on the sigil's rim, one instanced cylinder draw plus `LabFlames` quads (now taking colours).
- **Traps**: the sigil sheet's Manipulators cell was an `edit_image` with a quadrant mask; the edit came
  back with a thick haze over the whole quadrant (alpha > 128 on 37% against the others' 16%). Pasting
  the quadrant whole and scaling its alpha by `clip((maxRGB - 70) / 25)` brought it to 18% with a clean
  border ring. `make adopt` gave two daub drops one name and the opaque one silently won.

Verdict: landed. Live in a sewer raid: 95 dc at 60 fps with the altar, three wards, two snares and the
lair in view; a destroyed ward swaps to `cult_rival_ward_broken`. The daubs read weakly behind the altar.

## Haeresis lairs second pass: altar lights, gold motes, crown sparkle, running violet trim, lit snares and wards

- **2D husks**: a raid that ends (leader host killed → `Cult.destroy` empties the ordeal list, or a win or
  loss) took the mission with it, `getModelKey` fell back to `rival_base_organ`, and every lair object
  drew its atlas sprite under the stale prop batch: the through-wall hatch showed as green dots over the
  props and hover hit-tested the sprite. The key now reads `organType`/`rivalInfoID` copied onto the
  object at spawn, so the props outlive the mission and never show a sprite.
- **Altar light**: `rivalProp(.., light)`, one colour per haeresis (teal, gold, olive-gold, red), mul 2,
  y 0.6 h inside the silhouette, a slow 0.25 breath. One of the two `PROP_LIGHT.pool` slots; it also warms
  the candle clusters, which stay glow quads (a candle light would be a third slot, ~0.32 ms per frame).
- **Gold motes**: `fly` on the Manipulators row, 6 untrailed motes at 0.09 h. `PropFX` drew flies at the
  object's CELL; it now takes `ObjModels.standsAt` as the core did, or a 2x2's motes circle part 0.
- **Snare / ward**: `shine` keyed off the built atlases in LINEAR. Snare GREEN 1.6..2.4 (slime 2..5.6,
  42% of it); base 0.12 went a flat green disc, 0.02 keeps the slime's detail and still reads in the dark.
  Ward AMBER 2.3..3.5 keys only the ember slits (0.45%, mean sRGB 185,50,16); cream bone tops out ~2.0,
  so 1.5 lit the bone too. The slits are a few texels: base 1.5 at glow 4 to bloom at all.
- **Lamp motion** (`PropLamp.run*`, `sparkle*`, `PropGlow`): two terms added on top of a family's beat,
  emitted only when a row uses one (key `M`), so every older lamp program is byte-identical. RUN: a band
  per wavelength along a local axis, `fract(dot(pos, dir) / (span * len) - t * speed)`, narrow smooth crest;
  a diagonal axis runs along a rectangular trim's front and sides at once. SPARKLE: one point per cell of a
  3D grid at a hashed spot, lit in `pct` of its time buckets on a sine bell (the tar glints, in 3D). The
  Manipulators emissive map is two markers: crown ffc000 (gold tris within 0.18 of the probe hit) and the
  violet plinth band a000ff (bright-violet albedo under y -0.6), selected by a script into a `--tris` file
  for `tools/emissive.py` (bleed 0), strength 0.35.

Verdict: landed. Raid room 60 fps, 89-95 dc, 244k tris; the band visibly travels round the plinth. The
crown hangs under the arch, so the near-overhead follow camera shows little of its sparkle.

## A 3D view started over the region map

Reported: a new game, `cult stage level2-rival-attack`, and the log filled with `null.__id__` from
`Badges.xray` <- `drawPlayerXray` <- `Actors.update` <- `View.loop`, 60 a second until the game closed
(log-2026-12-04: 1,500+ in 65 s, no earlier exception). Memory climbed with the log.

Cause: `GameScene.draw3D` builds an area in three async steps (the fader cover, `View.warmKind`, and on a
cold GL context `renderer.compileAsync` before `present()`). The live `cult stage` chain leaves each area
on a timer (`AREA_PAUSE`). On a fresh launch the first habitat/base warm outlasts that pause, so the
chain is back on the region map before the view runs. The region branch of `draw()` sees
`!view3d.running` and draws the map. Then the warm callback calls `show*()` and `present()` sets
`running`, so the loop ticks the actor layer over the region with `player.host.entity` nulled by
`AreaGame.leave`. Nothing calls `draw()` again to hide it.

Fix: the warm callback starts no view when `game.location != LOCATION_AREA` (it lifts the cover and the
warm screen instead), and builds `game.area` when another area was entered meanwhile. `View.present`
returns on the same test, for the compileAsync gap; GameScene's 5 s reveal backstop lifts the cover.

Test: `test.Bot.checkArea` gained "host has no entity". New scenario `raid-leader-dies` (leader host dies
in the raid, parasite drops out) — green, and it did not reproduce the bug: headless never presents a
view, so the race cannot run there.

Trap: the per-frame exception is the symptom, not the cause; a null guard in `Badges.xray` would have
hidden a whole 3D scene rendering behind the region map.

Verdict: landed. Headless quick cut green; the live race was not re-run (no CDP session to drive it).


## Haeresis lairs third pass: snare water swirl, ward fake-light pulse, altar light above, violet trim dropped

> swirl SUPERSEDED by Haeresis lairs fourth pass: footprint reticle, organ hit/collapse/fire fx, ember thorn, ward flash, snare ripple, spent twins

What changed:
- `PropShine` got two optional terms, each emitted only when set (program key suffixes `W`, `A`), so
  other shine rows compile byte-identical programs:
  - `swirl`/`swirlCell`/`swirlRate`: two rounds of sine domain warp over local XZ, a `pow(1-|sin|, 8)`
    ridge, times a slow patch mask `smoothstep(0, 0.9, sin(...))`, added to `glowSum` under the key mask.
  - `lit`: the shine is multiplied by `diffuseColor.rgb`, so it brightens the texture instead of painting
    a flat colour. `PropKey.ALL` (key `1.0`, keyLo 0, keyHi 0.5) masks the whole surface.
- Snare: swirl 1.4, cell 0.3, rate 0.06 on its existing GREEN shine.
- Ward: ember shine and motes removed; ALL + lit, base 0.6, pulse 0.85, rate 0.05 (~19 s period),
  colour 0xffd0b0.
- `altarLight` y 0.6 -> 1.1 (above the altar, all four false altars).
- Manipulators: violet lamp family removed from the row AND zeroed out of
  `rival-manipulators-emissive.png` (b > r texels): three's base `emissivemap_fragment` still adds the raw
  map, so a family dropped from the row alone keeps glowing flat.

Measured (live, CDP crop means): ward crop 34 -> 44 over the cycle, each ward on its own phase; floor
beside it flat (9.5..9.9). Swirl uniform read back through `renderer.properties.get(mat).uniforms`.

Trap: the first swirl (cell 0.12, one ridge, no patch mask) tiled the whole pool into a brain-coral maze;
a bigger cell alone kept the maze. The patch mask is what makes filaments surface and sink like water.
Live-tuning tip: shader uniforms ARE reachable from CDP via `view3d.renderer.properties.get(material)
.uniforms`, no hook needed.

Verdict: landed.

## Haeresis lairs fourth pass: footprint reticle, organ hit/collapse/fire fx, ember thorn, ward flash, snare ripple, spent twins

What changed:
- Reticle: `Badges.paintTargetMarker` takes the object; a structure's marker centres on its target
  centre and scales to `2 * (centerX - targetObject.x)` cells (2x2 altar = 2 cells).
- `OrganFx3D` takes `OrganFxOpts` (col/row/w/h/kind/held/dir/onDone) and gains three kinds:
  - `HIT`: 3 spark sprays fanned back at the attacker plus a 1-beat glow, both off the prop's TOP, and
    a knock along the blow. Queued `held` by `onDamage`, released by the impact beat's
    `Actors.releaseDamage` (melee now always calls it), like damage numbers.
  - `COLLAPSE`: the DESTROY timeline without blood; quake + 5 ring sprays at give-way; the swap to the
    `_broken` ruin waits for the fx's end (`refreshOrganObjects` skips the sanctum).
  - `FIRE`: `PropGlow.flash` (one shared world-gated vec4, key suffix `X`) ramps the ward's texture to
    `FLARE` over `CHARGE_T` 1.5 beats, then a muzzle burst + coloured `MuzzleLights` flash + kick.
- Thorn: new `PROJECTILE.thorn` with `delay` (leaves at the flare's peak) and `trail`; a trailed kind
  draws only a `streak` + `glowQuad` head, no atlas blob.
- Ward faces its shot: `facing` (saved) picks `cult_rival_ward_<0..3>` rows with `turns`.
- Snare: the swirl ridge is gone; `ripple` swirls the pool's VERTICES in XZ (amp 0.04 h, wavelength
  0.3 h, faded past `rippleRim` 1.4 h so wire and hooks stay put), so the texture rides and stretches.
  Two uv-warp cuts failed first: gated at both ends (amp 0.0015) it read as no motion; ungated (0.004)
  it sampled across atlas chart seams and tore dark slivers over the slime. The weight is radial off
  position, never off the texture: seam-duplicated vertices would read different texels and split.
  A pale wash on one snare under A/B was the sewer lamp above it flickering, not the swirl.
  Bones swirled with the slime at first; `rippleW` is now baked per vertex on load (the map's key at
  each uv, averaged over every vertex sharing a position so seams never split, eased two rings): 3.8k of
  18.3k verts move, bone interiors hold still frame to frame.
- Spent: `withRuins` builds `_spent` twins (ruin material, no squash) for wards and snares, keyed when
  the mission is null or complete; `success()`/`fail()` refresh the lair. Candles skip a dead altar.

Measured (live): reticle 2x2 on the altar; hit glow at y = 1.05 h, quake fired once, keys flip to
`_spent` on `success()`; snare frames differ in the pool only.

Trap: the needle's paralysis-dart crop is pale grey dashes; under emissive 0.8 in a dark lair it read as
dim brown smears at any scale. Second trap: a hit glow at 0.45-0.85 h sat inside the altar's bounds and
the depth test ate it when the attacker stood north of it (camera south). Third: a 1-beat flash (150 ms)
is shorter than CDP screenshot latency; verify at `ANIM_SPEED = 0.003`, not by eye at 1x.

Verdict: landed.

## Sewer pools dried under a haeresis sigil (2026-12-05)

A shallow pool (`SewerWater`, from the floor build) showed through the rival floor sigil, which
`RivalLairDetail` lays later, once the altar spawns. The water is two merged meshes built once, so the
pool cannot be dropped from the layout without rebuilding the floor.
- Each water vertex carries `waterPool` (its pool's centre xz and half reach). A trickle's vertices
  carry its sink pool's, so a trickle never runs into a dry spot.
- One shared uniform `uHole` (x, z, half side), set through `SewerWater.hole` by the lair's `draw` and
  cleared by `rebuild`. A pool whose square overlaps it gets `gl_Position = vec4(0)` (w 0, clipped):
  the whole pool goes, never a clipped edge.

Measured (live, Manipulators raid): 1 of 12 pools in the square; A/B by zeroing the uniform, the pool
dims the sigil's lower crown, with the hole set it reads clean. No extra draw call or program.

Verdict: landed.

## Cultus Ferri altar: turning spire and keyed teal runes (2026-12-05)

> SUPERSEDED by Cultus Ferri altar: still iron, light column, falling sparkles (2026-12-05)

The Cultus Ferri false altar was a still prop with only its altar light. It now gets the two columns the
other organ props already use, so the change is a row edit (`ObjModels.cultusFerriAltar`): no emissive
map, no new program kind.
- **Glow = `shine`, key GREEN, no emissive map.** Measured in LINEAR off the built 1024 atlas:
  - per triangle (centroid sample), the bright runes, the eye and the channel lines run 1.3..2.1, which is
    2.7% of the area;
  - the iron tops out at 1.17 (p99.9), and the dark teal fills under the lines run p50 1.11, p90 1.22;
  - so 1.25..1.6 keys the lit lines alone. A Manipulators-style `--tris` marker map was not needed:
    that route exists for colours a ratio cannot split, and this one splits.
- **Motes**: 4 climb the column only (yLo 0.15, past the steps) at the runes' own radius. Radius profile
  in heights: ring 0.43 and steps 0.35 end at h 0.12, the spire starts at 0.2, and the column runes and
  the eye sit at r 0.055 from h 0.2 to 0.6. Settings: base 0.6, glow 1.6, mote 4, pulse 0.4 at rate 0.071
  (out of step with the light's 0.05).
- **Motion = `pulse`**:
  - the floor is at h 0.12 (top of the steps), so the ring and stairs stay put;
  - amp 0.05, lift 0.4, rate 0.08 (~12 s breath);
  - twist 0.1 at twistRate 0.05 (~19 s turn).
  - The first cut (amp 0.04, twist 0.05) did not show from the follow camera. At twist 0.1, the crown
    horns visibly shift between frames half a period apart. Iron that swells reads rubbery, so the turn
    carries the motion and the swell stays small.

Verdict: landed. Live in a staged Cultus Ferri raid; the ring, step dots and eye glow, and the spire
turns on a still base.

## Cultus Ferri altar: still iron, light column, falling sparkles (2026-12-05)

The spire's `pulse` (swell + turn) was dropped: the user's call was that iron cannot breathe or turn.
The keyed teal runes (`shine` GREEN 1.25..1.6) stay. The motion moved off the prop and into light:
- **Column**: one open `CylinderGeometry` (`RivalLairDetail.columnMesh`), built only for a standing
  Cultus Ferri altar, cleared with the lair:
  - radius 3.1 (the ring's 0.54 of 5.8 h), height 8;
  - additive teal, double-sided single pass, with a canvas alpha fade (1 at the floor, 0.43 at 0.3 up,
    0 at the top);
  - renderOrder `ORD_ACTOR + 1`, as LightCone, so what stands in it takes the tint;
  - opacity 0.06, breathing +/-40% at 0.06 per BASE_MS (~16 s).
  - The first cut at 0.12 read as a solid teal shaft and washed the altar out; at 0.06 the altar reads
    through it.
- **Falling sparkles**: a new optional `PropFly.fall` (laps per BASE_MS, +/-30% per dot). The dot's
  height runs from y + yVar down to the floor and wraps. Its opacity rides a sqrt bell over the fall,
  so nothing pops at either end. It keeps orbiting, so it swirls down. Rows without `fall` are
  unchanged. Ferri row: 10 dots, r 0.3 +/-40%, size 0.07, tilt 0, fall 0.01 (~15 s), twinkle 0.9.
- Cost: one draw call for the column, plus the sparkles' pooled quads; no new program kind beyond one
  MeshBasic + alphaMap, warmed in `RivalLairDetail.warm`.

Verdict: landed. Live in a staged Cultus Ferri raid: the column is transparent over the altar, and the
sparkles move between frames 3 s apart.

## Pharaonic Slumber altar: green bloom, floating eyes, spire-eye ray (2026-12-06)

- **Bloom**: `shine` GREEN on the glb (`ObjModels.pharaonicSlumberAltar`). Measured g/max(r,b) in
  LINEAR: stone 0..1.3; the runes, eye, dark pillars and floor ring sit at 2..20+ (~25% of the surface).
  Key 2.0..3.0, colour 0x5cff5a, pulse 0.6 at 0.12 per BASE_MS.
  - The first cut (glow 1.4, base 0.8) flooded the pillars into flat green. At glow 1.0 and base 0.35,
    the stone reads between the pulses.
- **Eyes**: one InstancedMesh (`RivalLairDetail.eyesMesh`), 6 floating eyes plus the spire eye. It is a
  ShaderMaterial on a 1x0.5 plane, frontal (leaned back by TILT).
  - Lids are parabolic arcs parted by `open`, over a rim, an iris that looks around, a slit pupil and a
    soft halo. Hue mixes yellow to green per instance.
  - Each eye runs a hashed 40-beat cycle (open, three glances, close, hidden) and moves to a new spot
    in the near arc round the altar each cycle.
  - The first cut (arc 0.36, sclera at 0.25 of the colour) read as pale rectangles. Arc 0.24, sclera
    0.06, width 1.6 and a tighter halo read as almond eyes.
  - The spire eye eases open while `eyeTargetID >= 0`, the logic's one-turn telegraph.
- **Ray**: `OrganFxKind.RAY` in `OrganFx3D`, lasting 4.5 BASE_MS.
  - It charges with `PropGlow.flash` on the altar, then a muzzle flash at the eye and a spark burst at
    the target's chest.
  - The beam is 10 travelling bead streaks (green halo 0.5 cell at 0.25 opacity, yellow core 0.12 cell
    at 0.9) plus a glow quad at each end, fading 1-u².
- Trap: an fx screenshot from a minimized window shows nothing, because rAF is throttled and the fx
  then catches up in one step after restore. Restore first, poll the fx's `t` to mid-beam, then shoot.
- Cost: one draw call for the eyes; the beam uses pooled sparks; the ShaderMaterial is warmed in
  `RivalLairDetail.warm`.

Verdict: landed. Live in a staged Pharaonic Slumber raid: eyes open round the altar, the bloom
pulses, and the ray hits the host, who sleeps under the Zzz badge.

## Pharaonic Slumber eyes: tilted orbits, fainter, narrower (2026-12-06)

Second pass on the floating eyes (`RivalLairDetail.tickEyes`), at the user's call:
- Width x0.72 (`EYE_ASPECT`, the spire eye too): x0.8 first, still stretched, then 10% less.
- Opacity 0.3 (`EYE_ALPHA`, floating eyes only; the spire eye stays opaque, as the ray's telegraph).
- Each cycle a new orbit round the altar:
  - radius 3.4..5.6, centre height 2.2..3.6;
  - lap speed `EYE_SPIN` 0.03 rad per BASE_MS (+/-40%), random direction;
  - a tilt of up to 20 degrees (`EYE_ORBIT_TILT` 0.35 rad) about a random level axis. The level circle
    is turned by Rodrigues with the axis in the floor plane, so the lift is
    `(sa*x - ca*z) * sin(tilt)` and needs no matrix;
  - the start angle is in the eye's own sixth of the ring, so the eyes spread instead of bunching.
  - Heights were raised from 1.4..4.4: the tilt swings +/-1.9 at the widest radius and would have sunk
    an eye through the floor.
- An interim cut that only drifted (0.35, then 0.5 world units) round a fixed spot in the front half
  was replaced: the eyes clustered in front of the altar and barely moved.

Verdict: landed. Live: frames 3 s apart show every eye moved, at different heights on all sides.

## Blooded Mask altar: radial lamp run, blood arc, gore flipbook (2026-12-06)

The Blooded Mask false altar gets lamps and a feed fx (`ObjModels.bloodedMaskAltar`, `OrganFxKind.BLOOD`):
- Emissive map `cult/rival-blooded-mask-emissive.png` with three marker hues. Pool rings (green) ripple,
  the blood stream (blue) flows down, the mask's inner core (red) pulses. `emissiveStrength` 0.02 hides
  the underlay.
- New `PropLamp.runAt` field: the run band travels RADIALLY from a local centre instead of along an
  axis. `lampRun.w` = 1 flags it and the centre rides in the `lampDir` slot, so there is no new uniform:
  `rx = mix(dot(pos, dir), distance(pos, dir), lr.w)`. Rows without `runAt` keep w = 0 and are unchanged.
- The arc is 16 travelling bead streaks on a parabola from the pool to the defender's chest (halo 0.35
  cell at 0.35, core 0.09 cell at 0.85). It drains into the target, then a `BloodDrop3D` burst.
- The gore is a generated 2x2 flipbook (`fx/gore-tear`, keyed locally from an uncut drop, 87% alpha 0).
  It is loaded as four `Textures.loadTexture` shares (repeat 0.5, per-frame offset, one upload) and
  drawn twice, painted then additive at 0.7, over a dim glow.
- Trap: the actor sprite hid the flipbook. Shifting it +z toward the camera only slid it down the screen.
  The fix was draw order: coplanar, `flameQuad` order 6 > `Sprites.ORD_ACTOR` 5.
- Trap: `flameQuad` gained a NormalBlending option. Streak, glowQuad and flameQuad share one mesh pool,
  so streak and glowQuad now reset `map` and additive blending on every call, or a painted gore quad leaks
  its blending into the next spark.
- Trap: with the game window covered, FPS throttled to 1 and the fx stepped. Raise it before slow capture.

Verdict: landed. Live in a staged Blooded Mask raid at ANIM_SPEED 0.1: the arc lands on the thug, the
flesh-tear frames play over its sprite, and it heals 4→8 under the inverted-drop badge.

## Blooded Mask blood line: a lit tube, not bead streaks (2026-12-06)

The user found the bead-streak arc unconvincing. It is now a mesh, like the cult base's vessels:
- `render.particles.BloodTube` is a `TubeGeometry` (48 rings x 8, radius 0.045 cell) along a
  CatmullRom through 9 points of `OrganFx3D.arc`. Its MeshStandardMaterial is dark wet red, roughness
  0.2, with a faint emissive.
- The shader patch is the `CultDetail.vessel` idea:
  - `uv.x` (arc length 0..1) is clipped to [tail, head] by discard, so the line shoots out of the pool
    and then drains into the defender;
  - the ends taper to a point, displaced along `objectNormal`;
  - 4 bulges flow down it (+45% radius, x2 emissive, `ARC_FLOW` 0.4 per BASE_MS).
- One material per tube for its own span uniform. The cache key `bloodTube` is shared, so it is
  warmed once in `SewerWarm`. It hangs off `Actors.actorGroup` (now public read) and is disposed in
  `onDeath`.
- Trap: a narrow `pow(.., 6)` bulge at x3.5 emissive read as candy stripes where the tube crossed the
  sprite. Softened to `pow 3`, x2.
- Trap: a `+` of a Haxe Float into GLSL prints `6`, not `6.0`, and an int times a float does not
  compile. Keep the numbers literal in the shader string.

Verdict: landed. Live at ANIM_SPEED 0.1: a solid wet arc with a glowing head, drained into the thug.

## Blooded Mask split: marker-keyed tar holes onto stars (2026-12-07)

The user wanted the mask's split to open onto the beyond like the summoning portal's eyes, not glow red.
- `PropTar.holeHue` (optional): an emissive-marker hue whose texels are holes too, in their painted shape.
  The portal's `holes` are ellipses in the box frame and would overpaint the mask around a jagged crack.
- The match is the lamps' own: max-normalised emissive sample against the hue in sRGB and in linear
  (`PropGlow.hueVec`, now shared with the lamp setup), nearer wins, `1 - smoothstep(0.15, 0.3, d)`,
  weighted by `min(hm / 0.3, 1)` so the crack's antialiased edge stays soft. Gated `hm > 0.004` (NaN).
- Inside the hole the existing tar terms run unchanged: diffuse zeroed, three parallax star planes off the
  view ray, violet nebula and rim. `dark`, `film`, `glint`, `ooze` are 0, so nothing else turns to tar.
- The mask core lamp family (ff0000) is gone; its marker texels now only key the hole. Program key gains
  `k` so the hue-keyed tar compiles its own source.
- Trap: the Blooded Mask is the first row with BOTH lamps and tar. The lamp block ended `#endif` with no
  newline, so the tar's `{` landed on the directive line and the fragment failed to compile
  (`'{' : unexpected token after conditional expression`). Fixed at the source.

Verdict: landed. Live in a staged Blooded Mask raid: the split is a violet star window in its jagged
shape, and the stars slide against the mask when the camera pans.

## Forma grow: organs and custodes rise out of the floor in blood (2026-12-17)

The user: a Forma build "just pops out". `buildSelected` made the organ object and the props were
rebuilt at once; `createCustos` popped its sprite the same way.
- `OrganFxKind.GROW` reuses the heart's BIRTH pose: ease-out-back rise from nothing, width 0.3 → 1,
  REPAIR sinews + glow. 8 BASE_MS instead of 9, no quake (that stays the heart's).
- On the way up it throws 3 radial `BloodDrop3D.burst`s, one every 2 BASE_MS, each from a random
  footprint cell, 20 drops each.
- Only the first 2 drops of the 60 keep their SPLAT. The user wanted "just a couple lasting splats so
  that not a lot of decoration is added immediately". `BloodDrop3D` gained `splat` (false = vanish on
  landing) and `burst` now returns its drops, instead of an 11th positional argument.
- A custos has no prop at its cell, so the pose touches nothing; the constructor calls
  `Actors.seedFadeIn` on the AI's entity instead. `createCustos` plays it through `propFx` on a 1×1 cell
  before its `scene.draw()`, which is what creates the actor: seeded first, so it starts at op 0.
- Measured live: a turret build added 1 SPLAT (18 → 19; a drop that lands off the walkable floor leaves
  none). No new programs: the drops and sinews are existing ones.
- Trap: blood flight is 260 ms of RAW time, not scaled by `ANIM_SPEED`. Captures 0.6 s apart at
  ANIM_SPEED 0.25 caught the rise but never a drop, and 12 drops a spray looked like nothing. A
  back-to-back capture at speed 1 showed them; 20 a spray reads as a spray on the dark base floor.

Verdict: landed. Live: turret and Caldarium rise with blood flying, a Firmus fades in inside its spray.

## The compound's replaced TRELLIS props leave the build (2026-12-22)

**Changed:** fourteen facility props had shipped twice since their hand-modelled twins landed, picked by eight
`FacilityStyle` flags that were all `true` (`DECO_DRUM_`, `BIN_`, `LOT_`, `FENCE_`, `BENCH_`, `TOILET_`, `CHAIR_` and
`ROOF_BLENDER`). The generated fourteen, their manifest entries, their `MODELS` rows and the flags are gone, about 8 MB
of glb. `ENTRY_BLENDER` and the `DECO_*_GLB` flags stay: those choose between a glb and geometry built in code.
Six orphan glbs that no manifest or source named (`cave/rubble`, `city/bag-pile`, `city/sack-pile`, `city/tyres`,
`library/books`, `military/rifle-rack-hand`) left the build too. Sources moved to each folder's `Unused/`.

- `FacilityArea.EXTRA` still named the generated toilet and chair, so it warmed two glbs nobody drew. It names
  `FacilityDeco.TOILET_PATH` and `FacilityWork.CHAIR_PATH` now, in the same slots: `green` is index-aligned with it.
- Live, one compound: every replaced prop in `__facility().batches` draws its `-hand` glb, no `[models] load failed`.

**Verdict: landed.** Earlier entries that say "both sets ship" for these eight flags are history.

## The residential street lamp is modelled by hand (2026-12-22)

**Changed:** `street-lamp` was a TRELLIS glb (1,251 tris, 256 px). It is now `models-src/city/kit/street-lamp.py`, built off a
cleaned-up picture of the same lamp, with a sheet painted by `street-lamp_sheet.py`: 560 tris, 1024 px, 903 KB against 143.
Same label, same box (0.77 x 2.18 x 6.4), same post and bulb place, so no placement number moved.

- The first build passed every mesh gate, its maker's look and the controller's, and the user sent it back: arm over the
  hood, tall clean bolts, rust stopping at every edge. The second went through `tools/loop/review.py`, a fresh critic a
  round, 12 rounds in all, about $26 of worker and critic at list price ($3.65 more for the first build).
- Rust broke because each face wore its own patch of a cell. Every worn face has its own place now, and wear is a field
  in model space (`docs/3d-models.md`, wear by 3D position).
- Orange hairlines on the hood: the glow map is wrapped and mipped, so a lit rectangle at the sheet's left edge bled in
  from the right edge. 87 px with wrap, 0 with clamp. The map is lit 34 px or more inside its rectangle now.
- `tools/models.mjs` wears `models-src/<label>.png` when `texSrc` is absent: the new mesh first came out in the old paint.
- The glass has one normal, straight down, so it shades as one panel. On a broken lamp it is a little darker than the old
  one's. The map is also that lamp's darkening mask (`Models.deadMap`), so it must light the glass alone.
- `baseColor` 0.59: the cabinet in one pose reads 13.7 against the old lamp's 13.1. `propstat` gave 0.64 and 0.58 on two
  runs; the pose decided.

Live, one slums area (146 lit posts): cone and light start at the glass, lit, flickering and broken lamps right, no console
errors.

**Verdict: landed.**

## The downtown street lamp is modelled by hand, and `Models.yawFix` goes (2026-12-22)

**Changed:** `street-lamp2` was a TRELLIS glb (3,000 tris, 256 px, base, normal and metal maps), authored sideways and turned at
load by `Models.yawFix`. It is now `models-src/city/kit/street-lamp2.py`: 500 tris, 1024 px, 786 KB, facing forward like every
other piece. `yawFix` had no other entry, so the function is gone; a glb that faces the wrong way is turned in its source.
Same box (0.749 x 2.288 x 6.4) and post, so `DowntownStyle.lamp`'s offsets stand.

- The general half of the first lamp's code moved to `models-src/facility/paintlib.py`. With it, the user's known taste in
  the brief and a cap of 5 rounds, this lamp cost $9.94 against $29.57.
- **`propstat`'s `baseColor` fit is for the family mean, not for the place.** Its 0.51 put the lamp in the outdoor band and
  the head, ribs and collars vanished against the downtown night. Three levels live in one pose picked 1.0, still darker
  than the old lamp.
- Downtown regenerates on every visit, so a before/after pose needs the area saved to a slot first; the old glb copied over
  the built one for one load gives the "before".
- The glow map keeps the old colour (255, 250, 191), and the halo is the same in one pose.

Live, one downtown area (220 posts): every arm reaches over its road, the cone starts at the panel, no console errors.

**Verdict: landed.**

## The research compound's lamp post and tyre stack are modelled by hand (2026-12-22)

**Changed:** `facility/lamp-post` (TRELLIS, 2,434 tris) and `facility/lot-tyres` (4,865) are now hand models with script-painted
sheets, `models-src/facility/kit/`: 500 and 1,456 tris, 1024 px. Same labels and boxes, so `LAMP_*` and `LOT_TYRES_H` stand.

- The old lamp's glow map lit a ragged patch over half the head; the new one lights one flat panel under it, and the cone
  starts at that panel.
- The first two of six built in parallel, a worker each (`docs/worker-loop.md`), 5 review rounds apiece, $11.17 and $9.47.
- The tyres' ceiling went from 1,200 to 1,456: with one 45 degree cut for a shoulder the stack read as a machined part, and
  the tread slots kinked across it. Three steps a shoulder fixed both.
- A close-up at a span of 0.5 shows a 1024 sheet's texels 6 px wide, and every critic calls that soft. Keep close-ups at a span
  of about 1, or say in `agreed` what the sheet's density is; 247 to 272 px a unit has been accepted by the user three times.
- No `baseColor` on either: the compound is dark enough as it is.

Live, one compound (23 posts, 5 stacks), no console errors.

**Verdict: landed.**

## The sewers' drum, crates and cable coil are modelled by hand (2026-12-22)

**Changed:** three TRELLIS props of the tunnel clutter are now hand models with script-painted 1024 px sheets,
`models-src/sewer/kit/`: `drum` 4,826 → 784 tris, `crates` 4,818 → 1,176, `cable` 4,891 → 1,392. `SewerStyle.PROP_MODELS`'
heights and radii stand (furthest points 0.614, 0.825, 0.661 from the middle).

- **One crate, placed twice, beat two crates drawn separately** (the user's idea). The ref draws two slightly different ones,
  so the first build modelled and painted both at 199 px a unit and stood at 10 faults after three rounds. One crate gets the
  whole sheet, 306 px a unit, and ended at 2. The upper one is turned 53 + 180 degrees, so another side faces out.
- A hoop or bead reads round from its profile, not from chamfers: slanted shelves and one crest, smooth, cost nothing extra.
- A strap over a coil has to dip between the turns and hug both layers; laid straight from crown to crown it reads as a plank.
  The coil needs 32 steps round before its outline reads as a circle, the drum and the tyres passed with 24 and 28.
- $12.23, $13.27 and about $13 at list price, 5 to 7 review rounds each.
- To see tunnel props in a shot at all: the player next to them is not enough, `set player.los 0` lifts the vision mask. A
  sewer for tests: `region.createArea('AREA_SEWERS')`, then `setLocation('LOCATION_AREA', area)`; `teleport` can't reach it.

Live, one 60 x 60 sewer (7 drums, 7 stacks, 11 coils), no console errors.

**Verdict: landed.**

## The sewers' sacks, pipe, bricks and block and the compound's car are modelled by hand (2026-12-23)

**Changed:** the last four TRELLIS props of the tunnel clutter and the parked car. `models-src/sewer/kit/`: `bags` 4,496 → 1,790
tris, `pipe` 5,890 → 932, `bricks` 4,659 → 1,282, `block` 3,198 → 864, 1024 px. `models-src/facility/kit/car.py`: 9,773 → 4,216,
2048 px. Same labels and boxes, no placement number moved.

- **Broken concrete: the mesh gives the planes, the paint gives the stones.** Told to paint each stone's edge on a mesh edge,
  the block's end came out as cut crystal. The lumps are cells of a 3D field that ignores the mesh, outlines nibbled by
  noise, four close greys; the planes only shade, at a third of the contrast first tried. Steep facets need unfolded charts, or
  the field smears along them.
- **Pale concrete looks lit in a tunnel.** At an sRGB of about 80 the pipe glowed at `baseColor` 1 and vanished at 0.55; pipe and
  block sit at 0.75. Sacks, bricks and car need none.
- Repeating one part is for like things (crates). The ref's bricks all differ, so each got its own shape and its own place on the
  sheet, still 304 px a unit; packing by true outline instead of boxes bought a quarter of that.
- A car's body: one skin dropped onto the profile traced off the side view, width from front and top. Shut lines crossing round
  corners must be drawn in one view over whatever lies under them, or they kink at every chart edge.
- None of the five had a clean round; last counts to fix 10, 9, 7, 12, 5 after 5 to 8 rounds. The last list was always worked
  in and seen by no critic. About $12, $13, $16, $22 and $28 at list price.

Live, one 60 x 60 sewer and one compound (5 cars), no console errors.

**Verdict: landed.**

## The military vehicles, the tower's fig and the bramble are modelled by hand (2026-12-23)

**Changed:** `models-src/military/kit/`: `humvee` 9,971 → 5,788 tris, `tank` 29,975 → 6,994, `heli` 9,436 → 5,468, `plane` 189,544 →
6,498, 2048 px each. `corp/kit/plant.py` 4,206 → 2,474, `wild/kit/bush-bramble.py` 4,894 → 1,988, 1024 px. All forward +z, so
`VehicleKind.turn` is gone. Heights stand but the humvee's, 3.8 → 4.2: its ref is a tenth taller and was followed.

- **The game draws no back faces, and no gate looked for one face wound inward in a sound shell.** The car had shipped with the
  plates behind its spokes facing in: open wheels in the game, whole ones in Blender. `inside_out` counts edges whose two faces run
  the same way now; 81 hand glbs scanned, only the car had it. Leaves need a face for each side for the same reason.
- **A sheet's daylight olive (83/98/56) shines at night.** `baseColor` 0.6/0.57/0.62 for what stands outdoors, 0.42/0.38/0.45 for the
  plane under the hangar's lamps, 0.52 for the fig, 0.75 for the bramble, each picked live in one pose.
- The plane's cover of its 8x7 cells was measured against `MIL_PLANE_MASK`, old glb and new: the same cells, each within 0.03.
  `PLANE_LOW`'s rear end moved from 5.77 to 6.3.
- A round was lost to a sheet painted for an older layout. The painter writes down which layout it painted, and `review.py` stops
  when the mesh has another.
- Four 2048 painters at once take over 4 GB: `paintlib` queues them, two at a time.
- Leaves: 36 triangles each with stalk and both sides. A bramble at 2,000 triangles has corners in its canes when seen close.
- Faults to fix, first round → last: 16 → 8, 17 → 1, 36 → 5, 20 → 4 (8 rounds), 18 → 12, 12 → 13 (5 rounds). $24 to $34 a vehicle
  at list price, $11 and $12 for the plants.

Live: one base, one tower (83 figs), one forest (111 brambles), no console errors.

**Verdict: landed.**

## The spaceship, all trees and all bushes are modelled by hand, and every redone model is desaturated (2026-12-24)

**Changed:** `scenario-a/kit/spaceship.py` 99,998 → 7,984 tris, 2048 px. The old Blender plants were closed lumps with leaves painted
on; the new ones have leaves: spruce 824 → 2,730, oak 800 → 2,980, bare tree 588 → 1,890, snag 400 → 1,572, laurel 272 → 1,900,
dogwood 492 → 1,896, street tree 1,944 → 3,370. New: birch 3,288, pine 2,386, fern 1,498, juniper 1,500. Labels stand.

- **A script-painted sheet comes out 2-4x too light, and Blender cannot show it.** Visible leaves had an albedo of 6-13%, the old plants
  3-4%, the park's lawn 1%. Reported twice ("desaturate", then "still bright and saturated, this is AT NIGHT"); the first fix set
  `sat` alone, by feel. Every new model needs both `sat` and `baseColor`.
- **Fit them against the OLD glb in the game, one spot, one camera.** 90th percentile of the pixels, old / first / now: oak 23 / 37 / 25,
  spruce 22 / 35 / 22, laurel 20 / 42 / 23, dogwood 20 / 37 / 21. An offline albedo sum gave the direction and overshot: single leaves
  shade each other, a lump does not.
- **Trap: the park has no moon shadows more than 90 units from the player.** A free camera sent across the compound shows none at all.
- Park shrubs cast again (`GreenProp.casts` is gone). They were switched off at 4,955 tris each; now 1,500-1,900, into a map that
  renders only when its box moves.
- **The export embeds the sheet: paint first, export second.** The dogwood was exported 6 s before its last repaint and wore stripes.
  All 30 redone glbs compared with their sheets: only that one.
- No dark outline round a leaf; it reads as a drawing. The potted fig lost its own, and stands in a floor pool now
  (`FacilityDetail.deck`) under a shorter wall halo.
- The plane's panel lines ended in the open: hatches are closed shapes, joints full rings. The humvee's side lamp lay under the corner's
  worn edge, moved back until it is whole. The helicopter went from `baseColor` 0.6 to 0.35.

Live: one compound, two forests, one downtown, one base, one tower, no console errors.

**Verdict: landed.**

## A batch thrown away while its glb loads no longer lands in the scene (2026-12-24)

**Seen as:** the spaceship's lamps stood flat in the wilderness, blamed at first on `WildArea` skipping `PropGlow`. It does not: the
hook sat on the material. Three ships stood in one place, two of them leftovers drawn over the glowing one.

**Cause:** `refreshObjects` disposes the object batches and builds them again. `ObjModels.dispose` could only remove a mesh that existed;
a batch whose glb was still loading had none, and its loader callback added the mesh afterwards. Such a copy is in no list, so it is
never patched (no glow, no vision mask) and never culled (its tactical outline shows too). Any object prop in any area, on its first load.

**Changed:** `Models.drop` marks the batch and removes the mesh; `Models.instanced` leaves a dropped batch's mesh out of the scene. The mesh
is still made, because callers patch `prop.mesh` behind their own callback on the same load (`CorpArea.indoorProps`, `LabVats`) and a
null there throws. Used by `ObjModels.dispose`, `LabLift` and `LabVats`; door leaves are built at once and need none.

**Measured:** ship added during its first load and rebuilt once: 9 meshes before, 3 after (solid, ghost, outline), glow hook on.

**Trap:** count the meshes of a prop before asking why its material looks wrong.

**Verdict: landed.**
