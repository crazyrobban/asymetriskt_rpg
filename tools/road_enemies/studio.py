"""An optional, self-contained Blender presentation file. Not part of the GLB."""

from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

from sculpt import EYE, FUR, GOLD, HUMAN_EYE, LINEN, MAIL, METAL, TAIL

# Target height, camera location and lens for the span of the actions.
CAMERAS = {
    "goblin": (.89, (1.87, 3.88, 1.33), 50),
    "dire_wolf": (.72, (4.11, 3.24, 1.75), 57),
    "bandit": (1.23, (2.31, 5.46, 1.65), 54),
    "bandit_archer": (1.03, (-2.52, 4.97, 1.61), 53),
    "giant_rat": (.414, (3.03, 1.78, .97), 46),
}


def paint(mesh):
    """Reuse the original pigment, roughness, eye coordinates and packed grain."""
    material = mesh.data.materials[0]
    tree = material.node_tree
    link = tree.links.new
    shader = tree.nodes["Principled BSDF"]
    surface = shader.inputs
    shader.location = (800, 360)
    tree.nodes["Material Output"].location = (1130, 360)

    def node(kind, name, x, y, *sources):
        n = tree.nodes.new("ShaderNode"+kind)
        n.label = name
        n.location = (x, y)
        for socket, source in zip(n.inputs, sources):
            if isinstance(source, bpy.types.NodeSocket):
                link(source, socket)
            elif source is not None:
                socket.default_value = source
        return n

    def math(operation, name, x, y, *args):
        n = node("Math", name, x, y, *args)
        n.operation = operation
        return n.outputs[0]

    uv = node("UVMap", "UV 2", -2130, 780)
    uv.uv_map = "Finish"
    split = node("SeparateXYZ", "Surface / gloss", -1920, 780, uv.outputs[0])
    tag = split.outputs["X"]
    link(math("SUBTRACT", "Roughness", 410, 910, 1., split.outputs["Y"]), surface["Roughness"])

    def mask(value, title, x, y):
        return math("COMPARE", title, x, y, tag, value/16., .005)

    metal = mask(METAL, "Iron", -1620, 1140)
    gold = mask(GOLD, "Brass", -1620, 950)
    mail = mask(MAIL, "Mail", -1620, 760)
    armor = math("MAXIMUM", "Metalwork", -1390, 940, metal, mail)
    alloy = math("MAXIMUM", "Alloys", -1170, 999, armor, gold)
    link(math("MULTIPLY", "Patina", -914, 990, alloy, .72), surface["Metallic"])

    source = node("UVMap", "UV 1", -2160, 430)
    source.uv_map = "Grain"
    scale = node("VectorMath", "Metres", -1910, 425, source.outputs[0], (2.67, 2.67, 1.))
    scale.operation = "MULTIPLY"
    tile = node("TexImage", "Grain", -1680, 462, scale.outputs[0])
    texture = Path(__file__).resolve().parents[2] / "enemies/road/grain.png"
    tile.image = bpy.data.images.load(str(texture))
    tile.image.colorspace_settings.name = "Non-Color"
    tile.image.pack()
    tile.image.filepath_raw = "//grain.png"
    rgb = node("SeparateColor", "Hair / pores / fabric", -1310, 385, tile.outputs[0])
    fur = mask(FUR, "Pelt", -1310, 152)
    cloth = mask(LINEN, "Clothing", -1300, -72)
    tail = mask(TAIL, "Tail ridges", -1300, -310)
    woven = math("MAXIMUM", "Weave", -1050, 4, cloth, tail)
    texture = node("MixRGB", "Height", -1040, 397, fur, rgb.outputs[1], rgb.outputs[0])
    height = node("MixRGB", "Detail", -817, 255, woven, texture.outputs[0], rgb.outputs[2])
    bump = node("Bump", "Relief", 545, -417)
    bump.inputs["Distance"].default_value = .002
    link(height.outputs[0], bump.inputs["Height"])
    link(bump.outputs["Normal"], surface["Normal"])
    pigment = node("VertexColor", "Paint + occlusion", -818, 552)
    pigment.layer_name = "Pigment"
    tint = math("MULTIPLY", "Tonal range", -585, 275, height.outputs[0], 2.)
    brush = node("MixRGB", "Paint", -365, 539, .42, pigment.outputs[0], tint)
    brush.blend_type = "MULTIPLY"

    local = node("VectorMath", "Eye coordinates", -1830, -574, source.outputs[0], (0., 1., 0.))
    local.operation = "SUBTRACT"
    radial = node("VectorMath", "Pupil radius", -1610, -601, local.outputs[0])
    radial.operation = "LENGTH"
    iris = node("ValToRGB", "Cornea", -1360, -598, radial.outputs["Value"])
    stops = iris.color_ramp.elements
    stops[0].color = (.004, .004, .004, 1)
    stops[1].color = (.01, .01, .01, 1)
    for position, gain in ((.42, .003), (.51, 1.0), (.72, .68), (.94, .08)):
        stops.new(position).color = (gain, gain, gain, 1)
    pupil = node("MixRGB", "Iris", -925, -534, 1., pigment.outputs[0], iris.outputs[0])
    pupil.blend_type = "MULTIPLY"
    human = mask(HUMAN_EYE, "Human", -1370, -917)
    outside = math("GREATER_THAN", "Sclera", -1010, -861, radial.outputs["Value"], 1.)
    white = math("MULTIPLY", "Eye whites", -730, -925, human, outside)
    lid = node("MixRGB", "Sclera", -461, -705, white, pupil.outputs[0], (.35, .29, .22, 1))
    beast = mask(EYE, "Beast", -764, -291)
    eye = math("MAXIMUM", "Eyes", -490, -151, human, beast)
    layer = node("MixRGB", "Pigment and eyes", 290, 371, eye, brush.outputs[0], lid.outputs[0])
    link(layer.outputs[0], surface["Base Color"])
    link(lid.outputs[0], surface["Emission Color"])
    link(math("MULTIPLY", "Light", 117, -392, beast, .62), surface["Emission Strength"])
    link(math("SUBTRACT", "Smooth lens", 174, -139, 1, eye), bump.inputs["Strength"])


def solid_preview(mesh):
    """Show an approximation of the cornea in solid vertex colour mode."""
    data = mesh.data
    display = data.color_attributes.new("Preview", "BYTE_COLOR", "POINT")
    pixels = np.empty((len(data.vertices), 4), dtype=np.float32)
    data.color_attributes["Pigment"].data.foreach_get("color", pixels.ravel())
    finish = np.empty((len(data.loops), 2), dtype=np.float32)
    data.uv_layers["Finish"].data.foreach_get("uv", finish.ravel())
    for i in np.flatnonzero(np.isin(np.rint(finish[:, 0]*16.), [EYE, HUMAN_EYE])):
        vertex = data.loops[i].vertex_index
        u, v = data.uv_layers["Grain"].data[i].uv
        r = (u*u+(1.-v)**2)**.5
        if finish[i, 0] > .8 and r > 1:
            pixels[vertex, :3] = [.32, .25, .20]
        elif (u-.28)**2+(.72-v)**2 < .013:
            pixels[vertex, :3] = [.95, .88, .8]
        elif r < .46 or r > .93:
            pixels[vertex, :3] = [.005, .004, .003]
    display.data.foreach_set("color", pixels.ravel())
    data.color_attributes.active_color = display


def floor(group):
    # A continuous matte ground that falls into the same blue as the backdrop.
    shape = bpy.data.meshes.new("Ground")
    shape.from_pydata([(-60, -60, -.004), (60, -60, -.004), (60, 60, -.004), (-60, 60, -.004)],
                      [], [(0, 1, 2, 3)])
    shape.update()
    ground = bpy.data.objects.new("Ground", shape)
    group.objects.link(ground)
    ground.hide_set(True)
    mat = bpy.data.materials.new("Slate")
    surface = mat.node_tree.nodes["Principled BSDF"].inputs
    surface["Base Color"].default_value = (.031, .048, .073, 1)
    surface["Emission Color"].default_value = (.012, .023, .044, 1)
    surface["Emission Strength"].default_value = .82
    surface["Roughness"].default_value = .81
    shape.materials.append(mat)


def stage(scene, actor):
    """A four-light set. Match the moonlight and warm fill in Godot."""
    group = bpy.data.collections.new("Studio")
    scene.collection.children.link(group)
    floor(group)
    height, camera, lens = CAMERAS[actor]
    center = Vector((0, -.09 if actor == "giant_rat" else 0, height))

    def aim(data, location):
        obj = bpy.data.objects.new(data.name, data)
        group.objects.link(obj)
        obj.location = location
        obj.rotation_euler = (center-obj.location).to_track_quat("-Z", "Y").to_euler()
        obj.hide_set(True)
        return obj

    scene.camera = aim(bpy.data.cameras.new("Study"), camera)
    scene.camera.data.lens = lens
    for name, pos, color, watts in (
        ("Lantern", (1.6, 2.7, 3.35), (1., .74, .52), 212),
        ("Fill", (-2.32, 1.82, 1.91), (.56, .71, 1.), 154),
        ("Moon", (-1.6, -2.35, 3.18), (.48, .71, 1.), 364),
        ("Rim", (2.66, -1.87, 2.), (1., .58, .34), 196),
    ):
        lamp = bpy.data.lights.new(name, "AREA")
        lamp.energy, lamp.color, lamp.size = watts, color, 2.0
        aim(lamp, pos)
    scene.world = bpy.data.worlds.new("Slate")
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.012, .023, .044, 1)
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 1400
    scene.render.resolution_percentage = 100
    scene.eevee.taa_render_samples = 32
    return center


def timeline(scene, rig, contact, actor):
    """Editor-only preview track. All six source actions remain editable."""
    data = rig.animation_data
    data.action = None
    reel = data.nla_tracks.new()
    reel.name = "Preview • 30 fps"
    start = 0
    for name in ("Idle-loop", "Run-loop", "Attack", "Alternate", "Hit", "Fall"):
        action = bpy.data.actions[name]
        action.use_frame_range = True
        action.use_cyclic = name.endswith("-loop")
        strip = reel.strips.new(name, start, action)
        strip.repeat = 4 if name == "Run-loop" else 1
        strip.extrapolation = "HOLD_FORWARD" if name == "Fall" else "NOTHING"
        scene.timeline_markers.new(name.removesuffix("-loop"), frame=start)
        if name in contact:
            label = "Release" if actor == "bandit_archer" else "Contact"
            action.pose_markers.new(label).frame = contact[name]
            if name == "Alternate":
                label += " 2"
            scene.timeline_markers.new(label, frame=start+contact[name])
        start = round(strip.frame_end)
    scene.frame_end = start
    scene.frame_set(0)
    bpy.context.view_layer.update()


def prepare(actor, rig, mesh, contact):
    scene = bpy.context.scene
    paint(mesh)
    solid_preview(mesh)
    timeline(scene, rig, contact, actor)
    center = stage(scene, actor)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            view = space.region_3d
            view.view_location = center
            view.view_rotation = scene.camera.rotation_euler.to_quaternion()
            view.view_distance = (scene.camera.location-center).length * .82
            space.overlay.show_overlays = False
            space.shading.color_type = "VERTEX"
            space.shading.show_cavity = True
            space.shading.cavity_type = "WORLD"
    note = bpy.data.texts.new("Read me")
    track = rig.animation_data.nla_tracks[0]
    note.write(f"BLACKPINE PASS     /     {actor.replace('_', ' ').title()}\n\n"
               f"Space plays all {len(track.strips)} actions at {scene.render.fps} fps. "
               "F12 renders the current pose.\n"
               "Use the Nonlinear Animation editor to edit individual strips.\n"
               "Select Rig and press Shift Alt Z to show overlays. Alt Z toggles X-Ray.\n\n"
               "Frame     Timeline marker\n")
    for marker in sorted(scene.timeline_markers, key=lambda mark: mark.frame):
        note.write(f"{marker.frame:5}     {marker.name}\n")
    note.write("\nThe game counts from frame 0 within each action.\n")
    for clip, frame in contact.items():
        event = bpy.data.actions[clip].pose_markers[0].name
        note.write(f"{clip}     {event} on frame {frame} ({frame/scene.render.fps:.3f} s)\n")
    note.write("\nSolid mode shows Preview colours. The render and game mesh use Pigment.\n"
               "The GLB contains the individual actions. The preview track and lights stay in Blender.\n"
               "Use tools/road_enemies/build.py to regenerate the original assets.\n")
