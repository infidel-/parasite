package render.actors;

import three.Three;
import citygen.CityConfig;
import game.Game;
import objects.AreaObject;
import objects.HabitatObject;
import render.RenderConfig;
import render.particles.Sprites;
import render.world.ObjModels;
import render.actors.BoltOpts;
import render.actors.TetherOpts;
import render.world.ObjModels.PropArc;
import render.world.ObjModels.PropCore;
import render.world.ObjModels.PropFly;
import render.facility.FacilityStyle;
import render.particles.LampPost;
import render.world.ObjModels.PropTether;
import render.world.PropShader.ShaderPatch;
import render.world.WorldCtx;

// the per-slot uniform bag for one core quad, held BY IDENTITY: writing .value here reaches the
// compiled shader with no bookkeeping, the same uniform sharing render.world.VisionMask relies on.
// one bag per pool slot rather than one shared bag, because the phase is what stops two organs of
// the same kind in one level from writhing in lockstep
typedef CoreUniforms = {
  phase:{ value:Float }, // per-cell phase offset
  warp:{ value:Float },  // uv disturbance amplitude
  rate:{ value:Float },  // disturbance speed
};

// the grown props' LIVING FX: additive quads glued to a prop, on top of the vertex motion
// render.world.PropShader already folds into its geometry. two of them, both driven off one clock:
//   CORE  — a knot of innards hung inside the prop, breathing on a slow scale beat (pure CPU) with
//           its map UVs disturbed in the FRAGMENT shader, so the mass writhes instead of merely
//           resizing. the assimilation arch is a DOORWAY with nothing behind it, so its core hangs
//           in the opening and reads as a membrane stretched across the arch.
//   FLIES — one firefly per habitat LEVEL, orbiting a tilted ring. HDR-tinted so the composer's
//           bloom pass gives them their halo, over a sprite that already carries painted flare
//           spikes; that pairing is what the "fake lens flare" is.
//   ARCS  — short lightning discharged off a power organ.
//   CORDS — a live tether arcing from a prop to each AI it holds, so a preservator visibly has hold
//           of the hosts standing round it.
//
// the last two are strips rather than quads, and only their PATHS are here: the buffers, the mesh,
// the cross-section and the width axis are render.actors.Ribbon, which both draw into. that is what
// keeps every bolt and every cord in a level to ONE draw call between them.
//
// WHICH props get any of it is not decided here — it is the `core`, `fly`, `arc` and `tether`
// columns of render.world.ObjModels.MODELS, and a null column is simply never drawn. nor is WHO a
// cord runs to: that is objects.AreaObject.getLinkedAI, asked of the object every frame.
//
// modelled on render.actors.LampShadows, which is this codebase's shape for the job: constructed by
// render.Actors, walks the area's objects itself, world-anchors FX to them, drives pooled quads, and
// holds NO per-area state — so an organ grown under the player draws on the frame it appears with no
// rebuild hook, and one destroyed stops drawing because it stops being found.
//
// it deliberately does NOT borrow render.particles.Sparks' pool, though the firefly quad is exactly
// what glowQuad draws. That pool's slots are reused by arbitrary callers every frame, so the core's
// per-slot shader patch would leak into whatever drew in that slot next; Sparks resets map, colour
// and opacity per call but has no uniform reset, and adding one would pollute a shared pool for a
// single caller. Its entry points are also both at seven positional args already
class PropFX {
  static var texCache:Map<String, Texture> = new Map();
  // the clock every core material references BY IDENTITY, in BASE_MS units — so the per-prop `rate`
  // values on the table row are plain multipliers, exactly as render.world.PropShader's are
  static var uTime = { value: 0.0 };

  var game:Game;
  var group:Group;                        // scene group the quads live in (the actor group)
  var quad:PlaneGeometry;                 // one unit plane shared by every quad here
  var cores:Array<Mesh> = [];             // core pool
  var coreMat:Array<MeshBasicMaterial> = []; // and its materials, one per slot (each own uniforms)
  var coreU:Array<CoreUniforms> = [];     // indexed with cores
  var flies:Array<Mesh> = [];             // firefly pool
  var flyMat:Array<MeshBasicMaterial> = [];
  // the ribbon layer both the LIGHTNING and the TETHERS draw into: ONE mesh and ONE draw call for
  // every bolt and every cord in the level, because they share its buffers rather than each taking a
  // mesh. only the PATHS are ours — see render.actors.Ribbon for why the rest is not
  var ribbon:Ribbon;
  var ci:Int = 0;                         // next free core slot this frame
  var fi:Int = 0;                         // next free firefly slot this frame
  var t:Float = 0.0;                      // shared clock, in BASE_MS units
  var posts:Array<LampPost> = null;       // park masts carrying a fly swarm this frame (see lampFlies)

  public function new(game:Game, actorGroup:Group)
    {
      this.game = game;
      this.group = actorGroup;
      quad = new PlaneGeometry(1, 1);
      ribbon = new Ribbon(actorGroup);
    }

// place every visible prop's FX for this frame, then hide the pool tail. call once per frame from
// render.Actors.update. owns its own pools, so it does not have to sit inside the Sparks frame
  public function update(dtMs:Float):Void
    {
      ci = 0;
      fi = 0;
      ribbon.begin();
      // the clock runs whatever PROP_FX says, because the park lamps' flies ride it too and they
      // have a switch of their own (RenderConfig.LAMP_FLY)
      t += dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
      uTime.value = t;
      if (RenderConfig.PROP_FX.enabled)
        {
          var los = game.player.vars.losEnabled;
          // walked from the area every frame rather than cached at area build, for the reason
          // render.particles.PropLights states: the list is a handful of objects, render.Actors
          // already asks modelFor() about every one of them on the same frame, and a cache would
          // need an invalidation hook on every add and remove
          for (o in game.area.getObjects())
            {
              var m = ObjModels.modelFor(o.getModelKey());
              if (m == null ||
                  (m.core == null &&
                   m.fly == null &&
                   m.arc == null &&
                   m.tether == null))
                continue;
              // these quads are NOT patched with the tunnel vision mask (nothing in the sprite or
              // spark layers is), so the fog does not hide them and LOS is the only thing that can.
              // without this a firefly would burn merrily in a room the player has never entered
              if (los &&
                  !game.playerArea.sees(o.x, o.y))
                continue;
              var w = CityConfig.cellToWorld(o.x, o.y);
              var floor = WorldCtx.floorY(o.x, o.y);
              // per-cell phase: two organs of a kind in one level never move together, and nothing
              // has to be stored per object. the hash LampShadows.gatherBarrels already uses
              var ph = o.x * 12.9898 + o.y * 78.233;
              // the core and the flies sit on the prop where it STANDS, not on its cell: a row's `off`
              // moves the model (the cult heart, a false altar on its 2x2's centre). the other two keep
              // the cell
              var c = (m.core != null || m.fly != null ? ObjModels.standsAt(o.x, o.y, m) : null);
              var cx = (c != null ? c.x : w.x);
              var cz = (c != null ? c.z : w.z);
              if (m.core != null)
                drawCore(m.core, m.h, cx, floor, cz, ph);
              if (m.fly != null)
                drawFlies(m.fly, m.h, cx, floor, cz, ph, level(o) * m.fly.perLevel);
              if (m.arc != null)
                drawArcs(m.arc, m.h, w.x, floor, w.z, ph, level(o) * m.arc.perLevel);
              // the cords to whatever this object holds. asked of the OBJECT, so nothing here knows
              // what a preservator is or what "preserved" means — see objects.AreaObject.getLinkedAI
              if (m.tether != null)
                drawTethers(m.tether, m.h, o, w.x, floor, w.z, ph);
            }
        }
      lampFlies();
      ribbon.upload();
      for (i in ci...cores.length)
        cores[i].visible = false;
      for (i in fi...flies.length)
        flies[i].visible = false;
    }

// the park lamps' gnats, drawn with the grown props' own swarm because a `PropFly` row is written in
// fractions of its prop's height and a mast is just a very tall prop: pass FacilityStyle.LAMP_H and
// the ring lands under the head. costs one pooled quad per fly and nothing else — same material,
// same program, already warmed.
//
// NEAREST FEW ONLY, the gate LampLights keys its own pool on. every quad here is a draw call, so the
// whole feature is LAMP_FLY.posts * LAMP_FLY.count and the rest of the park's masts draw nothing
  function lampFlies():Void
    {
      var F = RenderConfig.LAMP_FLY;
      if (!F.enabled ||
          posts == null ||
          posts.length == 0)
        return;
      var pe = game.playerArea.entity;
      var pw = CityConfig.cellToWorld(pe.mx, pe.my);
      var reach = CityConfig.CELL * F.rangeCells;
      // nearest-first, capped — a plain insertion into a list of at most `posts`, since the park
      // carries FacilityStyle.PARK_LAMPS of them and a sort would allocate for four items
      var near:Array<LampPost> = [];
      var dist:Array<Float> = [];
      for (o in posts)
        {
          var dx = o.x - pw.x;
          var dz = o.z - pw.z;
          var d = Math.sqrt(dx * dx + dz * dz);
          if (d > reach)
            continue;
          var at = near.length;
          while (at > 0 && dist[at - 1] > d)
            at--;
          near.insert(at, o);
          dist.insert(at, d);
          if (near.length > F.posts)
            {
              near.pop();
              dist.pop();
            }
        }
      for (o in near)
        {
          // the same per-cell hash the prop swarm takes, so two masts never fly the same cloud and
          // nothing is stored per lamp
          var ph = o.col * 12.9898 + o.row * 78.233;
          drawFlies(F.fly, FacilityStyle.LAMP_H, o.x, 0.0, o.z, ph, F.count);
        }
    }

// the park masts this frame's flies orbit, handed down by render.View each frame (empty everywhere
// but the facility)
  public function setFlyLamps(p:Array<LampPost>):Void
    {
      posts = p;
    }

// how many fireflies orbit this object: its habitat level. anything that is not a habitat organ
// gets one, which no shipped row can reach — the exit ladder carries no `fly` column
  inline function level(o:AreaObject):Int
    {
      var h = Std.downcast(o, HabitatObject);
      return h != null ? h.level : 1;
    }

// the innards quad: frontal (fixed yaw, leaned back by Sprites.TILT like the actor sprites — the
// rule for anything glued to a world entity), breathing on a slow scale beat. the WRITHE is the
// shader's half; this only sets its uniforms and the size
  function drawCore(c:PropCore, h:Float, x:Float, floor:Float, z:Float, ph:Float):Void
    {
      var m = coreSlot(c.tex);
      var u = coreU[ci];
      u.phase.value = ph;
      u.warp.value = c.warp;
      u.rate.value = c.warpRate;
      var mat = coreMat[ci];
      mat.opacity = c.alpha;
      // HDR: past 1 is what carries it over the bloom threshold, the recipe render.TacticalGrid and
      // render.PathLine use. toneMapped is deliberately left alone — three forces every material to
      // NoToneMapping while rendering into the composer's targets, so the flag is inert here, and it
      // IS part of the program cache key, so flipping it per frame would be churn for nothing
      mat.color.setHex(c.color);
      mat.color.multiplyScalar(c.glow);
      var s = h * c.size * (1 + c.pulse * Math.sin(t * c.pulseRate + ph));
      m.position.set(x, floor + h * c.y, z + h * c.z);
      m.rotation.set(-c.lean, 0, 0);
      m.scale.set(s, s, 1);
      m.renderOrder = Sprites.ORD_ACTOR;
      m.visible = true;
      ci++;
    }

// the fireflies: n of them flying round the prop, each on a path of its own. they are evenly spaced
// only at t = 0 — from there every dot runs its own radius, height, speed and plane tilt, breathes
// the radius slowly and wanders vertically on a separate beat, so the swarm drifts apart and
// re-crosses instead of holding formation. what reads as 3D is the HEIGHT SPREAD, the plane tilt and
// the prop itself occluding whichever dots are on the far side (depthTest stays on, see the pool
// below).
//
// the tilt was originally a small +/- spread with the ring meant to read as flat. That is wrong for a
// count of ONE: a symmetric spread rolls near zero as often as not, and the arch — which caps at a
// single firefly — drew a hoop lying flat on the floor. It is a signed MAGNITUDE now, see below
  function drawFlies(f:PropFly, h:Float, x:Float, floor:Float, z:Float, ph:Float, n:Int):Void
    {
      var step = 2 * Math.PI / n;
      var seg = f.trail + 1;
      for (i in 0...n)
        {
          // four stable per-dot rolls. keyed on the CELL phase as well as the index, so two organs of
          // a kind in one level do not fly the same swarm — and, like the phase itself, this is
          // derived rather than stored, so a firefly needs no state and no spawn/despawn bookkeeping
          var h1 = roll(ph + i * 12.9898);
          var h2 = roll(ph + i * 78.233 + 3.7);
          var h3 = roll(ph + i * 37.719 + 11.3);
          var h4 = roll(ph + i * 21.317 + 27.1);
          var h5 = roll(ph + i * 55.301 + 41.9);
          var spin = f.rate * (1 + f.rateVar * (h1 * 2 - 1));
          var base = i * step + ph;
          // the orbit plane's lean: the row's `tilt` is a MAGNITUDE, varied +/-40% per dot, with the
          // SIGN rolled separately. not a plain +/- spread — that rolls near zero as often as not and
          // a ring that lands there is a flat hoop turning, which is exactly what the arch's single
          // firefly shipped as. this way every ring is visibly off horizontal while two of them still
          // lean opposite ways, so a swarm's circles are not parallel to each other either
          var tl = f.tilt * (0.6 + 0.8 * h3) * (h5 < 0.5 ? -1 : 1);
          var cy = floor + h * (f.y + f.yVar * (h4 * 2 - 1));
          // the head at j = 0, then the tail behind it — sampled by evaluating the SAME path at
          // earlier clock values rather than remembering where the dot has been. the orbit is a
          // closed form in `t`, so a past position is exact and costs one more evaluation, while a
          // history buffer would be state to allocate, seed on first sight and invalidate on every
          // area rebuild. it also means the tail is correct on the frame a prop first appears
          for (j in 0...seg)
            {
              var ts = t - j * f.trailGap;
              var k = 1 - j / seg; // 1 at the head, easing to 0 down the tail
              var a = ts * spin + base;
              // radius: the dot's own offset off the base, breathing on top at half that depth —
              // which is what stops the path being a circle
              var rad = h * f.r * (1 + f.rVar * (h2 * 2 - 1)) *
                (1 + f.rVar * 0.5 * Math.sin(ts * spin * 0.37 + h3 * 2 * Math.PI));
              var rx = Math.cos(a) * rad;
              var rz = Math.sin(a) * rad;
              // a falling dot: its height runs top -> floor and wraps, on a sqrt bell so it fades in
              // at the top and out at the floor instead of popping (max: sin dips a hair under 0)
              var fu = (f.fall == null ? 0.0 : ts * f.fall * (0.7 + 0.6 * h1) + h2);
              fu -= Math.floor(fu);
              var fy = (f.fall == null ? cy : floor + h * (f.y + f.yVar) * (1 - fu));
              var fw = (f.fall == null ? 1.0 : Math.sqrt(Math.max(0.0, Math.sin(fu * Math.PI))));
              var m = flySlot(f.tex);
              var mat = flyMat[fi];
              // twinkle: dips to alpha * (1 - twinkle) and back on a beat of its own. sampled at the
              // segment's OWN past time, so the tail carries the head's brightness history instead of
              // a flat ramp. k * k on top of it — a comet falls off faster than linear, and linear
              // reads as a dashed line
              mat.opacity = f.alpha * k * k * fw *
                (1 - f.twinkle * (0.5 - 0.5 * Math.sin(ts * spin * 2.3 + h4 * 2 * Math.PI)));
              mat.color.setHex(f.color);
              mat.color.multiplyScalar(f.glow);
              m.position.set(x + rx,
                fy - rz * Math.sin(tl) + h * f.bob * Math.sin(ts * spin * 0.61 + h1 * 2 * Math.PI),
                z + rz * Math.cos(tl));
              m.rotation.set(-Sprites.TILT, 0, 0);
              var q = h * f.size * (f.trailSize + (1 - f.trailSize) * k);
              m.scale.set(q, q, 1);
              m.renderOrder = Sprites.ORD_ACTOR;
              m.visible = true;
              fi++;
            }
        }
    }

// the lightning: n slots, each striking on its own beat somewhere round the prop. every bolt appends
// into the shared ribbon buffers, so the whole level's discharge is one draw call however many props
// are crackling. nothing is stored per bolt — a slot's life is derived from which TIME BUCKET the
// clock is in, so the bucket index is what seeds where this strike lands and the position inside the
// bucket is its age. that is the shape RenderConfig.BLOOD's black-blood glints already use, and it
// means a bolt is correct on the frame a prop first appears and needs no spawn or despawn hook
  function drawArcs(a:PropArc, h:Float, x:Float, floor:Float, z:Float, ph:Float, n:Int):Void
    {
      ribbon.setTint(a.color);
      for (i in 0...n)
        {
          // which strike this slot is on, and how far through it we are. `cyc` grows forever, so the
          // bucket is a fresh integer per strike and every one lands somewhere new
          var cyc = t / a.period + roll(ph + i * 61.7);
          var bucket = Math.floor(cyc);
          var s = (cyc - bucket) / a.duty; // 0..1 over the bolt's life, past 1 = dark
          if (s >= 1)
            continue;
          var b1 = roll(bucket * 12.9898 + i * 78.233 + ph);
          var b2 = roll(bucket * 37.719 + i * 21.317 + ph + 3.7);
          var b3 = roll(bucket * 53.113 + i * 91.700 + ph + 11.3);
          var b4 = roll(bucket * 17.310 + i * 44.900 + ph + 27.1);
          // where it strikes: a height, then a point on the body's OWN SURFACE at that height —
          // radius narrowed by the prop's taper, at an azimuth round its vertical axis. on the
          // surface and not inside it: a strike point within the body puts the first half of the
          // bolt behind it, which is what four earlier placement attempts were really fighting.
          //
          // the AZIMUTH is what lets a bolt travel toward the camera. it is centred on world +Z (the
          // resting camera's direction) and spans +/- `az`, so ribbons fan forward and across both
          // flanks; a half-range rather than a full circle because a strike on the far side is
          // simply hidden behind the crystal
          var sy = h * (a.y + a.yVar * (b2 * 2 - 1));
          var rad = h * a.r * (1 + (a.rTop - 1) * (sy / h));
          var azm = Math.PI * 0.5 + a.az * (b1 * 2 - 1);
          var ox = Math.cos(azm);
          var oz = Math.sin(azm);
          var sx = x + ox * rad;
          var syw = floor + sy;
          var sz = z + oz * rad;
          // and it leaves straight OUT along that azimuth, swung up or down by `spread`
          var sw = a.spread * (b3 * 2 - 1);
          var cs = Math.cos(sw);
          var dx = ox * cs;
          var dy = Math.sin(sw);
          var dz = oz * cs;
          var len = h * a.len * (1 + a.lenVar * (b4 * 2 - 1));
          var ex = sx + dx * len;
          var ey = syw + dy * len;
          var ez = sz + dz * len;
          // the width axis: perpendicular to BOTH the bolt and the view, so a bolt aimed at the
          // camera still shows its full width instead of going edge-on and vanishing. one axis
          // serves the kink as well, which keeps the zigzag facing the camera too
          ribbon.widthAxis(dx, dy, dz);
          // a discharge does not fade smoothly, it stutters out: a linear decay with a few sub
          // flashes riding it. the sine's floor is 0.10, so this never goes negative
          var bright = (1 - s) * (0.55 + 0.45 * Math.sin(s * 21.0 + b1 * 2 * Math.PI));
          // TWO ribbons down the SAME path: a wide soft halo, then the hot core over it. the halo is
          // there for the BLOOM PASS, and it is not optional decoration — measured, the core thread
          // alone produced NO halo at all (p95 fell 230 -> 32 in one pixel, against a wall lamp's
          // smooth 245 -> 183 -> 111 -> 72 -> 50), because bloom output scales with the AREA of
          // over-threshold pixels and a ~5px thread has almost none. Raising `glow` does not fix it:
          // at 12 the core read the same 230 (ACES saturates it) and still had no skirt. The same
          // ribbon at 7x the width haloed exactly like the lamp, which is what this pass buys back
          var o:BoltOpts = {
            arc: a,
            h: h,
            ph: ph,
            bucket: bucket,
            slot: i,
            sx: sx,
            sy: syw,
            sz: sz,
            ex: ex,
            ey: ey,
            ez: ez,
            bright: bright * a.haloDim,
            wMul: a.halo,
            edge: 0.0,
          };
          boltRibbon(o);
          o.bright = bright;
          o.wMul = 1.0;
          o.edge = 1.0;
          boltRibbon(o);
        }
    }

// the tethers: one live cord per AI this object holds, arcing from the prop's own surface to that
// actor's head. WHICH actors is the object's own answer (objects.AreaObject.getLinkedAI), so nothing
// here knows what a preservator is or what "preserved" means — the render layer is handed a list.
//
// nothing is stored per cord and none of this is a spawn: the list is asked for every frame, so a
// host preserved this turn is tethered on the next frame and one that walks away simply stops being
// returned. the same derive-don't-remember shape the bolts and the fireflies already take
  function drawTethers(tt:PropTether, h:Float, o:AreaObject, x:Float, floor:Float, z:Float,
      ph:Float):Void
    {
      var linked = o.getLinkedAI();
      if (linked.length == 0)
        return;
      var los = game.player.vars.losEnabled;
      ribbon.setTint(tt.color);
      for (ai in linked)
        {
          // a cord aimed at an actor the player cannot see would advertise them through a wall, the
          // same way an unmasked firefly would burn in a room never entered
          if (los &&
              !game.playerArea.sees(ai.x, ai.y))
            continue;
          var aw = CityConfig.cellToWorld(ai.x, ai.y);
          // the HEAD, not the billboard centre: Sprites.SIZE is the quad's full height and it rests
          // with its foot on the floor, so 0.8 of it lands just under the top of the sprite. the
          // actor's LOGICAL cell and not a smoothed pose — a held host does not move, so this needs
          // no reach into render.Actors' pose map
          var ex = aw.x;
          var ey = WorldCtx.floorY(ai.x, ai.y) + Sprites.SIZE * 0.8;
          var ez = aw.z;
          // where the cord leaves the body: on its surface at `y`, on the azimuth pointing AT this
          // host — so four cords leave four different faces instead of all four from one point
          var ox = ex - x;
          var oz = ez - z;
          var ol = Math.sqrt(ox * ox + oz * oz);
          // an actor standing on the prop's own cell has no azimuth, and normalizing a zero vector
          // is NaN — which is not cosmetic here: ONE NaN texel goes through the bloom downsample and
          // blacks out the WHOLE frame. no shipped row can reach this, but getLinkedAI is a hook
          if (ol < 1e-4)
            continue;
          ox /= ol;
          oz /= ol;
          var sx = x + ox * h * tt.r;
          var sy = floor + h * tt.y;
          var sz = z + oz * h * tt.r;
          // the width axis, exactly as a bolt's: perpendicular to both the chord and the view
          ribbon.widthAxis(ex - sx, ey - sy, ez - sz);
          // the breath, phased off the actor's own id so four cords on one pod never pulse together
          var tph = roll(ph + ai.id * 7.13);
          var bright = 1 - tt.pulse + tt.pulse *
            (0.5 + 0.5 * Math.sin(t * tt.pulseRate + tph * 2 * Math.PI));
          // TWO passes down the SAME path, halo then core — see boltRibbon's note for why the wide
          // dim one is not decoration: bloom output scales with over-threshold AREA, and a thread
          // this thin has none of its own however hard `glow` is pushed
          var to:TetherOpts = {
            tether: tt,
            h: h,
            ph: tph,
            sx: sx,
            sy: sy,
            sz: sz,
            ex: ex,
            ey: ey,
            ez: ez,
            bright: bright * tt.haloDim,
            wMul: tt.halo,
            edge: 0.0,
          };
          tetherRibbon(to);
          to.bright = bright;
          to.wMul = 1.0;
          to.edge = 1.0;
          tetherRibbon(to);
        }
    }

// emit one pass of one cord. the path is the chord bowed along world +Y, and both the bow and the
// waver are belled to 0 at BOTH ends — a cord is attached at each end, where a bolt only has to
// start on the body. brightness is FLAT along it, again unlike a bolt: a discharge fades away from
// where it left the crystal, while a tether is a link and has to read as lit at the far end too
  function tetherRibbon(o:TetherOpts):Void
    {
      var tt = o.tether;
      var v0 = ribbon.count();
      for (k in 0...(tt.segs + 1))
        {
          var f = k / tt.segs;
          var bell = 4 * f * (1 - f);
          // the bow, and it is the whole difference between an arc and a wire pulled taut
          var bow = o.h * tt.lift * bell;
          // the waver, drifting on its own clock so the cord reads as a live thing. keyed on `ph`
          // and NOT on the pass, which is what keeps the halo on exactly the path the core runs down
          var wav = o.h * tt.jag * bell *
            Math.sin(t * tt.jagRate + f * 9.0 + o.ph * 6.2832);
          var cx = o.sx + (o.ex - o.sx) * f + ribbon.nx * wav;
          var cy = o.sy + (o.ey - o.sy) * f + ribbon.ny * wav + bow;
          var cz = o.sz + (o.ez - o.sz) * f + ribbon.nz * wav;
          var w = o.h * tt.width * o.wMul * (1 - (1 - tt.taper) * f);
          ribbon.station(cx, cy, cz, w, o.bright * tt.glow, o.edge);
          if (k < tt.segs)
            ribbon.quads(v0 + k * 3);
        }
    }

// emit one pass of one bolt: walk the zigzag and hand each cross-section to the ribbon. brightness
// falls off along the bolt, away from the root where the current is leaving the crystal — which is
// the one thing a discharge does that a tether must not (see tetherRibbon above)
  function boltRibbon(o:BoltOpts):Void
    {
      var a = o.arc;
      var v0 = ribbon.count();
      for (k in 0...(a.segs + 1))
        {
          var f = k / a.segs;
          // the kink. belled to 0 at the ROOT only — the bolt has to start on the body, but a tip
          // that also tapers to the centreline reads as a smooth worm rather than as an arc that
          // snapped somewhere. sqrt puts the bell's rise inside the first segment.
          // keyed on the bucket and the slot and NOT on the pass, which is what keeps the halo on
          // exactly the zigzag the core runs down
          var kink = o.h * a.jag * Math.sqrt(f) *
            (roll(o.bucket * 7.13 + o.slot * 3.7 + k * 29.3 + o.ph) * 2 - 1);
          var cx = o.sx + (o.ex - o.sx) * f + ribbon.nx * kink;
          var cy = o.sy + (o.ey - o.sy) * f + ribbon.ny * kink;
          var cz = o.sz + (o.ez - o.sz) * f + ribbon.nz * kink;
          var w = o.h * a.width * o.wMul * (1 - (1 - a.taper) * f);
          // brightest at the root, where the current is leaving the crystal
          var c = o.bright * (1 - f * 0.75) * a.glow;
          ribbon.station(cx, cy, cz, w, c, o.edge);
          if (k < a.segs)
            ribbon.quads(v0 + k * 3);
        }
    }

// a stable 0..1 off one float seed. the standard fract(sin(x) * k) hash, which is what the cell phase
// this feeds already is — deterministic, so a firefly's own radius, height and speed are the same on
// every frame and after every reload, with nothing stored anywhere
  inline function roll(seed:Float):Float
    {
      var v = Math.sin(seed) * 43758.5453;
      return v - Math.floor(v);
    }

// get (or lazily build) the next core quad, bound to `tex`. each slot owns its material AND its
// uniform bag: they are what carry the per-prop phase, so they cannot be shared across slots
  function coreSlot(path:String):Mesh
    {
      var m = cores[ci];
      if (m == null)
        {
          var u:CoreUniforms = {
            phase: { value: 0.0 },
            warp: { value: 0.0 },
            rate: { value: 0.0 },
          };
          var mat = coreMaterial(path, u);
          m = new Mesh(quad, mat);
          cores[ci] = m;
          coreMat[ci] = mat;
          coreU[ci] = u;
          group.add(m);
        }
      coreMat[ci].map = texture(path);
      return m;
    }

// get (or lazily build) the next firefly quad, bound to `tex`. a plain additive quad — the same
// material render.particles.Sparks.glowQuad builds, so it shares that program and costs no compile
  function flySlot(path:String):Mesh
    {
      var m = flies[fi];
      if (m == null)
        {
          var mat = baseMaterial(path);
          m = new Mesh(quad, mat);
          flies[fi] = m;
          flyMat[fi] = mat;
          group.add(m);
        }
      flyMat[fi].map = texture(path);
      return m;
    }

// the plain additive quad material both pools start from. depthWrite off (nothing here should mask
// what is behind it) but depthTest deliberately ON: that is what lets the arch's near braids occlude
// the membrane hung in its opening and the far half of the firefly ring pass behind the body.
//
// forceSinglePass is worth DOUBLE the whole feature's cost and is not optional. three renders a
// transparent DoubleSide material as TWO single-side passes (side FrontSide, then BackSide), each a
// draw call and each its own program — measured here at +32 calls for 16 quads before this flag went
// on, +16 after. what the split buys is correct back-to-front ordering between the two faces, and
// ADDITIVE blending is commutative, so there is nothing to order. DoubleSide itself stays: these are
// fixed-yaw quads and the player can orbit the camera behind them
  static function baseMaterial(path:String):MeshBasicMaterial
    {
      return new MeshBasicMaterial({
        map: texture(path),
        transparent: true,
        depthWrite: false,
        side: THREE.DoubleSide,
        forceSinglePass: true,
        blending: THREE.AdditiveBlending,
      });
    }

// a core quad's material, with the uv disturbance folded in. patched ONCE, at creation: this
// material is ours alone, nothing else chains onto it and three never clones it, so none of the
// mark-forwarding render.world.PropShader has to do applies here
  static function coreMaterial(path:String, u:CoreUniforms):MeshBasicMaterial
    {
      var mat = baseMaterial(path);
      // Dynamic at a real boundary, not for convenience: three's material externs declare no
      // onBeforeCompile and no customProgramCacheKey, and cannot without a Material supertype —
      // Standard, Basic and Lambert are three unrelated classes in three.Three (render.world
      // .PropShader carries the same note for the same reason)
      var d:Dynamic = mat;
      d.onBeforeCompile = function(shader:ShaderPatch, _)
        {
          shader.uniforms.coreTime = uTime;
          shader.uniforms.corePhase = u.phase;
          shader.uniforms.coreWarp = u.warp;
          shader.uniforms.coreWarpRate = u.rate;
          // <map_fragment> is the ONLY tap of the base-colour map, so replacing it whole IS the
          // disturbance. the two sines beat at 0.83 of each other so the mass never traces a
          // straight line back and forth — the shape render.world.PropShader's sway uses. the
          // chunk's DECODE_VIDEO_TEXTURE branch is dropped: it is a VideoTexture path only, and
          // nothing here can ever set one
          shader.fragmentShader =
            'uniform float coreTime;\n' +
            'uniform float corePhase;\n' +
            'uniform float coreWarp;\n' +
            'uniform float coreWarpRate;\n' +
            StringTools.replace(shader.fragmentShader, '#include <map_fragment>',
              '#ifdef USE_MAP\n' +
              '  vec2 coreUv = vMapUv;\n' +
              '  coreUv.x += coreWarp * sin( vMapUv.y * 9.0 + coreTime * coreWarpRate + corePhase );\n' +
              '  coreUv.y += coreWarp * sin( vMapUv.x * 7.0 - coreTime * coreWarpRate * 0.83 + corePhase * 1.7 );\n' +
              '  diffuseColor *= texture2D( map, coreUv );\n' +
              '#endif');
        };
      // three keys its program cache on base material params and NOT on onBeforeCompile, so without
      // a key of our own the disturbed program could be handed to a firefly quad, which shares every
      // other parameter with this one
      d.customProgramCacheKey = function() return 'propCore';
      return mat;
    }

// load one FX texture, once per path. ClampToEdgeWrapping is load-bearing for the core: a disturbed
// uv leaves 0..1 at the rim, and under the default RepeatWrapping that tap wraps to the OPPOSITE
// edge and smears the sprite across itself. clamped, it reads the art's own transparent margin
  static function texture(path:String):Texture
    {
      var t = texCache.get(path);
      if (t == null)
        {
          t = render.Textures.loadTexture(path, 'wall');
          t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping;
          texCache.set(path, t);
        }
      return t;
    }

// throwaway meshes carrying the exact materials this layer draws with, for the boot shader pre-warm
// (render.View.warmup). the CORE needs one because its uv-disturbed program has a cache key of its
// own; the RIBBON needs one because `vertexColors` is in three's program key, so it is a permutation
// nothing else in the scene compiles — that is why render.actors.Ribbon.material is public and
// static, since the warm runs before any Ribbon exists. without either they compile on the first
// habitat entry as a frame hitch. the firefly quad is render.particles.Sparks.glowQuad's program,
// which that warm already covers
  public static function warmupMeshes():Array<Mesh>
    {
      var u:CoreUniforms = {
        phase: { value: 0.0 },
        warp: { value: 0.0 },
        rate: { value: 0.0 },
      };
      // one degenerate triangle, but a REAL one: it has to carry a `color` attribute, or the warm
      // geometry does not match what the ribbon actually feeds the same material at runtime
      var g = new BufferGeometry();
      g.setAttribute('position', new Float32BufferAttribute([ 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 ], 3));
      g.setAttribute('color', new Float32BufferAttribute([ 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 ], 3));
      return [
        new Mesh(new PlaneGeometry(1, 1), coreMaterial(RenderConfig.TEXTURES.fxInnards, u)),
        new Mesh(g, Ribbon.material()),
      ];
    }
}
