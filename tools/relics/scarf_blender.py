"""Grandma's scarf in Blender: toon shading and an ink outline, rendered on a clear background.
    blender -b -P tools/relics/scarf_blender.py -- OUT.png
"""
import bpy, math, sys
from mathutils import Vector

out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 540
scene.view_settings.view_transform = "Standard"

def toon(name, color, shade, bump=True):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    diff = nt.nodes.new("ShaderNodeBsdfDiffuse")
    rgb = nt.nodes.new("ShaderNodeShaderToRGB")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    ramp.color_ramp.elements[0].color = (*shade, 1)
    ramp.color_ramp.elements[1].position = .35
    ramp.color_ramp.elements[1].color = (*color, 1)
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(diff.outputs[0], rgb.inputs[0])
    nt.links.new(rgb.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], em.inputs[0])
    nt.links.new(em.outputs[0], o.inputs[0])
    if bump:  # knitted ribs
        wave = nt.nodes.new("ShaderNodeTexWave")
        wave.inputs["Scale"].default_value = 9
        wave.bands_direction = "Z"
        b = nt.nodes.new("ShaderNodeBump")
        b.inputs["Strength"].default_value = .6
        nt.links.new(wave.outputs["Fac"], b.inputs["Height"])
        nt.links.new(b.outputs[0], diff.inputs["Normal"])
    return m

def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + .055) / 1.055) ** 2.4 if x > .04045 else x / 12.92 for x in c)

RED = toon("red", srgb("#e2463b"), srgb("#a92b25"))
CREAM = toon("cream", srgb("#fff3d6"), srgb("#e3cfa4"), False)
MUST = toon("mustard", srgb("#f2b632"), srgb("#c98b12"), False)
GREEN = toon("green", srgb("#6db544"), srgb("#468a2c"), False)
INK = toon("ink", srgb("#17121c"), srgb("#17121c"), False)
INK.use_backface_culling = True
INK.use_backface_culling_shadow = True

# flat rounded profile for a knitted scarf
prof = bpy.data.curves.new("prof", "CURVE")
prof.dimensions = "2D"
sp = prof.splines.new("POLY")
pts = []
for i in range(24):
    a = i / 24 * 2 * math.pi
    pts.append((0.3 * math.copysign(abs(math.cos(a)) ** .6, math.cos(a)), 0.15 * math.copysign(abs(math.sin(a)) ** .7, math.sin(a))))
sp.points.add(len(pts) - 1)
for p, (x, y) in zip(sp.points, pts):
    p.co = (x, y, 0, 1)
sp.use_cyclic_u = True
prof_obj = bpy.data.objects.new("prof", prof)
scene.collection.objects.link(prof_obj)
prof_obj.hide_render = True

def strip(name, path, t0, t1, mat, steps=24, tilt=0.0):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_mode = "OBJECT"
    cu.bevel_object = prof_obj
    cu.use_fill_caps = mat is RED
    cu.twist_mode = "MINIMUM"
    s = cu.splines.new("POLY")
    s.points.add(steps)
    for i, p in enumerate(s.points):
        t = t0 + (t1 - t0) * i / steps
        p.co = (*path(t), 1)
        p.tilt = tilt
    ob = bpy.data.objects.new(name, cu)
    scene.collection.objects.link(ob)
    cu.materials.append(mat)
    cu.materials.append(INK)
    # to a mesh, then an inverted hull outline
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.object
    bpy.ops.object.shade_smooth()
    mod = ob.modifiers.new("ink", "SOLIDIFY")
    mod.thickness = -0.07
    mod.use_flip_normals = True
    mod.material_offset = 1
    return ob

def bez(p0, p1, p2, p3):
    return lambda t: tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3))

loop = lambda t: (1.15 * math.cos(t * 2 * math.pi), 0.6 * math.sin(t * 2 * math.pi), 1.35 + 0.5 * math.sin(t * 2 * math.pi))
strip("loop", loop, 0, 1, RED, 64)

def tail(name, path, stripes):
    edges = [0.0] + [x for s in stripes for x in s[:2]] + [1.0]
    strip(name + "0", path, 0, stripes[0][0], RED, 30)
    for i, (a, b, m) in enumerate(stripes):
        strip(name + "s%d" % i, path, a, b, m, 6)
        nxt = stripes[i + 1][0] if i + 1 < len(stripes) else 1.0
        if nxt > b:
            strip(name + "r%d" % i, path, b, nxt, RED, 6)
    return path(1.0)

STR = [(.62, .68, CREAM), (.72, .76, MUST), (.80, .86, CREAM)]
right_end = tail("right", bez((0.45, -0.7, 1.05), (0.75, -0.75, 0.2), (0.6, -0.6, -0.6), (0.85, -0.55, -1.45)), STR)
left_end = tail("left", bez((-0.2, -0.85, 1.0), (-0.3, -1.0, 0.2), (-0.7, -0.95, -0.6), (-0.95, -0.9, -1.5)), STR)

# the knot
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.42, location=(0.08, -0.95, 1.05))
knot = bpy.context.object
knot.scale = (1.1, 0.7, 0.85)
knot.data.materials.append(RED)
knot.data.materials.append(INK)
m = knot.modifiers.new("ink", "SOLIDIFY"); m.thickness = -0.07; m.use_flip_normals = True; m.material_offset = 1
bpy.ops.object.shade_smooth()

# fringe
for end, side in ((right_end, 1), (left_end, -1)):
    for k in range(6):
        x = end[0] - 0.3 + k * 0.12
        bpy.ops.mesh.primitive_cylinder_add(radius=0.035, depth=0.4, location=(x + side * 0.03, end[1] - 0.02, end[2] - 0.2))
        f = bpy.context.object
        f.rotation_euler = (0, side * 0.12, 0)
        f.data.materials.append(CREAM)
        f.data.materials.append(INK)
        m = f.modifiers.new("ink", "SOLIDIFY"); m.thickness = -0.03; m.use_flip_normals = True; m.material_offset = 1

# grandma's green darn on the loop
bpy.ops.mesh.primitive_cube_add(size=0.34, location=(0.75, -0.55, 1.12))
patch = bpy.context.object
patch.scale = (1, 0.25, 1)
patch.rotation_euler = (0.2, 0, 0.5)
patch.data.materials.append(GREEN)
patch.data.materials.append(INK)
m = patch.modifiers.new("ink", "SOLIDIFY"); m.thickness = -0.03; m.use_flip_normals = True; m.material_offset = 1

# light and camera
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3
sun.rotation_euler = (math.radians(50), math.radians(-30), math.radians(-20))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.type = "ORTHO"
cam.data.ortho_scale = 4.6
cam.location = (0, -8, 1.1)
cam.rotation_euler = (math.radians(84), 0, 0)
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.use_freestyle = True
scene.render.line_thickness_mode = "ABSOLUTE"
scene.render.line_thickness = 4.5
ls = scene.view_layers[0].freestyle_settings.linesets[0]
ls.select_by_visibility = True
ls.select_crease = False
ls.select_border = False
ls.select_silhouette = False
ls.select_external_contour = True
ls.select_contour = True
ls.linestyle = ls.linestyle or bpy.data.linestyles.new("ink")
ls.linestyle.color = srgb("#17121c")
ls.linestyle.thickness = 3.5
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
