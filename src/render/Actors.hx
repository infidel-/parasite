package render;

import three.Three;
import citygen.CityConfig;
import render.ActorAnim;
import render.world.WorldCtx;
import render.anim.*;
import render.particles.*;
import render.actors.*;
import render.decals.Decals;
import game.Game;
import entities.Entity;
import ai.AI;
import ai.LibrarianAI;

// the optional resting-pose / object overrides Actors.drawActor() takes — an AI or the free parasite
// passes none. same pattern as PaintOpts: named fields instead of a tail of bare positional literals
typedef ActorOpts = {
  @:optional var baseY:Float;       // lift above the cell ground (the parasite riding a host's head)
  @:optional var baseScale:Float;   // resting billboard scale, default 1
  @:optional var texSat:Float;      // how much of its own chroma the sprite keeps, default 1 =
                                    // untouched (see render.facility.FacilityDeco.spriteSat)
  @:optional var flat:Bool;         // lie the sprite flat as a ground decal instead of standing it up
  @:optional var yaw:Float;         // ground rotation of a flat sprite (a corpse's fallen pose)
  @:optional var offx:Float;        // world X offset from the cell centre (a corpse's fallen offset)
  @:optional var offz:Float;        // world Z offset from the cell centre
  @:optional var groundAnchor:Bool; // drop an upright item icon by its sprite's empty bottom margin
  @:optional var tiltSink:Bool;     // and take the LEAN back out of it too (see the drop in drawActor)
  @:optional var mark:Bool;         // paint the object outline / through-wall marks (see paintObjMark)
  @:optional var iconOff:Bool;      // a 3D prop stands here (render.world.ObjModels): no icon and no
                                    // sprite marks at all — the prop is outlined from its own geometry
  @:optional var walls:Array<render.world.WorldCtx.WallMount>; // the object is mounted IN a wall (a
                                    // vent grille): hang it on the faces instead of standing it on
                                    // the cell, one pass each (see WorldCtx.wallMounts)
  @:optional var ring:Null<Int>;    // the cursor is on it: its hover outline in this colour
                                    // (render.View.hover, RenderConfig.HOVER)
}

// what the hover pick landed on: EXACTLY ONE of `ai` / `obj` is non-null, plus the projected
// client px the tooltip beam anchors to. one result rather than two pick calls because the two
// candidate sets compete for the same nearest-anchor slot — an AI standing in front of a prop has
// to be able to win, which two independent searches could not decide between. see Actors.pickTarget
// one floating damage number: holds until its hit visibly lands, then rises above the struck actor
typedef DamageNumber = {
  key:String,             // chat-bubble key ('dmg:N')
  text:String,            // shown amount
  kind:String,            // bubble variant: 'dmg', or 'dmg player' for damage to the player
  x:Float,                // world head point, captured at damage time (a kill removes the actor)
  y:Float,
  z:Float,
  col:Int,                // struck cell, matched by releaseDamage from the impact beat
  row:Int,
  wait:Float,             // BASE_MS multiples left before it shows
  t:Float,                // rise progress 0..1 once shown
}

typedef PickHit = {
  ai:AI,                  // the AI under the cursor, or null
  obj:objects.AreaObject, // the object under it, or null
  px:Float,               // its anchor projected to client px, for BeamTooltip.showBeamAt
  py:Float,
}

// the 3D actor billboard layer: mirrors the game's objects/AI/player as sprites, each with a
// position slide + opacity fade + optional transient effect. owns the per-actor anim state and
// paints through a shared Sprites surface; transient FX (blood, death crossfade) live in a
// Particles3D. the ground/wall decals, barrel flame + fake shadows, and AI badge/x-ray/targeting
// markers are split into per-frame sub-passes (render.actors.*), driven in order by update().
// render.View builds one per area and drives it each frame; game logic triggers effects via
// playFx() and the melee/death bridges
class Actors {
  var game:Game;
  var camera:PerspectiveCamera;                           // read live for billboard yaw (future)
  public var actorGroup(default, null):Group;            // scene group; shots and fx attach their own meshes to it

  var sprites:Sprites;                                    // lit billboard/decal paint surface (quad pool + atlas cache)
  var beams:Beams;                                        // unlit additive bright-FX pool (gun tracers, muzzle flash)
  var sparks:Sparks;                                      // camera-facing soft-ember pool (impact sprays)
  var slimeTrail:SlimeTrail;                              // green slime ribbon + landing puddles behind the free parasite
  var muzzleLights:MuzzleLights;                          // fixed muzzle-light pool (constant scene light count)
  var paint:Paint3D;                                      // the two surfaces handed to each particle each frame
  var particles:Particles3D;                              // transient 3D FX (blood, death crossfade, gun shots)
  // per-actor anim state, keyed by entity identity. ponytail: dead entities linger here
  // until the area rebuild drops this whole object — bounded per area, not worth pruning
  var actors:haxe.ds.ObjectMap<Entity, Actor> = new haxe.ds.ObjectMap();
  // per-frame sub-passes: each reads the actor-pose map (read-only), paints through the surfaces
  var decals:Decals;                                     // ground/wall decoration + street debris
  var lampShadows:LampShadows;                           // fake cast shadows (lamps + barrels) + barrel flame body/glow
  var propFX:PropFX;                                     // the grown props' living FX (writhing core + orbiting fireflies)
  var badges:Badges;                                     // AI badges + x-ray outline + targeting markers
  var offscreen:ui.hud.OffscreenHud;                     // screen-edge indicators for seen-but-cropped AI (HUD-owned)
  var bubbles:ui.hud.ChatBubbles;                        // speech bubbles over speaking AI (HUD-owned)
  var convo:ChatConvo;                                   // chat-mode "talking" bubbles over the two conversers
  var damageNumbers:Array<DamageNumber> = [];            // floating damage numbers, waiting or rising
  var heldFx:Array<OrganFx3D> = [];                      // organ fx waiting for their blow's impact beat
  var damageCount = 0;                                   // running id for damage number bubble keys
  // scratch: the forma footprint's screen box
  var _fbox:ui.hud.FormaHud.FormaBox = {
    minX: 0,
    maxX: 0,
    minY: 0,
    maxY: 0,
  };
  var _ov = new Vector3();                               // scratch projection vector (off-screen test)
  var _up = new Vector3();                               // scratch: world dir that reads as "up" on screen
  var _side = new Vector3();                             // scratch: world dir that reads as "right" on screen
  var _pjx = 0.0;                                        // last projDist result in client px, for
  var _pjy = 0.0;                                        // the pickTarget candidate that wins
  var _pa = new Vector3();                               // scratch: the two ends of the world
  var _pb = new Vector3();                               // segment projSeg hit-tests an object by

  var lastState:_PlayerState;                            // prev-frame player state (attach transition)
  var signT = 0.0;                                       // the elder sign glow's breath clock, in BASE_MS
  var signPulse = 0.0;                                   // the sign's flare on a burn, 1 falling to 0 over one BASE_MS
  var _deathGhost:DeathFade3D = null;                    // most recent death ghost; the corpse body binds its fade-in to its landing
  var _heldBodies:haxe.ds.ObjectMap<Entity, Bool> = new haxe.ds.ObjectMap(); // corpse bodies kept invisible until their death ghost lands
  // corpse -> the count of ground decals in its cell when it first landed = its appearance slot.
  // snapshotted on first sighting (render-only, no save field): blood present then paints under it,
  // blood sprayed later paints over it. ponytail: on a reload mid-fight the exact pre-existing order
  // is lost (the body re-snapshots above all its current blood) — cosmetic
  var _bodyStackSlot:haxe.ds.ObjectMap<Entity, Int> = new haxe.ds.ObjectMap();
  // cellKey (col*height+row) -> resting-corpse landing slot, rebuilt each frame in the object loop
  // and handed to decals.paint so blood past the slot in that cell paints over the body
  var _corpseCells:Map<Int,Int> = new Map();
  var lampCorners:Map<Int,Int> = null;                  // grid vertex -> lamp dir; slides bend past a post on the cut corner
  var tactical = false;                                 // tactical view up: objects get their outline ring (see paintObjMark)

  // --- frame profiler (toggle from devtools or `perf street`) ---
  public static var DEBUG_PERF = false;                 // render per-pass timings (toggle: `perf street`)
  var _pf = 0;                                          // frames since last summary
  var _pObj = 0.0; var _pAI = 0.0; var _pPass = 0.0;   // accumulated ms: objects, AI, my passes

  static final NO_OPTS:ActorOpts = {};                 // shared empty override set (read-only) for a bare drawActor
  static final HOVER_AI:ActorOpts = {                    // the AI the cursor is on: its cyan ring (read-only)
    ring: RenderConfig.HOVER.aiColor,
  };
  static inline var FADE_SPEED = 0.5;                  // LOS opacity fade runs at this * base speed (slower)
  static inline var TURN_SPEED = 2.0;                  // facing flip eases at this * base speed (full turn ~1 BASE_MS)
  static inline var ATTACH_HEAD_Y = Sprites.SIZE * 0.1;  // attached parasite rides this far above the host's ground center (its head)
  static inline var ATTACH_SCALE = 1.0;                // attached parasite is drawn this much smaller (sits on the head)
  static inline var DOC_YAW = 0.52;                    // a clue document lies up to this far off square (~30 deg), id-hashed

  public function new(game:Game, actorGroup:Group, camera:PerspectiveCamera)
    {
      this.game = game;
      this.camera = camera;
      this.actorGroup = actorGroup;
      Viewport.init(); // cache viewport size on resize so the per-frame hud never forces a reflow
      sprites = new Sprites(game, actorGroup);
      beams = new Beams(actorGroup);
      sparks = new Sparks(actorGroup, camera);
      // created here (before the first render) so the muzzle lights are in NUM_POINT_LIGHTS from
      // frame one — the scene compiles once at the full count, never recompiles on a shot
      muzzleLights = new MuzzleLights(actorGroup);
      paint = { sprites: sprites, beams: beams, sparks: sparks };
      particles = new Particles3D();
      // per-frame sub-passes of the actor layer; each is handed the shared actor-pose map so it can
      // read poses (LampShadows/Badges) — Actors stays its sole writer
      decals = new Decals(game, sprites, actorGroup);
      slimeTrail = new SlimeTrail(actorGroup, sprites);
      lampShadows = new LampShadows(game, actorGroup, sprites, sparks, particles, actors);
      // owns its own quad pools rather than painting through the surfaces above — see PropFX
      propFX = new PropFX(game, actorGroup);
      badges = new Badges(game, camera, sprites, actors);
      offscreen = game.ui.hud.offscreen;
      bubbles = game.ui.hud.bubbles;
      convo = new ChatConvo(game, camera, actors, bubbles);
      lastState = game.player.state;
    }

// receive the lamps lit this frame (the pool's active set) so actors cast fake shadows from them
  public function setFlyLamps(lamps:Array<LampPost>):Void
    {
      propFX.setFlyLamps(lamps);
    }

  public function setLamps(lamps:Array<LampPost>):Void
    {
      lampShadows.setLamps(lamps);
    }

// receive the lamp-corner map (built once per scene) so the position slide bends past posts
  public function setLampCorners(corners:Map<Int,Int>):Void
    {
      lampCorners = corners;
    }

// enter/leave the tactical view (StreetView drives it): only the object outline ring is gated on
// it — the through-wall object mark stays on in the follow view too, like the AI x-ray
  public function setTactical(v:Bool):Void
    {
      tactical = v;
    }

// attach a transient effect to an actor's billboard (build it from render.anim.*, e.g.
// new Shake(BASE_MS, amp) on damage, new Lunge(...) on melee); no-op if the actor has no
// live billboard state yet
  public function playFx(e:Entity, fx:Effect):Bool
    {
      var a = actors.get(e);
      if (a == null) return false;
      a.fx = fx;
      return true;
    }

// the always-on-top UI quads' own scene, drawn after the bloom (see Sprites.overlay)
  public inline function overlay():Scene
    return sprites.overlay;

// rebuild all actor sprites from live game state; actors slide + fade, effects layer
// on top. objects/AI gated on player fog/LOS to match the 2D view
  public function update(dtMs:Float):Void
    {
      sprites.begin();
      beams.begin();
      sparks.begin();
      signT += dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
      signPulse = Math.max(0.0, signPulse - dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS);
      _corpseCells.clear();                               // rebuilt below by the object loop, before decals.paint reads it
      muzzleLights.update(dtMs);
      // gather visible barrels once up front (before the actor loops) so drawActor can flicker their
      // warm light onto nearby actors, and the flame/shadow pass below reuses the same list
      lampShadows.gather(dtMs);
      badges.tick(dtMs);                                 // advance the looping badge-pulse clock
      // Shift+Space hides the HUD, and the world-anchored UI goes with it: the object outline/x-ray
      // marks, the AI badges and the off-screen/bubble markers are all readouts, not scenery. read
      // once per frame rather than per actor — it is a DOM style probe (see ui.HUD.isVisible)
      var uiOn = game.ui.hud.isVisible();
      // player state transitions: leap onto the host on attach, leap back off on leaving it
      var st = game.player.state;
      if (st == _PlayerState.PLR_STATE_ATTACHED &&
          lastState == _PlayerState.PLR_STATE_PARASITE)
        startJumpOnFace();
      else if (st == _PlayerState.PLR_STATE_PARASITE &&
               (lastState == _PlayerState.PLR_STATE_ATTACHED ||
                lastState == _PlayerState.PLR_STATE_HOST))
        startLeaveHost();
      lastState = st;

      var tp = haxe.Timer.stamp();
      // what the cursor is on (render.View.hover, picked ahead of this pass): it is outlined, and
      // like every other mark it goes with the HUD
      var hov = (uiOn ? game.scene.view3d.hover : null);
      // objects (sewer hatches etc.): static, but still fade. parasite keeps seeing
      // sensable objects outside LOS
      for (o in game.area.getObjects())
        if (o.entity != null)
          {
            var vis =
              (!game.player.vars.losEnabled ||
               game.playerArea.sees(o.x, o.y) ||
               (game.player.state != _PlayerState.PLR_STATE_HOST && o.sensable())) &&
              // a corpse body is held invisible until its death ghost has fallen flat
              !_heldBodies.exists(o.entity);
            // a fallen corpse rests at a small stable yaw/offset (id-derived) so bodies read as
            // having fallen where they died, not stamped on the grid
            var yaw = 0.0, ox = 0.0, oz = 0.0;
            var b = Std.downcast(o, objects.BodyObject);
            if (b != null &&
                o.isGroundDecal())
              {
                var p = bodyPose(o.id);
                yaw = p.yaw;
                ox = p.ox;
                oz = p.oz;
              }
            // a clue document left on a worktop: a small stable turn off square, so a desk of them
            // reads as papers put down rather than stamped. yaw only — an offset walks it off the bench
            else if (Std.isOfType(o, objects.Document))
              {
                yaw = jitter(o.id, 1) * DOC_YAW;
                // except on a military base, whose desks are narrower than their cell: there it lies
                // where render.military.MilitaryClutter kept its top bare (WorldCtx.standOff)
                var so = (game.area.typeID == AREA_MILITARY_BASE ? WorldCtx.standOff(o.x, o.y) : null);
                if (so != null)
                  {
                    ox = so.x;
                    oz = so.z;
                  }
              }
            // a fitting the area kind stands OFF A WALL FACE rather than on its cell centre. the two
            // cannot both fire — a corpse does not lie on an impassable fitting cell — and the hook
            // answers null for every other cell and in every other area kind, so nothing is allocated
            // in the common case. see WorldCtx.standOff
            else if (WorldCtx.standOff != null)
              {
                var so = WorldCtx.standOff(o.x, o.y);
                if (so != null)
                  {
                    ox = so.x;
                    oz = so.z;
                  }
              }
            // player-noticeable objects (visible() drops decorations + doors) carry the green
            // outline/through-wall marks so they stay findable in tactical and behind buildings
            // an object whose cell is a wall of this area kind's own making is mounted IN it — the
            // generator writes a vent as a wall cell and stands the object on it. asked per object
            // rather than per type: only the area kind knows which of its cells are masonry, and the
            // hook answers null for every other one, so nothing is allocated in the common case
            var walls = (WorldCtx.wallMounts != null ? WorldCtx.wallMounts(o.x, o.y) : null);
            drawActor(o.entity, vis, dtMs, {
              // a decoration stands up (objects.Decoration.isGroundDecal), with three frames of the
              // bench family excepted: gloves and a calculator are drawn looking DOWN at a thing
              // lying on a worktop, and stood upright they read as gloves balanced on one cuff
              flat: o.isGroundDecal() ||
                render.facility.FacilityDeco.spriteFlat(game.area, o),
              walls: walls,
              yaw: yaw,
              offx: ox,
              offz: oz,
              groundAnchor: true,
              // a bench decoration also sinks by what the lean lifted it — see the drop in drawActor
              tiltSink: render.facility.FacilityDeco.spriteSinks(game.area, o),
              // a facility bench decoration draws at a fraction of the full billboard — at full
              // size a microscope stood a metre tall on a metre-high worktop. asked per object like
              // the two gates below, and 1.0 for everything else
              baseScale: render.facility.FacilityDeco.spriteScale(game.area, o),
              // and it keeps half its chroma: the same 43 icons are flat-design vector art and read
              // cheerful in a dark lab. asked the same way, 1.0 for everything else
              texSat: render.facility.FacilityDeco.spriteSat(game.area, o),
              mark: o.visible() && uiOn,
              ring: (hov != null && hov.obj == o ? RenderConfig.OBJMARK.color : null),
              iconOff: render.world.ObjModels.propFor(o.getModelKey()) != null ||
                render.facility.FacilityDoors.draws(game.area, o) ||
                render.facility.FacilityDeco.draws(game.area, o) ||
                render.military.MilitaryGeom.draws(game.area, o) ||
                render.corp.CorpDeco.draws(game.area, o) ||
                render.lab.LabArea.draws(game.area, o),
            });
            if (vis && uiOn)
              {
                badges.drawObjTarget(o);
                badges.drawObjBadges(o);
              }
          }
      var tObj = haxe.Timer.stamp();
      // AI: gated on player fog/LOS so the 3D view can't reveal enemies 2D hides
      offscreen.begin();
      bubbles.begin();
      for (ai in game.area.getAllAI())
        if (ai.entity != null)
          {
            var vis =
              !game.player.vars.losEnabled ||
              game.playerArea.sees(ai.x, ai.y);
            drawActor(ai.entity, vis, dtMs, (hov != null && hov.ai == ai ? HOVER_AI : null));
            if (vis &&
                Std.isOfType(ai, LibrarianAI))
              elderSign(ai);
            if (vis &&
                uiOn)
              {
                var bs = ai.getBadges();
                badges.drawAITarget(ai);
                badges.drawXray(ai, bs);
                badges.drawBadges(ai, bs, dtMs);
                markOffscreen(ai, bs);
                drawBubble(ai);
              }
          }
      offscreen.end();
      // chat-mode talking bubbles over the two conversers (queued after the barks, before end())
      convo.drive(dtMs);
      drawDamage(dtMs);
      bubbles.end();
      var tAI = haxe.Timer.stamp();
      // player billboard: free parasite draws its own sprite; while attached it rides on
      // the host's head (the host itself is still drawn by the AI loop above); once in a
      // host the parasite is hidden inside it and only the ring marks the player; hiding inside an
      // object (objects.Dumpster) fades it out the same way
      var hidden = game.playerArea.isHidden();
      if (st == _PlayerState.PLR_STATE_PARASITE)
        drawActor(game.playerArea.entity, !hidden, dtMs);
      else if (st == _PlayerState.PLR_STATE_ATTACHED)
        drawActor(game.playerArea.entity, true, dtMs, {
          baseY: ATTACH_HEAD_Y,
          baseScale: ATTACH_SCALE,
        });
      // just invaded (now inside the host): keep drawing the parasite on the host's head with
      // vis=false so it fades out smoothly instead of popping; once faded drawActor drops it
      else if (st == _PlayerState.PLR_STATE_HOST)
        drawActor(game.playerArea.entity, false, dtMs, {
          baseY: ATTACH_HEAD_Y,
          baseScale: ATTACH_SCALE,
        });
      // and the player's own silhouette through whatever wall hides it (not while riding a head: the
      // host it is attaching to carries its own)
      if (uiOn &&
          st != _PlayerState.PLR_STATE_ATTACHED)
        badges.drawPlayerXray();
      if (uiOn)
        {
          badges.drawFormaCursor();
          placeForma();
        }
      // seed-derived street debris + persisted decals (ground blood + wall bullet holes), then the
      // barrel flame body/embers + fake cast shadows (barrels + lamps drawn after the decals so they
      // darken them), then the fire loop + transient FX (blood, death ghosts, gun shots)
      // decals fade in/out by radius around the player's smoothed billboard pos (falls back to the
      // logical cell only while the parasite sprite is dropped mid-host-invade)
      var pp = actors.get(game.playerArea.entity);
      var pw = CityConfig.cellToWorld(game.playerArea.x, game.playerArea.y);
      decals.paint(pp != null ? pp.x : pw.x, pp != null ? pp.z : pw.z, dtMs, _corpseCells);
      // green slime trail behind the free parasite (render-only ribbon): only while it crawls the
      // ground, not while riding on / hidden inside a host. head = its smoothed billboard pos
      slimeTrail.update(dtMs,
        st == _PlayerState.PLR_STATE_PARASITE && !hidden && pp != null,
        pp != null ? pp.x : pw.x,
        pp != null ? pp.z : pw.z);
      lampShadows.bodyAndShadows(dtMs);
      // the grown props' core + fireflies. its own pools, so it does not have to sit inside the
      // sprites/beams/sparks frame below — it is here for locality with the other world-anchored FX
      propFX.update(dtMs);
      particles.update(dtMs, paint);
      // hide leftover pooled meshes
      sprites.end();
      beams.end();
      sparks.end();
      if (DEBUG_PERF)
        perfLog(tp, tObj, tAI);
    }

// has the player's move animation finished (its actor settled on its grid cell)? in a host the host
// AI's sprite is the one that slides, free/attached the parasite rides its own entity. an actor with
// no anim state yet counts as settled — nothing is moving for it. no entity at all counts as settled
// too: area.leave() drops the host's entity link while the exit outro still ticks this view
  public function playerSettled():Bool
    {
      var e:Entity = game.player.state == _PlayerState.PLR_STATE_HOST ?
        game.player.host.entity : game.playerArea.entity;
      if (e == null)
        return true;
      var a = actors.get(e);
      return (a == null ||
        a.t >= 1);
    }

// frame profiler: accumulate per-pass ms, warn on a spike, log a summary each ~second.
// objects/AI passes vs my added passes (decals + particles), plus live counts
  function perfLog(t0:Float, tObj:Float, tAI:Float):Void
    {
      var tEnd = haxe.Timer.stamp();
      var msObj = (tObj - t0) * 1000;
      var msAI = (tAI - tObj) * 1000;
      var msPass = (tEnd - tAI) * 1000; // decals + particles (+ pool hide)
      _pObj += msObj; _pAI += msAI; _pPass += msPass;
      // count the live actor-anim entries (leak check)
      var na = 0;
      for (_ in actors.keys()) na++;
      // spike: a single update pass over ~half a 60fps frame budget
      if ((tEnd - t0) * 1000 > 8.0)
        trace('[street-perf] SPIKE ' + Std.int((tEnd - t0) * 1000) + 'ms' +
          ' obj=' + Std.int(msObj) + ' ai=' + Std.int(msAI) + ' pass=' + Std.int(msPass) +
          ' | decalScan=' + decals.decalScan + ' decalDraw=' + decals.decalDraw +
          ' particles=' + particles.count() + ' quads=' + sprites.count() + ' actors=' + na);
      _pf++;
      if (_pf >= 60)
        {
          trace('[street-perf] avg/frame obj=' + fix(_pObj / _pf) + 'ms ai=' + fix(_pAI / _pf) +
            'ms pass=' + fix(_pPass / _pf) + 'ms' +
            ' | decalScan=' + decals.decalScan + ' decalDraw=' + decals.decalDraw +
            ' particles=' + particles.count() + ' quads=' + sprites.count() + ' actors=' + na);
          _pf = 0; _pObj = 0; _pAI = 0; _pPass = 0;
        }
    }

// two-decimal ms for logs
  inline function fix(v:Float):String
    return '' + Std.int(v * 100) / 100;

// set the seed-derived debris scatter for the current city (render-only, rebuilt per show)
  public function setDebris(list:Array<render.world.Debris.DebrisSpot>):Void
    {
      decals.setDebris(list);
    }

// the batched ground-decal materials (street debris + plain blood), for a caller that has to patch
// them. they belong to the ACTOR layer rather than to the area, and their groups are built lazily on
// the first paint that needs one — see render.decals.DecalBatch.materials
  public function decalMaterials():Array<Dynamic>
    {
      return decals.materials();
    }

// the world point at an actor's head — the anchor every screen overlay projects from (edge
// indicators, the hover tooltip, chat bubbles)
  inline function headPoint(a:Actor, out:Vector3):Void
    {
      out.set(a.x, WorldCtx.floorY(a.col, a.row) + Sprites.SIZE * 0.5, a.z);
    }

// hang forma's chip and tend menu from the screen box of the footprint they describe: project the corners of
// its tiles on their floor, like the bubbles do, every frame so a camera move keeps them glued
  function placeForma():Void
    {
      var forma = game.ui.hud.forma;
      var cells = forma.anchorCells();
      if (cells == null)
        return;
      var b = _fbox;
      b.minX = b.minY = 1e9;
      b.maxX = b.maxY = -1e9;
      var seen = false;
      for (c in cells)
        for (corner in 0...4)
          {
            var w = CityConfig.cellToWorld(c.x + (corner & 1) - 0.5, c.y + (corner >> 1) - 0.5);
            _ov.set(w.x, WorldCtx.floorY(c.x, c.y), w.z);
            _ov.project(camera);
            // behind the camera: no usable box
            if (_ov.z > 1)
              continue;
            seen = true;
            var sx = (_ov.x * 0.5 + 0.5) * Viewport.w;
            var sy = (-_ov.y * 0.5 + 0.5) * Viewport.h;
            b.minX = Math.min(b.minX, sx);
            b.maxX = Math.max(b.maxX, sx);
            b.minY = Math.min(b.minY, sy);
            b.maxY = Math.max(b.maxY, sy);
          }
      forma.place(seen ? b : null);
    }

// queue this AI's live bark as a chat bubble above its head. the text/font/variant are set by
// PawnEntity.setText and expire on its turn timer, so nothing here tracks lifetime — the bubble
// layer retires whatever stops being queued
  function drawBubble(ai:AI):Void
    {
      var e = ai.entity;
      if (e.text == null)
        return;
      // mid-chat the two participants talk through the convo bubbles (ChatConvo); mute their barks
      // so a stray line can't fight the talking bubble over the same head
      if (game.ui.hud.state == HUD_CHAT &&
          game.player.chat.target != null &&
          (ai == game.player.host ||
           ai == game.player.chat.target))
        return;
      var a = actors.get(e);
      if (a == null ||
          a.op < 0.3)
        return;
      // lift along the camera's screen-up axis rather than world +Y: the pitch flattens as the rig
      // zooms in, which would foreshorten a world-Y offset and drop the bubble onto the head (same
      // reasoning as the badge row, see Badges.drawBadges)
      _up.set(0, 1, 0).applyQuaternion(camera.quaternion);
      var lift = Sprites.SIZE * RenderConfig.BUBBLE_LIFT;
      headPoint(a, _ov);
      _ov.set(_ov.x + _up.x * lift, _ov.y + _up.y * lift, _ov.z + _up.z * lift);
      _ov.project(camera);
      // behind or off the sides: the AI already has a screen-edge indicator (markOffscreen), a
      // bubble pinned next to it would just fight it for space
      if (_ov.z > 1 ||
          _ov.x < -1 || _ov.x > 1 ||
          _ov.y < -1 || _ov.y > 1)
        return;
      // cult-speak (a lang-rendered bark) gets its own class: bold + full-size, not the shrunk default
      var kind = e.textFont != null ? e.textKind + ' cultspeak' : e.textKind;
      bubbles.show('ai:' + ai.id, e.textID, e.text, e.textFontFamily, kind,
        (_ov.x * 0.5 + 0.5) * Viewport.w,
        (-_ov.y * 0.5 + 0.5) * Viewport.h);
    }

// the librarian's elder sign: a glow breathing on its chest while it lives with the sign on it, frontal
// and leaned with the sprite it sits on (the FX-frontal rule), a hair proud of it toward the camera
  function elderSign(ai:AI):Void
    {
      var a = actors.get(ai.entity);
      if (a == null ||
          ai.state == AI_STATE_DEAD ||
          !ai.inventory.has('elderSign'))
        return;
      var up = Sprites.SIZE * render.library.LibraryStyle.SIGN_UP;
      var proud = render.library.LibraryStyle.SIGN_PROUD;
      var c = Math.cos(Sprites.TILT);
      var s = Math.sin(Sprites.TILT);
      var breath = 0.5 + 0.5 * Math.sin(signT * 2 * Math.PI / render.library.LibraryStyle.SIGN_PERIOD);
      sparks.glowQuad(a.x,
        WorldCtx.floorY(a.col, a.row) + Sprites.SIZE * 0.5 + up * c + proud * s,
        a.z - up * s + proud * c,
        render.library.LibraryStyle.SIGN_W * (0.85 + 0.3 * breath) * (1 + 0.6 * signPulse),
        render.library.LibraryStyle.SIGN_COLOR,
        Math.min(1.0, a.op * render.library.LibraryStyle.SIGN_OP * (0.6 + 0.4 * breath) * (1 + signPulse)),
        Sprites.ORD_ACTOR + 1);
    }

// the sign flares as it burns: elderSign swells and brightens it, falling back over one BASE_MS
  public function signFlare():Void
    {
      signPulse = 1.0;
    }

// queue a floating damage number over a struck entity the player can see. it holds until the hit
// visibly lands (releaseDamage from the impact beat), or a short fallback for damage that has no
// choreography (bleeding, organ ticks, a shot at the free parasite)
  public function damage(e:Entity, amount:Int, isPlayer:Bool):Void
    {
      var a = actors.get(e);
      if (a == null ||
          a.op < 0.3)
        return;
      headPoint(a, _ov);
      damageNumbers.push({
        key: 'dmg:' + (damageCount++),
        text: '-' + amount,
        kind: (isPlayer ? 'dmg player' : 'dmg'),
        x: _ov.x,
        y: _ov.y,
        z: _ov.z,
        col: a.col,
        row: a.row,
        wait: RenderConfig.DAMAGE_NUMBER.wait,
        t: 0,
      });
    }

// the impact beat on cell (col,row) landed: show its waiting damage numbers now
  public function releaseDamage(col:Int, row:Int):Void
    {
      for (d in damageNumbers)
        if (d.col == col &&
            d.row == row)
          d.wait = 0;
      // and the struck organ's shudder; one that already timed out is dropped here too
      for (fx in heldFx.copy())
        if (fx.release(col, row))
          heldFx.remove(fx);
    }

// advance the damage numbers and queue the shown ones as chat-bubble variants, rising along the
// camera's screen-up axis, off to the side of a bark bubble over the same head. one that stops
// being queued is faded out by the bubble layer
  function drawDamage(dtMs:Float):Void
    {
      var cfg = RenderConfig.DAMAGE_NUMBER;
      var step = dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
      _up.set(0, 1, 0).applyQuaternion(camera.quaternion);
      _side.set(1, 0, 0).applyQuaternion(camera.quaternion);
      var side = Sprites.SIZE * cfg.side;
      for (d in damageNumbers.copy())
        {
          if (d.wait > 0)
            {
              d.wait -= step;
              continue;
            }
          d.t += step / cfg.life;
          if (d.t >= 1)
            {
              damageNumbers.remove(d);
              continue;
            }
          var e = 1 - (1 - d.t) * (1 - d.t);
          var lift = Sprites.SIZE * (cfg.lift + cfg.rise * e);
          _ov.set(d.x + _up.x * lift + _side.x * side,
            d.y + _up.y * lift + _side.y * side,
            d.z + _up.z * lift + _side.z * side);
          _ov.project(camera);
          if (_ov.z > 1)
            continue;
          bubbles.show(d.key, 0, d.text, null, d.kind,
            (_ov.x * 0.5 + 0.5) * Viewport.w,
            (-_ov.y * 0.5 + 0.5) * Viewport.h);
        }
    }

// queue a screen-edge indicator for a seen AI whose head projects outside the viewport: the
// alert badge glyph (dot when calm) tinted by the same ramp as the 3D outlines
  function markOffscreen(ai:AI, bs:Array<_Badge>):Void
    {
      var a = actors.get(ai.entity);
      if (a == null ||
          a.op < 0.3)
        return;
      headPoint(a, _ov);
      _ov.project(camera);
      var behind = _ov.z > 1;
      if (!behind &&
          _ov.x >= -1 && _ov.x <= 1 &&
          _ov.y >= -1 && _ov.y <= 1)
        return;
      // behind-camera projections come out point-mirrored — flip back to the correct side
      var ndcX = behind ? -_ov.x : _ov.x;
      var ndcY = behind ? -_ov.y : _ov.y;
      // glyph: the current alert-ish badge if any (npc/mission-target are two-tone discs, not tintable — skip)
      var key = '';
      for (b in bs)
        if (b.svg != null &&
            b.svg != 'npc' &&
            b.svg != 'missiontarget')
          {
            key = b.svg;
            break;
          }
      // edge icons breathe between 0.9 and 0.95 on the badge clock; calm dots sit at the middle
      var scale = (key == '' ? 0.925 : 0.9 + 0.05 * badges.pulse01(key));
      offscreen.show(key, '#' + StringTools.hex(badges.outlineColor(ai, bs), 6), ndcX, ndcY,
        scale);
    }

// street view teardown: drop the HUD-owned edge indicators + bubbles (nothing drives them anymore)
  public function dispose():Void
    {
      offscreen.clear();
      bubbles.clear();
      damageNumbers = [];
      heldFx = [];
      decals.dispose();
      slimeTrail.dispose();
    }

// find the visible AI or object whose anchor projects nearest the given client point (within a px
// radius); returns it + its projected client px (the tooltip beam anchor), or null. project-nearest
// rather than raycasting the transparent, entity-less billboard quads — and for an object backed by
// a 3D prop there is no billboard to raycast at all
  public function pickTarget(clientX:Float, clientY:Float, rect:Dynamic):PickHit
    {
      var hit:PickHit = {
        ai: null,
        obj: null,
        px: 0.0,
        py: 0.0,
      };
      var bestD = 1e30;
      var rad = 46.0;                                            // px hit radius around an anchor
      var los = game.player.vars.losEnabled;
      var v = new Vector3();
      for (ai in game.area.getAllAI())
        {
          if (ai.entity == null ||
              (los && !game.playerArea.sees(ai.x, ai.y)))
            continue;
          var a = actors.get(ai.entity);
          if (a == null ||
              a.op < 0.3)
            continue;
          // an AI is hit-tested as a capsule too, and it HAS to be: objects below are, and both
          // arms compete on one bestD, so a point-tested actor loses to any tall prop whose
          // projected column its sprite overlaps. Measured on the preservator — an actor on its
          // far-side neighbour has its feet inside the pod's projected segment, so hovering the
          // body picked the pod and only the head still resolved the actor.
          // FEET to HEAD POINT, not to the top of the quad: the far end is what projSeg leaves as
          // the anchor, and headPoint is where the beam has always attached. the remaining half of
          // the sprite is inside the hit radius anyway
          var fy = WorldCtx.floorY(a.col, a.row);
          var d = projSeg(a.x, a.z, fy, fy + Sprites.SIZE * 0.5, rect, clientX, clientY);
          if (d < bestD &&
              d <= rad * rad)
            {
              bestD = d;
              hit.ai = ai;
              hit.obj = null;
              hit.px = _pjx;
              hit.py = _pjy;
            }
        }
      // objects compete in the SAME contest, so an AI standing in front of a prop wins its own tile.
      // visible() is the gate the object marks already use: it drops decorations and doors, which
      // are exactly the things nobody points at
      for (o in game.area.getObjects())
        {
          // the SAME visibility expression the object draw loop uses, and it has to be copied
          // whole: a free parasite senses vents and drains through walls, so gating the pick on LOS
          // alone left objects painted on screen with their through-wall mark and no tooltip
          var vis =
            !los ||
            game.playerArea.sees(o.x, o.y) ||
            (game.player.state != _PlayerState.PLR_STATE_HOST && o.sensable());
          if (o.entity == null ||
              !o.visible() ||
              !vis)
            continue;
          var a = actors.get(o.entity);
          if (a == null ||
              a.op < 0.3)
            continue;
          // an object is hit-tested against its whole VERTICAL EXTENT and not against one point on
          // it. a point plus a fixed radius is fine for an AI (a billboard is about two radii tall)
          // and wrong for a prop: a 3.6-unit organ stands most of a cell high, so a disc round its
          // crown left the body and the cell it stands on dead, and the tooltip only appeared over
          // the top of the cell. the top is the object's own height — a prop's model height (it has
          // NO icon quad, see drawActor's iconOff), a sprite's full quad, and 0 for a ground decal,
          // which is drawn flat on the floor and so collapses the segment back to a point
          var m = render.world.ObjModels.propFor(o.getModelKey());
          var top = (m != null ? m.h : (o.isGroundDecal() ? 0.0 : Sprites.SIZE));
          var fy = WorldCtx.floorY(a.col, a.row);
          // where it is DRAWN, which is not always its cell centre: the resting offset is part of the
          // pose (a fitting off its wall face, a clue on a desk top — LampShadows reads it the same
          // way), and a prop stands where its placement put it — a WALL-yawed one is pushed off the
          // cell by its row's `off`, and a base's armory glb backs onto its wall, 2.4 off the centre
          var ax = a.x + a.offx;
          var az = a.z + a.offz;
          var c = (render.military.MilitaryGeom.draws(game.area, o) ?
            render.military.MilitaryGeom.standsAt(o.x, o.y) :
            (m != null ? render.world.ObjModels.standsAt(o.x, o.y, m) : null));
          if (c != null)
            {
              ax = c.x;
              az = c.z;
            }
          var d = projSeg(ax, az, fy, fy + top, rect, clientX, clientY);
          if (d < bestD &&
              d <= rad * rad)
            {
              bestD = d;
              hit.ai = null;
              hit.obj = o;
              hit.px = _pjx;
              hit.py = _pjy;
            }
        }
      if (hit.ai == null &&
          hit.obj == null)
        return null;
      return hit;
    }

// project a world VERTICAL segment to client px and return the cursor's SQUARED distance to it,
// leaving the TOP end's px in _pjx/_pjy — the beam anchors up there wherever along the body the
// cursor sat, which keeps the dot stable while the cursor moves down a tall prop. a degenerate
// segment (a ground decal) falls out of the same arithmetic as a plain point test, no special case.
// ONE x and ONE z rather than two world points, because every caller wants a segment standing
// straight up out of a cell: that is four fewer args and, more to the point, it removes two
// interchangeable coordinate triples that would mis-order without a compile error
  function projSeg(x:Float, z:Float, yLo:Float, yHi:Float,
      rect:Dynamic, clientX:Float, clientY:Float):Float
    {
      _pa.set(x, yLo, z);
      var da = projDist(_pa, rect, clientX, clientY);
      if (da >= 1e30)
        return 1e30;
      var fx = _pjx, fy = _pjy;
      _pb.set(x, yHi, z);
      var db = projDist(_pb, rect, clientX, clientY);
      if (db >= 1e30)
        return 1e30;
      // _pjx/_pjy now hold the TOP end, which is what the caller wants as the anchor either way
      var ex = _pjx - fx, ey = _pjy - fy;
      var l2 = ex * ex + ey * ey;
      if (l2 < 1e-6)
        return db;
      // the closest point on the segment, clamped to its ends so the region is a capsule and not an
      // infinite band up and down the screen
      var t = ((clientX - fx) * ex + (clientY - fy) * ey) / l2;
      t = (t < 0 ? 0 : (t > 1 ? 1 : t));
      var qx = fx + t * ex - clientX;
      var qy = fy + t * ey - clientY;
      return qx * qx + qy * qy;
    }

// project a world point to client px and return its SQUARED distance to the cursor, leaving the px
// in _pjx/_pjy for the caller that wins. 1e30 for a point behind the camera, which no radius passes
  function projDist(v:Vector3, rect:Dynamic, clientX:Float, clientY:Float):Float
    {
      v.project(camera);
      if (v.z > 1)
        return 1e30;
      _pjx = rect.left + (v.x * 0.5 + 0.5) * rect.width;
      _pjy = rect.top + (-v.y * 0.5 + 0.5) * rect.height;
      var dx = _pjx - clientX, dy = _pjy - clientY;
      return dx * dx + dy * dy;
    }

// throw a burst of blood from a target cell, biased away from the attacker; drops arc and
// land as SPLAT ground decals. bloodRow/bloodFirstCol pick the blood variant by type
  public function burst(tgtCol:Int, tgtRow:Int, awayX:Float, awayZ:Float, bloodRow:Int, bloodFirstCol:Int, drops:Int = 0):Void
    {
      BloodDrop3D.burst(particles, game, tgtCol, tgtRow, awayX, awayZ, bloodRow, bloodFirstCol, drops);
    }

// spawn one 3D gun-shot pellet (tracer + muzzle flash); blood + impact sound fire via the
// onImpact closure when the tracer lands (null for extra pellets so it fires once)
  public function shot(muzzle:Vector3, impact:Vector3, startDelay:Float,
      kind:RenderConfig.ShotKind, onImpact:Void->Void):Void
    {
      particles.add(new Shot3D(muzzle, impact, startDelay, kind, onImpact));
    }

// spawn one thrown 3D projectile (spit clot / needle / blood clot) racing src->dst at chest
// height, lobbed over a sine arc when arc > 0; the impact beat (splat burst + sound) fires via
// the onImpact closure on arrival. see render.particles.ProjectileOpts
  public function projectile(o:render.particles.ProjectileOpts):Void
    {
      particles.add(new Projectile3D(o));
    }

// the standard hit shake on a struck entity (melee/shot/projectile impact, scream front)
  public function hitShake(e:Entity):Void
    {
      playFx(e, new render.anim.Shake(RenderConfig.MELEE.shakeMs,
        RenderConfig.MELEE.shakeAmp * CityConfig.CELL, 0));
    }

// spawn a silent-scream pulse dome at cell (x,y); returns the pulse so the street view can
// drive its screen-space shockwave ripple pass from the same wave front
  public function scream(x:Int, y:Int):render.particles.ScreamPulse3D
    {
      var w = CityConfig.cellToWorld(x, y);
      var s = new render.particles.ScreamPulse3D(actorGroup,
        w.x, render.world.WorldCtx.floorY(x, y) + 0.05, w.z, game, hitShake);
      particles.add(s);
      return s;
    }

// spawn a lingering gas cloud at cell (x,y): a cluster of lit alpha puff sprites that billows in
// then settles + fades. kind picks the tint (panic reddish / paralysis blue) + which 2D gas frame
// blends in
  public function gasCloud(x:Int, y:Int, kind:String, range:Int):Void
    {
      var G = RenderConfig.GAS;
      var w = CityConfig.cellToWorld(x, y);
      var color = (kind == 'paralysis' ? G.paralysisColor : G.panicColor);
      // pull the game's own 2D gas sprite from the entities atlas to blend into the cluster (kept at
      // its default smooth filtering). null until the atlas decodes -> that cast is baked-blob only
      var frame = (kind == 'paralysis' ? Const.FRAME_PARALYSIS_GAS : Const.FRAME_PANIC_GAS);
      var atlas = sprites.tex('entities', frame, Const.ROW_EFFECT, false);
      // tile passability probe: keeps puffs out of wall/building tiles (visible in tactical view,
      // where building meshes are hidden and only the floor grid shows the footprint)
      var area = game.area;
      var walkable = function(wx:Float, wz:Float):Bool
        {
          var c = CityConfig.worldToCell(wx, wz);
          return area.isWalkable(c.col, c.row);
        };
      particles.add(new render.particles.GasCloud3D(actorGroup,
        w.x, render.world.WorldCtx.floorY(x, y) + 0.05, w.z,
        color, range, G.lifeMult * RenderConfig.BASE_MS, atlas, walkable));
    }

// throw a fountain of money bills from cell (x,y): each bill picks a random walkable landing
// spot in the throw radius (a few tries, else at the thrower's feet) and flies there tumbling
  public function money(x:Int, y:Int, range:Int):Void
    {
      var M = RenderConfig.MONEY;
      var w = CityConfig.cellToWorld(x, y);
      var sy = render.world.WorldCtx.floorY(x, y) + Sprites.SIZE * 0.4;
      for (_ in 0...M.bills)
        {
          // random landing cell in the radius, kept on walkable ground
          var lc = x, lr = y;
          for (_ in 0...4)
            {
              var ang = Math.random() * Math.PI * 2;
              var d = M.minDist + Math.random() * (range - M.minDist);
              var cx = Math.round(x + Math.cos(ang) * d);
              var cy = Math.round(y + Math.sin(ang) * d);
              if (game.area.isWalkable(cx, cy))
                {
                  lc = cx;
                  lr = cy;
                  break;
                }
            }
          // sub-cell scatter + a tiny per-bill height offset so resting bills don't z-fight
          var lw = CityConfig.cellToWorld(lc, lr);
          particles.add(new MoneyBill3D(w.x, sy, w.z,
            lw.x + (Math.random() - 0.5) * 0.8 * CityConfig.CELL,
            render.world.WorldCtx.floorY(lc, lr) + 0.02 + Math.random() * 0.02,
            lw.z + (Math.random() - 0.5) * 0.8 * CityConfig.CELL));
        }
    }

// lay the lingering money ground stains over the throw radius: one flat decal per walkable cell
// within range. ~MONEY.permFrac stay permanent (persisted tile-decorations in the shared dynamic-
// decal FIFO, like blood splats); the rest are view-side stains that fade out
  public function moneyGround(x:Int, y:Int, range:Int):Void
    {
      decals.throwMoney(x, y, range);
    }

// play an organ's animation (render.particles.OrganFx3D). a held one waits in heldFx for its impact beat
  public function organFx(o:cult.base.OrganFxOpts):Void
    {
      var fx = new OrganFx3D(game, this, particles, o);
      particles.add(fx);
      if (o.held == true)
        heldFx.push(fx);
    }

// play a Metamorphosis II ritual stage at a cell (render.particles.RitualFx3D)
  public function ritualFx(x:Int, y:Int, stage:Int, onDone:Void -> Void):Void
    {
      particles.add(new RitualFx3D(game, particles, x, y, stage, onDone));
    }

// spawn a spark spray at a wall strike (x,y,z), embers flung back off the wall (backX,backZ) + up;
// startDelay defers it until the tracer arrives
  public function sparkBurst(x:Float, y:Float, z:Float, backX:Float, backZ:Float, startDelay:Float,
      ?color:Int):Void
    {
      particles.add(new SparkBurst3D(x, y, z, backX, backZ, startDelay, color));
    }

// spawn a glowing attack-FX sprite from (ax,ay,az) to (bx,by,bz): a melee swing arc keyed by the
// weapon's _AttackEffect, or an IMPACT mark stamped on a struck target
  public function attackFX(effect:String, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float):Void
    {
      particles.add(new AttackFX3D(effect, ax, ay, az, bx, by, bz));
    }

// pulse a pooled muzzle light at the shooter (constant scene light count, no recompile), in the
// shot light's colour or `color`
  public function muzzleFlash(x:Float, y:Float, z:Float, ?color:Int):Void
    {
      muzzleLights.flash(x, y, z, color);
    }

// snapshot a dying actor's sprite into a fade-out ghost (called before the AI entity is
// nulled), so the billboard eases out instead of hard-cutting to the corpse
  public function startDeathFade(e:Entity):Void
    {
      _deathGhost = null;
      var a = actors.get(e);
      if (a == null)
        return;
      var tex = texFor(e);
      if (tex == null)
        return;
      // snapshot the feet-planted pose; the ghost topples from here and plays the item-drop
      // sound (positional at the actor's cell) when it lands flat
      var col = a.col;
      var row = a.row;
      var ghost = new DeathFade3D(tex,
        a.x, WorldCtx.floorY(a.col, a.row), a.z,
        1.0, a.op,
        function()
          game.scene.sounds.play('item-drop',
            {
              x: col,
              y: row,
            }));
      particles.add(ghost);
      _deathGhost = ghost; // so the corpse body can bind its fade-in to this ghost's landing
    }

// keep a freshly-spawned corpse body invisible until the last death ghost lands, so it only
// appears once the dying sprite has fallen flat (not during the spin); the object loop skips a
// held body, so when released it seeds at op 0 and eases in. no ghost (view off) = reveal now
  public function bindBodyFadeIn(e:Entity, id:Int, ground:Bool):Void
    {
      if (_deathGhost == null)
        return;
      _heldBodies.set(e, true);
      _deathGhost.onLandExtra = function() _heldBodies.remove(e);
      // land the topple at the corpse's own resting pose (one full turn, then settle facing the
      // body's yaw + offset) so it doesn't always fall to the front. upright bodies (choir) keep
      // the default front-facing topple
      if (ground)
        {
          var p = bodyPose(id);
          _deathGhost.targetSpin = Math.PI * 2 + p.yaw;
          _deathGhost.offx = p.ox;
          _deathGhost.offz = p.oz;
        }
    }

// seed a new entity's actor at zero opacity so it fades in (the body appearing on death)
  public function seedFadeIn(e:Entity):Void
    {
      if (actors.get(e) != null)
        return;
      var w = CityConfig.cellToWorld(e.mx, e.my);
      actors.set(e, { col: e.mx, row: e.my, fromX: w.x, fromZ: w.z, x: w.x, z: w.z, t: 1,
                      op: 0.0, opTarget: 1.0, fx: null, face: 1.0, offx: 0.0, offz: 0.0 });
    }

// stable pseudo-random in [-1,1) from an int key+salt (so a corpse keeps its fallen pose
// across save/load without persisting the jitter)
  static function jitter(id:Int, salt:Int):Float
    {
      var h = id * 374761393 + salt * 668265263;
      h = (h ^ (h >> 13)) * 1274126177;
      h = h ^ (h >> 16);
      return (h & 0xffff) / 32768.0 - 1.0;
    }

// deterministic resting pose (full-360 yaw + small offset) for a corpse body from its id — the
// single source shared by the object-loop decal and the death-topple landing, so the fall ends
// where the body lies
  function bodyPose(id:Int): { yaw:Float, ox:Float, oz:Float }
    {
      return {
        yaw: jitter(id, 1) * Math.PI,                     // full 360 deg
        ox: jitter(id, 2) * 0.12 * CityConfig.CELL,
        oz: jitter(id, 3) * 0.12 * CityConfig.CELL,
      };
    }

// advance one actor's anim state and paint its billboard (no-op if fully faded with no effect
// running). opts carries the resting pose and the object-only extras — see ActorOpts
  function drawActor(e:Entity, vis:Bool, dtMs:Float, ?opts:ActorOpts):Void
    {
      var a = actor(e, vis, dtMs);
      if (a.op <= 0.001 &&
          a.fx == null)
        return;
      // resolve the overrides once; a caller that passes none reads the shared empty set
      var o = (opts != null ? opts : NO_OPTS);
      // the resting offset goes ONTO THE POSE and not just onto this frame's quad, so every other
      // reader of the pose lands where the thing is actually drawn — render.actors.LampShadows
      // projects its fake cast shadow from here (see ActorAnim.Actor)
      a.offx = (o.offx != null ? o.offx : 0.0);
      a.offz = (o.offz != null ? o.offz : 0.0);
      // an object mounted IN a wall hangs on the masonry and takes none of the cell-standing pose
      // below — no floor height, no ground anchor, no corpse stacking. the faces come from
      // WorldCtx.wallMounts, one per exposed side, and the wall carries the same grille on each
      if (o.walls != null)
        {
          for (wm in o.walls)
            {
              // only the side looking AT the camera. the opposite face holds an identical quad that
              // its own masonry hides, and a hidden quad is precisely what the through-wall mark
              // draws — so painting both stamped a permanent dotted ghost of the vent on the roof
              // above it while the real grille sat plainly visible on the near face
              var dot = (camera.position.x - wm.x) * Math.sin(wm.rotY) +
                (camera.position.z - wm.z) * Math.cos(wm.rotY);
              if (dot <= 0)
                continue;
              if (o.mark == true &&
                  o.iconOff != true)
                paintObjMark({
                  e: e,
                  op: a.op,
                  x: wm.x,
                  y: wm.y,
                  z: wm.z,
                  scale: wm.scale,
                  flat: false,
                  yaw: 0.0,
                  order: Sprites.ORD_ACTOR,
                  faceRotY: wm.rotY,
                  ring: o.ring,
                  ringPx: hoverPx(wm.scale),
                });
              if (o.iconOff == true)
                continue;
              sprites.paint({
                x: wm.x,
                y: wm.y,
                z: wm.z,
                tex: texFor(e),
                op: a.op,
                scale: wm.scale,
                order: Sprites.ORD_ACTOR,
                faceRotY: wm.rotY,
              });
            }
          return;
        }
      var flat = (o.flat == true);
      var yaw = (o.yaw != null ? o.yaw : 0.0);
      var baseY = (o.baseY != null ? o.baseY : 0.0);
      var baseScale = (o.baseScale != null ? o.baseScale : 1.0);
      // rest on the cell's ground surface (walkway tops sit a curb above the road)
      var floor = WorldCtx.floorY(a.col, a.row);
      // decals hug the ground; upright sprites centre at half their height
      var wy = flat ? floor + 0.05 : floor + Sprites.SIZE * 0.5 + baseY;
      // a flat corpse records its landing slot (the count of ground decals in its cell when it first
      // appeared) into _corpseCells, so blood sprayed here afterwards paints over it (Blood.draw). the
      // body renders at ORD_CORPSE, above the blood already present when it fell
      if (flat)
        {
          var slot = _bodyStackSlot.get(e);
          if (slot == null)
            {
              var tl = game.area.tiles[a.col] != null ? game.area.tiles[a.col][a.row] : null;
              slot = (tl != null && tl.decoration != null) ? tl.decoration.length : 0;
              _bodyStackSlot.set(e, slot);
            }
          _corpseCells.set(a.col * game.area.height + a.row, slot);
        }
      // upright ground item (e.g. a generic pickup box): actor art fills the frame feet-at-bottom,
      // but a small item icon sits mid-cell and would hang in the air — drop it by the sprite's
      // empty bottom margin so its opaque content rests on the floor.
      //
      // AND THE DROP CARRIES baseScale, which the centre above does not: `wy` was set to
      // floor + SIZE / 2 for a full-size quad, so a scaled one has to come back down by the half it
      // no longer spans as well as by its own (scaled) bottom margin. At scale 1 the whole
      // correction collapses to the plain SIZE * by it has always been. The centre itself is left
      // alone on purpose — the attached-parasite pose reads that line and has its own tuned baseY
      if (o.groundAnchor == true &&
          !flat)
        {
          var gs = sprites.texContent(e.imageName, e.ix, e.iy, e.isMaleAtlas, 1.0, e.skinColor);
          if (gs != null)
            {
              wy -= Sprites.SIZE * (0.5 * (1 - baseScale) + baseScale * gs.by);
              // AND THE LEAN PUTS IT BACK UP, which is what "they all hang in the air" was. The quad
              // leans back by Sprites.TILT about its own CENTRE, so every point below that centre
              // swings toward the camera AND rises: the content bottom — the part that reads as
              // resting on the surface — comes up by its own drop below the centre times
              // (1 - cos TILT). On a bench decoration that is 3.0 * 0.81 * (0.5 - 0.031) * 0.1747 =
              // 0.199 world units, a fifth of a tile of clear air under a flask.
              //
              // OPT-IN and not applied to every ground-anchored sprite: an actor's own art is posed
              // against this same lean and was tuned with it, so sinking those would bury their feet
              if (o.tiltSink == true)
                wy -= Sprites.SIZE * baseScale * (0.5 - gs.by) * (1 - Math.cos(Sprites.TILT));
            }
        }
      // flat objects sit in the ground-decal layer; upright icons ride above their own shadow + the
      // target ring. an upright actor within a barrel's light gets a warm flicker glow on its sprite
      var order = flat ? Sprites.ORD_CORPSE : Sprites.ORD_ACTOR;
      var emInt = flat ? 0.0 : lampShadows.litAt(a);
      // resolve the transient effect into the final pose; no effect running = the rest pose
      var wx = a.x + a.offx;
      var wz = a.z + a.offz;
      var sc = baseScale;
      var em = RenderConfig.FLAME.litColor;
      if (a.fx != null)
        {
          wx += a.fx.offx;
          wy += a.fx.offy;
          wz += a.fx.offz;
          sc *= a.fx.scale;
          // an effect's own glow (a hit flash) replaces the lamp flicker while it is lit
          if (a.fx.glowInt > 0)
            {
              em = a.fx.glow;
              emInt = Math.max(emInt, a.fx.glowInt);
            }
        }
      // object marks ride the exact same pose, painted before the icon they frame. BOTH are carved
      // from the sprite's ATLAS CELL, so a prop-backed object gets neither: the outline would trace
      // the 2D art's silhouette around an icon that is no longer drawn, and the through-wall
      // silhouette would hatch itself over, since the prop stands at that very pose. those objects
      // are outlined from their real geometry instead — render.world.ObjModels, ModelVariant.HULL
      if (o.mark == true &&
          o.iconOff != true)
        paintObjMark({
          e: e,
          op: a.op,
          x: wx,
          y: wy,
          z: wz,
          scale: sc,
          flat: flat,
          yaw: yaw,
          order: order,
          ring: o.ring,
          ringPx: hoverPx(baseScale),
        });
      // an AI the cursor is on carries no marks, so its outline is painted here, at the same resolved
      // pose: it rides a shake or a lunge with the sprite, mirrored with it
      else if (o.ring != null &&
          o.iconOff != true)
        paintRing({
          e: e,
          op: a.op,
          x: wx,
          y: wy,
          z: wz,
          scale: sc,
          flat: flat,
          yaw: yaw,
          order: order,
          faceX: a.face,
        }, o.ring, hoverPx(baseScale), o.ring);
      // an object drawn as a real 3D prop has no icon quad — it would stand inside the prop
      if (o.iconOff == true)
        return;
      // side-view actors (dogs) mirror toward their facing; a.face eases the turn (see actor())
      sprites.paint({
        x: wx,
        y: wy,
        z: wz,
        tex: texFor(e),
        op: a.op,
        scale: sc,
        flat: flat,
        order: order,
        emissive: em,
        emissiveInt: emInt,
        faceX: a.face,
        yaw: yaw,
        sat: o.texSat,
        // an upright icon at full opacity hides a lamp shaft behind it; a fading one writes nothing
        depth: !flat && a.op >= 0.99,
      });
    }

// paint the two teal marks over a world object's own sprite pose: the outline ring (only while the
// tactical view is up — the icon art stays readable inside it — or the cursor is on it) and the
// through-wall silhouette.
// NOT called for an object backed by a 3D prop — both marks are carved from the ATLAS CELL, so they
// would trace the 2D art around a prop that looks nothing like it (see the call site),
// which depthFunc = GreaterDepth restricts to wherever a building hides the object from the camera,
// exactly like the AI x-ray. both are UI overlays (no shadow sampling) and both share the sprite's
// renderOrder: the ring covers only the band just OUTSIDE the silhouette, so it never overlaps the
// icon it frames, and the silhouette can never pass depth where the icon itself draws
  function paintObjMark(o:ObjMarkOpts):Void
    {
      var C = RenderConfig.OBJMARK;
      var e = o.e;
      // the hover ring painted as the tactical one is, white glowing its green: filled with the green
      // itself it read as a second, darker green
      if (o.ring != null)
        paintRing(o, o.ring, o.ringPx, 0xffffff);
      else if (tactical)
        paintRing(o, C.color, C.outlinePx, 0xffffff);
      var sil = sprites.silTex(e.imageName, e.ix, e.iy, e.isMaleAtlas,
        C.fill, C.hatchSpacing, C.hatchThick, e.skinColor);
      if (sil == null)
        return;
      sprites.paint({
        x: o.x,
        y: o.y,
        z: o.z,
        tex: sil,
        op: o.op,
        scale: o.scale,
        flat: o.flat,
        faceRotY: o.faceRotY,
        order: o.order,
        emissive: C.color,
        emissiveInt: C.emissive,
        yaw: o.yaw,
        depthFunc: THREE.GreaterDepth,
        shadow: false,
      });
    }

// the hover ring's width for a sprite drawn at this scale, in the 64 px-cell pixels outlineTex takes:
// HOVER.width is in world units, so a small item's ring is not thinner than an AI's. off the RESTING
// scale and not an effect's, which would key a new ring texture every frame of a lunge
  static inline function hoverPx(scale:Float):Float
    {
      return RenderConfig.HOVER.width * 64 / (Sprites.SIZE * scale);
    }

// the glowing band hugging a sprite's silhouette at its pose (Sprites.outlineTex): the tactical
// view's object ring and the hover outline, `px` wide in a 64 px cell's pixels and glowing `color`.
// `fill` is the band's own colour: the hover outline is filled with its glow, or the scene light
// washed the cyan round an AI to white. a UI overlay like the rest of the marks, so it samples no
// shadow, and it shares the sprite's renderOrder: the band lies only OUTSIDE the silhouette, so it
// never covers the sprite it frames
  function paintRing(o:ObjMarkOpts, color:Int, px:Float, fill:Int):Void
    {
      var e = o.e;
      var ring = sprites.outlineTex(e.imageName, e.ix, e.iy, e.isMaleAtlas, px, e.skinColor, fill);
      if (ring == null)
        return;
      sprites.paint({
        x: o.x,
        y: o.y,
        z: o.z,
        tex: ring.tex,
        op: o.op,
        scale: o.scale * ring.scale,
        flat: o.flat,
        faceRotY: o.faceRotY,
        faceX: o.faceX,
        order: o.order,
        emissive: color,
        emissiveInt: RenderConfig.OBJMARK.emissive,
        yaw: o.yaw,
        shadow: false,
      });
    }

// launch the parasite's leap onto the host's head: snap its slide onto the host cell so
// the effect owns the whole visible travel, then arc it in from where it stood on the
// ground. called once on the parasite->attached transition
  function startJumpOnFace():Void
    {
      var pe = game.playerArea.entity;
      var a = actors.get(pe);
      if (a == null) return;
      // where the free parasite currently stands (approach cell, ground)
      var startX = a.x, startZ = a.z;
      // snap the base slide onto the host cell (the effect renders the leap)
      var w = CityConfig.cellToWorld(pe.mx, pe.my);
      a.col = pe.mx; a.row = pe.my;
      a.fromX = w.x; a.fromZ = w.z; a.x = w.x; a.z = w.z; a.t = 1;
      // offsets are relative to the resting head pose (decay to 0 on landing); the effect
      // owns its launch/landing sounds
      a.fx = new JumpOnFace(game, RenderConfig.BASE_MS, startX - w.x, -ATTACH_HEAD_Y, startZ - w.z, Sprites.SIZE * 0.5);
      // leave a slime puddle where it pushed off the ground
      slimeTrail.addPuddle(startX, WorldCtx.floorY(pe.mx, pe.my), startZ);
    }

// launch the parasite's leap off the host back to the ground: arc down from the head to the
// resting ground pose. called on the leave->parasite transition (detach, leave host, death)
  function startLeaveHost():Void
    {
      var pe = game.playerArea.entity;
      var a = actors.get(pe);
      if (a == null) return;
      var w = CityConfig.cellToWorld(pe.mx, pe.my);
      // coming from ATTACHED the parasite tracked the host, so leap horizontally from where
      // it sat to the destination cell (no teleport); from HOST it wasn't drawn, so its slide
      // is stale — just drop straight down in place
      var px = 0.0, pz = 0.0;
      if (lastState == _PlayerState.PLR_STATE_ATTACHED)
        {
          px = a.x - w.x;
          pz = a.z - w.z;
        }
      a.col = pe.mx; a.row = pe.my;
      a.fromX = w.x; a.fromZ = w.z; a.x = w.x; a.z = w.z; a.t = 1;
      // starts at the head (offset up + horizontal) and lands on the resting ground pose
      a.fx = new LeaveHost(game, RenderConfig.BASE_MS, px, ATTACH_HEAD_Y, pz, Sprites.SIZE * 0.5);
      // leave a slime puddle where it lands back on the ground
      slimeTrail.addPuddle(w.x, WorldCtx.floorY(pe.mx, pe.my), w.z);
    }

// get/create an actor's anim state and advance it one frame (position slide, opacity
// fade toward want-visible, transient effect). first sight inits settled (no anim)
  function actor(e:Entity, vis:Bool, dtMs:Float):Actor
    {
      var step = dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
      var a = actors.get(e);
      // facing target: side-view actors (dogs) mirror toward their move/attack direction; others +1
      var aie = Std.downcast(e, entities.AIEntity);
      var tf = (aie != null && aie.ai != null && aie.ai.flipsOnMove() && aie.ai.faceRight) ? -1.0 : 1.0;
      if (a == null)
        {
          var w = CityConfig.cellToWorld(e.mx, e.my);
          a = { col: e.mx, row: e.my, fromX: w.x, fromZ: w.z, x: w.x, z: w.z, t: 1,
                op: vis ? 1.0 : 0.0, opTarget: vis ? 1.0 : 0.0, fx: null, face: tf,
                offx: 0.0, offz: 0.0 };
          actors.set(e, a);
          return a;
        }
      // climbing over something the area draws but does not block (the wilderness guard rail): an
      // arc laid over the ordinary slide, which is left to run underneath it untouched. read BEFORE
      // the slide below, which is what advances a.col/a.row onto the new cell.
      // gated on nothing else running, so it can never clobber a melee lunge or a leap onto a host —
      // those are gameplay beats and this is scenery
      if (WorldCtx.climbArc != null &&
          a.fx == null &&
          (a.col != e.mx ||
            a.row != e.my))
        {
          var arc = WorldCtx.climbArc(a.col, a.row, e.mx, e.my);
          if (arc > 0)
            a.fx = new Climb(RenderConfig.BASE_MS, arc);
        }
      // position channel. a one-step diagonal move sharing a corner with a building (or a lamp
      // post) clips it; route it through the open shoulder as an L-path (double orthogonal move)
      var bend = ActorAnim.cornerBend(game.area, a.col, a.row, e.mx, e.my, lampCorners);
      ActorAnim.slideTo(a, e.mx, e.my, step,
        bend != null ? bend.col : -1,
        bend != null ? bend.row : -1,
        e.slideNoSnap);
      e.slideNoSnap = false; // consume the push-past hint (one slide only)
      // opacity channel: ease toward the visibility target (LOS fade, slower than moves)
      a.opTarget = vis ? 1.0 : 0.0;
      var opStep = step * FADE_SPEED;
      if (a.op < a.opTarget) a.op = Math.min(a.opTarget, a.op + opStep);
      else if (a.op > a.opTarget) a.op = Math.max(a.opTarget, a.op - opStep);
      // facing channel: ease the mirror toward the target, linear through 0 (a horizontal turn)
      var fStep = step * TURN_SPEED;
      a.face += Math.max(-fStep, Math.min(fStep, tf - a.face));
      // transient effect: advance it (computes its offsets, fires onFinish), clear when done
      if (a.fx != null &&
          a.fx.advance(dtMs))
        a.fx = null;
      return a;
    }

// texture for an entity's current atlas cell
  function texFor(e:Entity):CanvasTexture
    return sprites.tex(e.imageName, e.ix, e.iy, e.isMaleAtlas, RenderConfig.DECAL.actorMul, e.skinColor);
}
