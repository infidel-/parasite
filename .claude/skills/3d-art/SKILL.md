---
name: 3d-art
description: Generate, hand-model or fix 3D art for the parasite game — a glb prop (MODELLED IN BLENDER by a script off a ref, the default, or generated with TRELLIS), a tiling texture, a decal, a sprite, an emissive map, or a model's reference image. Use when asked for "new images", a new prop/texture/decal, for an object whose brief is an exact dimension, when a prop or surface reads wrong (blurry, shiny, too dark, wrong colour, smeared, mush), before running `make tex` / `make models`, or when deciding whether a new object should be a generated prop, a hand-modelled one, emitted geometry, or just a texture. Loads the pipeline docs; do not work these pipelines from memory.
---

# 3D art: prop, texture, or neither

`docs/3d-models.md` and `docs/3d-textures.md` hold every rule and the measurement behind it. **Read
the relevant one before spending money** — each parameter in these pipelines was fitted to a number,
and a wrong one costs $0.03 and produces art that looks like a different bug.

## Step 0 — triage, before anything is generated

Ask what CARRIES the object: its **silhouette** or its **surface**?

| the object is | build it as | why |
|---|---|---|
| axis-aligned slabs — kiosk, bench, cabinet, low wall, skip | **emitted geometry**, `render/facility/FacilityGeom.hx` (`face`/`pane`/`cap`/`add`/`geom`) + a tiling texture | exact proportions, the game's own textures at full texel density, no unwrap lottery. Guard booth **7,431 tris → 34** |
| a stripe, a rhythm, a material, a pattern you can name in one sentence | **a tiling texture** on emitted geometry | a bake cannot lose contrast the way TRELLIS lost the barrier's hazard bands (red-on-white → orange-on-tan). Boom barrier **3,098 tris → 22** |
| a real silhouette — plant, rock, vehicle, machine, fixture, anything on exact dimensions | **modelled in Blender: ref → build script → critic loop. THE DEFAULT** | thirty models made so, all accepted; the plane went 189,544 → 6,498 tris. $9-34 of worker each, 30 min to 3 h: say so when proposing |
| flesh, organs; or the user wants it quick or cheap | **a generated glb prop** (TRELLIS; Meshy only when asked by name) | ~$0.03 and minutes |
| several objects at once (crate + sack + cable coil) | **split it and say so** — one prop each | a composite bake shatters the atlas and no tri budget buys the silhouette back |

Two smells that the surface is doing the work and you are about to generate the wrong thing: the
`models.json` note is arguing for a hand-fitted `baseColor` off the family, or the whole read is one
namable pattern.

Worked examples of the emitted route: `FacilityTables.hx`, `FacilityEntry.hx`.

- **Is it MORE of a kind already accepted?** Offer the Batch API (`tools/imgbatch.py`, half price,
  usually back in under an hour, often within 20 minutes); see `docs/3d-textures.md`
  *Batch*. Never for a first-of-kind or a bake-off.

## A prop, the default → `docs/3d-models.md` § The default route

**Ask the user which route first, once per set**: this one (recommended), TRELLIS or Meshy, with price and time for the set.
Then read that section, it is the whole recipe: measure what the game expects → a ref of SEVERAL VIEWS in one picture → a section in the
standing brief `docs/jobs/models/WORKER.md` → a gate and an Opus worker for each piece → your own look → wire → fit `sat` and
`baseColor` in the game at night → show it in Blender. The worker never judges its own work: `tools/loop/review.py` does.

## A generated prop → `docs/3d-models.md` § Generating a prop

1. `generate_image` (`gpt-image-latest`, `gpt-image-2.6-sunburst`, `quality: "high"`) — ONE modern object, centred, whole, clear of the frame edges,
   **isometric from above one corner**, on flat pure **black** `#000000`, canonical **`style_prop`**
   string appended verbatim — a reference image is an OBJECT, so it takes the prop string and never
   `style`, which is the surface one and carries the "muted desaturated palette" clause that shipped
   9 of 38 props grey. Name the object's colour and say it must stay saturated, and keep its darks
   above ~40 (a part within ~30 of the black backdrop keys out with it).
2. `python3 tools/propstat.py <ref>.png` — subject value against the p50 **69-77** that bakes
   correctly, frame margin, backdrop colour. Fix in code (`--lift`, `--fit`) before re-prompting.
3. `image_to_3d` (`runware-trellis-2`) — omit `remesh_project`/`mesh_cluster`, the defaults are now
   the playground's. Organic or hollow subject: `decimation_target` at the game budget + `"tris": -1`.
   **`meshy_image_to_3d` (same server) is $0.80 a run: ONLY when the user asks for Meshy in their own
   words** — never as a fallback, a re-roll or a comparison (`docs/3d-models.md` § The Meshy route).
4. `python3 tools/propstat.py <prop>.glb` — components, split ratio, albedo, texels/tri **and
   texels per world unit at the `h` the game draws it**. Then the `models.json` entry, `make models`,
   and **re-measure the built glb**.
5. Warm the new path in `View.hx`'s `Models.get` chain, one entry per material variant.

## One small thing over the MCP → `docs/3d-models.md` § Hand-modelling in Blender over MCP

The older way, without a worker or a critic: the `blender` MCP drives the user's running Blender (USER scope, `claude mcp list` is the
check). Only for a small thing not worth a ref, or to touch the file they have open. The rules for the script hold on both routes.

1. **The build is a SCRIPT in `models-src/`, never hand-clicking** — `computer_build.py` is the
   worked example: constants at the top copied from `FacilityStyle`, one function per part, an
   explicit per-face UV table, `export_scene.gltf` per object, `save_as_mainfile` at the end. Run it
   with `exec(compile(open(path).read(), path, "exec"))` through `execute_blender_code`, so a fix is
   an edit to a file in the repo and not a lost click.
2. **Quads in, not `convex_hull`** — the hull comes back triangulated and any per-face UV map then
   puts the whole cell on each half of every face.
3. **Measure the EVALUATED mesh** (`o.evaluated_get(depsgraph)`) for dims and tris — a bevel moves
   the numbers the brief is written in.
4. **Reuse the game's art**: UV onto an existing sheet's cells and let the exporter pack it, then
   carry NO `baseColor`/`lift`/`sat` — that sheet is already fitted. Crop each cell to its measured
   CONTENT: an authored cell is often an object on a plate (`docs/3d-textures.md`).
5. `"tris": -1` in `models.json` — it was authored at the budget, so `propstat`'s split /
   UNDECIMATABLE / components lines are TRELLIS gates reading a hand-made assembly. Then
   `make models`, the `RenderConfig.MODELS` path, the batch, and the warm row.

## A texture → `docs/3d-textures.md`

`generate_image` straight into `textures-src/` (`output_dir` = the ABSOLUTE `TEXTURES_SRC` path from `env` + subdir, never a relative `textures-src/...`) with `filename_prefix=<final-label>` → `make adopt`
→ entry in `textures.json` (update `prompt`) → `make tex` → `make -C src` → `make reload`.
Never `mv`/`cp` a drop by hand. Alpha comes from `background:"transparent"`; the flat-grey chroma
route is the fallback and is still mandatory for TRELLIS references.

## Diagnosing art that came back wrong

| symptom | it is almost certainly | doc section |
|---|---|---|
| blurry, soft, softer than the ground | `tex` too low for the prop's SIZE — measure texels per world unit, not per triangle | Texture density |
| smeared, mush, "quite shit" | the atlas, not the mesh — re-measure the BUILT glb's split ratio; regenerate at budget | Generation settings |
| shattered, blobby, rounded off | the settings, not the reference — re-run with the corrected defaults first | Generation settings |
| too dark, half the prop family | self-occlusion baked into the albedo → `lift` (a gamma), not `baseColor` | Materials |
| grey, colourless, "reads as a hole" | the reference took `style` instead of `style_prop`, and/or a per-channel `baseColor` neutralised the bake — check `propstat`'s `chroma` line | Materials |
| a prop INDOORS reads as a black card | the 46-52 family is the OUTDOOR one; against the repainted interior (floor 95, wall 111) an indoor prop wants ~78 | Materials |
| wrong hue on one part only (teal body, rust windows) | a per-channel `baseColor` correcting a per-material cast → use a flat scalar | Materials |
| chrome / black under debug key `1` | metalness — read the MR map (G = roughness, B = metalness) | Materials |
| glow in the wrong place, speckles | emissive mask dilation bleeding into the next chart — `tools/emissive.py`, ship only at bleed **0** | Making a prop glow |

Never: stretch a texture, enable Draco, ship a multi-mesh glb (`Models.instanced` keeps the first
and drops the rest silently), or hand-place a build artifact in `app/`.
