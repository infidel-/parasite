package three;

// hand-written minimal three.js externs — only the API this renderer uses.
// bound to a single vendored global `THREE` (app/three.global.js, an iife bundle
// of three core + the postprocessing addons, re-exported onto one namespace).
// Params that three takes as option-objects are typed Dynamic (pass anonymous
// structs). No ES modules / genes: the game bundle is a classic script.

@:native("THREE") extern class THREE {
  static var SRGBColorSpace:Dynamic;
  static var NoColorSpace:Dynamic;
  static var RepeatWrapping:Dynamic;
  static var ClampToEdgeWrapping:Dynamic;
  static var DoubleSide:Dynamic;
  static var FrontSide:Dynamic;
  static var BackSide:Dynamic;
  static var ACESFilmicToneMapping:Dynamic;
  static var NoToneMapping:Dynamic;
  // depth-compare funcs (Material.depthFunc); GreaterDepth draws only where occluded (x-ray outline)
  static var LessEqualDepth:Dynamic;
  static var GreaterDepth:Dynamic;
  static var PCFShadowMap:Dynamic; // WebGLRenderer.shadowMap.type — PCF shadows (soft since r181; PCFSoftShadowMap deprecated)
  static var AdditiveBlending:Dynamic; // Material.blending — the glow quads and light shafts add over what is behind them
  static var NormalBlending:Dynamic; // Material.blending — three's default alpha blend for a transparent material
  static var CustomBlending:Dynamic; // Material.blending — the blendSrc/blendDst/...Alpha factors below are used
  static var SrcAlphaFactor:Dynamic; // blend factor: the source alpha
  static var OneMinusSrcAlphaFactor:Dynamic; // blend factor: one minus the source alpha
  static var OneFactor:Dynamic; // blend factor: one
  static var AddEquation:Dynamic; // blend equation: source + destination
  static var ShaderChunk:haxe.DynamicAccess<String>; // the GLSL chunks `#include <name>` expands to, by name
  static var LinearFilter:Dynamic; // Texture.minFilter/magFilter — bilinear with NO mip chain (pairs with generateMipmaps=false)
  static var LinearMipmapLinearFilter:Dynamic; // Texture.minFilter — trilinear over the mip chain, three's default for a mapped texture
  // merge same-attribute geometries into one (BufferGeometryUtils). useGroups=false collapses them to a
  // single draw call, so each source's placement must already be baked into its verts (see geo.translate)
  static function mergeGeometries(geos:Array<Dynamic>, ?useGroups:Bool):Dynamic;
}

@:native("THREE.Vector2") extern class Vector2 {
  public function new(?x:Float, ?y:Float);
  public var x:Float;
  public var y:Float;
  public function set(x:Float, y:Float):Vector2;
}

@:native("THREE.Vector3") extern class Vector3 {
  public function new(?x:Float, ?y:Float, ?z:Float);
  public var x:Float;
  public var y:Float;
  public var z:Float;
  public function set(x:Float, y:Float, z:Float):Vector3;
  public function copy(v:Vector3):Vector3;
  public function normalize():Vector3; // scale to unit length in place, returns this
  public function add(v:Vector3):Vector3;
  public function addScaledVector(v:Vector3, s:Float):Vector3;
  public function applyQuaternion(q:Quaternion):Vector3;
  public function applyMatrix4(m:Matrix4):Vector3;
  public function project(cam:Object3D):Vector3;
  public function unproject(cam:Object3D):Vector3; // NDC -> world (inverse of project); used for cursor->ground picking
  public function lerp(v:Vector3, a:Float):Vector3;
  public function lerpVectors(a:Vector3, b:Vector3, t:Float):Vector3;
  public function clone():Vector3;           // a new vector with this one's components
  public function sub(v:Vector3):Vector3;    // subtract v in place, returns this
  public function cross(v:Vector3):Vector3;  // this = this x v in place, returns this
}

// a 4-component vector. here for UNIFORM ARRAYS more than for maths: three binds an array of these
// to a GLSL `vec4 name[ N ]` (WebGLUniforms.setValueV4a), which is how a shader patch hands the GPU a
// per-item table without an attribute — see render.world.PropGlow's eye discs
@:native("THREE.Vector4") extern class Vector4 {
  public function new(?x:Float, ?y:Float, ?z:Float, ?w:Float);
  public var x:Float;
  public var y:Float;
  public var z:Float;
  public var w:Float;
  public function set(x:Float, y:Float, z:Float, w:Float):Vector4;
}

@:native("THREE.Euler") extern class Euler {
  public function new(?x:Float, ?y:Float, ?z:Float, ?order:String);
  public var x:Float;
  public var y:Float;
  public var z:Float;
  public function set(x:Float, y:Float, z:Float, ?order:String):Euler;
  public function setFromQuaternion(q:Quaternion, ?order:String):Euler;
}

@:native("THREE.Quaternion") extern class Quaternion {
  public function new();
  public function setFromAxisAngle(axis:Vector3, angle:Float):Quaternion;
  public function setFromUnitVectors(from:Vector3, to:Vector3):Quaternion;
  public function setFromEuler(e:Euler):Quaternion;
  public function multiply(q:Quaternion):Quaternion;
  public function copy(q:Quaternion):Quaternion;
}

@:native("THREE.Matrix4") extern class Matrix4 {
  public function new();
  public function compose(pos:Vector3, quat:Quaternion, scl:Vector3):Matrix4;
  public function multiplyMatrices(a:Matrix4, b:Matrix4):Matrix4;
  public function copy(m:Matrix4):Matrix4;
  public function invert():Matrix4; // in place; world -> object frame for a picked hit
  public function getMaxScaleOnAxis():Float; // largest axis scale, for a transformed bounding sphere's radius
  public function clone():Matrix4;                    // a new matrix with this one's entries
  public function makeScale(x:Float, y:Float, z:Float):Matrix4; // in place; a pure scale (0,0,0 hides an instance)
  public function makeRotationY(theta:Float):Matrix4; // in place; a pure turn about y, radians
  public function setPosition(x:Float, y:Float, z:Float):Matrix4; // in place; overwrites the translation only
  public function multiply(m:Matrix4):Matrix4;        // in place; this = this * m (m applied first)
  public var elements:js.lib.Float32Array; // the 16 entries, column-major
}

@:native("THREE.Sphere") extern class Sphere {
  public function new();
  public var center:Vector3;
  public var radius:Float;
}

@:native("THREE.Frustum") extern class Frustum {
  public function new();
  public function setFromProjectionMatrix(m:Matrix4):Frustum;
  public function intersectsSphere(s:Sphere):Bool;
  public function intersectsBox(b:Box3):Bool; // is any part of this world-space box inside the frustum
}

@:native("THREE.Color") extern class Color {
  public function new(?hex:Int);
  public function multiplyScalar(s:Float):Color;
  public function copy(c:Color):Color;                   // copy another color's channels in place
  public function lerpColors(a:Color, b:Color, t:Float):Color; // set this = a->b lerp (t in 0..1)
  public function setHex(hex:Int):Color;                 // set channels from 0xRRGGBB (sRGB-decoded)
  public function setScalar(v:Float):Color;              // set all three channels to one LINEAR value
  public var r:Float;                                    // LINEAR red 0..1 (setHex decodes sRGB)
  public var g:Float;                                    // linear green
  public var b:Float;                                    // linear blue
}

@:native("THREE.Object3D") extern class Object3D {
  public var position:Vector3;
  public var rotation:Euler;
  public var quaternion:Quaternion;
  public var scale:Vector3;
  public var visible:Bool;
  public var castShadow:Bool;    // this object's geometry is rendered into shadow maps
  public var receiveShadow:Bool; // shadow maps are sampled onto this object's material
  public var renderOrder:Float;
  public var frustumCulled:Bool; // off for anything rebuilt per frame, whose bounds three cannot trust
  public var matrixWorld:Matrix4;
  public var userData:Dynamic;
  public var name:String;
  public var children:Array<Object3D>;
  public var parent:Null<Object3D>; // set by add()/remove(); null at a subtree root
  public var geometry:Dynamic;   // present on meshes; Dynamic for editor traversal
  public var material:Dynamic;
  public var isInstancedMesh:Bool;
  // fired before each SHADOW-map draw of this object: (renderer, object, camera, shadowCamera, geometry,
  // depthMaterial, group). three's own hook, a plain no-op until assigned
  public var onBeforeShadow:Dynamic;
  // fired after that draw, same args
  public var onAfterShadow:Dynamic;
  public function add(o:Object3D):Void;
  public function remove(o:Object3D):Void;
  public function removeFromParent():Void; // detach from whatever holds it: the scene, or a Chunks group
  public function traverse(cb:Object3D->Void):Void;
  public function traverseVisible(cb:Object3D->Void):Void; // traverse, skipping every hidden subtree
  public function applyMatrix4(m:Matrix4):Void;
  public function lookAt(v:Vector3):Void;
  public function clone(?recursive:Bool):Object3D; // deep-copy (recursive default true)
  public function updateMatrixWorld(?force:Bool):Void;
}

// axis-aligned bounding box (used to normalize loaded model scale/placement)
@:native("THREE.Box3") extern class Box3 {
  public function new();
  public var min:Vector3;
  public var max:Vector3;
  public function setFromObject(o:Object3D):Box3;
  public function getSize(target:Vector3):Vector3;
  public function getCenter(target:Vector3):Vector3;
  public function expandByPoint(p:Vector3):Box3; // grow the box to contain this point (a fresh Box3 is empty)
}

@:native("THREE.Scene") extern class Scene extends Object3D {
  public function new();
  public var background:Dynamic;
  public var fog:Dynamic;
}

@:native("THREE.Fog") extern class Fog {
  public function new(color:Int, near:Float, far:Float);
  public var near:Float; // where the fog starts, world units from the camera (a uniform, not a program key)
  public var far:Float;  // where it is opaque
}

@:native("THREE.PerspectiveCamera") extern class PerspectiveCamera extends Object3D {
  public function new(fov:Float, aspect:Float, near:Float, far:Float);
  public var fov:Float; // vertical field of view in DEGREES — world size to screen px, for brush cursors
  public var aspect:Float;
  public var far:Float; // the far clip plane; updateProjectionMatrix() after changing it
  public var projectionMatrix:Matrix4;
  public var matrixWorldInverse:Matrix4;
  public function updateProjectionMatrix():Void;
}

@:native("THREE.WebGLRenderer") extern class WebGLRenderer {
  public function new(params:Dynamic);
  public var domElement:Dynamic;
  public var outputColorSpace:Dynamic;
  public var toneMapping:Dynamic;
  public var toneMappingExposure:Float;
  public var shadowMap:Dynamic;
  public var info:RendererInfo;
  public var debug:{ checkShaderErrors:Bool }; // checkShaderErrors: read shader/program info logs on each program's first use (fills info.programs[].diagnostics); costs sync GPU round trips
  public var autoClear:Bool;
  public function setPixelRatio(r:Float):Void;
  public function getPixelRatio():Float;                  // current render scale; passes sized outside the composer need it to match
  public function setSize(w:Float, h:Float):Void;
  public function clearDepth():Void;
  public function setViewport(x:Float, y:Float, w:Float, h:Float):Void;
  public function setScissor(x:Float, y:Float, w:Float, h:Float):Void;
  public function setScissorTest(on:Bool):Void;
  public function render(scene:Scene, camera:Dynamic):Void;
  public function setRenderTarget(target:Dynamic):Void; // bind an offscreen WebGLRenderTarget (null = default framebuffer); its color space is baked into every program's cacheKey
  public function compile(scene:Scene, camera:Dynamic):Void; // pre-warm: compile all scene materials' shader programs up front (avoids first-frame stall)
  public function compileAsync(scene:Scene, camera:Dynamic):Dynamic; // like compile() but parallel + non-blocking (KHR_parallel_shader_compile); returns a Promise resolving when programs are ready
  public function initTexture(texture:Texture):Void; // upload a texture to the GPU now instead of on the first draw that samples it
}

@:native("THREE.OrthographicCamera") extern class OrthographicCamera extends Object3D {
  public function new(left:Float, right:Float, top:Float, bottom:Float, near:Float, far:Float);
  public function updateProjectionMatrix():Void;
}

@:native("THREE.AxesHelper") extern class AxesHelper extends Object3D {
  public function new(size:Float);
}

typedef RendererInfo = {
  var autoReset:Bool;
  function reset():Void;
  var render:{ var triangles:Int; var calls:Int; };
  var memory:{ var geometries:Int; var textures:Int; };
  var programs:Array<Dynamic>;   // compiled shader programs; length jumps == a (re)compile happened
};

@:native("THREE.AmbientLight") extern class AmbientLight extends Object3D {
  public function new(color:Int, intensity:Float);
}
@:native("THREE.HemisphereLight") extern class HemisphereLight extends Object3D {
  public function new(sky:Int, ground:Int, intensity:Float);
}
@:native("THREE.DirectionalLight") extern class DirectionalLight extends Object3D {
  public function new(color:Int, intensity:Float);
  public var target:Object3D; // the point the light aims at (must be in the scene graph to update)
  public var shadow:Dynamic;  // LightShadow: .mapSize (Vector2), .bias, .normalBias, .camera (ortho)
}
@:native("THREE.PointLight") extern class PointLight extends Object3D {
  public function new(color:Int, intensity:Float, ?distance:Float, ?decay:Float);
  public var color:Color;      // tint, a plain uniform — safe to rewrite per frame (not in the program key)
  public var distance:Float;   // falloff end; 0 = never cut off
}
// conical light: emits from position within a cone aimed at `target` (must be in the scene graph
// for its world matrix to update). angle = cone half-angle (rad), penumbra = soft edge 0..1
@:native("THREE.SpotLight") extern class SpotLight extends Object3D {
  public function new(color:Int, ?intensity:Float, ?distance:Float, ?angle:Float, ?penumbra:Float, ?decay:Float);
  public var target:Object3D;   // the point the cone aims at
  public var angle:Float;       // cone half-angle in radians
  public var penumbra:Float;    // soft-edge fraction (0 = hard, 1 = fully soft)
  public var distance:Float;    // falloff end
  public var intensity:Float;
  public var color:Color;       // bulb tint. a plain vec3 uniform, NOT in the program cache key, so a
                                // pooled slot may be recoloured per frame as it changes owner lamp
  public var shadow:Dynamic;    // LightShadow: .mapSize (Vector2), .bias, .camera (perspective, from angle)
}

@:native("THREE.BoxGeometry") extern class BoxGeometry {
  public function new(w:Float, h:Float, d:Float);
  public function translate(x:Float, y:Float, z:Float):BoxGeometry; // bakes the offset into vertices (from BufferGeometry), so a merged mesh needs no per-source transform
}
@:native("THREE.PlaneGeometry") extern class PlaneGeometry extends BufferGeometry {
  public function new(w:Float, h:Float);
}
@:native("THREE.RingGeometry") extern class RingGeometry {
  public function new(inner:Float, outer:Float, seg:Int);
}
@:native("THREE.SphereGeometry") extern class SphereGeometry {
  public function new(r:Float, wseg:Int, hseg:Int, ?phiStart:Float, ?phiLength:Float, ?thetaStart:Float, ?thetaLength:Float);
  public function rotateX(a:Float):SphereGeometry; // bakes rotation into vertices (from BufferGeometry)
  public function scale(x:Float, y:Float, z:Float):SphereGeometry; // bakes scale into vertices
}
@:native("THREE.CylinderGeometry") extern class CylinderGeometry {
  public function new(rt:Float, rb:Float, h:Float, ?radial:Int, ?heightSeg:Int, ?openEnded:Bool, ?thetaStart:Float, ?thetaLength:Float);
  public function rotateZ(a:Float):CylinderGeometry; // bakes rotation into vertices (from BufferGeometry)
  public function translate(x:Float, y:Float, z:Float):CylinderGeometry; // bakes translation into vertices
  public function scale(x:Float, y:Float, z:Float):CylinderGeometry;
}
@:native("THREE.EdgesGeometry") extern class EdgesGeometry {
  public function new(geo:Dynamic, ?thresholdAngle:Float);
}

// every attribute three builds off a glb is one of these. typed because reading uv per TEXEL
// (render.PolyPaint) leans on it far harder than reading a vertex per triangle ever did
@:native("THREE.BufferAttribute") extern class BufferAttribute {
  public function new(array:Dynamic, itemSize:Int); // a typed array, itemSize floats per vertex
  public var array:Dynamic;      // the backing typed array, whichever width the loader chose
  public var count:Int;          // ELEMENTS, not floats: vertices for position/uv, corners for index
  public var itemSize:Int;
  public var needsUpdate:Bool;
  public function getX(i:Int):Float;
  public function getY(i:Int):Float;
  public function getZ(i:Int):Float;
  public function setXYZ(i:Int, x:Float, y:Float, z:Float):BufferAttribute; // set element i (flag needsUpdate after, once it is drawn)
}

@:native("THREE.BufferGeometry") extern class BufferGeometry {
  public function new();
  public var groups:Array<{ var start:Int; var count:Int; var materialIndex:Int; }>;
  public var index:Dynamic;       // .getX(i)
  public var attributes:Dynamic;  // .position.getX/getY/getZ
  public function getAttribute(name:String):BufferAttribute; // null when the glb carries no such set
  public function setAttribute(name:String, attr:Dynamic):Void;
  public function setIndex(idx:Array<Int>):Void;
  public var boundingBox:Box3;    // null until computeBoundingBox() runs; the geometry's LOCAL extent
  public function computeVertexNormals():Void;
  public function applyMatrix4(m:Matrix4):BufferGeometry; // bake a transform into the positions/normals, in place
  public function clone():BufferGeometry;         // deep copy, attribute buffers included (render.Models.hullGeo bakes into one)
  public function computeBoundingBox():Void;      // fills boundingBox; local space, so it is unaffected by any instance transform
  public function computeBoundingSphere():Void;   // re-fit the cull sphere after mutating positions in place
  public function setDrawRange(start:Int, count:Int):Void; // draw a PREFIX of a preallocated buffer,
                                                           // so a live selection overlay never reallocates
  public function translate(x:Float, y:Float, z:Float):BufferGeometry; // bake an offset into the positions, in place
  public function clearGroups():Void; // drop every draw group (a mesh with a material ARRAY then draws nothing)
  public function addGroup(start:Int, count:Int, materialIndex:Int):Void; // one draw over [start, start + count) of the index
  public function dispose():Void;
}

@:native("THREE.Float32BufferAttribute") extern class Float32BufferAttribute {
  // three allocates the buffer itself when the first arg is a LENGTH rather than the values
  @:overload(function(len:Int, itemSize:Int):Void {})
  public function new(arr:Array<Float>, itemSize:Int);
  public var array:js.lib.Float32Array; // the backing buffer: write into it, then needsUpdate to re-upload
  public var count:Int;
  public var needsUpdate:Bool;
}

// a smooth curve through points (render.sewer.CultDetail's vessels). 'centripetal' never loops or
// overshoots on an uneven point spacing, which a jittered cell path always has
@:native("THREE.CatmullRomCurve3") extern class CatmullRomCurve3 {
  public function new(points:Array<Vector3>, ?closed:Bool, ?curveType:String, ?tension:Float);
  public function getPointAt(u:Float, ?target:Vector3):Vector3;   // point at arc-length fraction u (0..1)
  public function getTangentAt(u:Float, ?target:Vector3):Vector3; // unit tangent at arc-length fraction u
  public function getLength():Float;                              // total arc length, world units
}

// a tube swept along a curve (render.particles.BloodTube): uv.x runs 0..1 along it by arc length,
// and each ring vertex's normal points straight out from the curve
@:native("THREE.TubeGeometry") extern class TubeGeometry extends BufferGeometry {
  public function new(path:CatmullRomCurve3, ?tubularSegments:Int, ?radius:Float, ?radialSegments:Int, ?closed:Bool);
}

@:native("THREE.MeshStandardMaterial") extern class MeshStandardMaterial {
  public function new(params:Dynamic);
  public var map:Texture;
  public var emissive:Color;
  public var emissiveMap:Texture;
  public var emissiveIntensity:Float;
  public var alphaTest:Float; // fragments with map alpha below this are discarded (window-cutout sprites)
  public var roughness:Float;  // GGX lobe width; 1 is fully matte and is what render.Models.toLambert tests
  public var metalness:Float;  // 0 dielectric, 1 metal — and a metal has NO diffuse term at all, so 1
                               // with nothing to reflect renders BLACK. there is nothing to reflect in
                               // this build (see the PMREM note above), so treat this as pinned near 0
  public var userData:Dynamic;
}
@:native("THREE.MeshBasicMaterial") extern class MeshBasicMaterial {
  public function new(params:Dynamic);
  public var color:Color;   // base color (mutate in place, e.g. lerpColors, for live tinting)
  public var map:Texture;   // base-colour texture; swapped per pool slot on the additive FX quads
  public var opacity:Float; // 0..1, live per frame on those quads (needs transparent:true)
}
// diffuse-only lit material: per-pixel Lambert, no GGX specular lobe and no IBL. same map/emissive/
// shadow feature set as Standard minus roughness/metalness, so it is the drop-in for the fully matte
// city surfaces (all of which set roughness 1 / metalness 0) — see docs/3d-render.md
@:native("THREE.MeshLambertMaterial") extern class MeshLambertMaterial {
  public function new(params:Dynamic);
  public var map:Texture;
  public var color:Color;      // the albedo tint over the map, a plain uniform (not in the program key)
  public var emissive:Color;
  public var emissiveMap:Texture;
  public var emissiveIntensity:Float;
  public var alphaTest:Float; // fragments with map alpha below this are discarded (window-cutout sprites)
  // moves the material to the renderer's transparent queue so surviving alpha BLENDS instead of being
  // a hard cut. settable after construction on purpose: render.world.VisionMask.patch chooses which
  // mask branch to compile from this flag, so a material that wants the opaque branch AND a blended
  // edge (render.wild.WildRoad) has to patch first and set this second
  public var transparent:Bool;
  // blend level once `transparent` is on. driven per frame by render.facility.FacilityArea, which
  // fades a structure's roof and its south-facing wall faces as the player walks inside
  public var opacity:Float;
  // whether a drawn fragment writes depth. it has to follow `opacity` down: a faded surface that
  // still wrote depth would reject everything behind it however faint it drew
  public var depthWrite:Bool;
  // multiply the geometry's `color` attribute into the base colour. settable after construction so a
  // shared material builder (render.wild.WildGrass.material) can turn it on for one caller only
  public var vertexColors:Bool;
  public var userData:Dynamic;
}
// a lambert with a Blinn-Phong highlight: the ceiling spots reflect in it as a glint that moves with
// the camera. render.corp.CorpFurniture's polished boardroom top
@:native("THREE.MeshPhongMaterial") extern class MeshPhongMaterial {
  public function new(params:Dynamic);
  public var map:Texture;
  // the highlight's colour, i.e. its strength
  public var specular:Color;
  // the highlight's tightness: higher is a smaller, harder spot
  public var shininess:Float;
  public var userData:Dynamic;
}
@:native("THREE.ShaderMaterial") extern class ShaderMaterial {
  public function new(params:Dynamic);
  public var uniforms:Dynamic;
  // the GLSL source, editable until the first compile
  public var fragmentShader:String;
}
@:native("THREE.LineBasicMaterial") extern class LineBasicMaterial {
  public function new(params:Dynamic);
}
@:native("THREE.SpriteMaterial") extern class SpriteMaterial {
  public function new(params:Dynamic);
}

@:native("THREE.Mesh") extern class Mesh extends Object3D {
  public function new(geo:Dynamic, mat:Dynamic);
}
// one screen-facing square per vertex, size in world units with sizeAttenuation: render.cave.CaveMouthGlow's
// dust in the moonlight
@:native("THREE.Points") extern class Points extends Object3D {
  public function new(geo:Dynamic, mat:Dynamic);
}
@:native("THREE.PointsMaterial") extern class PointsMaterial {
  public function new(params:Dynamic);
}
@:native("THREE.InstancedMesh") extern class InstancedMesh extends Object3D {
  public function new(geo:Dynamic, mat:Dynamic, count:Int);
  public var instanceMatrix:InstancedBufferAttribute; // per-instance transforms, 16 floats each
  public var count:Int; // instances actually drawn (<= allocated); trimmed per frame by Models.cull
  public function setMatrixAt(i:Int, m:Matrix4):Void;
  public function getMatrixAt(i:Int, m:Matrix4):Void; // reads one instance's transform back out
  // the instances' union sphere raycast tests first: built off the first `count` instances on the
  // first raycast and cached, null rebuilds it on the next
  public var boundingSphere:Sphere;
  // per-instance colour, multiplied into the material's own. NULL until the first setColorAt, and
  // its existence is what compiles USE_INSTANCING_COLOR into the program
  public var instanceColor:InstancedBufferAttribute;
  public function setColorAt(i:Int, c:Color):Void;
  public function dispose():Void; // release GPU buffers when the mesh is thrown away
}
@:native("THREE.InstancedBufferAttribute") extern class InstancedBufferAttribute {
  public function new(array:Dynamic, itemSize:Int); // one value per instance (e.g. per-decal alpha)
  public var array:js.lib.Float32Array; // the raw backing buffer, itemSize floats per instance
  public var needsUpdate:Bool; // set true after writing `array` to re-upload
  public function setUsage(usage:Dynamic):InstancedBufferAttribute; // DynamicDrawUsage for per-frame updates
}
@:native("THREE.LineSegments") extern class LineSegments extends Object3D {
  public function new(geo:Dynamic, mat:Dynamic);
}
@:native("THREE.Group") extern class Group extends Object3D {
  public function new();
}
@:native("THREE.Sprite") extern class Sprite extends Object3D {
  public function new(mat:Dynamic);
}

@:native("THREE.Texture") extern class Texture {
  public function new();
  public var uuid:String;
  public var name:String; // three leaves it '', and render.Textures stamps the source path on it so
                          // render.PolyProbe can name the art under a clicked face
  public var image:Dynamic;
  public var needsUpdate:Bool;
  public var colorSpace:Dynamic;
  public var wrapS:Dynamic;
  public var wrapT:Dynamic;
  public var repeat:Vector2;
  public var offset:Vector2;
  public var center:Vector2;
  public var rotation:Float;
  public var anisotropy:Int;
  public var flipY:Bool; // glb textures ship flipY=false; a CanvasTexture defaults to true
  public var premultiplyAlpha:Bool; // premultiply on upload; pairs with material.premultipliedAlpha. needed for
                                    // hand-painted alpha, whose junk RGB under near-transparent texels otherwise
                                    // bleeds out as saturated specks once minified
  public var channel:Int; // which uv attribute this map samples (0 = `uv`, 1 = `uv1`, ...)
  public var minFilter:Dynamic; // minification filter; LinearFilter drops the mip chain (see generateMipmaps)
  public var magFilter:Dynamic; // magnification filter; LinearFilter is what turns a per-cell data map into a soft ramp
  public var generateMipmaps:Bool; // build a mip chain on upload. false for a small data map rebuilt often
  public var source:TextureSource; // the image this texture samples; clone() shares it, and three uploads once per source + params
  public var version:Int; // bumped by needsUpdate; a bind re-uploads when it differs from what was last uploaded
  public function clone():Texture;
  public function dispose():Void; // free the GPU texture — needed for one-off canvas-baked maps, which
                                  // render.View.disposeScene deliberately leaves alone (it assumes cached ones)
}
// the image data behind one or more Textures: three keys its GPU copies on this object, so every Texture
// sharing a source (clone(), render.Textures.share) shares one decode and one upload per param set
@:native("THREE.Source") extern class TextureSource {
  public var data:Dynamic; // the image/canvas itself (what Texture.image reads and writes)
  public var version:Int; // bumped by any sharer's needsUpdate; a moved version re-uploads on the next bind
}
// N same-size RGBA images as LAYERS of one texture, sampled `texture(sampler2DArray, vec3(u, v, layer))`:
// each layer is its own full 0..1 space, so wrap, mips and anisotropy work per layer (an atlas cannot wrap
// inside a sub-rect). flipY is not available on upload, so the data has to be written bottom row first
@:native("THREE.DataArrayTexture") extern class DataArrayTexture extends Texture {
  public function new(data:js.lib.Uint8Array, width:Int, height:Int, depth:Int);
  public var onUpdate:Void->Void; // fired once the GPU upload has run
}
@:native("THREE.CanvasTexture") extern class CanvasTexture extends Texture {
  public function new(canvas:Dynamic);
}
// NO EXTERN FOR PMREMGenerator, DELIBERATELY. Image-based lighting is not available in this build:
// PMREM's blurred mips render BLACK, measured on an isolated scene holding one sphere and nothing
// else (white equirect at intensity 1 — roughness 0.05 gives 108.2, 0.25 gives 1.2, 0.45 and up give
// 0). Only mip 0 carries anything, and the roughness band where that mip is selected is the same one
// tools/models.mjs documents as the half-float bloom catastrophe. Binding it would compile, run, and
// hand back black. render.world.PropEnv paints a reflection in the shader instead; its header and
// docs/3d-changes.md carry the full measurement
@:native("THREE.TextureLoader") extern class TextureLoader {
  public function new();
  public function load(path:String, ?onLoad:Dynamic, ?onProgress:Dynamic, ?onError:Dynamic):Texture;
}

// one hit face. a/b/c are indices into the geometry's position/uv attributes, which is what
// makes a face referenceable back to the glb (render.PolyProbe, render.PolyPaint)
typedef IntersectFace = {
  var a:Int;
  var b:Int;
  var c:Int;
  var materialIndex:Int;
  @:optional var normal:Vector3; // the face's own normal, in the object's local frame
};

typedef Intersection = {
  var object:Object3D;
  @:optional var face:IntersectFace;
  @:optional var faceIndex:Int;
  @:optional var instanceId:Int;
  @:optional var point:Vector3; // the hit, in WORLD space
  @:optional var uv:Vector2;    // interpolated uv at the hit
  var distance:Float;
};

// the world-space ray a Raycaster is currently set to. read it to run a CHEAPER intersection than
// intersectObjects, which is brute force: it costs 9.4ms against a 100k-triangle prop
typedef Ray = {
  var origin:Vector3;
  var direction:Vector3;  // unit length
};

@:native("THREE.Raycaster") extern class Raycaster {
  public function new();
  public var ray:Ray;
  public function setFromCamera(ndc:Vector2, cam:Object3D):Void;
  public function intersectObjects(objs:Array<Object3D>, recursive:Bool):Array<Intersection>;
}

// --- postprocessing addons (re-exported onto the same THREE global by the vendor bundle) ---
@:native("THREE.EffectComposer") extern class EffectComposer {
  public function new(renderer:WebGLRenderer);
  public var renderTarget1:Dynamic; // composer's primary offscreen RT (set .samples for MSAA)
  public var renderTarget2:Dynamic; // composer's ping-pong RT (kept in sync with rt1)
  public function addPass(p:Dynamic):Void;
  public function render():Void;
  public function setSize(w:Float, h:Float):Void;
  public function setPixelRatio(r:Float):Void; // render scale: resizes both targets AND every pass to w*r
  public function dispose():Void; // release the composer's render targets (bloom etc.) on teardown
}
@:native("THREE.RenderPass") extern class RenderPass {
  public function new(scene:Scene, camera:Object3D);
  public var clear:Bool;                                   // false = draw over the buffer the previous passes left
}
@:native("THREE.UnrealBloomPass") extern class UnrealBloomPass {
  public function new(resolution:Vector2, strength:Float, radius:Float, threshold:Float);
  public var enabled:Bool;
  public var renderTargetsHorizontal:Array<WebGLRenderTarget>; // one per mip of the blur chain, first blur direction
  public var renderTargetsVertical:Array<WebGLRenderTarget>;   // the same chain, second blur direction
  public var renderTargetBright:WebGLRenderTarget;             // the high-pass input of the chain
  public function dispose():Void; // frees its mip-chain RTs and materials — composer.dispose() does NOT touch passes
}
// an offscreen framebuffer; only what the render code frees by hand
@:native("THREE.WebGLRenderTarget") extern class WebGLRenderTarget {
  public function dispose():Void; // deletes its GL texture + framebuffer; the JS object may live on
}
// ground-truth ambient occlusion; renders its own depth + normal prepass of the scene each frame,
// so it is enabled-gated (a disabled pass is skipped whole by the composer) — see render.View.setAO
@:native("THREE.GTAOPass") extern class GTAOPass {
  public function new(scene:Scene, camera:Object3D, width:Float, height:Float);
  public var enabled:Bool;                                 // false = composer skips the pass and its prepass entirely
  public var blendIntensity:Float;                         // AO darkening strength over the beauty pass
  public function setSize(w:Float, h:Float):Void;          // resize the AO/denoise/prepass render targets
  public function updateGtaoMaterial(params:Dynamic):Void; // radius/distanceExponent/thickness/scale/samples
  public function dispose():Void;                          // frees its RTs/noise textures — composer.dispose() does NOT touch passes
  // the composer's per-frame entry, as a FIELD so it can be wrapped: the prepass renders the whole
  // scene with one opaque override material and a billboard goes into it as a solid slab. See
  // render.View, which hides the sprite layer for the duration of this call
  public var render:Dynamic;
  // the full-screen quad that multiplies the AO over the frame (render.View patches its shader to
  // leave the upright sprites out of it)
  public var blendMaterial:Dynamic;
}
@:native("THREE.OutputPass") extern class OutputPass {
  public function new();
  public var uniforms:Dynamic; // the pass's own uniform set, shared by reference with `material`
  public var material:ShaderMaterial; // a RawShaderMaterial: its source can be patched before the first frame
}
@:native("THREE.ShaderPass") extern class ShaderPass {
  public function new(shader:Dynamic);
  public var enabled:Bool;
  public var uniforms:Dynamic; // the pass's CLONED uniform set (write values here, not on the source shader object)
}
// glb loader (re-exported onto the THREE global by the vendor bundle); gltf.scene is the root Group
@:native("THREE.GLTFLoader") extern class GLTFLoader {
  public function new();
  public function load(url:String, onLoad:GLTF -> Void, ?onProgress:Dynamic -> Void, ?onError:Dynamic -> Void):Void;
}
typedef GLTF = {
  var scene:Object3D; // root node of the loaded model
};
