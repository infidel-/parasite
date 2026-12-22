# Generated models redone by hand in Blender (worker brief)

**Status: phase 3, second build. The user looked at the first `street-lamp` in the game and sent it back. Do phase 3 below,
in the review loop, to its end.** You touch no tracked file but `docs/jobs/models/LOG.md`, and
run no `make`: the controller wires `art/models.json`.
(The controller updates this line at each phase boundary.)

**Controller:** session `models` (`ListAgents`, `SendMessage`). You are the worker: read `docs/worker-loop.md` § Worker
first. The controller makes every paid image, drives the live game and commits. **You never use CDP** (no
`mcp__chrome-devtools__*`, no `make reload`), never call an image or 3D generator, never touch git state.

## Goal
Nineteen TRELLIS/Meshy models are redone as hand-built Blender models: cleaner, far fewer triangles, same place and
size in the game. The user judges each group by eye in Blender and in the game. They have rejected hand models before
for being **too simple** (flat colours, shared sheets, minimal triangles), so detail comes first and the triangle
ceilings are ceilings, not targets.

Out of scope, don't touch: the sewer portal, habitat growths, the underground lab, cult organs, haeresis lairs.

## The kit
`models-src/city/kit_build.py` (read its header, then `models-src/facility/buildlib.py`'s, then `docs/3d-models.md`
§ Hand-modelling in Blender over MCP: every rule there was paid for). One module per piece, `build(t)` returning
`p.done()`. `models-src` is `MODELS_SRC` in `env`; the path has a space, so quote it everywhere.

Run it headless, from `/mnt/c`, never through the `blender` MCP (~7 s a run):

    BL="/mnt/c/Program Files/Blender Foundation/Blender 5.1/blender.exe"
    K='C:\YandexDisk\PC LIGHTSTAR\Projects\Parasite\Assets\Models-src\city\kit_build.py'
    "$BL" --background --factory-startup --python "$K" -- [kit=<area>] <run> ...

- Area kits: `facility`, `sewer`, `military`, `scenario-a`, `wild`, `corp`. City is the default and takes no `kit=`.
- Modules: `models-src/<area>/kit/<name>.py`. Output: city `city-<name>.glb`, the rest `<name>-hand.glb`.
- Runs: `turn <name> <out>` (front-right and back), `compare <name> <out>` (the shipped model left, yours right, from
  the iso and the game camera), `export <name>`, `blend <out.blend> <name>[@art] ...`.
- `<name>@<art>` wears the sheet `<sheet>-<art>.png`. Never name an art `b`: `-b.png` is a piece's second sheet.
- The shipped glbs are kept in `models-src/old/<label>.glb`. Never write there.
- Output paths must be Windows paths: `wslpath -w` of a folder in your scratchpad.
- FORWARD is Blender -y, which is the game's +z. World units, half a metre each.

## Rules for every model
- **THE REVIEW LOOP, for every model.** The first lamp came back from the user with four faults its worker and its
  controller had both passed: you can't judge your own model. So the judging is a command, and it isn't yours:
  1. Once per piece, solve the ref's camera and write `models-src/<area>/kit/<name>_views.json` (format in the header of
     `tools/loop/review.py`): one entry per view the ref draws, a zoomed one per detail in it, and a close-up of every
     joint, every worn part and every side the ref hides. `street-lamp_views.json` is the example.
  2. `tools/loop/review.py <kit> <name>[@art] --look`: the renders beside the ref, for your own eye. Free, as often as
     you like. Read the sheets and fix what you see before you pay for a round.
  3. `tools/loop/review.py <kit> <name>[@art]`: a round. A fresh critic that knows nothing of your work lists the faults,
     `fix` or `nit`. Takes a minute or two: run it with a 10 minute timeout.
  4. Write the round to `LOG.md` (its number, a line a fault, what you did), fix EVERY `fix` and each `nit` that is cheap,
     go to 2. "Can't be seen from the game camera" is no reason to skip one: the user zooms in and inspects single faces.
     A `fix` you think is wrong: say why in the log and, if the ref proves you right, add it to `agreed` in the views.
  **It ends at two rounds in a row with no `fix`, or at round 10.** Until then a hook sends you back to work when you try
  to stop. Zero on the gates below is where the loop starts, not where it ends.
- **The judgment is made on Blender renders.** No game shots.
- **The ponytail plugin's rules (laziest solution, shortest diff) don't apply here.** This is art: do the full version.
- **Gates, all of them:** `holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`. A nonzero one is not finished.
- **Same height, footprint, front and centre as the shipped glb**, so no placement number moves. The game scales by
  height and centres on the bounding box, so a stray part that widens the box shifts the whole model. If a number has
  to move, say so in the report; don't edit it on your own.
- **Same label, new source:** in `art/models.json` the entry keeps its key; `src` points at your glb, `tris` -1,
  `roughness` 1 (spaceship: keep its own value), and `baseColor`, `lift`, `sat`, `texSrc`, `seed*`, `ao*`, `dropMR`
  go unless you fitted them on the new model. Rewrite the `note`: what it is, tris, size, script, sheet, what it
  replaces. Then `make models` and `python3 tools/propstat.py` on the built glb (luma 46-52 outdoors, ~78 indoors).
- **The old source glb, its ref and its maps** move to that folder's `Unused/` after the controller accepts the model.
- **A lit rectangle bleeds.** The game samples both maps wrapped and mipped, so a cell on the sheet's left edge picks up
  glow from the right edge, and a neighbour picks it up across the border. The emissive map is lit only 32 px or more
  inside its rectangle, and the lit faces' UVs sit inside that. (`street-lamp`: orange hairlines on the hood.)
- **`<label>.png` beside a source is worn silently.** `tools/models.mjs` takes `models-src/<label>.png` as the base map
  when `texSrc` is absent. `street-lamp2.png` is the one left; move it to `Unused/` with the old source. If propstat's
  atlas means equal the old model's, this is why.
- **Textures are painted by script, and WEAR IS PAINTED IN 3D.** Lay the piece out first: every face that shows rust,
  chips or streaks gets its OWN place on the sheet (no two faces share one), at one density for faces that meet. Then
  bake a position map and a normal map off the built mesh (rasterise the UV triangles in numpy: texel -> model x, y, z),
  and drive all wear from those: 3D noise at the texel's own position, times distance to the thing that causes it (a
  bolt's foot, a plate's edge, a rivet, a joint where water sits), and streaks that run down -z from it. Then rust
  crosses an edge without a break, because both faces read the same field. Never paint wear per rectangle. Pad every
  island 8 px outward. Drawn details (a door, hinges) go by position too.
- **Its own texture per model.** Never borrow another model's or another area's sheet.
- **Ceilings (tris):** lamps 500; small props 700; crates, bricks, bags, tyres 1,200; car, humvee 3,500; tank, heli,
  plane 6,000; spaceship 8,000; bramble, corp plant 1,500.
- Comments in modules: what the piece is, where each cell of its sheet goes, the measured numbers. No job history.

## Phases
Each ends with a `LOG.md` entry, a one-line message to the controller, and a **hold**. `cd src && make` at the end of a
phase that touched Haxe or `art/models.json`.

### Phase 2: remove dead files
Files: `art/models.json`, `src/render/RenderConfig.hx`, `src/render/facility/{FacilityStyle,FacilityGround,FacilityDeco,FacilityWork,FacilityDebris,FacilityKit,FacilityRoof,FacilityArea,FacilityWarm}.hx`.

1. **Fourteen replaced models:** `facility/` `bench-park`, `fence-park`, `trash-bin`, `roof-ac`, `roof-dish`,
   `lot-cone`, `lot-reel`, `gas-cylinders`, `lab-trolley`, `toilet`, `chair`, `drum-steel`, `drum-bio`, `drum-rad`.
   Remove each one's `art/models.json` entry, its `RenderConfig.MODELS` row where it has one, and its built glb under
   `BUILD/resources/app/models/`. Their `-hand` twins stay as they are, names included.
2. **Their switches**, all `true` today: `DECO_DRUM_BLENDER`, `BIN_BLENDER`, `LOT_BLENDER`, `FENCE_BLENDER`,
   `BENCH_BLENDER`, `TOILET_BLENDER`, `CHAIR_BLENDER`, `ROOF_BLENDER`. Delete the constant and the dead branch, keep
   what the `true` branch does (`FacilityKit`'s `yaw0` included), and cut the comments down to what is still true.
   `ENTRY_BLENDER` and every `DECO_*_GLB` stay: those switch to geometry built in code.
3. `FacilityArea.EXTRA` lists `facilityToilet` and `facilityChair`, which are the dead ones. It should name what is
   drawn (`FacilityDeco.TOILET_PATH`, `FacilityWork.CHAIR_PATH`). Order and length must not change: `green` is
   index-aligned with it.
4. **Six orphan built glbs**, in no manifest and no source: `cave/rubble`, `city/bag-pile`, `city/sack-pile`,
   `city/tyres`, `library/books`, `military/rifle-rack-hand`. Grep for each once more, then delete the built glb.
5. **Sources are moved, never deleted:** each dead model's glb, `-src.png`, `-100k` master and maps go to
   `models-src/facility/Unused/`; the orphans' source glbs to their own folder's `Unused/`. `sewer/drum.glb` and its
   files STAY: `sewer/drum` still ships from them. Check nothing else in `art/models.json` or a build script reads a
   file before moving it.
6. Check: no reference to a removed key, label or flag left in `src/`, `tests/`, `examples/`, `tools/`,
   `parasite-mod-sdk/`. Then `cd src && make`.

### Phase 3: `street-lamp`, second build
Kit: city. Module `city/kit/street-lamp.py` and its painter `street-lamp_sheet.py`: keep what works, rewrite the rest. Ref:
`models-src/city/ref/street-lamp-src.png` (whole lamp, head from above, head from below, base).
One art now, `street-lamp@painted`; the generated sheet is out, and with it the shared sheet plan
(`street-lamp_layout.py`): lay the sheet out as the rules above need.

**The user's four faults, in their words where it matters:**
1. **The arm rides over the hood.** The arm's top faces are above the hood's top (6.4 against 6.37): "it should go into the
   middle". The arm runs into the hood's BACK, at the middle of its height, and the hood's top is the highest point of
   the lamp (6.4), as on the shipped lamp.
2. **The glass goes back to the OLD form** ("i dig the old lighted part form better - it's thinner and texture has no
   lines"). This is the one agreed difference from the ref. Measured on `old/street-lamp.glb` at 6.4: a shallow bowl
   0.52 wide and 0.55 deep at the hood, its flat bottom 0.32 x 0.33, corners cut so it reads as an octagon from below;
   bottom at 5.77, going up into the hood at 6.05; middle 0.65 in front of the box's centre. No bars, no frame, no
   streaks: one even cream. Emissive (251, 193, 122), flat, strength 3. The hood goes back to the ref's proportions.
3. **The bolts are "too high and too light-gray with no rust for some reason".** In the ref they are low, dark steel, with
   rust at the foot and a rust pool on the plate round each. Half the height or less.
4. **"rust alignment is broken".** Each face wore its own patch of the sheet, so rust stopped at every edge. In the ref it
   sits where water would: a pool round each bolt, the plate's edges with short runs down its sides, the collar's
   bottom edge spilling onto the post below, a run under each rivet. None on the cabinet's faces.

What must hold: box 0.77 x 2.18 x 6.4, built at 6.4; post 0.82 BEHIND the box's centre (Blender +y). The light hangs 0.6
in front of the centre, 5.6 up, just under the glass, as on the shipped lamp. 500 tris at most; the bars' are free now.
Emissive map: the glass only, by the bleed rule.

Report with the `PIECE` line, the round count, each round's list, what is left and why, the last round's side-by-side
images, and `models-src/city/street-lamp-review.blend` (old and new). Then hold.

### Phases 4 to 9
Briefed here when their turn comes: `street-lamp2`; facility `lamp-post`, `lot-tyres`, `car`; the seven sewer props;
`humvee`, `tank`, `heli`, `plane`; `spaceship`; trials of `bush-bramble` and the corp `plant`.
