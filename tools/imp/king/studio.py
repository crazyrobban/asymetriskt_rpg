"""Optional Blender look development scene. Set up only after exporting the GLB."""

import bpy
from mathutils import Vector

MARKERS = {
    "Wake": {33: "Draw", 49: "Spread", 69: "Plant"},
    "Reap": {35: "Blade enters", 41: "Center line", 51: "Exposed"},
    "Sunder": {50: "Impact", 70: "End of rift", 72: "Exposed"},
    "Ashfall": {34: "Volley 1", 57: "Volley 2", 81: "Volley 3", 103: "Land", 109: "Exposed"},
    "Fall": {43: "Kneel", 83: "Last breath"},
}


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
            # 1 - V gives roughness. Values above .95 flag runes, eyes and embers.
            rough = tree.nodes.new("ShaderNodeMath")
            rough.operation = "SUBTRACT"
            rough.location = (-655, -130)
            rough.inputs[0].default_value = 1
            link(split.outputs["Y"], rough.inputs[1])
            link(split.outputs["X"], surface["Metallic"])
            link(rough.outputs[0], surface["Roughness"])
            mask = tree.nodes.new("ShaderNodeMath")
            mask.operation = "GREATER_THAN"
            mask.location = (-655, -360)
            mask.inputs[1].default_value = .95
            link(rough.outputs[0], mask.inputs[0])
            strength = tree.nodes.new("ShaderNodeMath")
            strength.operation = "MULTIPLY"
            strength.location = (-435, -360)
            strength.inputs[1].default_value = 4
            link(mask.outputs[0], strength.inputs[0])
            link(strength.outputs[0], surface["Emission Strength"])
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
        ("Key", (2.1, 2.4, 3.8), (1, .62, .42), 238),
        ("Fill", (-2.3, 1.7, 1.35), (.36, .51, 1), 130),
        ("Rim", (-1.4, -1.6, 2.8), (1, .27, .07), 635),
    ):
        lamp = bpy.data.lights.new(name, "AREA")
        lamp.energy, lamp.color, lamp.size = watts, color, 2
        aim(lamp, pos)
    scene.world = bpy.data.worlds.new("Charcoal")
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.007, .01, .022, 1)
    scene.eevee.taa_render_samples = 32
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
    scene.frame_set(49)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active.region_3d
            view.view_location = (0, 0, 1.02)
            view.view_rotation = scene.camera.rotation_euler.to_quaternion()
            view.view_distance = 3.6
