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
  static var SIGIL_CELLS = [ 'cultusFerri', 'manipulators', 'pharaonicSlumber', 'bloodedMask' ];

  var scene:Scene;
  var game:Game;
  var model:Sewer;
  var meshes:Array<Mesh> = [];
  var stub:InstancedMesh = null;         // the candle stubs, one instanced draw
  var flames:LabFlameSet = null;
  static var columnTex:Texture = null;   // the column's vertical fade, built once
  var column:Mesh = null;                // the Cultus Ferri's light column, null for the other haereses
  var clock = 0.0;                       // in BASE_MS units, for the column's breath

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
              draw(altar.x + 1, altar.y + 1, SIGIL_CELLS.indexOf(altar.rivalInfoID), !altar.destroyed);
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

// breathe the candle flames and the light column
  public function tick(dtMs:Float):Void
    {
      if (flames != null)
        LabFlames.tick(flames, dtMs);
      if (column != null)
        {
          clock += dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
          var mat:MeshBasicMaterial = cast column.material;
          mat.opacity = COLUMN_A * (1 + COLUMN_BEAT * Math.sin(clock * COLUMN_RATE));
        }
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
    }
}
