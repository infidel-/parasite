"""Renders one kit piece from a list of cameras, for tools/loop/review.py.

    blender.exe --background --factory-startup --python <this> -- <job.json, a Windows path>

job: {kit_build, kit, name, glow (an emissive map's Windows path or null), shots: [{out, loc, target, span, w, h}]}
The paint is shown as the game's flat light shows it: one soft key and a high floor, no speculars, the glow map's lit
part at full. Backgrounds come out transparent.
"""
import json
import sys

import bpy
import mathutils

job = json.load(open(sys.argv[sys.argv.index("--") + 1], encoding="utf8"))
# the kit without its own main()
src = open(job["kit_build"], encoding="utf8").read()
kit = {"__name__": "kit"}
exec(compile(src[:src.rindex("main()")], job["kit_build"], "exec"), kit)
kit["use"](job["kit"])
kit["clear"]()
obs = kit["build"](job["name"])
for ob in obs:
    kit["report"](ob)

sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE"
sc.eevee.taa_render_samples = 16
sc.view_settings.view_transform = "Standard"
sc.world = bpy.data.worlds.new("w")
sc.render.film_transparent = True


def math(nt, op, value):
    n = nt.nodes.new("ShaderNodeMath")
    n.operation = op
    n.inputs[1].default_value = value
    return n


def relight(m):
    """a material as unlit paint times (0.93 + the key), the glow's lit texels at 1"""
    nt = m.node_tree
    out = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
    paint = nt.nodes.active if nt.nodes.active and nt.nodes.active.type == "TEX_IMAGE" else \
        [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
    link = nt.links.new
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    dot.inputs[1].default_value = (-0.17, -0.07, 0.17)
    add = math(nt, "ADD", 0.93)
    lin = math(nt, "POWER", 2.2)
    link(geo.outputs["Normal"], dot.inputs[0])
    link(dot.outputs["Value"], add.inputs[0])
    link(add.outputs[0], lin.inputs[0])
    level = lin.outputs[0]
    if job.get("glow"):
        glow = nt.nodes.new("ShaderNodeTexImage")
        glow.image = bpy.data.images.load(job["glow"], check_existing=True)
        lit = math(nt, "GREATER_THAN", 0.2)
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "FLOAT"
        mix.inputs[3].default_value = 1.0
        link(glow.outputs["Color"], lit.inputs[0])
        link(lit.outputs[0], mix.inputs["Factor"])
        link(level, mix.inputs[2])
        level = mix.outputs[0]
    scale = nt.nodes.new("ShaderNodeVectorMath")
    scale.operation = "SCALE"
    emit = nt.nodes.new("ShaderNodeEmission")
    link(paint.outputs["Color"], scale.inputs[0])
    link(level, scale.inputs["Scale"])
    link(scale.outputs[0], emit.inputs["Color"])
    link(emit.outputs[0], out.inputs["Surface"])


for m in {m for ob in obs for m in ob.data.materials}:
    relight(m)
for s in job["shots"]:
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    loc, at = mathutils.Vector(s["loc"]), mathutils.Vector(s["target"])
    cam.location = loc
    cam.rotation_euler = (at - loc).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = s["span"]
    cam.data.clip_start, cam.data.clip_end = 0.01, 500
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = s["w"], s["h"]
    sc.render.filepath = s["out"]
    bpy.ops.render.render(write_still=True)
