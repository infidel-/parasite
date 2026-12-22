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
