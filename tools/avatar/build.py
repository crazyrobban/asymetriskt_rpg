"""Rebuild the shared player asset with Blender 5.3. All coordinates in metres, +Y forward."""

import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from anatomy import KNEE_LIFT, unit
from body import build_body
from face import details
from rigid_weights import pack_rigid_weights
import hair_rig
from surface import Topology, normals, relax_region
from wardrobe import clothes, validate_seams

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
arm = bpy.data.armatures.new("Human")
rig = bpy.data.objects.new("Rig", arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")


def bone(name, x, z, parent="", y=0):
    b = arm.edit_bones.new(name)
    b.head, b.tail = (x, y, z), (x, y, z + 0.1)
    if parent:
        b.parent = arm.edit_bones[parent]


bone("Hips", 0, 0.92)
bone("Torso", 0, 0.99, "Hips")
bone("Head", 0, 1.53, "Torso")
hair_rig.bones(bone)
SIDES = [(-1, "Left"), (1, "Right")]
for sign, side in SIDES:
    bone(side + "Thigh", sign * 0.105, 0.914, "Hips")
    bone(side + "Shin", sign * 0.105, 0.485 + KNEE_LIFT, side + "Thigh")
    bone(side + "Foot", sign * 0.105, 0.092, side + "Shin")
    bone(side + "Toes", sign * 0.105, 0.020, side + "Foot", 0.135)
    bone(side + "Arm", sign * 0.224, 1.416, "Torso")
    bone(side + "Forearm", sign * 0.272, 1.11, side + "Arm")
    bone(side + "Hand", sign * 0.29, 0.852, side + "Forearm", 0.04)
bpy.ops.object.mode_set(mode="OBJECT")

PALETTE = {
    "Skin": "b97450",
    "Cloth": "a12a39",
    "Trim": "f3be64",
    "Bra": "a12a39",
    "Hair": "462d24",
    "Roots": "241918",
    "Brows": "462d24",
    "Lash": "271817",
    "Iris": "558675",
    "Linen": "9a6037",
    "Oak": "774629",
    "Leather": "57301e",
    "Seams": "be8141",
    "Wool": "83482d",
    "Sole": "382220",
}
materials = {}
for name, color in PALETTE.items():
    material = bpy.data.materials.new(name)
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*[(v / 255) ** 2.2 for v in bytes.fromhex(color)], 1)
    shader.inputs["Roughness"].default_value = 0.78
    materials[name] = material


def occlusion(p, f, samples=36, reach=0.045):
    """Cosine-weighted hemisphere, with the distance falloff specified in metres."""
    tree = BVHTree.FromPolygons(p.tolist(), f.tolist())
    n = normals(p, f)
    seed = np.eye(3)[np.argmin(np.abs(n), 1)]
    u = unit(np.cross(n, seed))
    v = np.cross(n, u)
    result = np.zeros(len(p))
    origins = (p + n * 0.00018).tolist()
    for i in range(samples):
        angle = 2.39996323 * i
        t = (i + 0.5) / samples
        d = (u * np.cos(angle) + v * np.sin(angle)) * np.sqrt(t) + n * np.sqrt(1 - t)
        for k, (start, direction) in enumerate(zip(origins, d.tolist())):
            dist = tree.ray_cast(start, direction, reach)[3]
            if dist is not None:
                result[k] += (1 - dist / reach) ** 1.4
    return 1 - result / samples


def facial_occlusion(body, eyes):
    """Trace the finished face, including the surfaces underneath the lids."""
    face = body["Face"]
    parts = (face, body["Neck"], eyes)
    starts = np.cumsum([0, len(face.p), len(body["Neck"].p)])
    vertices = np.vstack([part.p + part.keys["Female"] for part in parts])
    quads = np.vstack([part.f + start for part, start in zip(parts, starts)])
    light = occlusion(vertices, quads, samples=96, reach=0.064)[:len(face.p)]
    relax_region(Topology(face.f, len(face.p)).edges, light[:, None], np.ones(len(light)), 3)
    # Store only the correction. Named portraits can still darken vertex
    # red for their own marks. Leave room for the strap mask at the neck.
    head = face.rest[:, 2] > 1.554
    face.colors[head, 3] = 0.5 + 0.5 * (light[head] - face.colors[head, 0])


def floats(values):
    return np.ascontiguousarray(values, dtype=np.float32).reshape(-1)


def emit(name, surface):
    p, f = surface.p, surface.f
    for attribute in (p, surface.normal, surface.uv, surface.colors, *surface.keys.values()):
        if attribute is not None and not np.isfinite(attribute).all():
            raise ValueError(f"{name} has a non-finite mesh attribute")
    if np.max(abs(sum(surface.weights.values()) - 1)) > 0.002:
        raise ValueError(f"{name} has unbound vertices")
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(p.tolist(), [], f.tolist())
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.parent = rig
    slots, indices = np.unique(surface.materials, return_inverse=True)
    for slot in slots:
        mesh.materials.append(materials[slot])
    mesh.polygons.foreach_set("material_index", indices.astype(np.int32))
    mesh.polygons.foreach_set("use_smooth", np.ones(len(f), dtype=bool))
    if surface.normal is not None:
        mesh.normals_split_custom_set_from_vertices(surface.normal.tolist())
    if surface.uv is not None:
        mesh.uv_layers.new(name="Skin").data.foreach_set("uv", floats(surface.uv))
    if surface.rest is not None:
        # The glTF exporter inverts V. UV2 therefore reads (X + .5, height) in Godot.
        uv = surface.rest[:, [0, 2]] * (1, -1) + (0.5, 1)
        mesh.uv_layers.new(name="Rest").data.foreach_set("uv", floats(uv[f]))
    if surface.colors is not None:
        channel = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="POINT")
        channel.data.foreach_set("color", floats(surface.colors))
    for bone_name, values in surface.weights.items():
        group = obj.vertex_groups.new(name=bone_name)
        weights = np.rint(values * 1024).astype(int)
        for level in np.unique(weights):
            if level > 0:
                group.add(np.flatnonzero(weights == level).tolist(), level / 1024, "REPLACE")
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    if surface.keys:
        obj.shape_key_add(name="Basis", from_mix=False)
        for key, delta in surface.keys.items():
            shape = obj.shape_key_add(name=key, from_mix=False)
            shape.data.foreach_set("co", floats(p + delta))


body = build_body(occlusion)
outfit = clothes(body)
for part in (body["Hands"], body["Feet"], outfit["Gloves"]):
    part.reduce_extremities()
validate_seams(body, outfit)
features = details(body["Face"])
facial_occlusion(body, features["Eyes"])
for name, part in {**body, **outfit, **features}.items():
    emit(name, part)
target = Path(__file__).resolve().parents[2] / "player" / "human.glb"
bpy.ops.export_scene.gltf(
    filepath=str(target),
    export_format="GLB",
    export_animations=False,
    export_yup=True,
    export_morph=True,
    export_morph_normal=True,
    export_try_sparse_sk=True,
    export_vertex_color="ACTIVE",
)
pack_rigid_weights(target)
