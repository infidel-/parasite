package render.world;

import three.Three;
import render.RenderConfig;
import render.world.ObjModels.ObjModel;
import render.world.ObjModels.PropKey;
import render.world.ObjModels.PropShine;
import render.world.PropShader.ShaderPatch;

// the grown props' SURFACE GLOW, folded into the material they already draw with. two terms, both
// pure fragment shader, both driven by one shared clock:
//   MASK   — the prop's OWN baked albedo, keyed on a channel RATIO the row picks (PropKey), so only
//            the part of the prop that is supposed to luminesce does. keying on colour rather than on
//            a painted map is not a shortcut: a TRELLIS atlas is a shattered mosaic of tiny charts, so
//            nothing here can be authored in uv space, and a hand-painted emissive map is invalidated
//            the moment the mesh is regenerated (new uvs, so it lights random patches — see
//            docs/3d-changes.md).
//   MOTES  — a few loci travelling a slow helix through the prop's own bounding box. each lights the
//            surface NEAREST to it, so what reads is a speck sliding over the mineral, round the back
//            and up again. this is the term that moves.
//
// the two tunings shipped so far are near opposite ends of what it can do, and both are on one row
// each in ObjModels: the biomineral's are 8 hard specks that clip and bloom on a hard-edged mask, the
// preservator's are 3 huge blobs on a deliberately soft one, which reads as light inside a shell
// rather than as anything sitting on it.
//
// a third term rides on top of both: a slow BREATH over the whole glow (`pulse` / `pulseRate`). its
// value is not the wobble, it is WHERE the wobble sits — the preservator's is fitted so a mote peak
// clears BLOOM_THRESHOLD at the top of the cycle and misses it at the bottom, so the halo itself
// appears and goes. A brightness change that never crosses the threshold is only a shade, which is
// what the preservator's first pass shipped as and why nobody could find it.
//
// a THIRD term was tried and removed: object space quantised into cells, each swelling on a beat of
// its own, as a low shimmer so the crystal was not dead between motes. It read as flat rectangular
// patches — a cube lattice has no relation to where the mesh's own facets actually are, and at any
// amplitude that showed at all, the lattice showed with it.
//
// a SECOND, independent effect rides in this same patch: the `eyes` column. It does not glow — it
// REPAINTS diffuseColor inside a table of measured discs, replacing whatever eyes the generator baked
// with a sclera, an iris and a pupil that drift. It lives here rather than in a module of its own
// because everything it needs already exists in this one — the local-position varying, the bounding
// box frame, the clock and the per-instance phase — and because a fourth copy of the hook-chaining
// boilerplate below (there are already three: VisionMask, PropShader and this) would add another link
// to a cache key that is walked on every material.
//
// a THIRD independent effect rides here too, the `flesh` column (PropFlesh): a faint lub-dub heartbeat in
// a fleshy organ's dark red crevices and painted veins, keyed off its own albedo and travelling out from
// a core. the only term in this file that taps a texture of its own (the base map again, at a mip bias).
//
// like render.world.PropShader it costs NO draw call, NO pass and NO geometry: the props stay the same
// instanced batches drawing the same materials, and everything here is arithmetic in a fragment shader
// that was already running. the halo is the composer's existing bloom pass catching an HDR tint — the
// recipe every glowing thing in this game uses.
//
// WHICH props glow is the `shine` column of render.world.ObjModels.MODELS and which have eyes is its
// `eyes` column. The two are independent, either may be null, and a row with both null is simply
// never patched (so it also keeps the shared unpatched program)
class PropGlow
{
  // the clock every patched material references BY IDENTITY, in BASE_MS units — so per-prop rates are
  // plain multipliers and writing .value here reaches every material at once. its own clock rather
  // than render.world.PropShader's on purpose: a module that silently freezes because a DIFFERENT
  // module stopped being ticked is the kind of coupling that is only ever found the hard way
  // public so a material outside these patches can bind the SAME object and beat in step:
  // render.sewer.CultDetail's vessels carry the Cor's pulse out across the floor
  public static var uTime = { value: 0.0 };
  // one flare on every PropShine.flash row's texture: world x, z, the radius round them an instance's
  // origin must fall in, and the amount added to its glow. render.particles.OrganFx3D's FIRE drives it.
  // ponytail: one slot, so two wards firing in the same beat share the later one's flare
  public static var flash = { value: new Vector4() };
  // lub-dub: two gaussian kicks per 2 PI of phase, 1.0 and 0.55 tall, ~0 in between. shared with the
  // cult vessels for the same reason as uTime
  public static inline var BEAT_GLSL =
    'float propFleshBeatAt( float ph )\n' +
    '{\n' +
    '  float f = fract( ph * 0.15915 );\n' +
    '  float a = f - 0.08;\n' +
    '  float b = f - 0.30;\n' +
    '  return exp( - a * a * 60.0 ) + 0.55 * exp( - b * b * 60.0 );\n' +
    '}\n';

// advance the shared clock. call once per frame from the area kind's tick, BEFORE the patches below
  public static function tick(dtMs:Float):Void
    {
      uTime.value += dtMs * RenderConfig.ANIM_SPEED / RenderConfig.BASE_MS;
    }

// a marker hue as a max-normalised vector, in sRGB (gamma 1) or linear (gamma 2.2): the emissive map's
// sample arrives in one or the other (the lamp families' note), so a match tries both
  static function hueVec(hue:Int, gamma:Float):Vector3
    {
      var r = Math.pow(((hue >> 16) & 255) / 255.0, gamma);
      var g = Math.pow(((hue >> 8) & 255) / 255.0, gamma);
      var b = Math.pow((hue & 255) / 255.0, gamma);
      var m = Math.max(r, Math.max(g, b));
      if (m < 1e-5)
        m = 1.0;
      return new Vector3(r / m, g / m, b / m);
    }

// patch a mesh's material, tolerating a mesh that is not there yet and a prop that does not glow.
// every glb-backed prop arrives through a loader callback, so its InstancedMesh is null for the first
// frames — the same reason render.world.PropShader.patchMesh is called per frame rather than at build
  public static function patchMesh(o:Object3D, m:ObjModel):Void
    {
      if ((m.shine == null &&
           m.eyes == null &&
           m.lamps == null &&
           m.tar == null &&
           m.flesh == null &&
           (m.light == null || m.light.skipSelf != true)) ||
          !RenderConfig.PROP_GLOW.enabled)
        return;
      if (o != null &&
          o.material != null &&
          o.geometry != null)
        patch(o.material, o.geometry, m);
    }

// bake the ripple's per-vertex weight into `rippleW`: 1 on the slime, 0 on what lies in it (bones, wire),
// so only the water swirls. the row's key read off the map at each vertex's uv, AVERAGED over every vertex
// sharing a position (a uv seam duplicates them, and two copies moving apart would split the surface),
// then eased over two rings of neighbours so a dark fleck in the slime does not pin it. once per geometry;
// the GHOST and warm-up meshes share it. the key's floor sits a third under the glow's keyLo, so the
// slime's dark crust counts as water while the grey bones (ratio ~1) stay out
  static function rippleWeights(geo:BufferGeometry, mat:Dynamic, s:PropShine):Void
    {
      if (geo.getAttribute('rippleW') != null ||
          mat.map == null)
        return;
      var img = mat.map.image;
      var iw:Int = img.width;
      var ih:Int = img.height;
      var cv = js.Browser.document.createCanvasElement();
      cv.width = iw;
      cv.height = ih;
      var ctx = cv.getContext2d();
      ctx.drawImage(img, 0, 0);
      var px = ctx.getImageData(0, 0, iw, ih).data;
      var pos = geo.getAttribute('position');
      var uv = geo.getAttribute('uv');
      var lo = s.keyLo * 0.7;
      var hi = s.keyLo;
      // one id per distinct position, and the mean key over its duplicates
      var ids = [];
      var byPos = new Map<String, Int>();
      var sum = [];
      var cnt = [];
      for (i in 0...pos.count)
        {
          var k = Math.round(pos.getX(i) * 1e4) + ',' + Math.round(pos.getY(i) * 1e4) + ',' +
            Math.round(pos.getZ(i) * 1e4);
          var id = byPos.get(k);
          if (id == null)
            {
              id = sum.length;
              byPos.set(k, id);
              sum.push(0.0);
              cnt.push(0);
            }
          ids.push(id);
          var tx = Std.int(Math.max(0, Math.min(iw - 1, uv.getX(i) * iw)));
          var ty = Std.int(Math.max(0, Math.min(ih - 1, uv.getY(i) * ih)));
          var o = (ty * iw + tx) * 4;
          var r = Math.pow(px[o] / 255, 2.2);
          var g = Math.pow(px[o + 1] / 255, 2.2);
          var b = Math.pow(px[o + 2] / 255, 2.2);
          var key = switch (s.key)
            {
              case GREEN: g / Math.max(Math.max(r, b), 1e-4);
              case AMBER: g / Math.max(b, 1e-4);
              case ALL: hi;
            };
          var t = Math.max(0, Math.min(1, (key - lo) / (hi - lo)));
          sum[id] += t * t * (3 - 2 * t);
          cnt[id]++;
        }
      var w = [for (j in 0...sum.length) sum[j] / cnt[j]];
      // two easing passes over the triangle edges, in position space
      var idx = geo.index;
      for (pass in 0...2)
        {
          var acc = [for (j in 0...w.length) w[j]];
          var num = [for (j in 0...w.length) 1];
          var f = 0;
          while (f < idx.count)
            {
              for (c in 0...3)
                {
                  var a = ids[idx.getX(f + c)];
                  var bb = ids[idx.getX(f + (c + 1) % 3)];
                  acc[a] += w[bb];
                  num[a]++;
                  acc[bb] += w[a];
                  num[bb]++;
                }
              f += 3;
            }
          w = [for (j in 0...w.length) acc[j] / num[j]];
        }
      var arr = new js.lib.Float32Array(pos.count);
      for (i in 0...pos.count)
        arr[i] = w[ids[i]];
      geo.setAttribute('rippleW', new BufferAttribute(arr, 1));
    }

// fold the glow into one material. `geo` is needed as well as the material because every offset and
// radius here is a FRACTION of the prop's own extent rather than a world number: render.Models
// .instanced scales by HEIGHT alone, so a hand-typed constant stops meaning what it said the moment a
// row's `h` is edited (the lesson SewerProp.margin -> `r` already paid for). render.Models.normalize
// recenters a template by moving root.position and instanced() folds that offset into the instance
// matrix analytically, so raw local coordinates are centred on NOTHING and the box has to be read.
// `mat` is Dynamic at a real boundary and not for convenience: three's materials have no base extern
// here (Standard, Basic and Lambert are three unrelated classes in three.Three) and none of them
// declares onBeforeCompile / customProgramCacheKey / needsUpdate. render.world.PropShader carries the
// same note for the same reason
  public static function patch(mat:Dynamic, geo:BufferGeometry, m:ObjModel):Void
    {
      var s = m.shine;
      var e = m.eyes;
      var l = m.lamps;
      var t = m.tar;
      var f = m.flesh;
      // the mark lives on the HOOK and not in userData: Material.clone() copies userData but NOT
      // onBeforeCompile, so a userData flag would ride onto the GHOST clones render.Models makes from
      // a patched template and lock them out of the patch they never received
      if (mat.onBeforeCompile != null &&
          mat.onBeforeCompile.propGlow == true)
        return;
      // totalEmissiveRadiance only exists in a LIT material's fragment shader. the tactical outline
      // hull is a MeshBasicMaterial and has none — and must not glow anyway, it is a UI marker.
      // LAMBERT IS LIT TOO, and has every anchor this patch reads: it used to be Standard-only, and
      // the day the scenario console and slots went to Lambert (`"roughness": 1` in art/models.json)
      // their lamps went dark with nothing in the frame or the console to say so
      if (mat.isMeshStandardMaterial != true &&
          mat.isMeshLambertMaterial != true)
        return;
      if (geo.boundingBox == null)
        geo.computeBoundingBox();
      var bb = geo.boundingBox;
      var span = bb.max.y - bb.min.y;
      if (span <= 0)
        return;
      var centre = new Vector3((bb.min.x + bb.max.x) * 0.5, bb.min.y, (bb.min.z + bb.max.z) * 0.5);
      var hasS = (s != null);
      var hasE = (e != null);
      var hasL = (l != null && l.list.length > 0);
      // any lamp family that runs a band or sparkles: only then is the motion code emitted
      var hasM = (hasL && Lambda.exists(l.list, function(row) return row.run != null || row.sparkle != null));
      var hasT = (t != null);
      var hasK = (hasT &&
        t.holeHue != null);
      var hasH = (hasT &&
        (t.holes.length > 0 || hasK));
      // the shine's three optional terms: a ripple swirling the pool's vertices like water, emission
      // carried by the albedo (a fake light on the texture), and the shared flare. each is emitted only
      // when asked, so older rows stay byte-identical
      var hasW = (hasS && s.ripple != null);
      if (hasW)
        rippleWeights(geo, mat, s);
      var hasA = (hasS && s.lit == true);
      var hasX = (hasS && s.flash == true);
      var hasO = (m.light != null && m.light.skipSelf == true);
      var hasF = (f != null);
      // the lamp tables, resolved once here. a MARKER hue is normalised by its own max channel and
      // converted to LINEAR first, because that is the space three hands the sampled map back in
      // (an emissive map is declared sRGB and the sampler decodes it) — compare an sRGB constant
      // against a linear sample and every family matches the wrong texels. normalising by the max
      // is what lets the map be MODULATED by the base map at author time: that scales value and
      // leaves hue alone, which is exactly the axis this throws away
      var lampHue = [];
      var lampHueL = [];
      var lampCol = [];
      var lampBeat = [];
      var lampFull = [];
      var lampRun = [];
      var lampDir = [];
      var lampSpark = [];
      if (hasL)
        for (row in l.list)
          {
            lampHue.push(hueVec(row.hue, 1.0));
            lampHueL.push(hueVec(row.hue, 2.2));
            lampCol.push(new Color(row.color).multiplyScalar(row.glow));
            lampBeat.push(new Vector4(row.base, row.pulse, row.pulseRate, row.phase));
            // absent is hue-only: a floor this low puts every texel past the 0.004 gate at 1
            lampFull.push(row.full != null ? row.full : 1e-4);
            // the motion terms, zeroed where absent: a zero peak adds nothing. the run length and the
            // sparkle cell are floored away from 0 because both divide
            lampRun.push(new Vector4(row.run != null ? row.run : 0.0,
              row.runLen != null ? Math.max(row.runLen, 1e-3) : 1.0,
              row.run != null && row.runPeak != null ? row.runPeak : 0.0, row.runAt != null ? 1.0 : 0.0));
            // a ring's centre rides the axis slot, flagged by the run's w
            var d = (row.runDir != null ? row.runDir : [ 1.0, 0.0, 0.0 ]);
            lampDir.push(row.runAt != null ? new Vector3(row.runAt[0], row.runAt[1], row.runAt[2]) :
              new Vector3(d[0], d[1], d[2]).normalize());
            lampSpark.push(new Vector4(row.sparkleCell != null ? Math.max(row.sparkleCell, 1e-3) : 1.0,
              row.sparklePct != null ? row.sparklePct : 0.0,
              row.sparkle != null ? row.sparkle : 0.0,
              row.sparkleRate != null ? row.sparkleRate : 0.0));
          }
      // the eye tables, resolved to LOCAL units once here rather than per fragment. `eyeC` is centre +
      // radius, `eyeF` the unit direction the eye faces (which is what the near-hemisphere clip and
      // the gaze's tangent projection both need) and `eyeG` the highlight's offset from the centre.
      // all three are constant per prop, so a shader that recomputed them would pay a normalize per
      // eye per fragment for a number that never changes
      var eyeC = [];
      var eyeF = [];
      var eyeG = [];
      if (hasE)
        {
          // the fixed direction the wet highlight sits toward, in local space: up and to the camera's
          // left, where a tunnel's wall fixtures hang. one room has one light, so every eye on the
          // prop catches it in the same place — which is exactly what makes a set of eyes read as wet
          // rather than as a set of stickers
          var gx = -0.5, gy = 1.0, gz = 0.0;
          for (row in e.list)
            {
              var cxw = centre.x + row.x * span;
              var cyw = centre.y + row.y * span;
              var czw = centre.z + row.z * span;
              eyeC.push(new Vector4(cxw, cyw, czw, row.r * span));
              var fx = cxw - (centre.x + e.ax * span);
              var fy = cyw - (centre.y + e.ay * span);
              var fz = czw - (centre.z + e.az * span);
              var fl = Math.sqrt(fx * fx + fy * fy + fz * fz);
              // an eye sitting exactly on the anchor has no outward direction, and normalizing a zero
              // vector is NaN — one NaN texel goes through the bloom downsample and blacks out the
              // WHOLE frame. it cannot happen with the anchor authored behind the body (see PropEyes),
              // and this is here so that a mis-authored row is a wrong-facing eye and not a dead frame
              if (fl < 1e-5)
                {
                  fx = 0;
                  fy = 0;
                  fz = 1;
                  fl = 1;
                }
              eyeF.push(new Vector3(fx / fl, fy / fl, fz / fl));
              // the highlight direction projected onto THIS eye's tangent plane, then scaled to the
              // authored offset. same Gram-Schmidt the gaze uses, and it degrades to a centred glint
              // if the light happens to lie along the eye's own axis
              var d = (gx * fx + gy * fy + gz * fz) / fl;
              var px = gx - fx / fl * d;
              var py = gy - fy / fl * d;
              var pz = gz - fz / fl * d;
              var pl = Math.sqrt(px * px + py * py + pz * pz);
              var k = pl < 1e-5 ? 0.0 : e.glintOff * row.r * span / pl;
              eyeG.push(new Vector3(px * k, py * k, pz * k));
            }
        }
      var u = {
        centre: { value: centre },
        span: { value: span },
        // HDR: past 1 is what carries the mote peaks over the bloom threshold, the recipe
        // render.TacticalGrid and render.PathLine use. green is the CHEAPEST channel to bloom with —
        // linear luminance weighs it 0.7152 against blue's 0.0722, the trap the cool wall fixtures hit
        color: { value: hasS ? new Color(s.color).multiplyScalar(s.glow) : new Color(0) },
        keyLo: { value: hasS ? s.keyLo : 0.0 },
        keyHi: { value: hasS ? s.keyHi : 1.0 },
        base: { value: hasS ? s.base : 0.0 },
        mote: { value: hasS ? s.mote : 0.0 },
        moteR: { value: hasS ? s.moteR : 1.0 },
        r: { value: hasS ? s.r : 0.0 },
        rTop: { value: hasS ? s.rTop : 1.0 },
        yLo: { value: hasS ? s.yLo : 0.0 },
        rise: { value: hasS ? s.rise : 0.0 },
        spin: { value: hasS ? s.spin : 0.0 },
        front: { value: hasS ? s.front : 0.0 },
        pulse: { value: hasS ? s.pulse : 0.0 },
        pulseRate: { value: hasS ? s.pulseRate : 0.0 },
        ripple: { value: hasW ? new Vector4(s.ripple, s.rippleCell, s.rippleRate, s.rippleRim) : new Vector4() },
        eyeC: { value: eyeC },
        eyeF: { value: eyeF },
        eyeG: { value: eyeG },
        eyeIris: { value: hasE ? e.iris : 0.0 },
        eyePupil: { value: hasE ? e.pupil : 0.0 },
        eyeGaze: { value: hasE ? e.gaze : 0.0 },
        eyeGazeRate: { value: hasE ? e.gazeRate : 0.0 },
        // clamped away from 0 because it is a smoothstep WIDTH: a zero-width one is a divide by zero
        // and every fragment of the prop comes back NaN
        eyeSnap: { value: hasE ? Math.max(e.gazeSnap, 1e-3) : 1.0 },
        eyeSclera: { value: hasE ? new Color(e.sclera) : new Color(0) },
        eyeIrisCol: { value: hasE ? new Color(e.irisColor) : new Color(0) },
        eyePupilCol: { value: hasE ? new Color(e.pupilColor) : new Color(0) },
        eyeLid: { value: hasE ? new Color(e.lid) : new Color(0) },
        eyeBlinkRate: { value: hasE ? e.blinkRate : 0.0 },
        // clamped away from 0 because it is a smoothstep WIDTH below, and a zero-width one is a
        // divide by zero rather than a hard edge
        eyeBlinkDuty: { value: hasE ? Math.max(e.blinkDuty, 1e-3) : 1.0 },
        eyeGlint: { value: hasE ? e.glint : 0.0 },
        eyeGlintR: { value: hasE ? e.glintR : 1.0 },
        lampHue: { value: lampHue },
        lampHueL: { value: lampHueL },
        lampCol: { value: lampCol },
        lampBeat: { value: lampBeat },
        lampFull: { value: lampFull },
        lampRun: { value: lampRun },
        lampDir: { value: lampDir },
        lampSpark: { value: lampSpark },
        // clamped away from 0 because it is a smoothstep WIDTH, like the two eye terms above
        lampTol: { value: hasL ? Math.max(l.tol, 1e-3) : 1.0 },
        // the tar's BOX frame (PropHole), floored away from 0 because it divides: a flat floor piece
        // is nearly zero tall, and a sheet nearly zero deep
        tarMin: { value: new Vector3(bb.min.x, bb.min.y, bb.min.z) },
        tarSize: { value: new Vector3(Math.max(bb.max.x - bb.min.x, 1e-4), span,
          Math.max(bb.max.z - bb.min.z, 1e-4)) },
        tarDark: { value: hasT ? t.dark : 0.0 },
        tarFlat: { value: hasT && t.flat ? 1.0 : 0.0 },
        tarPool: { value: hasT ? [ for (h in t.pools) new Vector4(h.u, h.v, h.ru, h.rv) ] : [] },
        tarHole: { value: hasT ? [ for (h in t.holes) new Vector4(h.u, h.v, h.ru, h.rv) ] : [] },
        tarFilm: { value: hasT ? t.film : 0.0 },
        tarGlint: { value: hasT ? t.glint : 0.0 },
        tarCell: { value: hasT ? t.cell : 1.0 },
        tarStars: { value: hasT ? t.stars : 0.0 },
        tarOoze: { value: hasT ? t.ooze : 0.0 },
        tarFlow: { value: hasT ? t.flow : 0.0 },
        tarHoleHue: { value: hasK ? hueVec(t.holeHue, 1.0) : new Vector3() },
        tarHoleHueL: { value: hasK ? hueVec(t.holeHue, 2.2) : new Vector3() },
        // the own light's height for PropLight.skipSelf, PropLights' own rule
        ownY: { value: hasO ? (m.light.y != null ? m.light.y : RenderConfig.PROP_LIGHT.yMul) : 0.0 },
        // black blood's own clock and odds, so the floor's splats and the portal's tar are one stuff
        tarCycle: { value: RenderConfig.BLOOD.blackCycleMult },
        tarGlintMult: { value: RenderConfig.BLOOD.blackGlintMult },
        tarGlintPct: { value: RenderConfig.BLOOD.blackGlintPct / 100 },
        // and its star's size: Blood.drawStar's quad, whose four rays reach 0.45 of it
        tarStarR: { value: RenderConfig.BLOOD.blackStarScale * render.particles.Sprites.SIZE * 0.45 },
        fleshColor: { value: hasF ? new Color(f.color) : new Color(0) },
        // rate, wave (authored in cycles, converted to radians here, as PropShader's cWave is), base,
        // glow
        fleshBeat: { value: hasF ? new Vector4(f.rate, f.wave * 6.2832, f.base, f.glow) : new Vector4() },
        fleshKey: { value: hasF ? new Vector4(f.lumLo, f.lumHi, f.redLo, f.redHi) : new Vector4() },
        fleshVein: { value: hasF ? new Vector3(f.veinLo, f.veinHi, f.veinMip) : new Vector3() },
        // the core in LOCAL units, off the box for the reason everything here is
        fleshCore: { value: hasF ?
          new Vector3(centre.x, centre.y + f.coreY * span, centre.z + f.coreZ * span) : new Vector3() },
      };
      var decl =
        'uniform float propGlowTime;\n' +
        'uniform vec3 propGlowCentre;\n' +
        'uniform float propGlowSpan;\n' +
        (hasS ?
          'uniform vec3 propGlowColor;\n' +
          'uniform float propGlowKeyLo;\n' +
          'uniform float propGlowKeyHi;\n' +
          'uniform float propGlowBase;\n' +
          'uniform float propGlowMote;\n' +
          'uniform float propGlowMoteR;\n' +
          'uniform float propGlowR;\n' +
          'uniform float propGlowRTop;\n' +
          'uniform float propGlowYLo;\n' +
          'uniform float propGlowRise;\n' +
          'uniform float propGlowSpin;\n' +
          'uniform float propGlowFront;\n' +
          'uniform float propGlowPulse;\n' +
          'uniform float propGlowPulseRate;\n' +
          (hasX ? 'varying float vGlowFl;\n' : '') : '') +
        (hasE ?
          // the eye table. sized by a LITERAL because GLSL wants a constant array bound, which is why
          // the count is in the program cache key below
          'uniform vec4 propEyeC[ ' + e.list.length + ' ];\n' +
          'uniform vec3 propEyeF[ ' + e.list.length + ' ];\n' +
          'uniform vec3 propEyeG[ ' + e.list.length + ' ];\n' +
          'uniform float propEyeIris;\n' +
          'uniform float propEyePupil;\n' +
          'uniform float propEyeGaze;\n' +
          'uniform float propEyeGazeRate;\n' +
          'uniform float propEyeSnap;\n' +
          'uniform vec3 propEyeSclera;\n' +
          'uniform vec3 propEyeIrisCol;\n' +
          'uniform vec3 propEyePupilCol;\n' +
          'uniform vec3 propEyeLid;\n' +
          'uniform float propEyeBlinkRate;\n' +
          'uniform float propEyeBlinkDuty;\n' +
          'uniform float propEyeGlint;\n' +
          'uniform float propEyeGlintR;\n' : '') +
        (hasL ?
          'uniform vec3 propLampHue[ ' + l.list.length + ' ];\n' +
          'uniform vec3 propLampHueL[ ' + l.list.length + ' ];\n' +
          'uniform vec3 propLampCol[ ' + l.list.length + ' ];\n' +
          'uniform vec4 propLampBeat[ ' + l.list.length + ' ];\n' +
          'uniform float propLampFull[ ' + l.list.length + ' ];\n' +
          'uniform float propLampTol;\n' +
          (hasM ?
            'uniform vec4 propLampRun[ ' + l.list.length + ' ];\n' +
            'uniform vec3 propLampDir[ ' + l.list.length + ' ];\n' +
            'uniform vec4 propLampSpark[ ' + l.list.length + ' ];\n' : '') : '') +
        (hasT ?
          'uniform vec3 propTarMin;\n' +
          'uniform vec3 propTarSize;\n' +
          'uniform float propTarDark;\n' +
          'uniform float propTarFlat;\n' +
          // a zero-length uniform array does not compile, so an empty table declares nothing
          (t.pools.length > 0 ? 'uniform vec4 propTarPool[ ' + t.pools.length + ' ];\n' : '') +
          (t.holes.length > 0 ? 'uniform vec4 propTarHole[ ' + t.holes.length + ' ];\n' : '') +
          'uniform float propTarFilm;\n' +
          'uniform float propTarGlint;\n' +
          'uniform float propTarCell;\n' +
          'uniform float propTarStars;\n' +
          'uniform float propTarCycle;\n' +
          'uniform float propTarGlintMult;\n' +
          'uniform float propTarGlintPct;\n' +
          'uniform float propTarStarR;\n' +
          'uniform float propTarOoze;\n' +
          'uniform float propTarFlow;\n' +
          (hasK ? 'uniform vec3 propTarHoleHue;\nuniform vec3 propTarHoleHueL;\n' : '') +
          'varying vec3 vTarO;\n' +
          'varying vec3 vTarV;\n' : '') +
        (hasO ?
          'varying vec3 vOwnC;\n' +
          'varying float vOwnR;\n' : '') +
        (hasF ?
          'uniform vec3 propFleshColor;\n' +
          'uniform vec4 propFleshBeat;\n' +
          'uniform vec4 propFleshKey;\n' +
          'uniform vec3 propFleshVein;\n' +
          'uniform vec3 propFleshCore;\n' +
          BEAT_GLSL : '') +
        'varying vec3 vGlowPos;\n' +
        'varying float vGlowPh;\n' + // ALREADY hashed to 0..1 by the vertex half — see the note there
        'varying float vGlowCam;\n' + // camera azimuth in the INSTANCE's own local frame
        // the standard fract(sin(x) * k) hash, the one render.actors.PropFX rolls its fireflies off.
        // deterministic, so a mote's own speed and start point are the same on every frame and after
        // every reload with nothing stored anywhere. it amplifies its input's error by 43758, so
        // NOTHING with a large magnitude may reach it — that is what vGlowPh's bound is for
        'float propGlowHash( float n )\n' +
        '{\n' +
        '  return fract( sin( n ) * 43758.5453 );\n' +
        '}\n' +
        (hasE ?
          // where eye `e` is looking during fixation `n` — a direction, not yet projected onto that
          // eye's own tangent plane. components are -1..1 rather than a unit vector on purpose: the
          // MAGNITUDE varies too, so an eye sometimes settles near centre and sometimes hard to one
          // side, which is what stops eight of them reading as a mechanism
          'vec3 propEyeDir( float n, float e )\n' +
          '{\n' +
          '  return vec3( propGlowHash( n * 1.7 + e * 13.1 ) * 2.0 - 1.0,\n' +
          '               propGlowHash( n * 3.3 + e * 7.7 + 5.1 ) * 2.0 - 1.0,\n' +
          '               propGlowHash( n * 5.9 + e * 3.3 + 11.7 ) * 2.0 - 1.0 );\n' +
          '}\n' : '') +
        (hasT ?
          // smooth value noise for the ooze, off the same hash. the lattice is wrapped at 64 so a hash
          // input never grows with the clock the ooze scrolls on
          'float propTarNoise( vec2 p )\n' +
          '{\n' +
          '  vec2 i = floor( p );\n' +
          '  vec2 f = fract( p );\n' +
          '  f = f * f * ( 3.0 - 2.0 * f );\n' +
          '  vec2 a = mod( i, 64.0 );\n' +
          '  vec2 b = mod( i + 1.0, 64.0 );\n' +
          '  return mix( mix( propGlowHash( a.x * 12.9898 + a.y * 78.233 ),\n' +
          '                   propGlowHash( b.x * 12.9898 + a.y * 78.233 ), f.x ),\n' +
          '              mix( propGlowHash( a.x * 12.9898 + b.y * 78.233 ),\n' +
          '                   propGlowHash( b.x * 12.9898 + b.y * 78.233 ), f.x ), f.y );\n' +
          '}\n' : '');
      // the glow field is keyed on LOCAL position, never on the map uv: the atlas is a mosaic of tiny
      // charts, so a mote walking uv space would teleport across the model. `position` and not
      // `transformed`, so a prop that also sways keeps its motes glued to the material rather than
      // swimming with the geometry.
      // the per-instance phase is read off the instance TRANSLATION and never off gl_InstanceID:
      // render.Models.cull repacks the surviving instances into the front of the buffer every frame,
      // so a given prop's index changes as the camera moves and an index-keyed phase would jitter.
      //
      // it is HASHED HERE, in the vertex shader, and handed over already reduced to 0..1 — which is
      // not tidiness, it is the whole reason this reads as a glow and not as static. a varying is
      // interpolated at ~24-bit precision, so one carrying raw world coordinates (~50 here) arrives
      // with ~3e-6 of per-fragment error; feed that to fract( sin( n ) * 43758.5453 ) downstream and
      // the hash multiplies the error by 43758, i.e. ~13% of random jitter on EVERY PIXEL. Bounded
      // to 0..1 the same error is ~3e-8 and the amplified jitter is ~1e-3. Measured as dense green
      // speckle over the whole prop, and misdiagnosed twice as the mask band and as the art's grain
      //
// vGlowCam is where the CAMERA is, as an azimuth in this instance's own local frame — the anchor the
// motes' arc is centred on, so they never orbit round the far side. it has to be computed per
// instance and cannot be a uniform, and the reason is the TRANSLATION rather than the rotation: two
// props of a kind stand in different cells, so the direction from each to the camera differs even
// when they are posed identically. (It was originally written for a stronger version of the same
// point — every glowing prop took PropYaw.HASHED then, so local +Z pointed somewhere different for
// each. They are all FRONTAL now; the per-instance frame is still required.) mat3 transpose is
// written out as two dots because
// three compiles its built-in materials as GLSL ES 1.00 even on WebGL2 (`transpose()` is 3.00 only),
// and the instance scale is uniform so it cancels inside the atan. BRACED: both this and
// render.world.PropShader's sway inject at <begin_vertex>, which is inside main(), so unbraced
// locals here would be a plain GLSL redefinition on any prop that took both
      var vert =
        '#include <begin_vertex>\n' +
        '  {\n' +
        '  vGlowPos = position;\n' +
        '  vGlowPh = 0.0;\n' +
        '  mat4 gm = modelMatrix;\n' +
        '  #ifdef USE_INSTANCING\n' +
        '    vGlowPh = fract( sin( instanceMatrix[ 3 ].x * 12.9898 +\n' +
        '      instanceMatrix[ 3 ].z * 78.233 ) * 43758.5453 );\n' +
        '    gm = modelMatrix * instanceMatrix;\n' +
        '  #endif\n' +
        '  vec3 gcd = cameraPosition - gm[ 3 ].xyz;\n' +
        // Z FIRST. the mote is placed at ( cos(ga), y, sin(ga) ), so the angle that points AT the
        // camera is atan2( localZ, localX ). atan2( x, z ) is the natural-looking spelling and it is
        // 90 degrees wrong — it put the whole sweep on the flank and the far side
        '  vGlowCam = atan( dot( gcd, gm[ 2 ].xyz ), dot( gcd, gm[ 0 ].xyz ) );\n' +
        // the shared flare, gated on the INSTANCE's origin so only the ward that fires lights up
        (hasX ? '  vGlowFl = propGlowFlash.w * step( distance( gm[ 3 ].xz, propGlowFlash.xy ), propGlowFlash.z );\n' : '') +
        // the prop's OWN light for PropLight.skipSelf, where render.particles.PropLights hangs it (over
        // the box's footprint centre, `y` of the height up) and in VIEW space, where three keeps
        // pointLights[ i ].position. a tenth of the height in world units is the match: a view matrix
        // has no scale, so a world length is a view length
        // the RIPPLE: the pool's own vertices swirl in XZ, so the texture rides the surface and
        // stretches like water. a uv warp did the same look but sampled across the atlas's chart
        // seams and tore dark slivers all over the slime. the weight is RADIAL off local position,
        // never off the texture in the shader: a seam's duplicated vertices would read different texels
        // and split. the slime/bone split rides `rippleW` instead, baked per POSITION by rippleWeights.
        // x = amplitude, y = wavelength, both fractions of the height; z = speed per BASE_MS; w =
        // the radius (in heights) where the rim and its hooks start and the swirl fades out
        (hasW ?
          '  vec2 rp = ( position.xz - propGlowCentre.xz ) / propGlowSpan;\n' +
          '  vec2 rq = rp / propGlowRipple.y;\n' +
          '  float rt = propGlowTime * propGlowRipple.z;\n' +
          '  transformed.xz += propGlowSpan * propGlowRipple.x * rippleW *\n' +
          '    ( 1.0 - smoothstep( propGlowRipple.w * 0.8, propGlowRipple.w, length( rp ) ) ) *\n' +
          '    vec2( sin( rq.y * 2.1 + rt ) + 0.5 * sin( rq.x * 3.7 - rt * 1.3 ),\n' +
          '      cos( rq.x * 1.9 - rt * 0.9 ) + 0.5 * cos( rq.y * 3.3 + rt * 1.1 ) );\n' : '') +
        (hasO ?
          '  vOwnC = ( viewMatrix * gm *\n' +
          '    vec4( propGlowCentre + vec3( 0.0, propOwnY * propGlowSpan, 0.0 ), 1.0 ) ).xyz;\n' +
          '  vOwnR = 0.1 * propGlowSpan * length( gm[ 1 ].xyz );\n' : '') +
        '  }';
      // BRACED, and the loop bound is a LITERAL: the count rides the program cache key below, because
      // GLSL wants a constant bound and because a row that changes it must compile its own program
      // a RATIO and not a difference. diffuseColor here is LINEAR (three's sampler decoded the sRGB
      // map), where the albedo's absolute levels are tiny — a difference key would have to be retuned
      // for every prop, while a ratio is the same number in either space and does not move with how
      // dark the texel is. WHICH ratio is the row's, because it depends entirely on what the prop's
      // own art puts next to what: see PropKey in render.world.ObjModels for the measured modes
      var key = !hasS ? '' : switch (s.key)
        {
          case GREEN: 'diffuseColor.g / max( max( diffuseColor.r, diffuseColor.b ), 1e-4 )';
          case AMBER: 'diffuseColor.g / max( diffuseColor.b, 1e-4 )';
          case ALL: '1.0';
        };
      var shine = !hasS ? '' :
        '  {\n' +
        '  float glowKey = ' + key + ';\n' +
        '  float glowMask = smoothstep( propGlowKeyLo, propGlowKeyHi, glowKey );\n' +
        '  float glowSum = propGlowBase;\n' +
        '  for ( int i = 0; i < ' + s.motes + '; i ++ )\n' +
        '  {\n' +
        '    float gi = float( i );\n' +
        '    float g1 = propGlowHash( gi * 12.9898 + vGlowPh );\n' +
        '    float g2 = propGlowHash( gi * 78.233 + vGlowPh + 3.7 );\n' +
        '    float g3 = propGlowHash( gi * 37.719 + vGlowPh + 11.3 );\n' +
        // the climb, and a radius that tapers with it so the helix tracks a spire's own profile
        // instead of leaving the mote hanging in the air near the crown
        '    float gu = fract( propGlowTime * propGlowRise * ( 0.7 + 0.6 * g1 ) + g2 );\n' +
        // the sweep is anchored ON THE CAMERA and never completes a lap: a mote that orbits the far
        // side is invisible for half its cycle, and with every mote back there the prop goes dead
        // (measured at 8 motes: hotPx 26 / 6 / 0 across three captures). so the angle ping-pongs
        // across the near face through +/- propGlowFront instead. the sine costs the lap — a mote
        // now eases, reverses at the silhouette and comes back — and that is the trade for never
        // losing one. propGlowFront = PI degrades back to a full sweep, so the option is not gone.
        // a 2*PI jump when the camera crosses the instance's local -Z is invisible: ga only ever
        // reaches the world through cos/sin
        '    float gsw = propGlowTime * propGlowSpin * ( 0.7 + 0.6 * g3 ) + g2 * 6.2832;\n' +
        '    float ga = vGlowCam + propGlowFront * sin( gsw );\n' +
        '    float gr = propGlowSpan * propGlowR * mix( 1.0, propGlowRTop, gu );\n' +
        // the climb runs yLo..1 of the span rather than the whole of it, for a prop whose glowing
        // part does not reach the floor — the mask would reject the bottom of the lap anyway, and on
        // a low mote count that is a real share of the budget spent lighting nothing
        '    vec3 gp = propGlowCentre + vec3( cos( ga ) * gr,\n' +
        '      propGlowSpan * mix( propGlowYLo, 1.0, gu ), sin( ga ) * gr );\n' +
        // a bell over the climb: gu wraps at 1, and without this the mote would blink out at the
        // crown and back in at the foot every lap. SQRT of the sine, not the sine: a plain bell has
        // a mote under half brightness for half its climb, so with 8 of them several are always
        // washed out and the prop reads near-empty. sqrt still reaches 0 at both ends — a floor
        // would pop at the wrap — but it gets to full in a fifth of the climb and stays there.
        // the max() is not defensive: sin can return a hair below 0 at the ends, sqrt of that is
        // NaN, and ONE NaN texel goes through the bloom downsample and blacks out the whole frame
        '    float gw = sqrt( max( 0.0, sin( gu * 3.14159 ) ) );\n' +
        // a TIGHT shoulder, and it matters more than moteR does. at 4.0 the tail is still 2% of a
        // peak that is well over the bloom threshold, so the dot read as a soft patch of lit crystal
        // rather than as a mote sitting on it
        '    float gd = distance( vGlowPos, gp ) / ( propGlowSpan * propGlowMoteR );\n' +
        '    glowSum += propGlowMote * gw * exp( - gd * gd * 6.0 );\n' +
        '  }\n' +
        // the whole glow's own beat, base and motes TOGETHER — so the level crosses the bloom
        // threshold rather than wobbling on one side of it, which is the only version of this a
        // player can actually see. per-instance phase off vGlowPh, so two pods in one room never
        // breathe in step. at pulse 0 the whole expression is exactly 1.0 and nothing changes, which
        // is what lets a row opt out without a second program
        '  glowSum *= 1.0 - propGlowPulse + propGlowPulse *\n' +
        '    ( 0.5 + 0.5 * sin( propGlowTime * propGlowPulseRate + vGlowPh * 6.2832 ) );\n' +
        (hasX ? '  glowSum += vGlowFl;\n' : '') +
        '  totalEmissiveRadiance += propGlowColor * glowMask * glowSum' +
        // lit: the glow is a light ON the texture, so it carries the albedo instead of painting flat
        (hasA ? ' * diffuseColor.rgb' : '') + ';\n' +
        '  }';
      // THE EYES. it writes diffuseColor rather than adding emissive, because it REPLACES the baked
      // eye instead of lighting it: a baked pupil cannot be shifted in uv space and a second one drawn
      // over it is simply two. <emissivemap_fragment> is the right anchor for that too — it runs
      // BEFORE <lights_physical_fragment> builds the material from diffuseColor, so a repainted eye is
      // lit and shadowed like the flesh around it rather than pasted flat over the shading.
      //
      // BRACED, and the loop bound is a LITERAL for the reason the mote loop's is. every per-eye
      // constant that could be hoisted has been (see eyeC/eyeF/eyeG above), so the per-fragment cost
      // is one length, one dot and a handful of smoothsteps per eye
      var eyes = !hasE ? '' :
        '  {\n' +
        '  vec3 eyeCol = vec3( 0.0 );\n' +
        '  float eyeM = 0.0;\n' +
        '  float eyeGl = 0.0;\n' +
        '  for ( int i = 0; i < ' + e.list.length + '; i ++ )\n' +
        '  {\n' +
        '    vec4 ec = propEyeC[ i ];\n' +
        '    vec3 ef = propEyeF[ i ];\n' +
        '    vec3 dv = vGlowPos - ec.xyz;\n' +
        // split into the eye's OWN frame: how far along its axis, and how far across its face. the
        // radial part is the honest "where on this eye am I" — a raw 3D distance mixes the two, and
        // on a curved cap that overstates the radius toward the rim
        '    float ax = dot( dv, ef );\n' +
        '    vec3 rv = dv - ef * ax;\n' +
        // a CYLINDER along the axis, not a sphere-plus-hemisphere. the hemisphere version rejected
        // 48-76% of every disc, measured, rising monotonically with radius: the centre sits at the
        // cap's apex, so the whole eye lies at NEGATIVE ax, and `step( 0.0, dot )` cut the rim off
        // every one of them. That is what left a ring of the baked eye showing outside the repaint.
        //
        // the slab is offset back and deliberately tight in FRONT: the cap spans only ~0.16 of its own
        // radius in depth, the far side of the body is 4-11 radii behind, and the only thing that can
        // sit just in front is a tendril arcing over the eye — which must not be painted white
        '    float on = ( 1.0 - smoothstep( ec.w * 0.88, ec.w, length( rv ) ) ) *\n' +
        '      ( 1.0 - smoothstep( ec.w * 0.55, ec.w * 0.95, abs( ax + ec.w * 0.3 ) ) );\n' +
        '    float fi = float( i );\n' +
        '    float h1 = propGlowHash( fi * 12.9898 + 0.7 );\n' +
        '    float h2 = propGlowHash( fi * 78.233 + 3.7 );\n' +
        // THE GAZE, and it is a SACCADE rather than a drift. an eye holds one fixation for most of a
        // cycle and then flicks to the next in a fraction of it, which is what a real one does and
        // what a sum of sines cannot express — that first version swept smoothly and read as floating.
        //
        // no state: the fixation INDEX is floor of the clock and its two endpoints are hashed off that
        // index, so the whole thing is a closed form. `gk + 1` is the next fixation's target, which is
        // the same value the next cycle reads as its own start, so the sequence is continuous with no
        // pop at the handover. the index wraps at 64 to keep the hash's input small — it amplifies
        // input error by 43758 — which costs a repeat every 64 fixations, unobservable when each eye
        // runs at a rate of its own
        '    float gr = propEyeGazeRate * ( 0.7 + 0.6 * h1 );\n' +
        '    float gp = propGlowTime * gr + h2 + vGlowPh;\n' +
        '    float gk = mod( floor( gp ), 64.0 );\n' +
        '    vec3 gi = mix( propEyeDir( gk, fi ), propEyeDir( mod( gk + 1.0, 64.0 ), fi ),\n' +
        '      smoothstep( 1.0 - propEyeSnap, 1.0, fract( gp ) ) );\n' +
        // squashed vertically, because eyes scan SIDE TO SIDE far more than up and down. this is in
        // world axes rather than the eye's own, which is exactly right here and only here: every
        // grown organ is PropYaw.FRONTAL, so world Y is up on the prop and every eye's tangent plane
        // contains it. it would be wrong on a prop that could be turned
        '    gi.y *= 0.55;\n' +
        // Gram-Schmidt onto THIS eye's tangent plane, which is what turns one noise vector into a
        // per-eye gaze — and it has no degenerate case, unlike a cross-product basis, which matters
        // because several of these eyes sit where the outward direction is almost straight up.
        //
        // then CLAMPED to unit length rather than divided by 1/sqrt(3), which is what it first
        // shipped as and why the pupils read as stationary. sqrt(3) is the bound on a vec3 of sines,
        // so dividing by it is correct and useless: the tangential part of that vector has a typical
        // length near 0.8, so the typical throw was 46% of an already small ceiling — under a pixel
        // on a 13px eye. clamping instead spends the whole authored range on the common case and only
        // trims the rare overshoot, and the magnitude still varies underneath, which is what keeps a
        // pupil sometimes centred and sometimes against the rim instead of endlessly circling
        '    vec3 off = gi - ef * dot( gi, ef );\n' +
        '    off *= propEyeGaze * ec.w * min( 1.0, 1.0 / max( length( off ), 1e-4 ) );\n' +
        // `rv` and not `dv`: both are already in the eye's tangent plane, so the iris is a true circle
        // ON the eye's face rather than the intersection of a sphere with a curved surface
        '    float di = length( rv - off );\n' +
        '    float ri = ec.w * propEyeIris;\n' +
        '    float rp = ri * propEyePupil;\n' +
        '    float iris = 1.0 - smoothstep( ri * 0.8, ri, di );\n' +
        '    float pup = 1.0 - smoothstep( rp * 0.7, rp, di );\n' +
        // the wet highlight, at a FIXED offset in the eye's own frame — a reflection is where the
        // light is, and one that travelled with the pupil would read as a decal
        '    float gw = ec.w * propEyeGlintR;\n' +
        '    float gl = 1.0 - smoothstep( gw * 0.55, gw, length( rv - propEyeG[ i ] ) );\n' +
        // the blink: shut for the first `duty` of this eye's own cycle and open for the rest, so the
        // ramps meet 0 at both ends of that window and nothing pops at the wrap
        '    float bt = fract( propGlowTime * propEyeBlinkRate + h1 + vGlowPh );\n' +
        '    float lid = smoothstep( 0.0, propEyeBlinkDuty * 0.3, bt ) *\n' +
        '      ( 1.0 - smoothstep( propEyeBlinkDuty * 0.7, propEyeBlinkDuty, bt ) );\n' +
        '    vec3 c = mix( mix( propEyeSclera, propEyeIrisCol, iris ), propEyePupilCol, pup );\n' +
        '    eyeCol += mix( c, propEyeLid, lid ) * on;\n' +
        '    eyeM += on;\n' +
        '    eyeGl += gl * on * ( 1.0 - lid );\n' +
        '  }\n' +
        // accumulated and then normalized rather than composited in the loop: the discs do not overlap
        // on any authored table, and if one ever did this averages the two instead of letting whichever
        // eye came last in the array win
        '  eyeM = min( eyeM, 1.0 );\n' +
        '  diffuseColor.rgb = mix( diffuseColor.rgb, eyeCol / max( eyeM, 1e-4 ), eyeM );\n' +
        // and the only part of an eye that is emissive. HDR, so the bloom pass gives a ~15px disc a
        // halo bigger than itself — which at this camera is most of what makes an eye read at all
        '  totalEmissiveRadiance += propEyeSclera * ( propEyeGlint * min( eyeGl, 1.0 ) );\n' +
        '  }';
      // THE LAMP FAMILIES. It reads the value <emissivemap_fragment> has just left in scope rather
      // than sampling anything of its own — three declares `emissiveColor` in that chunk and does not
      // brace it, so the texel is still there, and this whole block costs no extra texture fetch.
      // GUARDED ON USE_EMISSIVEMAP for the same reason: without a map on the material that name does
      // not exist and the shader will not compile.
      //
      // BRACED, and the loop bound is a LITERAL, for the reasons the mote and eye loops carry: GLSL
      // wants a constant bound, and a row that changes the COUNT has to compile its own program.
      // everything else here is a uniform, so retuning a colour, a depth or a rate compiles nothing
      var lamps = !hasL ? '' :
        '  #ifdef USE_EMISSIVEMAP\n' +
        '  {\n' +
        // normalised by the max channel, which is what makes the match survive `--modulate`: that
        // multiplies the marker by the prop's own base map, scaling VALUE and leaving hue alone
        '  float lmx = max( max( emissiveColor.r, emissiveColor.g ), emissiveColor.b );\n' +
        // an unlit texel is pure black, and normalising that is a divide by zero — one NaN texel
        // goes through the bloom downsample and blacks out the WHOLE frame (the mote bell's own
        // lesson). the gate is the same test that says "this texel belongs to no family"
        '  if ( lmx > 0.004 )\n' +
        '  {\n' +
        '  vec3 lhue = emissiveColor.rgb / lmx;\n' +
        '  for ( int i = 0; i < ' + l.list.length + '; i ++ )\n' +
        '  {\n' +
        // THE MARKER IS CARRIED IN BOTH COLOUR SPACES AND THE NEARER ONE WINS, which is not
        // hedging: whether `emissiveColor` arrives decoded depends on three's own handling of an
        // emissive map's colorSpace, it is not visible from here, and getting it wrong is SILENT —
        // the prop keeps its flat baked glow and simply never pulses. Measured on this ship: the
        // sample is RAW sRGB, so the linear markers sat 0.25 (amber) and 0.42 (cyan) away and every
        // family missed at any sane tolerance, which took a widen-it-to-3.0 probe to find at all.
        // The two spellings of one hue are far apart from every OTHER family's (nearest cross pair
        // measured 0.54 against a 0.25 tolerance), so taking the min cannot make one family claim
        // another's texels — and a three upgrade that starts decoding cannot silently kill this
        '    float ld = min( distance( lhue, propLampHue[ i ] ),\n' +
        '      distance( lhue, propLampHueL[ i ] ) );\n' +
        // and WEIGHTED BY HOW MUCH OF THE TEXEL IS LAMP, per family, where the family asks for it
        // (PropLamp.full). A minified map averages a lamp into the black round it and the hue
        // survives the average, so on a hull with sparse lamps an unweighted match gave a texel that
        // is a tenth lamp the whole family's HDR colour — "yellow glowies" over the ship when the
        // camera pulled back. NOT EVERY FAMILY: the console's glyph strokes are a texel or two wide
        // in a 512 map, so weighting them by coverage dropped the screen's peak under the bloom
        // threshold and its halo went with it; there the bleed stays inside the readout anyway
        '    float lw = ( 1.0 - smoothstep( propLampTol * 0.6, propLampTol, ld ) ) *\n' +
        '      min( lmx / propLampFull[ i ], 1.0 );\n' +
        '    vec4 lb = propLampBeat[ i ];\n' +
        // the beat, per family: its own rate, its own phase offset, and the per-INSTANCE phase on
        // top so two ships in one area never breathe together. `lb.x` is the steady floor the
        // breath rides on, so a family at pulse 0 is simply a lamp that is on
        '    float lt = 0.5 + 0.5 * sin( propGlowTime * lb.z +\n' +
        '      ( lb.w + vGlowPh ) * 6.2832 );\n' +
        '    float lm = lb.x * ( 1.0 - lb.y + lb.y * lt );\n' +
        (!hasM ? '' :
          // the RUN: a band per wavelength along the family's axis, sliding at its speed, a narrow
          // smooth crest over a dark trough so it reads as light travelling and not as a stripe. a
          // ringed run (w 1) measures the distance from its centre instead, so the bands are circles
          '    vec4 lr = propLampRun[ i ];\n' +
          '    float rx = mix( dot( vGlowPos, propLampDir[ i ] ), distance( vGlowPos, propLampDir[ i ] ), lr.w );\n' +
          '    float rq = fract( rx / ( propGlowSpan * lr.y ) -\n' +
          '      propGlowTime * lr.x + vGlowPh );\n' +
          '    float rb = smoothstep( 0.6, 1.0, 1.0 - abs( rq * 2.0 - 1.0 ) );\n' +
          '    lm += lr.z * rb * rb;\n' +
          // the SPARKLE: one point per cell of a 3D grid in the glb's frame, at a hashed spot inside
          // it, lit for one flash in sparklePct of its time buckets and swelling and fading on a sine
          // bell over the bucket so it never pops (the tar glints' bucket idiom, in 3D). the point
          // stays inside its own cell, so no neighbourhood loop. mod keeps the hash inputs small
          '    vec4 ls = propLampSpark[ i ];\n' +
          '    vec3 sp = vGlowPos / ( propGlowSpan * ls.x );\n' +
          '    vec3 sc = floor( sp );\n' +
          '    float sh = propGlowHash( mod( sc.x, 64.0 ) * 12.9898 + mod( sc.y, 64.0 ) * 78.233 +\n' +
          '      mod( sc.z, 64.0 ) * 37.719 + vGlowPh );\n' +
          '    float st = propGlowTime * ls.w + sh;\n' +
          '    float son = step( propGlowHash( mod( floor( st ), 128.0 ) * 0.7123 + sh * 41.3 ), ls.y );\n' +
          '    vec3 so = 0.3 + 0.4 * vec3( propGlowHash( sh * 17.17 ), propGlowHash( sh * 31.31 + 2.0 ),\n' +
          '      propGlowHash( sh * 5.53 + 7.0 ) );\n' +
          '    float se = sin( 3.14159 * fract( st ) );\n' +
          '    float sd = max( 0.0, 1.0 - length( fract( sp ) - so ) / 0.3 );\n' +
          '    lm += ls.z * son * se * se * sd * sd;\n') +
        '    totalEmissiveRadiance += propLampCol[ i ] * lw * lm;\n' +
        '  }\n' +
        '  }\n' +
        '  }\n' +
        '  #endif\n';
      // THE TAR. Everything here is in one plane, the row's own (`flat`): swizzled so that .xy lies in
      // it and .z runs along its normal toward the camera, so the sheet and the floor piece share
      // every line below. BRACED, and the table loops are literal bounds, for the reasons above
      var tar = !hasT ? '' :
        '  {\n' +
        '  vec3 tb = ( vGlowPos - propTarMin ) / propTarSize;\n' +
        '  vec2 tq = mix( tb.xy, tb.xz, propTarFlat );\n' +
        '  vec3 to = mix( vTarO, vTarO.xzy, propTarFlat );\n' +
        '  vec3 tv = mix( vTarV, vTarV.xzy, propTarFlat );\n' +
        // keyed on LINEAR luminance after the row's baseColor, which is what diffuseColor holds. the
        // ternary is not defensive: smoothstep with equal edges is undefined, and 0 means "no key"
        '  float tl = dot( diffuseColor.rgb, vec3( 0.2126, 0.7152, 0.0722 ) );\n' +
        '  float tar = propTarDark > 0.0 ?\n' +
        '    1.0 - smoothstep( propTarDark, propTarDark * 2.0, tl ) : 0.0;\n' +
        (t.pools.length == 0 ? '' :
          '  for ( int i = 0; i < ' + t.pools.length + '; i ++ )\n' +
          '  {\n' +
          '    vec4 tp = propTarPool[ i ];\n' +
          // a RAGGED rim, so the pool reads as something spilt and not as a painted oval. off the
          // position and never an atan: atan( 0, 0 ) is undefined, and one NaN texel through the
          // bloom downsample blacks out the whole frame
          '    float tr = length( ( tq - tp.xy ) / tp.zw ) +\n' +
          '      0.07 * sin( tq.x * 61.0 ) * sin( tq.y * 47.0 + 1.3 );\n' +
          '    tar = max( tar, 1.0 - smoothstep( 0.85, 1.0, tr ) );\n' +
          '  }\n') +
        '  float hole = 0.0;\n' +
        '  float rim = 0.0;\n' +
        (t.holes.length == 0 ? '' :
          '  for ( int i = 0; i < ' + t.holes.length + '; i ++ )\n' +
          '  {\n' +
          '    vec4 th = propTarHole[ i ];\n' +
          '    float te = length( ( tq - th.xy ) / th.zw );\n' +
          '    hole = max( hole, 1.0 - smoothstep( 0.8, 1.0, te ) );\n' +
          // a thin violet lip just outside, the light of the far side catching the edge
          '    rim = max( rim, smoothstep( 0.85, 1.0, te ) * ( 1.0 - smoothstep( 1.0, 1.12, te ) ) );\n' +
          '  }\n') +
        // the marker-keyed holes: the lamps' hue match (both colour spaces, the nearer wins, gated off
        // black for the NaN), weighted by how much of the texel is marker so the crack's edge is soft
        (!hasK ? '' :
          '  #ifdef USE_EMISSIVEMAP\n' +
          '  {\n' +
          '  float hm = max( max( emissiveColor.r, emissiveColor.g ), emissiveColor.b );\n' +
          '  if ( hm > 0.004 )\n' +
          '    hole = max( hole, ( 1.0 - smoothstep( 0.15, 0.3, min( distance( emissiveColor.rgb / hm, propTarHoleHue ),\n' +
          '      distance( emissiveColor.rgb / hm, propTarHoleHueL ) ) ) ) * min( hm / 0.3, 1.0 ) );\n' +
          '  }\n' +
          '  #endif\n') +
        '  tar *= 1.0 - hole;\n' +
        '  diffuseColor.rgb = mix( diffuseColor.rgb, vec3( 0.003 ), tar );\n' +
        // the FILM: Blood.shimmerColor's hue, ping-ponging over teal -> violet -> magenta on Blood's
        // own cycle (hsl, s 0.85, l 0.6), phased by position so the colour runs along a streak in
        // bands instead of the whole sheet changing at once, and swelling on a slow travelling wave
        // whose trough is near zero — an oil slick is mostly black with the colour sliding over it,
        // and a film that never left was measured reading as a red or teal floor, not a black one
        '  float tt = fract( propGlowTime / propTarCycle + dot( to.xy, vec2( 0.11, 0.07 ) ) + vGlowPh );\n' +
        '  float tri = 1.0 - abs( 1.0 - tt * 2.0 );\n' +
        '  vec3 tk = clamp( abs( fract( 0.5 + 0.45 * tri + vec3( 0.0, 2.0, 1.0 ) / 3.0 ) * 6.0 - 3.0 ) - 1.0,\n' +
        '    0.0, 1.0 );\n' +
        '  float fw = 0.5 + 0.5 * sin( dot( to.xy, vec2( 2.3, 1.7 ) ) + propGlowTime * 0.07 );\n' +
        '  vec3 film = pow( 0.6 + 0.68 * ( tk - 0.5 ), vec3( 2.2 ) ) * ( 0.1 + 0.9 * fw * fw );\n' +
        // the GLINTS: Blood.glintEnv per CELL of the plane rather than per splat — each cell's time is
        // bucketed off its own phase, a hash of ( cell, bucket ) lights blackGlintPct of the buckets,
        // and the star swells and fades on a sine bell over the bucket, scale and brightness together
        // so it never pops. the 3x3 neighbourhood is so a star near its cell's edge keeps its rays.
        // mod keeps every hash input small, for vGlowPh's reason
        '  float gs = 0.0;\n' +
        '  vec2 gc = floor( to.xy / propTarCell );\n' +
        '  for ( int j = -1; j <= 1; j ++ )\n' +
        '  for ( int k = -1; k <= 1; k ++ )\n' +
        '  {\n' +
        '    vec2 c = gc + vec2( float( j ), float( k ) );\n' +
        '    float ch = propGlowHash( mod( c.x, 64.0 ) * 12.9898 + mod( c.y, 64.0 ) * 78.233 + vGlowPh );\n' +
        '    float ct = propGlowTime / propTarGlintMult + ch;\n' +
        '    if ( propGlowHash( mod( floor( ct ), 128.0 ) * 0.7123 + ch * 41.3 ) >= propTarGlintPct )\n' +
        '      continue;\n' +
        '    float env = sin( 3.14159 * fract( ct ) );\n' +
        '    vec2 cp = ( c + 0.2 + 0.6 * vec2( propGlowHash( ch * 17.17 ), propGlowHash( ch * 31.31 + 2.0 ) ) ) *\n' +
        '      propTarCell;\n' +
        // Blood.STAR_SVG's shape: two thin diamonds crossed, over a small round core
        '    vec2 dd = abs( to.xy - cp ) / ( propTarStarR * env + 1e-4 );\n' +
        '    gs += env * ( max( 0.0, 1.0 - dd.x - dd.y * 6.0 ) + max( 0.0, 1.0 - dd.y - dd.x * 6.0 ) +\n' +
        '      max( 0.0, 1.0 - length( dd ) * 3.0 ) );\n' +
        '  }\n' +
        // the OOZE, on a standing sheet only (a floor pool lies still): two octaves of value noise
        // stretched 4x down the plane and scrolled DOWN it at `flow` world units per BASE_MS, its
        // crests a wet sheen in the film's own colour over a cool grey. what reads is slow, thick
        // drops sliding down the streaks, and they never leave the tar: the sheen is under `tar`
        '  vec2 oq = vec2( to.x * 9.0, ( to.y + propGlowTime * propTarFlow ) * 2.2 );\n' +
        '  float on = propTarNoise( oq ) * 0.65 + propTarNoise( oq * 2.03 + 5.1 ) * 0.35;\n' +
        '  float ooze = smoothstep( 0.55, 0.9, on ) * ( 1.0 - propTarFlat );\n' +
        '  totalEmissiveRadiance += tar * ( film * propTarFilm + vec3( 0.86, 0.73, 1.0 ) * propTarGlint * gs +\n' +
        '    ( vec3( 0.45, 0.42, 0.6 ) + film * 3.0 ) * propTarOoze * ooze );\n' +
        // the HOLES: unlit, since everything in one is light from beyond it, and that light is three
        // layers of stars on planes FIXED behind the sheet's rest plane (the instance origin's, z 0).
        // each layer is where the view ray meets its plane, so a deeper layer slides further against
        // the rim as the camera moves — the parallax is the whole of the "window" — while a flap of
        // the sheet only moves the fragment ALONG its own ray and finds the same star. each cell holds
        // at most one star, twinkling on a beat of its own, white-blue or warm
        (!hasH ? '' :
          '  diffuseColor.rgb *= 1.0 - hole;\n' +
          '  vec3 sd = normalize( tv );\n' +
          '  vec3 sky = vec3( 0.0 );\n' +
          '  for ( int k = 0; k < 3; k ++ )\n' +
          '  {\n' +
          '    float fk = float( k );\n' +
          '    vec2 sp = ( to.xy + sd.xy * ( ( to.z + 0.8 + fk * 1.6 ) / max( -sd.z, 0.25 ) ) ) * ( 5.0 - fk );\n' +
          '    vec2 sc = floor( sp );\n' +
          '    float sh = propGlowHash( mod( sc.x, 64.0 ) * 12.9898 + mod( sc.y, 64.0 ) * 78.233 + fk * 7.31 );\n' +
          '    vec2 so = 0.2 + 0.6 * vec2( propGlowHash( sh * 17.17 ), propGlowHash( sh * 31.31 + 2.0 ) );\n' +
          '    float sr = length( fract( sp ) - so ) / ( 0.05 + 0.07 * sh );\n' +
          '    float sw = 0.55 + 0.45 * sin( propGlowTime * ( 0.4 + sh ) + sh * 40.0 );\n' +
          '    vec3 st = mix( vec3( 0.7, 0.8, 1.0 ), vec3( 1.0, 0.8, 0.5 ), propGlowHash( sh * 5.5 ) );\n' +
          '    sky += st * step( 0.45, sh ) * exp( - sr * sr * 3.0 ) * sw * ( 1.0 - fk * 0.25 );\n' +
          '  }\n' +
          // a faint violet nebula behind them all, drifting, so the dark between the stars has depth
          '  vec2 np = to.xy + sd.xy * ( ( to.z + 4.0 ) / max( -sd.z, 0.25 ) );\n' +
          '  float neb = 0.5 + 0.5 * sin( np.x * 1.3 + propGlowTime * 0.03 ) * sin( np.y * 1.1 - propGlowTime * 0.02 );\n' +
          '  totalEmissiveRadiance += hole * ( sky * propTarStars + vec3( 0.05, 0.01, 0.1 ) * neb ) +\n' +
          '    vec3( 0.04, 0.01, 0.09 ) * rim * ( 1.0 - hole );\n') +
        '  }';
      // THE HEARTBEAT (PropFlesh). keyed on diffuseColor, LINEAR albedo after `baseColor`, before the
      // eyes or the tar repaint it. the vein half samples the base map again at a mip bias, a blurred
      // neighbourhood, so a thin dark line in lighter skin reads as darker than its surroundings;
      // GUARDED ON USE_MAP, since `map` and `vMapUv` exist only with a map. the beat's phase is the
      // distance from the core, so it travels outward, plus the per-instance phase
      var flesh = !hasF ? '' :
        '  {\n' +
        '  float fl = dot( diffuseColor.rgb, vec3( 0.2126, 0.7152, 0.0722 ) );\n' +
        '  float fr = diffuseColor.r / max( diffuseColor.g + diffuseColor.b, 1e-3 );\n' +
        '  float fm = ( 1.0 - smoothstep( propFleshKey.x, propFleshKey.y, fl ) ) *\n' +
        '    smoothstep( propFleshKey.z, propFleshKey.w, fr );\n' +
        '  #ifdef USE_MAP\n' +
        '  vec3 fn = texture2D( map, vMapUv, propFleshVein.z ).rgb * diffuse;\n' +
        '  float fd = 1.0 - fl / max( dot( fn, vec3( 0.2126, 0.7152, 0.0722 ) ), 1e-3 );\n' +
        '  fm = max( fm, smoothstep( propFleshVein.x, propFleshVein.y, fd ) * smoothstep( 1.2, 2.0, fr ) );\n' +
        '  #endif\n' +
        '  float fb = propFleshBeatAt( propGlowTime * propFleshBeat.x -\n' +
        '    length( vGlowPos - propFleshCore ) / propGlowSpan * propFleshBeat.y + vGlowPh * 6.2832 );\n' +
        '  totalEmissiveRadiance += propFleshColor * fm * ( propFleshBeat.z + propFleshBeat.w * fb );\n' +
        '  }\n'; // the newline: the lamp block opens on a preprocessor line
      var frag = '#include <emissivemap_fragment>\n' + flesh + shine + eyes + lamps + tar;
      // the tar's two WORLD vectors: off the instance's origin (small, so a cell hash keyed on it keeps
      // its precision — see vGlowPh above) and from the camera, along which a hole's starfield is
      // looked at. AFTER every displacement, at <project_vertex>, and that is the point: the stars are
      // found on the ray through where the sheet IS this frame, so a billowing skin swings its holes
      // over a sky that stays put. the glints and the film only read .xy, which the billow leaves alone
      // (it pushes along z), so they still ride the surface
      var tarVert = '#include <project_vertex>\n' +
        '  {\n' +
        '  mat4 tm = modelMatrix;\n' +
        '  #ifdef USE_INSTANCING\n' +
        '    tm = modelMatrix * instanceMatrix;\n' +
        '  #endif\n' +
        '  vec3 tw = ( tm * vec4( transformed, 1.0 ) ).xyz;\n' +
        '  vTarO = tw - tm[ 3 ].xyz;\n' +
        '  vTarV = tw - cameraPosition;\n' +
        '  }';
      // PropLight.skipSelf: the prop's own point light adds nothing to it. three has no per-mesh light
      // exclusion, so the point-light loop is expanded here and that light's colour is zeroed once its
      // info is read. the anchor is r181's text: if a three upgrade rewords it, the
      // replace finds nothing and the prop is simply lit by its own light again
      var lights = !hasO ? null :
        StringTools.replace(THREE.ShaderChunk.get('lights_fragment_begin'),
          'getPointLightInfo( pointLight, geometryPosition, directLight );',
          'getPointLightInfo( pointLight, geometryPosition, directLight );\n' +
          '\t\tdirectLight.color *= step( vOwnR, distance( pointLight.position, vOwnC ) );');
      // Dynamic, and it cannot be a typed function: `prev` is CALLED like one below and also carries
      // the previous patch's marker FIELDS, which the loop further down copies with Reflect. Haxe has
      // no type for "function with arbitrary own properties", which is exactly what a JS hook is here
      var prev:Dynamic = mat.onBeforeCompile;
      // an OWN key only. three's Material carries a DEFAULT customProgramCacheKey on the PROTOTYPE
      // returning this.onBeforeCompile.toString(), so the field is never null and taking it blindly
      // yields a function that throws unbound on every draw and blanks the frame — the trap
      // render.world.VisionMask.patch documents, measured at 838 errors and 0 draw calls
      var prevKey:Dynamic = untyped mat.hasOwnProperty('customProgramCacheKey') ?
        mat.customProgramCacheKey : null;
      // same reason as `prev`: this function is handed marker fields below, so it is a JS function
      // object rather than a Haxe function value
      var hook:Dynamic = function(shader:ShaderPatch, renderer:Dynamic)
        {
          if (prev != null)
            prev(shader, renderer);
          shader.uniforms.propGlowTime = uTime;
          shader.uniforms.propGlowCentre = u.centre;
          shader.uniforms.propGlowSpan = u.span;
          shader.uniforms.propOwnY = u.ownY;
          if (hasS)
            {
              shader.uniforms.propGlowColor = u.color;
              shader.uniforms.propGlowKeyLo = u.keyLo;
              shader.uniforms.propGlowKeyHi = u.keyHi;
              shader.uniforms.propGlowBase = u.base;
              shader.uniforms.propGlowMote = u.mote;
              shader.uniforms.propGlowMoteR = u.moteR;
              shader.uniforms.propGlowR = u.r;
              shader.uniforms.propGlowRTop = u.rTop;
              shader.uniforms.propGlowYLo = u.yLo;
              shader.uniforms.propGlowRise = u.rise;
              shader.uniforms.propGlowSpin = u.spin;
              shader.uniforms.propGlowFront = u.front;
              shader.uniforms.propGlowPulse = u.pulse;
              shader.uniforms.propGlowPulseRate = u.pulseRate;
              if (hasW)
                shader.uniforms.propGlowRipple = u.ripple;
              if (hasX)
                shader.uniforms.propGlowFlash = flash;
            }
          if (hasL)
            {
              shader.uniforms.propLampHue = u.lampHue;
              shader.uniforms.propLampHueL = u.lampHueL;
              shader.uniforms.propLampCol = u.lampCol;
              shader.uniforms.propLampBeat = u.lampBeat;
              shader.uniforms.propLampFull = u.lampFull;
              shader.uniforms.propLampTol = u.lampTol;
              if (hasM)
                {
                  shader.uniforms.propLampRun = u.lampRun;
                  shader.uniforms.propLampDir = u.lampDir;
                  shader.uniforms.propLampSpark = u.lampSpark;
                }
            }
          if (hasT)
            {
              shader.uniforms.propTarMin = u.tarMin;
              shader.uniforms.propTarSize = u.tarSize;
              shader.uniforms.propTarDark = u.tarDark;
              shader.uniforms.propTarFlat = u.tarFlat;
              shader.uniforms.propTarPool = u.tarPool;
              shader.uniforms.propTarHole = u.tarHole;
              shader.uniforms.propTarFilm = u.tarFilm;
              shader.uniforms.propTarGlint = u.tarGlint;
              shader.uniforms.propTarCell = u.tarCell;
              shader.uniforms.propTarStars = u.tarStars;
              shader.uniforms.propTarCycle = u.tarCycle;
              shader.uniforms.propTarGlintMult = u.tarGlintMult;
              shader.uniforms.propTarGlintPct = u.tarGlintPct;
              shader.uniforms.propTarStarR = u.tarStarR;
          shader.uniforms.propTarOoze = u.tarOoze;
          shader.uniforms.propTarFlow = u.tarFlow;
          shader.uniforms.propTarHoleHue = u.tarHoleHue;
          shader.uniforms.propTarHoleHueL = u.tarHoleHueL;
            }
          if (hasF)
            {
              shader.uniforms.propFleshColor = u.fleshColor;
              shader.uniforms.propFleshBeat = u.fleshBeat;
              shader.uniforms.propFleshKey = u.fleshKey;
              shader.uniforms.propFleshVein = u.fleshVein;
              shader.uniforms.propFleshCore = u.fleshCore;
            }
          if (hasE)
            {
              shader.uniforms.propEyeC = u.eyeC;
              shader.uniforms.propEyeF = u.eyeF;
              shader.uniforms.propEyeG = u.eyeG;
              shader.uniforms.propEyeIris = u.eyeIris;
              shader.uniforms.propEyePupil = u.eyePupil;
              shader.uniforms.propEyeGaze = u.eyeGaze;
              shader.uniforms.propEyeGazeRate = u.eyeGazeRate;
              shader.uniforms.propEyeSnap = u.eyeSnap;
              shader.uniforms.propEyeSclera = u.eyeSclera;
              shader.uniforms.propEyeIrisCol = u.eyeIrisCol;
              shader.uniforms.propEyePupilCol = u.eyePupilCol;
              shader.uniforms.propEyeLid = u.eyeLid;
              shader.uniforms.propEyeBlinkRate = u.eyeBlinkRate;
              shader.uniforms.propEyeBlinkDuty = u.eyeBlinkDuty;
              shader.uniforms.propEyeGlint = u.eyeGlint;
              shader.uniforms.propEyeGlintR = u.eyeGlintR;
            }
          shader.vertexShader = 'varying vec3 vGlowPos;\n' +
            'varying float vGlowPh;\n' +
            'varying float vGlowCam;\n' +
            (hasT ? 'varying vec3 vTarO;\nvarying vec3 vTarV;\n' : '') +
            (hasX ? 'uniform vec4 propGlowFlash;\nvarying float vGlowFl;\n' : '') +
            (hasO || hasW ? 'uniform vec3 propGlowCentre;\nuniform float propGlowSpan;\n' : '') +
            (hasW ? 'uniform float propGlowTime;\nuniform vec4 propGlowRipple;\nattribute float rippleW;\n' : '') +
            (hasO ? 'uniform float propOwnY;\nvarying vec3 vOwnC;\nvarying float vOwnR;\n' : '') +
            StringTools.replace(shader.vertexShader, '#include <begin_vertex>', vert);
          // <emissivemap_fragment> is the anchor because it is where three has just finished with
          // totalEmissiveRadiance and diffuseColor is still in scope — one anchor gives both the
          // additive slot and the albedo the mask is keyed on. the prop carries no emissive map and
          // its `emissive` is black, so this term is the only contributor
          shader.fragmentShader = decl +
            StringTools.replace(shader.fragmentShader, '#include <emissivemap_fragment>', frag);
          if (hasO)
            shader.fragmentShader = StringTools.replace(shader.fragmentShader,
              '#include <lights_fragment_begin>', lights);
          if (hasT)
            shader.vertexShader = StringTools.replace(shader.vertexShader, '#include <project_vertex>',
              tarVert);
        };
      // carry forward the marks of whatever hook we just wrapped. BOTH tests above read the
      // OUTERMOST hook, so a marker that got chained over reads as absent and its owner re-patches —
      // and since it then wraps US, our own mark disappears too and we re-patch on the next frame.
      // that is a mutual loop, one round per frame, and every round is a NEW program: measured live
      // between the mask and the sway at a 21-deep key and 95 -> 129 programs in four seconds
      if (prev != null)
        for (f in Reflect.fields(prev))
          Reflect.setField(hook, f, Reflect.field(prev, f));
      hook.propGlow = true;
      mat.onBeforeCompile = hook;
      // three keys its program cache on base material params, NOT on onBeforeCompile — without a key
      // of our own a glowing program could be handed to an identical unlit-of-this prop. CHAINED,
      // because these materials already carry VisionMask's hook and its key. the mote count, the mask
      // key and the EYE COUNT are all in it because all three are LITERALS in the source above, not
      // uniforms — and the converse is why `pulse`, the whole eye table and every rate deliberately
      // are: a row can retune any of them, or turn a half off entirely, without adding a permutation
      // to compile and to warm. WHICH HALVES are present is in the key for the same reason it is in
      // render.world.PropShader's: they are emitted conditionally, so a shine-only and an eyes-only
      // prop are two different sources. a shine-only row's key is byte-identical to what it was
      // before the eyes existed, so nothing already warmed re-compiles
      mat.customProgramCacheKey = function()
        return (prevKey != null ? Std.string(Reflect.callMethod(mat, prevKey, [])) : '') +
          'propGlow' + (hasS ? Std.string(s.motes) + s.key : '') +
          (hasW ? 'W' : '') +
          (hasA ? 'A' : '') +
          (hasX ? 'X' : '') +
          (hasE ? 'E' + e.list.length : '') +
          // the lamp COUNT and nothing else, for the reason the eye count is here: it is a literal
          // loop bound in the source above while every colour, depth, rate and phase is a uniform.
          // a row with no lamps appends nothing, so every key already warmed is byte-identical to
          // what it was before this column existed and nothing recompiles
          (hasL ? 'L' + l.list.length : '') +
          // the motion terms are emitted conditionally, so a row with them is a different source
          (hasM ? 'M' : '') +
          // the tar's two table counts, for the same reason: both are literal loop bounds
          (hasT ? 'T' + t.pools.length + 'h' + t.holes.length + (hasK ? 'k' : '') : '') +
          (hasO ? 'O' : '') +
          (hasF ? 'F' : '');
      mat.needsUpdate = true;
    }
}
