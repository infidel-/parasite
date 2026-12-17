package render.particles;

import three.Three;
import citygen.CityConfig;
import game.Game;
import cult.base.OrganFxKind;
import cult.base.OrganFxOpts;
import render.Actors;
import render.RenderConfig;
import render.world.ObjModels;
import render.world.WorldCtx;

// a cult base organ's destroy/repair/upgrade/birth animation, and a rival lair organ's hit, collapse and
// shot. it poses the organ's own prop instance (every batch standing on its anchor cell, solid, ghost
// and hull alike) each frame by scaling it about its base, and paints its sparks round it. a DESTROY
// or COLLAPSE holds the intact model until the slump lands and only then rebuilds the props, so the
// ruin swaps in at its own height (ObjModels.RUIN_SQUASH). a `held` one waits for the blow's impact
// beat (Actors.releaseDamage), the way a damage number does
class OrganFx3D extends Particle3D {
  // durations and beats, all in BASE_MS units
  static inline var DESTROY_T = 8.0;    // shudder, slump, settle
  static inline var SHUDDER_T = 3.0;    // the shudder before it gives way
  static inline var SLUMP_T = 3.0;      // the fall to the ruin's height
  static inline var REPAIR_T = 7.0;     // the rise back to full height
  static inline var KNIT_T = 4.0;       // the sinews reach the organ by
  static inline var UPGRADE_T = 6.0;    // the heartbeat swell
  public static inline var BIRTH_T = 9.0;      // the heart's rise out of the floor
  static inline var GROW_T = 8.0;       // an organ's or custos's rise out of the floor in Forma
  static inline var GROW_BEAT = 2.0;    // between its blood sprays: breaking the floor, rising, overshooting
  static inline var HIT_T = 2.0;        // a struck organ's shudder
  public static inline var CHARGE_T = 1.5;     // a ward's flare before its thorn leaves (PROJECTILE.thorn.delay)
  static inline var FIRE_T = 4.0;       // the whole shot: charge, kick, settle
  static inline var KICK_T = 0.3;       // the kick back, then it eases home over the rest
  // shapes, as fractions of the prop or of a cell
  static inline var SHUDDER_AMP = 0.03; // shudder jitter, of a cell
  static inline var SPREAD = 0.08;      // how much wider a slumping organ spreads
  static inline var SWELL = 0.15;       // upgrade swell, of the prop's size
  static inline var RING_SPREAD = 1.5;  // cells the upgrade ring's radius grows past the footprint
  static inline var RING_Y = 0.15;     // the upgrade ring's lift off the floor: over the raised flesh and vessels
  static inline var RING_EMBERS = 20;   // embers drawing it, each a tangent dash
  static inline var SINEWS = 8;         // streaks knitting into a mended organ
  static inline var BLOOD_DROPS = 14;   // the burst a destroyed organ bleeds
  static inline var BIRTH_WIDTH = 0.3;  // a newborn heart's width as it breaks the floor, of its own
  static inline var GROW_SPRAYS = 3;    // blood sprays a growing organ throws
  static inline var GROW_DROPS = 20;    // drops in each
  static inline var GROW_SPLATS = 2;    // of all those, how many stay on the floor as splats
  static inline var HIT_AMP = 0.04;     // a struck organ's knock along the blow, of a cell
  static inline var HIT_BURSTS = 3;     // spark sprays fanned off the struck face
  static inline var HIT_FLASH_T = 1.0;  // the impact glow over the struck side
  static inline var KICK = 0.07;        // a ward's kick back off its shot, of a cell
  static inline var FLARE = 1.2;        // a ward's texture flare at its peak (PropGlow.flash)
  static inline var MUZZLE_Y = 0.62;    // the ward's eye-slit, of its height
  static inline var MUZZLE_OUT = 0.22;  // and out from its axis, of a cell
  static inline var CHIP_BURSTS = 5;    // spark sprays a collapsing altar throws
  static inline var RAY_T = 4.5;        // the Pharaonic Slumber's ray: its eye's charge (CHARGE_T), the beam, its fade
  static inline var BEAM_T = 2.0;       // how long the beam burns after the charge, fading
  public static inline var EYE_Y = 0.62; // the spire eye, of the altar's height (render.sewer.RivalLairDetail's flare)
  public static inline var EYE_OUT = 0.3; // and toward the camera from its axis, of a cell
  static inline var BEAM_BEADS = 10;    // soft streaks along the beam, travelling to the target
  static inline var RAY_COL = 0xd8ff4a; // its core, yellow-green
  static inline var RAY_HALO = 0x5cff5a; // its halo, green
  static inline var ARC_T = 3.0;        // the Blooded Mask's blood: its head's flight from the pool to the defender
  static inline var DRAIN_T = 4.0;      // and its tail's after it, the line draining into the wound
  static inline var GORE_T = 4.0;       // the flesh-tear flipbook on the defender, four frames
  static inline var BLOOD_T = 7.0;      // the whole of it: ARC_T + the longer of DRAIN_T and GORE_T
  static inline var POOL_Y = 0.23;      // the pool the blood leaves, of the altar's height (its glb's pool centre)
  static inline var POOL_OUT = 0.11;    // and toward the camera from its axis, of a cell
  static inline var ARC_LIFT = 1.2;     // the arc's rise over the straight line, cells
  static inline var ARC_POINTS = 9;     // points the arc's curve is laid through
  static inline var ARC_FLOW = 0.4;     // the tube's bulges flowing down it, per BASE_MS
  static inline var GORE_SIZE = 1.3;    // the flipbook's size, of an actor sprite's (the art fills ~60% of its frame)
  static inline var GORE_OUT = 0.05;    // and toward the camera off the defender, of a cell (drawn over its sprite by order)
  static inline var GORE_ORD = 6;       // its draw order: over the actor sprites (Sprites.ORD_ACTOR)
  static inline var GORE_DROPS = 10;    // the blood burst the tear throws
  static inline var ARC_CORE = 0xd0141e; // the blood line's head glow, deep red
  static inline var ARC_HALO = 0x6a0610; // the tear's glow, dark red
  // colours
  static inline var BLOOD_COL = 0x8c1c1c;
  static inline var SINEW_COL = 0xd04a78;
  static inline var CULT_COL = 0xe0609a;
  static inline var CHIP_COL = 0xffc890; // chips off a struck organ that sheds no light of its own
  static inline var EMBER_COL = 0xff8a3a; // a ward's muzzle flare

  var game:Game;
  var particles:Particles3D;            // where the destroy's blood burst goes
  var actors:Actors;                    // its sparks and muzzle light
  var kind:OrganFxKind;
  var areaID:Int;
  var col:Int;                          // the anchor cell its prop stands on
  var row:Int;
  var cx:Float;                         // its footprint's centre, world
  var cz:Float;
  var floor:Float;
  var big:Float;                        // its footprint's width, cells
  var h:Float;                          // its prop's height, read off the posed row
  var t:Float = 0.0;
  var dur:Float;
  var bled:Bool = false;
  var sprays:Int = 0;                   // a GROW's blood sprays thrown so far
  var held:Bool;                        // waiting for the blow's impact beat
  var holdLeft:Float;                   // how long it waits at most, BASE_MS units
  var w:Int;                            // its footprint, cells
  var d:Int;
  var dirX:Float;                       // the blow's or the shot's direction, unit, world
  var dirZ:Float;
  var rayX:Float;                       // a RAY's target off the centre, world
  var rayZ:Float;
  var color:Int;                        // its chips: its own light's colour, or CHIP_COL
  var posed:Array<{ p:Models.InstancedProp, i:Int, base:Matrix4 }> = [];
  var tube:BloodTube = null;            // the Blooded Mask's blood line, built on its first frame
  var curve:CatmullRomCurve3 = null;    // and the arc it runs along
  static var goreTex:Array<Texture> = null; // the flesh-tear flipbook's four frames: shares of one sheet, each offset to its quarter
  var onDone:Void -> Void;              // runs when it ends, or null

  public function new(game:Game, actors:Actors, particles:Particles3D, o:OrganFxOpts)
    {
      super();
      onDone = o.onDone;
      this.game = game;
      this.actors = actors;
      this.particles = particles;
      kind = o.kind;
      held = (o.held == true);
      holdLeft = RenderConfig.DAMAGE_NUMBER.wait;
      areaID = game.area.id;
      col = o.col;
      row = o.row;
      w = o.w;
      d = o.h;
      var c = CityConfig.cellToWorld(col + (w - 1) / 2, row + (d - 1) / 2);
      cx = c.x;
      cz = c.z;
      floor = WorldCtx.floorY(col, row);
      big = w;
      h = CityConfig.CELL;
      var dl = Math.sqrt((o.dirX ?? 0.0) * (o.dirX ?? 0.0) + (o.dirY ?? 0.0) * (o.dirY ?? 0.0));
      dirX = (dl > 0 ? o.dirX / dl : 0.0);
      dirZ = (dl > 0 ? o.dirY / dl : 0.0);
      rayX = (o.dirX ?? 0.0) * CityConfig.CELL;
      rayZ = (o.dirY ?? 0.0) * CityConfig.CELL;
      color = CHIP_COL;
      for (pl in ObjModels.placedAt(col, row))
        {
          h = pl.b.model.h;
          if (pl.b.model.light != null)
            color = pl.b.model.light.color;
        }
      dur = switch (kind)
        {
          case DESTROY | COLLAPSE: DESTROY_T;
          case REPAIR | MEND: REPAIR_T;
          case UPGRADE: UPGRADE_T;
          case BIRTH: BIRTH_T;
          case GROW: GROW_T;
          case HIT: HIT_T;
          case FIRE: FIRE_T;
          case RAY: RAY_T;
          case BLOOD: BLOOD_T;
        };
      if (kind == BIRTH)
        game.scene.view3d.playQuake();
      // the flesh tears up out of the floor
      if (kind == BIRTH ||
          kind == GROW)
        game.scene.sounds.play('cult/grow', {
          x: col,
          y: row,
          always: true,
        });
      // a custos grown in Forma has no prop to raise: its sprite fades in inside the spray instead
      if (kind == GROW)
        {
          var ai = game.area.getAI(col, row);
          if (ai != null &&
              ai.entity != null)
            actors.seedFadeIn(ai.entity);
        }
    }

// a blow landed (Actors.releaseDamage): play if it is on one of its cells. true once it waits no more
  public function release(c:Int, r:Int):Bool
    {
      if (c >= col &&
          c < col + w &&
          r >= row &&
          r < row + d)
        held = false;
      return !held;
    }

  override public function tick(dtMs:Float):Bool
    {
      var step = dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
      if (game.area.id != areaID)
        return false;
      if (held)
        {
          holdLeft -= step;
          if (holdLeft > 0)
            return true;
          held = false;
        }
      // the blow lands: chips and sparks off the struck face, flung back toward the attacker
      if (t == 0 &&
          kind == HIT)
        chips(HIT_BURSTS);
      var was = t;
      t += step;
      if (t >= dur)
        return false;
      var sx = 1.0;
      var sy = 1.0;
      var jx = 0.0;
      var jz = 0.0;
      switch (kind)
        {
          // shudder harder and harder, give way, sink a touch below the ruin's height and settle on it
          case DESTROY | COLLAPSE:
            var rs = ObjModels.RUIN_SQUASH;
            if (t < SHUDDER_T)
              {
                var a = SHUDDER_AMP * CityConfig.CELL * t / SHUDDER_T;
                jx = a * Math.sin(t * 20.0);
                jz = a * Math.sin(t * 15.0 + 1.3);
              }
            else if (t < SHUDDER_T + SLUMP_T)
              {
                var u = (t - SHUDDER_T) / SLUMP_T;
                sy = 1 - (1 - rs) * u * u;
                sx = 1 + SPREAD * u * u;
              }
            else
              {
                var u = (t - SHUDDER_T - SLUMP_T) / (DESTROY_T - SHUDDER_T - SLUMP_T);
                sy = rs - 0.06 * Math.sin(Math.PI * u) * (1 - u);
                sx = 1 + SPREAD * (1 - u);
              }
            if (!bled &&
                t >= SHUDDER_T)
              {
                bled = true;
                // an organ bleeds; a false altar is stone and gold, and shakes the place as it goes
                if (kind == DESTROY)
                  {
                    var ic = Const.bloodIcon('red');
                    BloodDrop3D.burst(particles, game, col, row, 0, 0, ic.row, ic.col, BLOOD_DROPS);
                  }
                else
                  {
                    game.scene.view3d.playQuake();
                    chips(CHIP_BURSTS);
                  }
              }
          // knocked along the blow, dying away
          case HIT:
            var a = HIT_AMP * CityConfig.CELL * (1 - t / HIT_T) * Math.sin(t * 25.0);
            jx = a * dirX;
            jz = a * dirZ;
          // the charge flares its texture; then it kicks back off the shot and eases home
          case FIRE:
            var fl = (t < CHARGE_T ? FLARE * (t / CHARGE_T) * (t / CHARGE_T) :
              FLARE * Math.max(0.0, 1 - (t - CHARGE_T) / 1.0));
            render.world.PropGlow.flash.value.set(cx, cz, CityConfig.CELL * 0.6, fl);
            if (was < CHARGE_T &&
                t >= CHARGE_T)
              muzzle();
            var u = t - CHARGE_T;
            if (u > 0)
              {
                var k = KICK * CityConfig.CELL * (u < KICK_T ? u / KICK_T :
                  Math.max(0.0, 1 - (u - KICK_T) / (FIRE_T - CHARGE_T - KICK_T)));
                jx = -dirX * k;
                jz = -dirZ * k;
              }
          // the eye's charge flares the altar's texture; the ray leaves it and lands in a green spray
          case RAY:
            var fl = (t < CHARGE_T ? FLARE * (t / CHARGE_T) : FLARE * Math.max(0.0, 1 - (t - CHARGE_T) / BEAM_T));
            render.world.PropGlow.flash.value.set(cx, cz, CityConfig.CELL * big * 0.6, fl);
            if (was < CHARGE_T &&
                t >= CHARGE_T)
              {
                var e = eye();
                actors.muzzleFlash(e.x, e.y, e.z, RAY_HALO);
                actors.sparkBurst(cx + rayX, floor + render.particles.Sprites.SIZE * 0.4, cz + rayZ,
                  -dirX, -dirZ, 0, RAY_COL);
              }
          // the blood lands: the defender's flesh tears open, throws a burst of drops and sounds
          case BLOOD:
            if (was < ARC_T &&
                t >= ARC_T)
              {
                var ic = Const.bloodIcon('red');
                var tx = Math.round(col + 0.5 + rayX / CityConfig.CELL);
                var ty = Math.round(row + 0.5 + rayZ / CityConfig.CELL);
                BloodDrop3D.burst(particles, game, tx, ty, dirX, dirZ, ic.row, ic.col, GORE_DROPS);
                game.scene.sounds.play('cult/flesh-tear', {
                  x: tx,
                  y: ty,
                  always: true,
                });
              }
          // rise from the ruin's height past full and back (an ease-out-back)
          case REPAIR:
            var u = t / REPAIR_T - 1;
            var c = 1.70158;
            var rs = ObjModels.RUIN_SQUASH;
            sy = rs + (1 - rs) * (1 + (c + 1) * u * u * u + c * u * u);
          case MEND:
          // one heartbeat
          case UPGRADE:
            sx = sy = 1 + SWELL * Math.sin(Math.PI * t / UPGRADE_T);
          // tear up from nothing past full height and back (an ease-out-back), swelling out from a stalk;
          // a GROW throws its blood sprays on the way up
          case BIRTH | GROW:
            var u = t / dur - 1;
            var c = 1.70158;
            sy = 1 + (c + 1) * u * u * u + c * u * u;
            sx = 1 - (1 - BIRTH_WIDTH) * u * u;
            if (kind == GROW &&
                sprays < GROW_SPRAYS &&
                t >= sprays * GROW_BEAT)
              spray();
        }
      pose(sx, sy, jx, jz);
      return true;
    }

// scale every placement on the anchor cell about its base, from the transform it had when first seen
  function pose(sx:Float, sy:Float, jx:Float, jz:Float):Void
    {
      for (pl in ObjModels.placedAt(col, row))
        {
          // the ruin a rebuild put there early is already down: a destroy slumps the intact model only
          if ((kind == DESTROY || kind == COLLAPSE) &&
              pl.b.model.ruin == true)
            continue;
          h = pl.b.model.h;
          var by = floor - pl.b.model.sink * h;
          for (p in [ pl.b.solid, pl.b.ghost, pl.b.hull ])
            {
              if (pl.i >= p.matrices.length)
                continue;
              var base = baseOf(p, pl.i);
              var e = p.matrices[pl.i].copy(base).elements;
              var bx = p.centres[pl.i].x;
              var bz = p.centres[pl.i].z;
              // world = T(b) · S · T(-b) · M, S axis-aligned: the yaw is about y, so it commutes
              for (c in 0...3)
                {
                  e[c * 4] *= sx;
                  e[c * 4 + 1] *= sy;
                  e[c * 4 + 2] *= sx;
                }
              e[12] = bx + (e[12] - bx) * sx + jx;
              e[13] = by + (e[13] - by) * sy;
              e[14] = bz + (e[14] - bz) * sx + jz;
            }
        }
    }

// the transform a placement had before this fx touched it, kept the first time it is posed (a
// rebuild mid-fx hands over fresh batches, which are captured fresh)
  function baseOf(p:Models.InstancedProp, i:Int):Matrix4
    {
      for (hd in posed)
        if (hd.p == p &&
            hd.i == i)
          return hd.base;
      var base = p.matrices[i].clone();
      posed.push({
        p: p,
        i: i,
        base: base,
      });
      return base;
    }

// a GROW's blood spray out of a random footprint cell, all round; only the first GROW_SPLATS drops of
// the whole rise stay as splats, so a build does not paint the base
  function spray():Void
    {
      var ic = Const.bloodIcon('red');
      var drops = BloodDrop3D.burst(particles, game, col + Std.random(w), row + Std.random(d), 0, 0,
        ic.row, ic.col, GROW_DROPS);
      for (i in 0...drops.length)
        drops[i].splat = (sprays * GROW_DROPS + i < GROW_SPLATS);
      sprays++;
    }

// spark sprays off the organ: one off the struck face toward the attacker (n 1), or n round it
  function chips(n:Int):Void
    {
      var cell = CityConfig.CELL;
      // a hit fans its sprays back toward the attacker off the prop's top, a collapse rings them all round
      var fan = (kind == HIT);
      for (i in 0...n)
        {
          var a = (fan ? Math.atan2(-dirZ, -dirX) + (i - (n - 1) / 2) * 0.6 : i / n * Math.PI * 2);
          var r = big * cell * 0.35;
          actors.sparkBurst(cx + Math.cos(a) * r, floor + h * (fan ? 1.0 : 0.3), cz + Math.sin(a) * r,
            Math.cos(a), Math.sin(a), i * 0.04, color);
        }
    }

// the spire eye of a Pharaonic Slumber altar, world
  function eye():Vector3
    {
      return new Vector3(cx, floor + h * EYE_Y, cz + EYE_OUT * CityConfig.CELL);
    }

// a point on the Blooded Mask's blood arc, k 0 (the pool) .. 1 (the defender's chest), world
  function arc(k:Float):Vector3
    {
      var y0 = floor + h * POOL_Y;
      var z0 = cz + POOL_OUT * CityConfig.CELL;
      var y1 = floor + render.particles.Sprites.SIZE * 0.4;
      return new Vector3(cx + rayX * k, y0 + (y1 - y0) * k + 4 * ARC_LIFT * CityConfig.CELL * k * (1 - k),
        z0 + (cz + rayZ - z0) * k);
    }

// the flesh-tear flipbook's frames, loaded once: four shares of the sheet, each windowed onto its quarter
  static function gore():Array<Texture>
    {
      if (goreTex != null)
        return goreTex;
      goreTex = [];
      for (i in 0...4)
        {
          var t = render.Textures.loadTexture(RenderConfig.TEXTURES.goreTear, 'wall');
          t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping;
          t.repeat.set(0.5, 0.5);
          t.offset.set((i % 2) * 0.5, (i < 2 ? 0.5 : 0.0));
          goreTex.push(t);
        }
      return goreTex;
    }

// a ward's shot leaves its slit: an ember flare out along the shot and a muzzle light on the floor
  function muzzle():Void
    {
      var x = cx + dirX * MUZZLE_OUT * CityConfig.CELL;
      var z = cz + dirZ * MUZZLE_OUT * CityConfig.CELL;
      var y = floor + h * MUZZLE_Y;
      actors.sparkBurst(x, y, z, dirX, dirZ, 0, EMBER_COL);
      actors.muzzleFlash(x, y, z, EMBER_COL);
    }

  override public function draw(paint:Paint3D):Void
    {
      if (held)
        return;
      var cell = CityConfig.CELL;
      switch (kind)
        {
          // a dark red flash as it gives way (a false altar's in its own light)
          case DESTROY | COLLAPSE:
            var u = (t - SHUDDER_T + 1.0) / 3.0;
            if (u > 0 &&
                u < 1)
              paint.sparks.glowQuad(cx, floor + h * 0.4, cz, big * cell * 1.3,
                (kind == DESTROY ? BLOOD_COL : color), 0.6 * Math.sin(Math.PI * u));
          // the muzzle's ember glow, frontal at the slit, for a beat after the shot
          case FIRE:
            var u = (t - CHARGE_T) / 1.0;
            if (u > 0 &&
                u < 1)
              paint.sparks.glowQuad(cx + dirX * MUZZLE_OUT * cell, floor + h * MUZZLE_Y,
                cz + dirZ * MUZZLE_OUT * cell, cell * 0.5, EMBER_COL, 0.8 * (1 - u));
          // the beam: beads streaming from the eye to the target's chest over a wide soft halo, and a
          // glow at each end, all fading out
          case RAY:
            var u = (t - CHARGE_T) / BEAM_T;
            if (u > 0 &&
                u < 1)
              {
                var a = 1 - u * u;
                var e = eye();
                var tx = cx + rayX;
                var ty = floor + render.particles.Sprites.SIZE * 0.4;
                var tz = cz + rayZ;
                var vx = tx - e.x;
                var vy = ty - e.y;
                var vz = tz - e.z;
                var len = Math.sqrt(vx * vx + vy * vy + vz * vz);
                var seg = len / BEAM_BEADS;
                for (i in 0...BEAM_BEADS)
                  {
                    var k = (i + (t * 3.0) % 1.0) / BEAM_BEADS;
                    var px = e.x + vx * k;
                    var py = e.y + vy * k;
                    var pz = e.z + vz * k;
                    paint.sparks.streak(px, py, pz, vx, vy, vz, seg * 2.2, cell * 0.5, RAY_HALO, 0.25 * a);
                    paint.sparks.streak(px, py, pz, vx, vy, vz, seg * 1.8, cell * 0.12, RAY_COL, 0.9 * a);
                  }
                paint.sparks.glowQuad(e.x, e.y, e.z, cell * 0.8, RAY_COL, 0.9 * a);
                paint.sparks.glowQuad(tx, ty, tz, cell * 0.7, RAY_HALO, 0.7 * a);
              }
          // the blood line: a tube along the arc between its tail and its head, a glow on the head in
          // flight, then the flesh tearing open on the defender in a flipbook over a red glow
          case BLOOD:
            var head = Math.min(1.0, t / ARC_T);
            var tail = Math.max(0.0, Math.min(1.0, (t - ARC_T) / DRAIN_T));
            if (tube == null)
              {
                curve = new CatmullRomCurve3([ for (i in 0...ARC_POINTS) arc(i / (ARC_POINTS - 1)) ]);
                tube = new BloodTube(curve);
                actors.actorGroup.add(tube.mesh);
              }
            tube.set(tail, head, t * ARC_FLOW);
            if (head < 1)
              {
                var e = curve.getPointAt(head);
                paint.sparks.glowQuad(e.x, e.y, e.z, cell * 0.3, ARC_CORE, 0.6);
              }
            var g = (t - ARC_T) / GORE_T;
            if (g >= 0 &&
                g < 1)
              {
                var e = arc(1.0);
                var s = render.particles.Sprites.SIZE * GORE_SIZE;
                var tex = gore()[Std.int(g * 4)];
                var op = (g < 0.75 ? 1.0 : (1 - g) * 4);
                var z = e.z + GORE_OUT * cell;
                paint.sparks.glowQuad(e.x, e.y, z, s * 0.9, ARC_HALO, 0.6 * (1 - g));
                // painted, then the same frame added over it: the dark crimson art lifts off the dark floor
                paint.sparks.flameQuad(e.x, e.y, z, s, s, tex, 0xffffff, op, GORE_ORD, false);
                paint.sparks.flameQuad(e.x, e.y, z, s, s, tex, 0xffffff, op * 0.7, GORE_ORD);
              }
          // the impact glow over the struck side, high enough to clear the prop whichever way the
          // camera looks at the blow, gone in a beat
          case HIT:
            if (t < HIT_FLASH_T)
              paint.sparks.glowQuad(cx - dirX * big * cell * 0.2, floor + h * 1.05,
                cz - dirZ * big * cell * 0.2, cell * 0.6, color, 0.9 * (1 - t / HIT_FLASH_T));
          // flesh-pink sinews spiralling in, then one soft glow where they met
          case REPAIR | MEND | BIRTH | GROW:
            var p = Math.min(1.0, t / KNIT_T);
            if (p < 1)
              for (i in 0...SINEWS)
                {
                  var a = i / SINEWS * Math.PI * 2 + p * 1.6;
                  var r = big * cell * 0.9 * (1 - p);
                  var y = floor + h * (0.15 + 0.5 * ((i * 37) % SINEWS) / SINEWS);
                  paint.sparks.streak(cx + Math.cos(a) * r, y, cz + Math.sin(a) * r,
                    -Math.cos(a), 0, -Math.sin(a), cell * (0.1 + 0.4 * (1 - p)), cell * 0.06,
                    SINEW_COL, 0.8 * (1 - p * p));
                }
            var u = (t - KNIT_T * 0.8) / (dur - KNIT_T * 0.8);
            if (u > 0)
              paint.sparks.glowQuad(cx, floor + h * 0.5, cz, big * cell * 1.1, SINEW_COL,
                0.5 * Math.sin(Math.PI * Math.min(1.0, u)));
          // a glow at the crown and a ring spreading across the floor
          case UPGRADE:
            var u = t / UPGRADE_T;
            paint.sparks.glowQuad(cx, floor + h * 0.8, cz, big * cell * 1.2, CULT_COL,
              0.6 * Math.sin(Math.PI * u));
            // a ring of embers and not a flat ring sprite: a lit floor quad drowned in the raised flesh
            var r = (big * 0.4 + RING_SPREAD * u) * cell;
            for (i in 0...RING_EMBERS)
              {
                var a = i / RING_EMBERS * Math.PI * 2;
                paint.sparks.streak(cx + Math.cos(a) * r, floor + RING_Y, cz + Math.sin(a) * r,
                  -Math.sin(a), 0, Math.cos(a), cell * 0.3, cell * 0.07, CULT_COL, 0.9 * (1 - u * u));
              }
        }
    }

// put every posed placement back, and land a destroy: the props rebuild with the ruin. a destroy
// leaves its intact model SLUMPED: the rebuild cross-fades it out over the ruin (ObjModels.handOver),
// and put back it stood up again at full height and faded there
  override public function onDeath():Void
    {
      var landed = ((kind == DESTROY || kind == COLLAPSE) &&
        game.area.id == areaID);
      if (!landed)
        for (hd in posed)
          hd.p.matrices[hd.i].copy(hd.base);
      if (kind == FIRE ||
          kind == RAY)
        render.world.PropGlow.flash.value.w = 0;
      if (landed)
        game.scene.updateObjects3D();
      if (tube != null)
        tube.dispose();
      if (onDone != null)
        onDone();
    }
}
