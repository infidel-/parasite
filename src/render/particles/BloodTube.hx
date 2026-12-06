package render.particles;

import three.Three;
import citygen.CityConfig;
import render.world.PropShader.ShaderPatch;

// the Blooded Mask's blood line: a lit, wet tube swept along a curve, bulges flowing down it toward its
// end, clipped to the [tail, head] stretch of its length so it shoots out of the pool and then drains
// into the defender. its tip and its tail taper to a point. the base's vessels
// (render.sewer.CultDetail.vessel) are the same idea, laid on the floor
class BloodTube {
  static inline var RADIUS = CityConfig.CELL * 0.045; // the tube's radius, world
  static inline var SEGS = 48;          // rings along it
  static inline var RADIAL = 8;         // segments round a ring

  public var mesh:Mesh;
  var span:{ value:Vector4 };           // x tail, y head (0..1 of the length), z flow phase, w radius

  public function new(curve:CatmullRomCurve3)
    {
      span = { value: new Vector4(0, 0, 0, RADIUS) };
      mesh = new Mesh(new TubeGeometry(curve, SEGS, RADIUS, RADIAL, false), material(span));
      mesh.frustumCulled = false;
    }

// show the stretch tail..head (fractions of its length) with the bulges at flow (one per unit)
  public function set(tail:Float, head:Float, flow:Float):Void
    {
      span.value.set(tail, head, flow, RADIUS);
    }

// take it out of the scene and free its buffers and its material
  public function dispose():Void
    {
      mesh.removeFromParent();
      untyped mesh.geometry.dispose();
      untyped mesh.material.dispose();
    }

// compile its program in a warm scene: one short tube, the same patch as a real one
  public static function warm(scene:Scene):Void
    {
      var t = new BloodTube(new CatmullRomCurve3([ new Vector3(0, 1, 0), new Vector3(4, 1, 0) ]));
      t.set(0, 1, 0);
      scene.add(t.mesh);
    }

// a dark wet red that glows faintly, swelled and brightened by the flowing bulges: 4 along the whole
// tube, each +45% radius and x2 emissive at its peak. one material per tube for its own span; the
// cache key is shared, so a second tube compiles nothing
  static function material(span:{ value:Vector4 }):Dynamic
    {
      var mat:Dynamic = new MeshStandardMaterial({
        color: 0x4a0306,
        roughness: 0.2,
        metalness: 0.0,
        emissive: 0x8a0a12,
        emissiveIntensity: 0.6,
      });
      mat.onBeforeCompile = function(shader:ShaderPatch, renderer:Dynamic)
        {
          shader.uniforms.bloodSpan = span;
          shader.vertexShader = 'uniform vec4 bloodSpan;\n' +
            'varying float vBloodS;\n' +
            'varying float vBloodBeat;\n' +
            StringTools.replace(shader.vertexShader, '#include <begin_vertex>',
              '#include <begin_vertex>\n' +
              '  {\n' +
              '  vBloodS = uv.x;\n' +
              '  vBloodBeat = pow( 0.5 + 0.5 * sin( ( uv.x * 4.0 - bloodSpan.z ) * 6.2832 ), 3.0 );\n' +
              '  float bt = smoothstep( bloodSpan.x, bloodSpan.x + 0.1, uv.x ) *\n' +
              '    ( 1.0 - smoothstep( bloodSpan.y - 0.08, bloodSpan.y, uv.x ) );\n' +
              '  transformed += objectNormal * bloodSpan.w *\n' +
              '    ( mix( 0.1, 1.0, bt ) * ( 1.0 + 0.45 * vBloodBeat ) - 1.0 );\n' +
              '  }');
          var f = shader.fragmentShader;
          f = StringTools.replace(f, '#include <clipping_planes_fragment>',
            '#include <clipping_planes_fragment>\n' +
            '  if ( vBloodS < bloodSpan.x || vBloodS > bloodSpan.y ) discard;');
          f = StringTools.replace(f, '#include <emissivemap_fragment>',
            '#include <emissivemap_fragment>\n' +
            '  totalEmissiveRadiance *= 1.0 + 1.0 * vBloodBeat;');
          shader.fragmentShader = 'uniform vec4 bloodSpan;\n' +
            'varying float vBloodS;\n' +
            'varying float vBloodBeat;\n' +
            f;
        };
      mat.customProgramCacheKey = function()
        return 'bloodTube';
      return mat;
    }
}
