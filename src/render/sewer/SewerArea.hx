package render.sewer;

import three.Three;
import citygen.CityConfig;
import game.Game;
import render.Area3D;
import render.Area3DTickOpts;
import render.RenderConfig;
import render.SceneSetup;
import render.particles.LampLights;
import render.particles.LampPost;
import render.sewer.SewerModel.Sewer;
import render.world.VisionMask;
import render.world.WorldCtx;

// the underground tunnel area kind (AREA_SEWERS + AREA_HABITAT). deliberately much smaller than
// render.CityArea: there is no ceiling and the camera looks near straight down, so a wall never
// gets between it and the player — which means no occlusion fade, and with nothing to fade the
// whole level welds into five merged meshes (see render.sewer.SewerGeom)
class SewerArea implements Area3D
{
  var game:Game;
  var model:Sewer;
  var lampLights:LampLights;    // live spotlight pool over the corridor nodes
  var lampPosts:Array<LampPost>; // node, exit and wall lamps (for the pool)
  var wallGlow:render.LightCone.ConeSet; // wall-lamp emissive quads, repacked per frame with their bulbs
  var propLights:render.particles.PropLights; // point-light pool for the glowing object props (organs)
  var sceneRef:Scene;                    // held for refreshObjects, which rebuilds the prop batches
  var props:Array<render.world.ObjModels.PropBatch>; // object props: solid / ghost / outline batches
  var tactical = false;                  // tactical view up: the props draw their outline shells
  var sounds:SewerSounds;                // the sewers' beds, loops and one-shots; null in a habitat
  var cult:CultDetail;                   // the cult base's floor flesh and vessels (empty without a base)
  var lair:RivalLairDetail;              // a haeresis lair's sigil, daubings and candles (empty outside a raid)

  public function new(game:Game, model:Sewer)
    {
      this.game = game;
      this.model = model;
    }

// the tunnel scene: near-black background, fog that closes in within a few cells, no moon, and the
// same live spotlight pool the streets use hung over the corridor nodes
  public function scene(renderer:WebGLRenderer, lampPool:Int):SceneSetup.SceneBundle
    {
      var bundle = SewerScene.build(renderer, model, lampPool);
      lampLights = bundle.lampLights;
      lampPosts = bundle.lampPosts;
      wallGlow = bundle.wallGlow;
      propLights = bundle.propLights;
      return bundle;
    }

// the whole static shell + its dressing, welded into a handful of merged meshes
  public function build(scene:Scene):Void
    {
      // the whole render layer reads ground height through WorldCtx.floorY, and it returns a flat
      // 0 when there is no city tile grid — which is what lets actors, choreo, particles and decals
      // run down here untouched. buildings stays a live empty array: the shot pass iterates it.
      // ground is cleared, not left: a tunnel floor is flat, and the wilderness before it may have
      // pointed that hook at a height field. climbArc goes the same way and for the same reason —
      // there is nothing to step over down here, and a stale one would fire on an invisible line.
      // wallMounts too — a tunnel wall carries no object, and a stale one would hang a grille on air.
      // standOff the same — a tunnel stands nothing off a wall face
      WorldCtx.tiles = null;
      WorldCtx.ground = null;
      WorldCtx.climbArc = null;
      WorldCtx.wallMounts = null;
      WorldCtx.wallFace = null;
      WorldCtx.standOff = null;
      WorldCtx.buildings = [];
      WorldCtx.seed = -1;
      sceneRef = scene;
      SewerGeom.build(scene, model);
      // clutter heaped against the walls. pure decoration — no AreaObject behind it, so no ghost
      // twin, no outline hull and nothing per-frame; see SewerProps for why it is not culled
      SewerProps.build(scene, model);
      // the object props, as real geometry instead of their sprites: the exit ladders, and in a
      // habitat its four grown objects. only tunnel areas ever hold either — WorldConst declares
      // `exit: 'sewer_exit'` on AREA_SEWERS alone and game.Habitat only ever builds into AREA_HABITAT
      props = render.world.ObjModels.build(scene, game, objYaw, null, objWall);
      // the cult base's flesh and vessels over the floor, derived from its organs
      cult = new CultDetail(scene, game, model);
      cult.rebuild();
      lair = new RivalLairDetail(scene, game, model);
      lair.rebuild();
      // the vision mask's texture and world->uv transform. the tunnel materials patched themselves as
      // the builders above made them; this only has to exist before the first sample.
      // the blocker predicate is isFloor and NOT area.canSeeThrough, which is object-aware and would
      // call a closed door a wall — the green channel it paints decides where the boundary may wobble,
      // and that is a fact about the masonry
      VisionMask.attach(SewerStyle.MASK, model.w, model.h,
        function(col, row) return !SewerModel.isFloor(model, col, row));
      // the habitat shares this renderer and keeps its own bed through setAmbient
      sounds = (game.area.typeID == _AreaType.AREA_SEWERS ?
        new SewerSounds(game, model, lampPosts, wallGlow) : null);
    }

// which way a prop faces from its cell, one branch per render.world.ObjModels.PropYaw.
// WALL turns its back on the adjacent wall (an exit ladder is bracketed to masonry) or stays unturned
// in the open — north, then west, then east, and NEVER south: the camera looks north, so a ladder
// backed onto a south wall would stand behind it (game.SewerAreaGenerator.wallSpot never puts one
// there; this keeps an old save's centred exit from turning its back on the camera either).
// HASHED takes a full-circle turn hashed off the cell, so four of a prop in one level are not four
// clones — and because the hash is the CELL, a level looks the same every time it is entered rather
// than re-rolling on re-entry. No habitat organ takes it any more: each was generated from a single
// front-on reference and so has exactly one authored face (see PropYaw in render.world.ObjModels).
// FRONTAL is a plain 0: the tunnel camera rests looking down -Z with no yaw of its own, so unturned IS
// facing it. a glb whose authored front does not point that way is corrected in render.Models.yawFix,
// baked into the verts at load — that is a fact about the model, not about how a prop is posed
  function objYaw(col:Int, row:Int, mode:render.world.ObjModels.PropYaw):Float
    {
      switch (mode)
        {
          case FRONTAL:
            return 0;
          case HASHED:
            return (SewerModel.mix((col * 40503151) ^ (row * 57885161)) % 3600) / 3600.0 * 2 * Math.PI;
          case WALL:
            if (!SewerModel.isFloor(model, col, row - 1))
              return 0;
            if (!SewerModel.isFloor(model, col - 1, row))
              return Math.PI / 2;
            if (!SewerModel.isFloor(model, col + 1, row))
              return -Math.PI / 2;
            return 0;
        }
    }

// how far a WALL-yawed prop steps back from its cell centre onto the masonry objYaw turned it from:
// the wall face is CELL / 2 off the centre, and the glb is recentred on its bbox. negative, because
// ObjModels' local +z is the prop's front. 0 in the open, where objYaw left it unturned
  function objWall(col:Int, row:Int):Float
    {
      if (!SewerModel.exitWalled(model, col, row))
        return 0.0;
      return -(CityConfig.CELL / 2 - SewerStyle.EXIT_DEPTH / 2);
    }

// rebuild the prop batches, after an object was added to or removed from the area we are already
// showing. the 3D scene is otherwise built once per area entry (GameScene.draw3D only rebuilds when
// the area id changes), and an object grown in the habitat the player is standing in would draw
// NOTHING until re-entry — render.Actors drops its sprite the moment the object has a model.
// cheap: the glb templates are cached, so nothing reloads and only the instance buffers are remade
  public function refreshObjects():Void
    {
      if (props == null)
        return;
      // handed over rather than disposed: an object whose model changed (the summoning portal broken
      // into rubble) cross-fades instead of popping. ponytail: the only kind with a model swap; the
      // others still dispose, and take this the day one of theirs swaps
      var old = props;
      props = render.world.ObjModels.build(sceneRef, game, objYaw, null, objWall);
      render.world.ObjModels.handOver(sceneRef, old, props);
      // an organ built or replaced: its detail grows in, nothing older moves
      cult.rebuild();
      // a raid's altar spawned (or fell): the lair round it
      lair.rebuild();
    }

// every LAMP down here is a pooled fixture — a manhole shaft or a wall bracket — so their fake
// shadows come from LampLights.active(). what this adds is the glowing props whose light casts
// (PropLight.shadows: the summoning portal), served by the prop light pool rather than the lamps'
  public function shadowLamps():Array<render.particles.LampPost>
    return propLights.shadows();

// no park out here, so no swarm — see render.Area3D.flyLamps
  public function flyLamps():Array<render.particles.LampPost>
    return [];

// per-frame world tick — down here that is only the live lamp pool: nothing fades, no windows
// switch, and there are no chunks to cull (the whole level is a handful of merged meshes)
  public function tick(opts:Area3DTickOpts):Void
    {
      // ABOVE the outro gate on purpose: a player who left standing ON a ladder would otherwise stay
      // behind a see-through one for the whole camera pull-out. cull() reads opts.outro itself
      // the outline shells are a tactical READOUT, so a hidden HUD takes them with it
      render.world.ObjModels.cull(props, opts, tactical && opts.ui);
      // the props' idle clock, above the gate for the same reason — the organs are still on screen
      // through the pull-out, and a shared uniform freezing mid-shot is exactly when it would show
      render.world.PropShader.tick(opts.dtMs);
      render.world.PropGlow.tick(opts.dtMs);
      cult.syncCor(props);
      lair.tick(opts.dtMs);
      // and the trickles' flow, above the gate for the same reason
      SewerWater.tick(opts.dtMs);
      // the exit ladders take their patches here rather than in ObjModels, which the city shares:
      // their glb arrives over a loader callback, so there is no build-time moment to catch. each
      // patch marks its own hook and early-outs on the next pass, so this is a couple of reads once
      // landed. the chain itself is render.world.ObjModels.patchRow, shared with this kind's warm
      // scene and with the compound's pair — see its header for why the ORDER is the whole point
      for (b in props)
        render.world.ObjModels.patchRow(b.model, b.solid.mesh, b.ghost.mesh, b.hull.mesh);
      // nothing else to fade and no window switches underground; the outro needs no world tick at all
      if (opts.outro)
        return;
      if (sounds != null)
        sounds.tick(opts.playerCol, opts.playerRow, opts.dtMs);
      // what the player cannot see. driven by the SMOOTHED position and not opts.playerCol/Row: the
      // logical cell snaps to the destination the moment an action resolves, so a cell-keyed mask
      // swung its shadows from a cell the billboard had not reached and held them there for the whole
      // slide. this rebuilds through the ~9 frames of a move (BASE_MS at 60Hz) and then stops dead —
      // the slide is finite, so a rested origin re-keys to the same value and this is a no-op again
      VisionMask.update(game, opts.player.x, opts.player.z);
      lampLights.update(lampPosts, opts.lightCol, opts.lightRow, opts.dtMs);
      // the organs' own coloured lights. a separate pool from the lamps' on purpose: a bracket is a
      // SpotLight aimed along its wall, an organ glows omnidirectionally, and sharing one pool would
      // have the two fighting for slots — the lamps would lose theirs to whatever the player stood near
      propLights.update(game, opts.lightCol, opts.lightRow, opts.dtMs);
      // a wall fixture's glow quad is its ONLY brightness source (no emissive glb head down here), so
      // this is what stops a sputtering lamp from glowing and blooming right through its own outage
      render.LightCone.pulse(wallGlow, lampLights.flickT);
    }

// a tunnel has no occlusion pass, so the only thing tactical changes down here is the prop outlines:
// a modelled object drops its sprite icon, and this backface shell is what replaces the green ring
  public function setTactical(v:Bool):Void
    {
      tactical = v;
    }

// lower than the street's so the few lamps actually bloom against near-black surroundings
  public function bloomThreshold():Float
    {
      return SewerStyle.BLOOM_THRESHOLD;
    }

// near straight down: the walls are low and there is no ceiling, so the shallow street angle
// would stare into a wall face
  public function cameraOffsets():RenderConfig.CameraOffsets
    {
      return RenderConfig.CAMERA_SEWER;
    }

// per-cell-hash litter (no seed underground — the saved cell grid is the layout)
  public function debris():Array<render.world.Debris.DebrisSpot>
    {
      return SewerDebris.build(model);
    }

// re-bind after a settings change rebuilt the live spotlight pool (View.setLampLights)
  public function setLampLights(l:LampLights):Void
    {
      lampLights = l;
    }

// no citygen City underground; the debug tools' city readers all handle null
  public function city():citygen.CityModel.City
    {
      return null;
    }
}
