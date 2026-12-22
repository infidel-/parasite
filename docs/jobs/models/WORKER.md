# Generated models redone by hand in Blender (worker brief)

**Status: phase 2 is done and with the controller for review. Do phase 3 (`street-lamp`) now, then hold.** In phase 3 you
touch no tracked file but `docs/jobs/models/LOG.md`: the controller wires `art/models.json`, runs `make models` and
commits. No `make` either.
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
- **Build loop:** read the ref, write the module, render `turn` and `compare`, look at them beside the ref, fix,
  repeat. 4 to 8 rounds is normal. Judge from the game camera first.
- **Gates, all of them:** `holes 0 coplanar 0 islands 1 texel_off 0 inside_out 0`. A nonzero one is not finished.
- **Same height, footprint, front and centre as the shipped glb**, so no placement number moves. The game scales by
  height and centres on the bounding box, so a stray part that widens the box shifts the whole model. If a number has
  to move, say so in the report; don't edit it on your own.
- **Same label, new source:** in `art/models.json` the entry keeps its key; `src` points at your glb, `tris` -1,
  `roughness` 1 (spaceship: keep its own value), and `baseColor`, `lift`, `sat`, `texSrc`, `seed*`, `ao*`, `dropMR`
  go unless you fitted them on the new model. Rewrite the `note`: what it is, tris, size, script, sheet, what it
  replaces. Then `make models` and `python3 tools/propstat.py` on the built glb (luma 46-52 outdoors, ~78 indoors).
- **The old source glb, its ref and its maps** move to that folder's `Unused/` after the controller accepts the model.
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

### Phase 3: `street-lamp`, and the texture test
Kit: city. Module `city/kit/street-lamp.py`. The ref, picked by the user: `models-src/city/ref/street-lamp-src.png` (a sheet:
whole lamp, head from above, head from below, base).

One mesh, two arts on the same sheet plan, so that only the texture differs. The plan is
`city/kit/street-lamp_layout.py` (1024 px, x y w h, y down); inset every face 3 px or more from its rectangle's edges:

| rect | x y w h | what |
|---|---|---|
| post | 0 0 512 512 | post and arm paint, grain down the post |
| door | 512 0 256 384 | base front: door outline 560-719 x 56-343, hinges on its left, lock at 696,196 |
| base | 768 0 256 384 | the base's other three faces |
| plate | 512 384 384 128 | rusty base plate |
| bolt | 896 384 128 128 | hex bolt head from above, centre 960,448, radius 44 |
| hoodtop | 0 512 256 256 | hood's top panel, worn edges |
| under | 256 512 256 256 | hood's dark underside |
| hoodside | 0 768 512 128 | hood's sloping sides, chipped along the bottom |
| collar | 0 896 512 128 | clamp collar, four rivets at x 64 192 320 448, y 960; rust below |
| glass | 512 512 512 384 | amber glass, the ONLY lit rectangle |
| frame | 512 896 512 128 | dark bars round the glass |

- `street-lamp@gen`: done, `textures-src/city/Unused/street-lamp-gen.png`. Build and fit the mesh against this one first.
- `street-lamp@painted`: you paint `textures-src/city/Unused/street-lamp-painted.png` on the same plan with a Python script
  kept beside the module (`street-lamp_sheet.py`, numpy and PIL, seeded). Your own painting, off the ref: no pixels
  taken from the gen sheet or the ref. Match the ref's flat hand-painted look: brush grain, chips to pale metal, edge
  wear, rust at the plate, the base's foot and the collar. Give it a real try, several rounds: it decides the texture
  route for eighteen models.
- Rivets and bolts are geometry where the ref shows them standing out; texture alone where the game camera can't tell.

What must hold (measured on the shipped lamp at its drawn height, 6.4):
- Box 0.77 wide, 2.18 deep, 6.4 tall. The post stands 0.82 BEHIND the box's centre (Blender +y 0.82).
- The bulb is 0.6 in front of the box's centre (Blender -y 0.6), 5.6 up. The light and its cone are hung there, so
  the glass must sit on that point. Print it off the built mesh, as `military/basekit_build.py`'s `head_offset` does.
- An emissive map per art, at the sheet's size: the glass rectangle bright, everything else black
  (`models-src/city/city-street-lamp-<art>-emissive.png`, `emissiveSrc`, `emissiveStrength` 3). A broken lamp in the
  slums uses that map as the mask it darkens the lens by.
- Build at 6.4 so the game scales it by 1.

Report with: both exports' `PIECE` lines, the bulb offset, the `compare` renders' paths, and a `.blend` with the old
lamp and both arts at `models-src/city/street-lamp-review.blend`.

### Phases 4 to 9
Briefed here when their turn comes: `street-lamp2`; facility `lamp-post`, `lot-tyres`, `car`; the seven sewer props;
`humvee`, `tank`, `heli`, `plane`; `spaceship`; trials of `bush-bramble` and the corp `plant`.
