"""Renders Masteros's trophy hall and the stands of the HERO PASS's page in Blender (docs/HERO_PASS.md, "The look"). It's
run by make_hero_pass_art.py, which turns what it writes into pixel art; nothing here is seen in the game as it is.

    blender -b --factory-startup -P tools/ui/render_hero_pass_hall.py -- OUT_DIR [hall|stands|dial]

Every picture is rendered in the art's own pixels, one ray direction a pixel, so its edges are hard. With each goes an
`_ids` picture with a flat color per object: the ink lines are drawn where they change.
"""

import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1 :]
OUT = Path(ARGS[0]).resolve()
WHAT = ARGS[1:] or ["hall", "stands", "dial"]
random.seed(9)

# The hall on the screen: its size in pixels and how many metres the back wall is wide; the wall's foot is halfway down.
HALL = (340, 186)
WIDE = 24.0
TALL = WIDE * HALL[1] / HALL[0]
FOOT = 0.51
EYE, AWAY = 3.0, 17.0


def reset(size, samples, clear=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.pixel_filter_type = "BOX"
    scene.cycles.filter_width = 0.01
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = clear
    # Its grain would make every pixel of the `_ids` another object.
    scene.render.dither_intensity = 0
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    scene.world = world
    return scene


def ambient(color, strength):
    node = next(n for n in bpy.context.scene.world.node_tree.nodes if n.type == "BACKGROUND")
    node.inputs["Color"].default_value = (*color, 1)
    node.inputs["Strength"].default_value = strength


def material(name, color, rough=0.8, metal=0.0, glow=None, bricks=None, noise=0.0):
    """`bricks`: (width, height, mortar) in metres on the object's own X and Z (or X and Y on a floor)."""
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    tree = made.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    if glow:
        shader.inputs["Emission Color"].default_value = (*glow[0], 1)
        shader.inputs["Emission Strength"].default_value = glow[1]
    if not bricks and not noise:
        return made
    place = tree.nodes.new("ShaderNodeTexCoord")
    last = None
    if bricks:
        width, height, mortar, flat = bricks
        split = tree.nodes.new("ShaderNodeSeparateXYZ")
        join = tree.nodes.new("ShaderNodeCombineXYZ")
        tree.links.new(place.outputs["Object"], split.inputs[0])
        tree.links.new(split.outputs["X"], join.inputs["X"])
        tree.links.new(split.outputs["Y" if flat else "Z"], join.inputs["Y"])
        brick = tree.nodes.new("ShaderNodeTexBrick")
        brick.inputs["Scale"].default_value = 1
        brick.inputs["Brick Width"].default_value = width
        brick.inputs["Row Height"].default_value = height
        brick.inputs["Mortar Size"].default_value = mortar
        brick.inputs["Color1"].default_value = (*color, 1)
        brick.inputs["Color2"].default_value = (*[c * 0.6 for c in color], 1)
        brick.inputs["Mortar"].default_value = (*[c * 0.16 for c in color], 1)
        tree.links.new(join.outputs[0], brick.inputs["Vector"])
        last = brick.outputs["Color"]
        bump = tree.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.8
        bump.inputs["Distance"].default_value = 0.08
        bump.invert = True
        tree.links.new(brick.outputs["Fac"], bump.inputs["Height"])
        tree.links.new(bump.outputs[0], shader.inputs["Normal"])
    if noise:
        grain = tree.nodes.new("ShaderNodeTexNoise")
        grain.inputs["Scale"].default_value = 1.7
        grain.inputs["Detail"].default_value = 6
        tree.links.new(place.outputs["Object"], grain.inputs["Vector"])
        mix = tree.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = noise
        colors = [s for s in mix.inputs if s.type == "RGBA"]
        if last:
            tree.links.new(last, colors[0])
        else:
            colors[0].default_value = (*color, 1)
        ramp = tree.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = 0.35
        ramp.color_ramp.elements[1].position = 0.62
        tree.links.new(grain.outputs[0], ramp.inputs[0])
        tree.links.new(ramp.outputs[0], colors[1])
        last = next(s for s in mix.outputs if s.type == "RGBA")
    tree.links.new(last, shader.inputs["Base Color"])
    return made


def finish(made, name, look, bevel=0.0):
    made.name = name
    made.data.materials.clear()
    made.data.materials.append(look)
    if bevel:
        edge = made.modifiers.new("Edge", "BEVEL")
        edge.width = bevel
        edge.segments = 1
    return made


def box(name, look, x, y, z, wide, deep, tall, bevel=0.0, turn=(0, 0, 0)):
    """Centred on x and y, standing on z."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + tall / 2), rotation=turn)
    made = bpy.context.object
    made.scale = (wide, deep, tall)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(made, name, look, bevel)


def tube(name, look, x, y, z, radius, tall, sides=16, top=None, turn=(0, 0, 0), bevel=0.0):
    bpy.ops.mesh.primitive_cone_add(
        vertices=sides, radius1=radius, radius2=radius if top is None else top, depth=tall, location=(x, y, z + tall / 2), rotation=turn
    )
    return finish(bpy.context.object, name, look, bevel)


def ball(name, look, x, y, z, radius, scale=(1, 1, 1), smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=radius, location=(x, y, z))
    made = bpy.context.object
    made.scale = scale
    if smooth:
        bpy.ops.object.shade_smooth()
    return finish(made, name, look)


def ring(name, look, x, y, z, radius, thick, turn=(math.pi / 2, 0, 0), sides=32):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=radius, minor_radius=thick, major_segments=sides, minor_segments=8, location=(x, y, z), rotation=turn
    )
    return finish(bpy.context.object, name, look)


def outline(name, look, points, y, deep):
    """A flat shape in the wall's plane, `deep` thick towards the hall."""
    front = [(x, y - deep, z) for x, z in points]
    back = [(x, y, z) for x, z in points]
    count = len(points)
    faces = [tuple(range(count)), tuple(range(2 * count - 1, count - 1, -1))]
    faces += [(i, i + count, (i + 1) % count + count, (i + 1) % count) for i in range(count)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(front + back, [], faces)
    mesh.update()
    made = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(made)
    return finish(made, name, look)


def lamp(kind, color, power, at, size=0.5, aim=None, angle=None):
    data = bpy.data.lights.new("Lamp", kind)
    data.color, data.energy = color, power
    if kind == "AREA":
        data.shape = "RECTANGLE"
        data.size, data.size_y = size
    else:
        data.shadow_soft_size = size
    if angle:
        data.spot_size, data.spot_blend = angle, 0.7
    made = bpy.data.objects.new("Lamp", data)
    made.location = at
    if aim:
        made.rotation_euler = (Vector(aim) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    # Lit things show it, the floor doesn't mirror the lamp itself.
    made.visible_glossy = False
    bpy.context.collection.objects.link(made)


def shoot(name):
    """The picture, then its objects in flat colors."""
    scene = bpy.context.scene
    scene.render.filepath = str(OUT / f"{name}.png")
    bpy.ops.render.render(write_still=True)
    for index, made in enumerate(o for o in scene.objects if o.type == "MESH"):
        look = bpy.data.materials.new("Id")
        look.use_nodes = True
        tree = look.node_tree
        tree.nodes.clear()
        glow, end = tree.nodes.new("ShaderNodeEmission"), tree.nodes.new("ShaderNodeOutputMaterial")
        number = index * 37 % 511 + 1
        glow.inputs["Color"].default_value = (number % 8 / 7, number // 8 % 8 / 7, number // 64 / 7, 1)
        tree.links.new(glow.outputs[0], end.inputs["Surface"])
        made.data.materials.clear()
        made.data.materials.append(look)
    scene.cycles.samples = 1
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Raw"
    scene.render.filepath = str(OUT / f"{name}_ids.png")
    bpy.ops.render.render(write_still=True)


def camera_hall():
    data = bpy.data.cameras.new("Camera")
    data.sensor_width = 36
    data.lens = 36 * AWAY / WIDE
    # Level, so the columns stay upright; the picture is slid down until the wall's foot is where it should be.
    data.shift_y = ((FOOT - 0.5) * TALL - EYE) / WIDE
    made = bpy.data.objects.new("Camera", data)
    made.location = (0, -AWAY, EYE)
    made.rotation_euler = (math.pi / 2, 0, 0)
    bpy.context.collection.objects.link(made)
    bpy.context.scene.camera = made


def arch(half, foot, spring, steps=18):
    """A pointed arch's outline."""
    points = [(-half, foot), (half, foot)]
    radius = half * 1.5
    lean = math.acos((radius - half) / radius)
    right = [(half - radius + radius * math.cos(a), spring + radius * math.sin(a)) for a in [lean * i / steps for i in range(steps + 1)]]
    left = [(-x, z) for x, z in reversed(right[:-1])]
    return points + right + left


def crown(x, z, size):
    shape = [(-1, -0.5), (1, -0.5), (1.15, 0.6), (0.55, 0.05), (0, 0.85), (-0.55, 0.05), (-1.15, 0.6)]
    return [(x + px * size, z + pz * size) for px, pz in shape]


def hall():
    reset(HALL, 900)
    ambient((0.12, 0.09, 0.24), 0.6)
    camera_hall()
    stone = material("Stone", (0.20, 0.15, 0.30), 0.85, bricks=(1.25, 0.6, 0.035, False), noise=0.45)
    smooth = material("Smooth", (0.27, 0.21, 0.39), 0.7, noise=0.2)
    floor = material("Floor", (0.10, 0.08, 0.17), 0.42, bricks=(2.2, 1.5, 0.06, True), noise=0.4)
    gold = material("Gold", (0.92, 0.56, 0.12), 0.4, 0.35)
    bronze = material("Bronze", (0.42, 0.22, 0.09), 0.45, 0.8)
    steel = material("Steel", (0.55, 0.58, 0.70), 0.3, 0.9)
    cloth = material("Cloth", (0.26, 0.04, 0.42), 0.9, noise=0.3)
    red = material("Red", (0.55, 0.05, 0.08), 0.6)
    dark = material("Dark", (0.03, 0.03, 0.06), 0.9)
    lead = material("Lead", (0.05, 0.05, 0.09), 0.6, 0.3)
    rubble = material("Rubble", (0.24, 0.20, 0.33), 0.9, noise=0.8)

    # The wall, cut open by the great window.
    wall = box("Wall", stone, 0, 0.5, -0.2, 34, 1, 16)
    hole = outline("Hole", stone, arch(4.15, 1.05, 3.4), 2, 4)
    cut = wall.modifiers.new("Cut", "BOOLEAN")
    cut.object, cut.operation, cut.solver = hole, "DIFFERENCE", "EXACT"
    bpy.context.view_layer.objects.active = wall
    bpy.ops.object.modifier_apply(modifier="Cut")
    bpy.data.objects.remove(hole)
    box("Floor", floor, 0, -8, -0.4, 40, 18, 0.4)

    # The window's stone and golden edges and its lead.
    for half, thick, y, look, rise in ((4.45, 0.2, -0.05, smooth, 0), (4.15, 0.09, -0.12, gold, 0)):
        points = arch(half, 1.05 - rise, 3.4)
        curve = bpy.data.curves.new("Edge", "CURVE")
        curve.dimensions = "3D"
        curve.bevel_depth = thick
        line = curve.splines.new("POLY")
        line.points.add(len(points) - 1)
        for point, (x, z) in zip(line.points, points):
            point.co = (x, y, z, 1)
        line.use_cyclic_u = True
        made = bpy.data.objects.new("Edge", curve)
        bpy.context.collection.objects.link(made)
        made.data.materials.append(look)
        bpy.context.view_layer.objects.active = made
        made.select_set(True)
        bpy.ops.object.convert(target="MESH")
        made.select_set(False)
    for x in (-2.1, 0, 2.1):
        box("Lead", lead, x, 0.4, 1.0, 0.13, 0.13, 8.4)
    for z in (2.6, 4.4, 6.2):
        box("Lead", lead, 0, 0.4, z, 8.6, 0.13, 0.13)

    # Outside: a green storm over a dead city.
    sky = material("Sky", (0, 0, 0))
    tree = sky.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    place = tree.nodes.new("ShaderNodeTexCoord")
    clouds = tree.nodes.new("ShaderNodeTexNoise")
    clouds.inputs["Scale"].default_value = 0.33
    clouds.inputs["Detail"].default_value = 7
    clouds.inputs["Distortion"].default_value = 1.4
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.34, (0.004, 0.05, 0.03, 1)
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.72, (0.72, 1.0, 0.30, 1)
    middle = ramp.color_ramp.elements.new(0.52)
    middle.color = (0.05, 0.36, 0.10, 1)
    tree.links.new(place.outputs["Object"], clouds.inputs["Vector"])
    tree.links.new(clouds.outputs[0], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.15
    box("Sky", sky, 0, 14, -4, 50, 0.2, 30)
    ball("Moon", material("Moon", (0, 0, 0), glow=((0.80, 1.0, 0.55), 1.5)), 5.2, 13, 9.4, 1.9)
    far = material("Far", (0, 0, 0), glow=((0.010, 0.085, 0.045), 1))
    near = material("Near", (0, 0, 0), glow=((0.003, 0.030, 0.022), 1))
    for look, y, low, high, wide in ((far, 11, 2.5, 6.6, 1.0), (near, 7, 1.2, 4.2, 1.3)):
        x = -9.0
        while x < 9:
            size = random.uniform(0.6, 1.4) * wide
            tall = random.uniform(low, high)
            lean = random.uniform(-0.10, 0.10)
            box("Ruin", look, x, y, -1, size, 0.5, tall + 1, turn=(0, lean, 0))
            for _ in range(2):
                box("Stump", look, x + random.uniform(-size, size) / 3, y, tall - 0.3, size * 0.22, 0.4, random.uniform(0.3, 1.0), turn=(0, lean, 0))
            x += size * random.uniform(1.0, 1.5)

    # The columns, with golden heads and feet.
    for x in (-5.75, 5.75, -12.1, 12.1):
        box("Plinth", smooth, x, -0.9, 0, 1.7, 1.7, 0.55, 0.06)
        ring("Foot", gold, x, -0.9, 0.66, 0.62, 0.11, (0, 0, 0))
        tube("Shaft", smooth, x, -0.9, 0.7, 0.58, 4.6, 12, 0.5)
        ring("Neck", gold, x, -0.9, 5.25, 0.55, 0.1, (0, 0, 0))
        tube("Head", smooth, x, -0.9, 5.3, 0.55, 0.6, 12, 0.95)
        box("Beam", smooth, x, -0.9, 5.9, 2.1, 2.0, 0.5, 0.06)
        box("BeamEdge", gold, x, -0.95, 5.82, 2.16, 2.02, 0.12)
    box("Cornice", smooth, 0, -0.35, 6.3, 34, 0.9, 0.9)

    # The bays: a banner behind whoever stands there, and what he took from others on the wall.
    for side in (-1, 1):
        x = side * 8.9
        width = 3.4
        outline("Banner", cloth, [(x - width / 2, 6.6), (x - width / 2, 1.5), (x, 0.75), (x + width / 2, 1.5), (x + width / 2, 6.6)], -0.02, 0.10)
        for edge in (-1, 1):
            outline("Hem", gold, [(x + edge * width / 2 - 0.09, 6.6), (x + edge * width / 2 - 0.09, 1.5), (x + edge * width / 2 + 0.09, 1.5), (x + edge * width / 2 + 0.09, 6.6)], -0.1, 0.06)
            outline("Hem", gold, [(x, 0.66), (x + edge * width / 2, 1.42), (x + edge * width / 2, 1.62), (x, 0.86)], -0.1, 0.06)
        outline("Crown", gold, crown(x, 4.75, 0.85), -0.12, 0.08)
        # Outer and inner trophies.
        out, inner = side * 11.05, side * 6.85
        ring("ShieldRim", steel, out, -0.25, 4.5, 0.62, 0.13)
        tube("Shield", bronze, out, -0.2, 4.4, 0.6, 0.2, 24, turn=(math.pi / 2, 0, 0))
        for turn in (0, math.pi / 2):
            box("ShieldBar", steel, out, -0.33, 3.95, 0.14, 0.08, 1.1, turn=(0, turn, 0))
        ball("Boss", gold, out, -0.36, 4.5, 0.22)
        for turn in (-0.55, 0.55):
            box("Blade", steel, inner, -0.2, 3.7, 0.15, 0.08, 1.7, turn=(0, turn, 0))
            box("Guard", gold, inner - math.sin(turn) * 0.62, -0.24, 3.94, 0.5, 0.12, 0.12, turn=(0, turn, 0))
        ball("Helmet", bronze, inner, -0.3, 2.7, 0.42, (1, 0.8, 1.1))
        box("Slit", dark, inner, -0.62, 2.52, 0.5, 0.1, 0.12)
        box("Nose", dark, inner, -0.62, 2.2, 0.12, 0.1, 0.4)
        outline("Crest", red, [(inner - 0.1, 3.0), (inner + 0.1, 3.0), (inner + 0.16, 3.55), (inner - 0.16, 3.55)], -0.3, 0.2)
        box("Mask", gold, out, -0.25, 2.35, 0.62, 0.2, 0.75, 0.12)
        for eye in (-0.15, 0.15):
            box("Eye", dark, out + eye, -0.37, 2.72, 0.17, 0.1, 0.1)
        box("Shelf", bronze, out, -0.3, 1.95, 1.0, 0.5, 0.12)
        box("Shelf", bronze, inner, -0.3, 1.95, 1.0, 0.5, 0.12)

    # The steps under the window, and what has fallen on them.
    for index in range(3):
        box("Step", smooth, 0, -0.6 - (2 - index) * 0.25, index * 0.32, 10.6 - index * 0.9, 1.9 + (2 - index) * 0.7, 0.32, 0.03)
    for _ in range(46):
        side = random.choice((-1, 1))
        x, y = side * random.uniform(4.2, 12.5), random.uniform(-3.4, -0.6)
        size = random.uniform(0.10, 0.42)
        box("Rubble", rubble, x, y, -0.05, size, size, size * random.uniform(0.5, 1.0), 0.03, tuple(random.uniform(-0.7, 0.7) for _ in range(3)))

    # The bowls of fire beside the steps; the flames are the page's.
    for side in (-1, 1):
        x = side * 4.75
        tube("Leg", bronze, x, -2.3, 0, 0.16, 1.5, 8, 0.10)
        tube("BowlFoot", bronze, x, -2.3, 0, 0.42, 0.14, 12)
        tube("Bowl", gold, x, -2.3, 1.45, 0.22, 0.42, 14, 0.58)
        lamp("POINT", (0.42, 1.0, 0.20), 330, (x, -2.5, 2.7), 0.25)

    lamp("AREA", (0.45, 1.0, 0.28), 1250, (0, 0.9, 4.2), (8, 6), (0, -9, 0))
    for side in (-1, 1):
        # A warm light on each bay, and one from the front.
        lamp("SPOT", (1.0, 0.66, 0.30), 1250, (side * 8.9, -4.6, 7.4), 0.3, (side * 8.9, 0, 2.7), 1.15)
    lamp("AREA", (0.55, 0.42, 1.0), 130, (0, -13, 8), (14, 4), (0, 0, 2))
    shoot("hall")


def camera_stand(size, wide, middle, tip=0.20):
    data = bpy.data.cameras.new("Camera")
    data.type = "ORTHO"
    data.ortho_scale = wide * max(1, size[1] / size[0])
    made = bpy.data.objects.new("Camera", data)
    made.location = (0, -20 * math.cos(tip), middle + 20 * math.sin(tip))
    made.rotation_euler = (math.pi / 2 - tip, 0, 0)
    bpy.context.collection.objects.link(made)
    bpy.context.scene.camera = made


def stand_lights(power=1.0):
    ambient((0.20, 0.16, 0.34), 0.7)
    lamp("AREA", (1.0, 0.93, 0.82), 1700 * power, (-5, -9, 9), (3, 3), (0, 0, 0))
    lamp("AREA", (0.5, 1.0, 0.35), 420 * power, (6, 2, 5), (3, 3), (0, 0, 1))


def stands():
    # A tier's stand, one for each fifth tier with a socket in it, and the dais the two stand on. Where they glow is a
    # picture of its own (`_glow`), in white to tint.
    for name, size, wide, build in (
        ("stand", (40, 28), 4.0, "plain"),
        ("stand_stone", (46, 32), 4.6, "stone"),
        ("dais", (96, 34), 9.6, "dais"),
    ):
        for glowing in (False, True):
            reset(size, 900, True)
            stone = material("Stone", (0.22, 0.16, 0.36), 0.75, bricks=(1.1, 0.45, 0.04, False), noise=0.25)
            top = material("Top", (0.27, 0.21, 0.42), 0.7)
            face = material("Face", (0.022, 0.018, 0.05), 0.8)
            gold = material("Gold", (0.90, 0.56, 0.14), 0.4, 0.4)
            metal = gold if build != "plain" else material("Metal", (0.40, 0.36, 0.56), 0.35, 0.8)
            light = material("Light", (0, 0, 0), glow=((1, 1, 1), 1)) if glowing else face
            half = wide / 2
            if build == "dais":
                high = 3.15
                box("Low", stone, 0, 0, 0, wide - 0.2, 2.0, 0.45, 0.06)
                box("Body", stone, 0, 0, 0.4, wide - 1.0, 1.6, 2.15, 0.06)
                box("Face", face, 0, -0.82, 0.55, wide - 1.7, 0.08, 1.82)
                for z in (0.44, 2.40):
                    box("Edge", gold, 0, -0.86, z, wide - 1.3, 0.14, 0.13)
                for x in (-1, 1):
                    box("Edge", gold, x * (half - 0.72), -0.86, 0.44, 0.14, 0.14, 2.09)
                box("Lip", top, 0, 0, 2.55, wide - 0.5, 2.1, 0.32, 0.06)
                box("Light", light, 0, -1.02, 2.48, wide - 1.0, 0.1, 0.10)
            else:
                extra = 0.35 if build == "stone" else 0
                high = 2.45 + extra
                box("Low", stone, 0, 0, 0, wide - 0.5, 1.7, 0.4, 0.06)
                box("Body", stone, 0, 0, 0.35, wide - 0.9, 1.4, 1.35 + extra, 0.06)
                box("Face", face, 0, -0.72, 0.52, wide - 1.25, 0.08, 0.98 + extra * 0.4)
                box("Edge", metal, 0, -0.76, 0.40, wide - 1.05, 0.12, 0.12)
                box("Lip", top, 0, 0, 1.65 + extra, wide - 0.3, 1.8, 0.36, 0.07)
                box("Edge", metal, 0, -0.93, 1.72 + extra, wide - 0.5, 0.1, 0.11)
                box("Light", light, 0, -0.80, 1.50 + extra, wide - 1.0, 0.1, 0.13)
                for x in (-1, 1):
                    box("Light", light, x * (half - 0.56), -0.74, 0.55, 0.12, 0.1, 0.95 + extra)
                    if build == "stone":
                        box("Horn", gold, x * (half - 0.35), -0.5, 1.7 + extra, 0.32, 0.5, 0.62, 0.05)
            stand_lights()
            tip = 0.20
            middle = high / 2 * math.cos(tip)
            camera_stand(size, wide, middle, tip)
            if glowing:
                for made in bpy.context.scene.objects:
                    if made.type == "MESH" and not made.name.startswith("Light"):
                        look = bpy.data.materials.new("Hold")
                        look.use_nodes = True
                        look.node_tree.nodes.clear()
                        hold = look.node_tree.nodes.new("ShaderNodeHoldout")
                        end = look.node_tree.nodes.new("ShaderNodeOutputMaterial")
                        look.node_tree.links.new(hold.outputs[0], end.inputs["Surface"])
                        made.data.materials.clear()
                        made.data.materials.append(look)
            shoot(f"{name}_glow" if glowing else name)


# The dial: six sockets for the stones with four studs on the way to each, as make_hero_pass_art.py and the page place
# them. In its pixels: how big, how far out the sockets are and their size.
DIAL, SOCKETS, SOCKET = 84, 33, 7.0


def dial():
    reset((DIAL, DIAL), 900, True)
    unit = 0.1
    metal = material("Metal", (0.30, 0.25, 0.44), 0.42, 0.7)
    gold = material("Gold", (0.95, 0.60, 0.15), 0.4, 0.4)
    pit = material("Pit", (0.02, 0.018, 0.04), 0.9)
    disc = tube("Disc", pit, 0, 0.3, 0, SOCKETS * unit * 0.98, 0.1, 6, turn=(math.pi / 2, 0, 0))
    disc.location.z = 0
    disc.rotation_euler = (math.pi / 2, math.pi / 6, 0)
    for index in range(6):
        turn, after = math.pi / 3 * index, math.pi / 3 * (index + 1)
        x, z = math.sin(turn) * SOCKETS * unit, math.cos(turn) * SOCKETS * unit
        nx, nz = math.sin(after) * SOCKETS * unit, math.cos(after) * SOCKETS * unit
        lean = math.atan2(nx - x, nz - z)
        long = math.hypot(nx - x, nz - z)
        for name, look, y, wide, deep in (("Rim", gold, 0.1, 0.92, 0.3), ("Bar", metal, 0.0, 0.70, 0.4), ("Groove", pit, -0.1, 0.42, 0.3)):
            made = box(name, look, 0, 0, -0.5, wide, deep, long)
            made.location = ((x + nx) / 2, y, (z + nz) / 2)
            made.rotation_euler = (0, lean, 0)
        ring("Socket", gold, x, -0.25, z, (SOCKET - 1) * unit, 0.13, sides=24)
        cup = tube("Cup", pit, x, -0.1, 0, (SOCKET - 1) * unit, 0.2, 24, turn=(math.pi / 2, 0, 0))
        cup.location.z = z
    ambient((0.24, 0.20, 0.38), 0.8)
    lamp("AREA", (1.0, 0.95, 0.85), 900, (-4, -9, 8), (3, 3), (0, 0, 0))
    lamp("AREA", (0.5, 1.0, 0.35), 260, (6, -6, -5), (3, 3), (0, 0, 0))
    camera_stand((DIAL, DIAL), DIAL * unit, 0, 0)
    shoot("dial")


OUT.mkdir(parents=True, exist_ok=True)
if "hall" in WHAT:
    hall()
if "stands" in WHAT:
    stands()
if "dial" in WHAT:
    dial()
