"""Optional Blender look development scene. Set up only after exporting the GLB."""

from pathlib import Path

import bpy
from mathutils import Matrix, Vector

from anatomy import SKULL

MARKERS = {
    "Wake": {6: "Eyes", 18: "All six", 30: "Glare", 33: "Draw", 40: "Roar", 49: "Spread", 69: "Plant"},
    "Reap": {35: "Blade enters", 41: "Center line", 51: "Exposed"},
    "Sunder": {50: "Impact", 70: "End of rift", 72: "Exposed"},
    "Ashfall": {34: "Volley 1", 57: "Volley 2", 81: "Volley 3", 103: "Land", 109: "Exposed"},
    "Fall": {43: "Kneel", 83: "Last breath", 96: "Eyes shut"},
}


def preview_skin(tree, surface, paint, uv, split):
    """Match the packed Finish channels and eye projection in furnace.gdshader."""
    link = tree.links.new

    def node(kind, label, x, y, *sources):
        n = tree.nodes.new("ShaderNode" + kind)
        n.label, n.location = label, (x, y)
        for socket, source in zip(n.inputs, sources):
            if isinstance(source, bpy.types.NodeSocket):
                link(source, socket)
            elif source is not None:
                socket.default_value = source
        return n

    def math(operation, label, x, y, a, b=0.):
        n = node("Math", label, x, y, a, b)
        n.operation = operation
        return n.outputs[0]

    uv.location, split.location = (-2410, 490), (-2010, 490)
    tag = split.outputs["X"]
    rough = math("SUBTRACT", "Surface", -1790, 275, 1, split.outputs["Y"])
    metal = math("LESS_THAN", "Armor", -1790, 540, tag, .91)
    link(math("MULTIPLY", "Alloy", -1560, 540, tag, metal), surface["Metallic"])
    link(math("MINIMUM", "Satin", -1560, 275, rough, .88), surface["Roughness"])
    light = math("GREATER_THAN", "Fire", -1330, 120, rough, .95)
    eye = math("GREATER_THAN", "Cornea", -1330, 360, tag, .96)
    iris = math("MULTIPLY", "Eyes", -1080, 290, eye, light)
    hide = math("GREATER_THAN", "Skin", -1550, -180, tag, .975)
    mask = math("SUBTRACT", "Skin only", -840, -140, hide, iris)
    mask.node.use_clamp = True

    # Store the map in the .blend so it can be opened outside the checkout.
    grain = node("UVMap", "Bind space", -2410, -160)
    grain.uv_map = "Grain"
    image = node("TexImage", "Basalt", -2010, -130, grain.outputs[0])
    path = Path(__file__).resolve().parents[3] / "enemies/cinder_king/basalt.png"
    image.image = bpy.data.images.load(str(path))
    image.image.colorspace_settings.name = "Non-Color"
    image.image.pack()
    image.image.filepath_raw = "//basalt.png"
    rock = node("SeparateColor", "Relief / tint / embers", -1710, -445, image.outputs[0])
    bump = node("Bump", "Fissures", -335, -280)
    bump.inputs["Distance"].default_value = .005
    link(mask, bump.inputs["Strength"])
    link(rock.outputs[0], bump.inputs["Height"])
    link(bump.outputs["Normal"], surface["Normal"])
    paint.location = (-830, 545)
    tint = math("MULTIPLY", "Pigment", -1050, -295, rock.outputs[1], 1.94)
    skin = node("MixRGB", "Soot", -590, 365, mask, paint.outputs[0], tint)
    skin.blend_type = "MULTIPLY"
    coal = math("MULTIPLY", "Cracks", -590, -150, rock.outputs[2], mask)
    strength = math("MULTIPLY", "Furnace", -840, 95, light, 4.)
    link(math("ADD", "Glow", -345, -35, strength, coal), surface["Emission Strength"])

    # Use the same centre as the in-game iris. The preview has a fixed pupil.
    local = node("VectorMath", "Eye UV", -1990, -785, grain.outputs[0], (0, 1, 0))
    local.operation = "SUBTRACT"
    radial = node("VectorMath", "Radius", -1700, -785, local.outputs[0])
    radial.operation = "LENGTH"
    rays = node("VectorMath", "Spokes", -1690, -1130, local.outputs[0])
    rays.operation = "NORMALIZE"
    detail = node("TexNoise", "Fibres", -1470, -1230)
    detail.inputs["Scale"].default_value = 19
    detail.inputs["Detail"].default_value = 3
    link(rays.outputs[0], detail.inputs["Vector"])
    scale = math("MULTIPLY", "Streaks", -1240, -1190, detail.outputs["Fac"], .86)
    radius = math("MULTIPLY", "Fade", -1240, -925, radial.outputs["Value"], .64)
    blend = math("ADD", "Lens", -1000, -950, scale, radius)
    iris_color = node("ValToRGB", "Corona", -775, -936, blend)
    colors = iris_color.color_ramp.elements
    colors[0].color = (1, .51, .048, 1)
    colors[1].color = (.018, .0005, .001, 1)
    colors.new(.62).color = (.98, .28, .012, 1)
    colors.new(.77).color = (.36, .018, .001, 1)
    colors.new(.904).color = (1., .108, .002, 1)
    compressed = node("VectorMath", "Slit", -1980, -1480, local.outputs[0], (3.4, 1.04, 0))
    compressed.operation = "MULTIPLY"
    slit = node("VectorMath", "Pupil", -1680, -1500, compressed.outputs[0])
    slit.operation = "LENGTH"
    ring = math("GREATER_THAN", "Opening", -996, -1380, slit.outputs["Value"], 1.)
    pupil = node("MixRGB", "Coal", -473, -943, ring, (.0006, .0002, .0004, 1), iris_color.outputs[0])
    spot = node("VectorMath", "Glint", -986, -1720, local.outputs[0], (-.23, .29, 0.))
    spot.operation = "DISTANCE"
    catch = math("LESS_THAN", "Reflection", -727, -1560, spot.outputs["Value"], .088)
    lens = node("MixRGB", "Catchlight", -244, -910, catch, pupil.outputs[0], (1., .93, .76, 1))
    # Reuse the same projection for the furnace in the back of the mouth.
    hole = math("GREATER_THAN", "Throat", -1750, -1840, tag, .915)
    hot = math("MULTIPLY", "Hot spots", -1500, -1850, light, hole)
    throat = math("SUBTRACT", "Mouth only", -980, -1990, hot, iris)
    fire = node("TexNoise", "Cinders", -1730, -2110)
    fire.inputs["Scale"].default_value = 4
    fire.inputs["Detail"].default_value = 6
    link(local.outputs[0], fire.inputs["Vector"])
    tongues = math("MULTIPLY", "Flicker", -1500, -2170, fire.outputs[0], .76)
    edge = math("ADD", "Falloff", -1230, -2150, tongues, radius)
    depth = node("ValToRGB", "Coals", -735, -2030, edge)
    ends = depth.color_ramp.elements
    ends[0].color, ends[1].color = (1, .61, .095, 1), (.014, .001, .002, 1)
    ends.new(.57).color = (1, .135, .001, 1)
    ends.new(.76).color = (.51, .014, .001, 1)
    mouth = node("MixRGB", "Throat", -150, -1900, throat, skin.outputs[0], depth.outputs[0])
    result = node("MixRGB", "Iris", -105, 350, iris, mouth.outputs[0], lens.outputs[0])
    tree.nodes["Principled BSDF"].location = (150, 490)
    tree.nodes["Material Output"].location = (510, 490)
    link(result.outputs[0], surface["Base Color"])
    link(result.outputs[0], surface["Emission Color"])


def preview_materials():
    """Approximate the Godot materials with the same paint and UV layers."""
    # Split the wings off before editing their shared material on Cinder.
    for name in ("Blaze", "Membrane", "Cinder"):
        obj = bpy.data.objects[name]
        if name != "Cinder":
            obj.data.materials[0] = obj.data.materials[0].copy()
            obj.data.materials[0].name = name + " • preview"
        tree = obj.data.materials[0].node_tree
        surface = tree.nodes["Principled BSDF"].inputs
        paint = tree.nodes["Color Attribute"]
        paint.location = (-510, 160)
        link = tree.links.new
        link(paint.outputs["Color"], surface["Emission Color"])
        if name == "Blaze":
            surface["Emission Strength"].default_value = 5
            continue
        uv = tree.nodes.new("ShaderNodeUVMap")
        uv.uv_map = "Finish" if name == "Cinder" else "Grain"
        uv.location = (-1120, -130)
        split = tree.nodes.new("ShaderNodeSeparateXYZ")
        split.location = (-900, -130)
        link(uv.outputs[0], split.inputs[0])
        if name == "Cinder":
            preview_skin(tree, surface, paint, uv, split)
        else:
            noise = tree.nodes.new("ShaderNodeTexNoise")
            noise.location = (-1140, -370)
            noise.inputs["Scale"].default_value = 7
            noise.inputs["Detail"].default_value = 7
            noise.inputs["Roughness"].default_value = .64
            link(uv.outputs[0], noise.inputs[0])
            tear = tree.nodes.new("ShaderNodeMath")
            tear.location = (-867, -370)
            tear.operation = "MULTIPLY_ADD"
            tear.inputs[1].default_value = .5
            tear.inputs[2].default_value = -.23
            link(noise.outputs["Fac"], tear.inputs[0])
            dist = tree.nodes.new("ShaderNodeMath")
            dist.location = (-705, -145)
            dist.operation = "ADD"
            link(tear.outputs[0], dist.inputs[0])
            link(split.outputs["Y"], dist.inputs[1])
            edge = tree.nodes.new("ShaderNodeValToRGB")
            edge.location = (-530, -273)
            edge.color_ramp.elements[0].color = (1, .49, .022, 1)
            edge.color_ramp.elements[1].position = .217
            edge.color_ramp.elements[1].color = (0, 0, 0, 1)
            edge.color_ramp.elements.new(.054).color = (.65, .054, .002, 1)
            edge.color_ramp.elements.new(.104).color = (.094, .004, .001, 1)
            link(dist.outputs[0], edge.inputs[0])
            link(edge.outputs[0], surface["Emission Color"])
            surface["Emission Strength"].default_value = 6


def light_stage(scene):
    stage = bpy.data.collections.new("Studio • preview only")
    scene.collection.children.link(stage)
    center = Vector((0, 0, 1.17))

    def aim(data, location):
        obj = bpy.data.objects.new(data.name, data)
        stage.objects.link(obj)
        obj.location = location
        obj.rotation_euler = (center - obj.location).to_track_quat("-Z", "Y").to_euler()
        obj.hide_set(True)
        return obj

    scene.camera = aim(bpy.data.cameras.new("Portrait"), (.41, 5.72, .45))
    # Leave space for the raised sword and the apex of Ashfall's third beat.
    scene.camera.data.lens = 36.5
    for name, pos, color, watts in (
        ("Key", (2.1, 2.4, 3.8), (1, .56, .38), 164),
        ("Fill", (-2.3, 1.7, 1.35), (.36, .51, 1), 98),
        ("Rim", (-1.4, -1.6, 2.8), (1, .23, .05), 725),
    ):
        lamp = bpy.data.lights.new(name, "AREA")
        lamp.energy, lamp.color, lamp.size = watts, color, 2
        aim(lamp, pos)
    scene.world = bpy.data.worlds.new("Charcoal")
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.007, .01, .022, 1)
    scene.eevee.taa_render_samples = 48
    scene.view_settings.look = "AgX - Medium High Contrast"
    tree = bpy.data.node_groups.new("Embers", "CompositorNodeTree")
    scene.compositor_effects.new("Embers").node_group = tree
    tree.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    image = tree.nodes.new("CompositorNodeRLayers")
    image.location = (-340, 0)
    glow = tree.nodes.new("CompositorNodeGlare")
    glow.inputs["Type"].default_value = "Fog Glow"
    glow.inputs["Strength"].default_value = .59
    result = tree.nodes.new("NodeGroupOutput")
    result.location = (310, 0)
    tree.links.new(image.outputs["Image"], glow.inputs["Image"])
    tree.links.new(glow.outputs["Image"], result.inputs[0])


def close_up(scene, rig):
    """Frame the same landmarks as the arena reveal, even while the head moves."""
    camera = bpy.data.objects.new("Visage", bpy.data.cameras.new("Visage"))
    scene.camera.users_collection[0].objects.link(camera)
    camera.data.lens = 72
    camera.data.clip_start = .025
    camera.parent, camera.parent_type, camera.parent_bone = rig, "BONE", "Head"
    bpy.context.view_layer.update()
    head = rig.pose.bones["Head"]
    frame = rig.matrix_world @ head.matrix @ head.bone.matrix_local.inverted()
    aim = SKULL @ Vector((0, .210, 1.018))
    offset = Vector((-.525, 1.99, -.23))
    look = (-offset).to_track_quat("-Z", "Y")
    camera.matrix_world = frame @ Matrix.LocRotScale(aim + offset, look, None)
    scene.camera = camera
    camera.hide_set(True)
    return frame @ aim


def prepare(rig):
    scene = bpy.context.scene
    preview_materials()
    light_stage(scene)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    for action in bpy.data.actions:
        action.use_frame_range = True
        action.use_cyclic = action.name.endswith("-loop")
        for frame, name in MARKERS.get(action.name, {}).items():
            action.pose_markers.new(name).frame = frame
    rig.animation_data.action = bpy.data.actions["Wake"]
    scene.frame_end = int(rig.animation_data.action.frame_end)
    scene.frame_set(40)
    center = close_up(scene, rig)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active.region_3d
            view.view_location = center
            view.view_rotation = scene.camera.matrix_world.to_quaternion()
            view.view_distance = 1.14
            area.spaces.active.overlay.show_overlays = False
            area.spaces.active.shading.color_type = "VERTEX"
