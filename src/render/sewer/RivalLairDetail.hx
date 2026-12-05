package render.sewer;

import three.Three;
import js.Browser;
import citygen.CityConfig;
import objects.base.RivalBaseOrganObject;
import game.Game;
import render.Textures;
import render.lab.LabFlames;
import render.sewer.SewerModel.Sewer;
import render.world.MeshBuf.MeshBuf;
import render.world.MeshBuf.MeshBufTools;
import render.world.VisionMask;

// a haeresis's lair around its false altar (cult.missions.RivalBase): the rival's own floor sigil under
// the altar, the shared cult daubings on the nearest wall faces, and candle clusters round the sigil,
// each lit by the lab burners' flame quads burning candle-orange. DERIVED, NEVER STORED: a function of
// the altar's cell and the rival's info id, so a reload draws the same lair. the altar spawns on the
// mission's first turn, after the area is built, so this rebuilds with the prop batches
// (SewerArea.refreshObjects). read off the altar OBJECT and not the raid, so the lair outlives it; its
// candles go out once the altar falls. three draw calls plus the flames, in a raid area only
class RivalLairDetail
{
  static inline var CELL = CityConfig.CELL;
  static inline var SIGIL = 3.4;          // sigil width in cells (the altar stands on 2)
  static inline var DAUBS = 4;            // wall faces daubed round the altar
  static inline var DAUB_REACH = 6;       // cells from the altar a daubed face may be
  static inline var CANDLE_R = 0.14;      // candle radius, world units (a cell is CityConfig.CELL 4)
  static inline var CANDLE_H = 0.8;       // tallest candle of a cluster
  static inline var CLUSTER_OFF = 1.3;    // cluster centre off the altar's centre, in cells, on each diagonal: the sigil's rim
  static inline var FLAME_TIP = 0xff7a1a; // the burner flame's two layers, burning candle-orange
  static inline var FLAME_HOT = 0xffd27a;
  // the sigil sheet's 2x2, in reading order (decals/rival-sigils)
  static inline var COLUMN_R = 3.1;       // the Cultus Ferri's light column: the altar ring's radius (0.54 of its 5.8 h)
  static inline var COLUMN_H = 8.0;       // its height, where its falling sparkles start (ObjModels.cultusFerriAltar fly)
  static inline var COLUMN_A = 0.06;      // its mean additive opacity
  static inline var COLUMN_BEAT = 0.4;    // breath depth, a fraction of it
  static inline var COLUMN_RATE = 0.06;   // breath speed, a BASE_MS multiplier (~16 s)
  static inline var EYES = 6;             // the Pharaonic Slumber's floating eyes (one more instance is its spire eye)
  static inline var EYE_W = 1.6;          // a floating eye's height x2, world units
  static inline var EYE_ASPECT = 0.72;    // its width off EYE_W: the 2:1 quad squeezed to 1.44:1
  static inline var EYE_ALPHA = 0.3;      // a floating eye's opacity
  static inline var EYE_SPIN = 0.03;      // its lap round the altar, radians per BASE_MS (~31 s a lap, +/-40% hashed)
  static inline var EYE_ORBIT_TILT = 0.35; // its orbit's tilt off the floor's plane, radians at most (20 degrees)
  static inline var EYE_CYCLE = 40.0;     // one eye's open, look round, close and hide, BASE_MS units (+50% hashed)
  static inline var EYE_HUE_RATE = 0.04;  // the yellow-green drift, a BASE_MS multiplier (~24 s a round)
  static inline var EYE_R_LO = 3.4;       // its distance off the altar's centre, world units: past the 2.9 ring
  static inline var EYE_R_HI = 5.6;
  static inline var EYE_Y_LO = 2.2;       // its orbit's centre height; the 20 degree tilt swings it +/-1.9
  static inline var EYE_Y_HI = 3.6;
  static inline var SLUMBER_H = 5.4;      // the altar's height (ObjModels' pharaonicSlumber row), for its spire eye
  static inline var SPIRE_EYE_W = 1.0;    // the spire eye's width
  static var SIGIL_CELLS = [ 'cultusFerri', 'manipulators', 'pharaonicSlumber', 'bloodedMask' ];

  var scene:Scene;
  var game:Game;
  var model:Sewer;
  var meshes:Array<Mesh> = [];
  var stub:InstancedMesh = null;         // the candle stubs, one instanced draw
  var flames:LabFlameSet = null;
  static var columnTex:Texture = null;   // the column's vertical fade, built once
  var column:Mesh = null;                // the Cultus Ferri's light column, null for the other haereses
  var clock = 0.0;                       // in BASE_MS units, for the column's breath and the eyes
  var eyes:InstancedMesh = null;         // the Pharaonic Slumber's eyes, null for the other haereses
  var altar:RivalBaseOrganObject = null; // whose spire eye opens on the foe it will shoot (eyeTargetID)
  var spireOpen = 0.0;                   // that eye's lids, eased toward open while it is
  var eyeX = 0.0;                        // the altar's centre, world
  var eyeZ = 0.0;

  public function new(scene:Scene, game:Game, model:Sewer)
    {
      this.scene = scene;
      this.game = game;
      this.model = model;
    }

// drop the old lair and draw it again round the false altar's object (nothing outside a raid area)
  public function rebuild():Void
    {
      clear();
      SewerWater.hole(0, 0, 0);
      for (o in game.area.getObjects())
        if (o.type == 'rival_base_organ')
          {
            var altar:RivalBaseOrganObject = cast o;
            if (altar.organType == RIVAL_SANCTUM &&
                altar.basePartIndex == 0)
            {
              draw(altar.x + 1, altar.y + 1, SIGIL_CELLS.indexOf(altar.rivalInfoID), !altar.destroyed);
              if (eyes != null)
                this.altar = altar;
            }
          }
    }

// lays the lair round the altar's centre, the grid CORNER (col, row) its 2x2 shares; candles lit if `burning`
  function draw(col:Int, row:Int, sigil:Int, burning:Bool):Void
    {
      var half = (CityConfig.GRID * CELL) / 2;
      var cx = col * CELL - half;
      var cz = row * CELL - half;

      // the sigil: one quad on the floor, the rival's cell of the sheet
      var s = SIGIL * CELL / 2;
      var u0 = (sigil % 2) * 0.5;
      var v0 = (sigil < 2 ? 0.5 : 0.0);
      var b = MeshBufTools.make();
      MeshBufTools.quad(b, [ cx - s, SewerStyle.FLOOR_DECAL_Y, cz + s ], [ cx + s, SewerStyle.FLOOR_DECAL_Y, cz + s ],
        [ cx + s, SewerStyle.FLOOR_DECAL_Y, cz - s ], [ cx - s, SewerStyle.FLOOR_DECAL_Y, cz - s ],
        [ u0, v0, u0 + 0.5, v0, u0 + 0.5, v0 + 0.5, u0, v0 + 0.5 ]);
      add(b, decalMaterial('textures/decals/rival-sigils.png', THREE.DoubleSide));
      // no standing water under it: the pools are there from the floor build, the sigil lands later
      SewerWater.hole(cx, cz, s);

      // the daubings: the nearest open wall faces, one sheet cell each, hashed off the face
      var faces = [];
      for (r in row - DAUB_REACH...row + DAUB_REACH)
        for (c in col - DAUB_REACH...col + DAUB_REACH)
          {
            if (!SewerModel.isFloor(model, c, r))
              continue;
            // never a south wall: its face looks north, away from the camera
            for (dir in [ 0, 2, 3 ])
              {
                var dc = (dir == 2 ? -1 : (dir == 3 ? 1 : 0));
                var dr = (dir == 0 ? -1 : (dir == 1 ? 1 : 0));
                if (SewerModel.isFloor(model, c + dc, r + dr))
                  continue;
                var dx = c + 0.5 - col;
                var dz = r + 0.5 - row;
                faces.push({
                  c: c,
                  r: r,
                  dir: dir,
                  d2: dx * dx + dz * dz,
                });
              }
          }
      faces.sort(function(a, b) return (a.d2 < b.d2 ? -1 : (a.d2 > b.d2 ? 1 : 0)));
      var daubs = MeshBufTools.make();
      var used = [];
      for (f in faces)
        {
          if (used.length >= DAUBS)
            break;
          var key = f.c + f.r * 1000;
          if (used.indexOf(key) >= 0)
            continue;
          used.push(key);
          var x0 = f.c * CELL - half;
          var z0 = f.r * CELL - half;
          var size = Math.min(CELL - 2 * SewerStyle.DECAL_MARGIN,
            SewerGeom.faceH(x0, x0 + CELL, z0, z0 + CELL, f.dir));
          var k = SewerModel.mix(f.c * 92821 ^ f.r * 68917 ^ f.dir * 40503) % 4;
          var du = (k % 2) * 0.5;
          var dv = (k < 2 ? 0.5 : 0.0);
          @:privateAccess SewerDetail.face(daubs, f.dir, x0, x0 + CELL, z0, z0 + CELL, 0.0, size / 2 + 0.2,
            size, SewerStyle.DECAL_EPS * 1.5);
          // face() maps the whole 0..1 square: pull this quad's four uvs into its cell
          var uv = daubs.uv;
          for (i in uv.length - 8...uv.length)
            uv[i] = (i % 2 == 0 ? du : dv) + uv[i] * 0.5;
        }
      add(daubs, decalMaterial('textures/decals/rival-daubs.png', THREE.FrontSide));

      // the candles: a cluster of three on each diagonal off the altar that lands on open floor, one
      // instanced stub mesh, and the tallest of each cluster burning
      var wax = Textures.loadTexture('textures/cult/rival-candle-wax.png', 'wall');
      var spots = [];
      var lit = [];
      for (q in 0...4)
        {
          var ox = (q % 2 == 0 ? -1 : 1) * CLUSTER_OFF * CELL;
          var oz = (q < 2 ? -1 : 1) * CLUSTER_OFF * CELL;
          var c = Math.floor((cx + ox + half) / CELL);
          var r = Math.floor((cz + oz + half) / CELL);
          if (!SewerModel.isFloor(model, c, r))
            continue;
          for (i in 0...3)
            {
              var h = CANDLE_H * (1.0 - 0.25 * i);
              var a = q * 1.7 + i * 2.1;
              var px = cx + ox + Math.cos(a) * 0.3 * i;
              var pz = cz + oz + Math.sin(a) * 0.3 * i;
              spots.push({
                x: px,
                z: pz,
                h: h,
              });
              if (i == 0)
                lit.push({
                  x: px,
                  y: h,
                  z: pz,
                  phase: q * 1.3,
                });
            }
        }
      if (spots.length == 0)
        return;
      stub = new InstancedMesh(new CylinderGeometry(CANDLE_R, CANDLE_R * 1.15, 1, 8),
        VisionMask.patch(new MeshLambertMaterial({ map: wax })), spots.length);
      var mtx = new Matrix4();
      for (i in 0...spots.length)
        {
          var sp = spots[i];
          mtx.makeScale(1, sp.h, 1);
          mtx.setPosition(sp.x, sp.h / 2, sp.z);
          stub.setMatrixAt(i, mtx);
        }
      scene.add(stub);
      if (burning)
        flames = LabFlames.build(scene, lit, FLAME_TIP, FLAME_HOT);

      // the Cultus Ferri's column of teal light over its standing altar
      if (burning &&
          SIGIL_CELLS[sigil] == 'cultusFerri')
        {
          column = columnMesh();
          column.position.set(cx, 0, cz);
          scene.add(column);
        }

      // the Pharaonic Slumber's eyes round its standing altar
      if (burning &&
          SIGIL_CELLS[sigil] == 'pharaonicSlumber')
        {
          eyes = eyesMesh();
          eyeX = cx;
          eyeZ = cz;
          scene.add(eyes);
        }
    }

// the eyes: one quad per instance, frontal and leaned back like the actor sprites, drawn by a shader
// off its state (lids open 0..1, where it looks, its own alpha) and its yellow-green hue
  static function eyesMesh():InstancedMesh
    {
      var geo = new PlaneGeometry(1, 0.5);
      geo.setAttribute('eyeState', new InstancedBufferAttribute(new js.lib.Float32Array((EYES + 1) * 4), 4)
        .setUsage(untyped THREE.DynamicDrawUsage));
      geo.setAttribute('eyeHue', new InstancedBufferAttribute(new js.lib.Float32Array(EYES + 1), 1)
        .setUsage(untyped THREE.DynamicDrawUsage));
      var mesh = new InstancedMesh(geo, new ShaderMaterial({
        transparent: true,
        depthWrite: false,
        side: THREE.DoubleSide,
        vertexShader: '
attribute vec4 eyeState;
attribute float eyeHue;
varying vec2 vUv;
varying vec4 vState;
varying float vHue;
void main() {
  vUv = uv;
  vState = eyeState;
  vHue = eyeHue;
  gl_Position = projectionMatrix * modelViewMatrix * instanceMatrix * vec4(position, 1.0);
}',
        fragmentShader: '
varying vec2 vUv;
varying vec4 vState;
varying float vHue;
void main() {
  // the quad is 2:1: x -1..1, y -0.5..0.5
  vec2 p = (vUv - 0.5) * vec2(2.0, 1.0);
  float open = vState.x;
  vec3 col = mix(vec3(1.0, 0.85, 0.2), vec3(0.35, 1.0, 0.3), vHue);
  // the lids: two arcs meeting at the corners, parted by `open`
  float arc = 0.24 * (1.0 - p.x * p.x);
  float d = min(arc * open - p.y, p.y + arc * open * 0.85);
  float inside = smoothstep(0.0, 0.02, d);
  float rim = smoothstep(0.035, 0.0, abs(d)) * step(abs(p.x), 1.0);
  // the iris where it looks, and its slit pupil
  vec2 ip = p - vec2(vState.y * 0.35, vState.z * 0.05);
  float iris = smoothstep(0.2, 0.16, length(ip));
  float pupil = smoothstep(0.05, 0.03, abs(ip.x) / max(0.01, 1.0 - abs(ip.y) * 3.0));
  vec3 c = col * 0.06;
  c = mix(c, col * 2.2, iris);
  c = mix(c, vec3(0.02, 0.03, 0.0), iris * pupil);
  float a = inside;
  // the glowing lid line and a soft halo round the eye
  c = mix(c, col * 1.6, rim * (1.0 - inside * 0.5));
  a = max(a, rim);
  float halo = exp(-max(0.0, length(p * vec2(1.0, 3.0)) - 0.5) * 6.0) * 0.3 * (0.3 + 0.7 * open);
  a = max(a, halo * (1.0 - inside));
  c = mix(col * 1.2, c, max(inside, rim));
  gl_FragColor = vec4(c, a * vState.w);
}',
      }), EYES + 1);
      untyped mesh.renderOrder = render.particles.Sprites.ORD_ACTOR + 1;
      untyped mesh.frustumCulled = false;
      return mesh;
    }

// a hash of (a, b) in 0..1
  static inline function hash(a:Float, b:Float):Float
    {
      var v = Math.sin(a * 127.1 + b * 311.7) * 43758.5453;
      return v - Math.floor(v);
    }

// pose every eye: a floating one opens somewhere new round the altar each cycle, looks round in three
// glances and closes; the spire eye opens while the altar has a foe in its sight (its eyeTargetID)
  function tickEyes(step:Float):Void
    {
      var st:InstancedBufferAttribute = untyped eyes.geometry.attributes.eyeState;
      var hue:InstancedBufferAttribute = untyped eyes.geometry.attributes.eyeHue;
      var q = new Quaternion().setFromEuler(new Euler(-render.particles.Sprites.TILT, 0, 0));
      var m = new Matrix4();
      for (i in 0...EYES)
        {
          var len = EYE_CYCLE * (1 + 0.5 * hash(i, 0.5));
          var v = clock / len + hash(i, 1.5);
          var n = Math.floor(v);
          var u = v - n;
          var open = (u < 0.1 ? smooth(u / 0.1) : (u < 0.7 ? 1.0 : (u < 0.8 ? 1 - smooth((u - 0.7) / 0.1) : 0.0)));
          // three glances, each easing over the first third of its slot
          var g = Math.floor(Math.max(0.0, Math.min(2.0, (u - 0.1) / 0.2)));
          var gu = smooth(Math.min(1.0, ((u - 0.1) / 0.2 - g) * 3));
          var lx = hash(i * 7 + n, g) * 2 - 1;
          var ly = hash(i * 7 + n, g + 3) * 2 - 1;
          var px = (g == 0 ? 0.0 : hash(i * 7 + n, g - 1) * 2 - 1);
          var py = (g == 0 ? 0.0 : hash(i * 7 + n, g + 2) * 2 - 1);
          st.array[i * 4] = open;
          st.array[i * 4 + 1] = px + (lx - px) * gu;
          st.array[i * 4 + 2] = py + (ly - py) * gu;
          st.array[i * 4 + 3] = EYE_ALPHA * (u < 0.03 ? u / 0.03 : (u > 0.82 ? Math.max(0.0, 1 - (u - 0.82) / 0.04) : 1.0));
          hue.array[i] = 0.5 + 0.5 * Math.sin(clock * EYE_HUE_RATE + i * 1.7);
          // each cycle a new orbit round the altar: its radius, height, lap speed and way round, and a tilt
          // of up to 20 degrees about a random level axis; it starts in its own sector so the eyes spread
          var r = EYE_R_LO + (EYE_R_HI - EYE_R_LO) * hash(i, n + 0.75);
          var spin = EYE_SPIN * (0.6 + 0.8 * hash(i + 3, n)) * (hash(i + 4, n) < 0.5 ? -1 : 1);
          var a = Math.PI * 2 * (i + 0.2 + 0.6 * hash(i, n + 0.25)) / EYES + clock * spin;
          var tilt = EYE_ORBIT_TILT * (hash(i + 6, n) * 2 - 1);
          var az = Math.PI * 2 * hash(i + 7, n);
          var ca = Math.cos(az);
          var sa = Math.sin(az);
          var ox = Math.cos(a) * r;
          var oz = Math.sin(a) * r;
          // the level circle turned by `tilt` about the axis (ca, 0, sa)
          var d = ox * ca + oz * sa;
          var x = d * ca + (ox - d * ca) * Math.cos(tilt);
          var z = d * sa + (oz - d * sa) * Math.cos(tilt);
          var y = (sa * ox - ca * oz) * Math.sin(tilt) +
            EYE_Y_LO + (EYE_Y_HI - EYE_Y_LO) * hash(i + 11, n);
          var w = EYE_W * (0.8 + 0.4 * hash(i + 5, n));
          m.compose(new Vector3(eyeX + x, y, eyeZ + z), q, new Vector3(w * EYE_ASPECT, w, 1));
          eyes.setMatrixAt(i, m);
        }
      // the spire eye: opens fast on a foe, closes slowly after its ray
      var want = (altar != null && altar.eyeTargetID >= 0 ? 1.0 : 0.0);
      spireOpen += (want - spireOpen) * Math.min(1.0, step * (want > spireOpen ? 0.6 : 0.2));
      st.array[EYES * 4] = spireOpen;
      st.array[EYES * 4 + 1] = 0.3 * Math.sin(clock * 0.15);
      st.array[EYES * 4 + 2] = 0.0;
      st.array[EYES * 4 + 3] = Math.min(1.0, spireOpen * 5);
      hue.array[EYES] = 0.35;
      m.compose(new Vector3(eyeX, SLUMBER_H * render.particles.OrganFx3D.EYE_Y,
        eyeZ + render.particles.OrganFx3D.EYE_OUT * CELL), q, new Vector3(SPIRE_EYE_W * EYE_ASPECT, SPIRE_EYE_W, 1));
      eyes.setMatrixAt(EYES, m);
      eyes.instanceMatrix.needsUpdate = true;
      st.needsUpdate = true;
      hue.needsUpdate = true;
    }

// an ease in and out, 0..1
  static inline function smooth(u:Float):Float
    {
      return u * u * (3 - 2 * u);
    }

// the column's alpha: brightest at the floor, gone at the top (alphaMap reads red, so grey = alpha)
  static function columnFade():Texture
    {
      var cv = Browser.document.createCanvasElement();
      cv.width = 4;
      cv.height = 64;
      var ctx = cv.getContext2d();
      // canvas top = cylinder top (v 1)
      var g = ctx.createLinearGradient(0, 0, 0, 64);
      g.addColorStop(0.0, 'rgb(0,0,0)');
      g.addColorStop(0.7, 'rgb(110,110,110)');
      g.addColorStop(1.0, 'rgb(255,255,255)');
      ctx.fillStyle = cast g;
      ctx.fillRect(0, 0, 4, 64);
      var tex = new CanvasTexture(cv);
      tex.colorSpace = THREE.NoColorSpace;
      return tex;
    }

// a transparent open cylinder of teal light, brightest at the floor and fading out at the top
  static function columnMesh():Mesh
    {
      if (columnTex == null)
        columnTex = columnFade();
      var geo = new CylinderGeometry(COLUMN_R, COLUMN_R, COLUMN_H, 32, 1, true);
      geo.translate(0, COLUMN_H / 2, 0);
      var mesh = new Mesh(geo, new MeshBasicMaterial({
        color: 0x3ad6c4,
        transparent: true,
        opacity: COLUMN_A,
        depthWrite: false,
        side: THREE.DoubleSide,
        forceSinglePass: true,
        blending: untyped THREE.AdditiveBlending,
        alphaMap: columnTex,
      }));
      // after the actors, as render.LightCone does, so what stands in the light takes its tint
      untyped mesh.renderOrder = render.particles.Sprites.ORD_ACTOR + 1;
      return mesh;
    }

// breathe the candle flames and the light column, and pose the eyes
  public function tick(dtMs:Float):Void
    {
      if (flames != null)
        LabFlames.tick(flames, dtMs);
      var step = dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
      clock += step;
      if (column != null)
        {
          var mat:MeshBasicMaterial = cast column.material;
          mat.opacity = COLUMN_A * (1 + COLUMN_BEAT * Math.sin(clock * COLUMN_RATE));
        }
      if (eyes != null)
        tickEyes(step);
    }

// compile the lair's programs in a warm scene: a sigil, a daub and a candle with its flame at the origin
  public static function warm(scene:Scene):Void
    {
      var d = new RivalLairDetail(scene, null, SewerModel.demo());
      var b = MeshBufTools.make();
      MeshBufTools.quad(b, [ 0.0, 0.0, 0.0 ], [ 1.0, 0.0, 0.0 ], [ 1.0, 0.0, -1.0 ], [ 0.0, 0.0, -1.0 ],
        [ 0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0 ]);
      d.add(b, decalMaterial('textures/decals/rival-sigils.png', THREE.DoubleSide));
      var c = MeshBufTools.make();
      MeshBufTools.quad(c, [ 0.0, 0.0, 0.0 ], [ 1.0, 0.0, 0.0 ], [ 1.0, 1.0, 0.0 ], [ 0.0, 1.0, 0.0 ],
        [ 0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0 ]);
      d.add(c, decalMaterial('textures/decals/rival-daubs.png', THREE.FrontSide));
      var stub = new InstancedMesh(new CylinderGeometry(CANDLE_R, CANDLE_R, 1, 8),
        VisionMask.patch(new MeshLambertMaterial({ map: Textures.loadTexture('textures/cult/rival-candle-wax.png', 'wall') })), 1);
      stub.setMatrixAt(0, new Matrix4());
      scene.add(stub);
      LabFlames.tick(LabFlames.build(scene, [{
        x: 0.0,
        y: 0.0,
        z: 0.0,
        phase: 0.0,
      }], FLAME_TIP, FLAME_HOT), 0.0);
      scene.add(columnMesh());
      scene.add(eyesMesh());
    }

// a cut-out decal over one sheet, proud of the surface it lies on (the SewerDetail wall decals' set-up)
  static function decalMaterial(path:String, side:Dynamic):Dynamic
    {
      return VisionMask.patch(new MeshLambertMaterial({
        map: Textures.loadTexture(path, 'wall'),
        transparent: true,
        alphaTest: 0.35,
        depthWrite: false,
        side: side,
        polygonOffset: true,
        polygonOffsetFactor: -3,
        polygonOffsetUnits: -3,
      }));
    }

// one merged mesh off a quad buffer
  function add(b:MeshBuf, mat:Dynamic):Void
    {
      if (b.idx.length == 0)
        return;
      var geo = new BufferGeometry();
      geo.setAttribute('position', new Float32BufferAttribute(b.pos, 3));
      geo.setAttribute('uv', new Float32BufferAttribute(b.uv, 2));
      geo.setIndex(b.idx);
      geo.computeVertexNormals();
      var mesh = new Mesh(geo, mat);
      mesh.receiveShadow = true;
      scene.add(mesh);
      meshes.push(mesh);
    }

// takes the lair out of the scene
  function clear():Void
    {
      for (m in meshes)
        {
          scene.remove(m);
          m.geometry.dispose();
        }
      meshes = [];
      if (stub != null)
        {
          scene.remove(stub);
          stub.geometry.dispose();
        }
      stub = null;
      if (flames != null)
        for (q in flames.quads)
          scene.remove(q);
      flames = null;
      if (column != null)
        {
          scene.remove(column);
          column.geometry.dispose();
        }
      column = null;
      if (eyes != null)
        {
          scene.remove(eyes);
          eyes.geometry.dispose();
        }
      eyes = null;
      altar = null;
      spireOpen = 0.0;
    }
}
