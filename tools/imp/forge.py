"""Vertex-painted equipment for Cinder. Coordinates are Blender metres, +Y forward."""

from collections import defaultdict
from itertools import pairwise
from math import cos, sin, tau

import bmesh
import bpy
from mathutils import Matrix, Vector

# sRGB, metallic, roughness. The existing imp shader uses Finish.y > .95 for light.
IRON = ("374051", 0.77, 0.39)
SLATE = ("55627b", 0.80, 0.35)
EDGE = ("abbfce", 0.84, 0.26)
BLACK = ("181622", 0.28, 0.58)
GOLD = ("d99342", 0.72, 0.35)
BRASS = ("884928", 0.68, 0.47)
BONE = ("edd297", 0.04, 0.54)
WOOD = ("81412a", 0.06, 0.63)
GRIP = ("44242a", 0.08, 0.68)
LINEN = ("b78559", 0.02, 0.76)
CLOTH = ("213555", 0.04, 0.76)
TEAL = ("137770", 0.03, 0.68)
MINT = ("4affbe", 0.04, 0.99)
AMBER = ("ff8a28", 0.05, 0.99)
RED = ("923028", 0.02, 0.67)
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


class Forge:
    """Combine the ornaments on a bone into the same skinned draw as the body."""

    def __init__(self, rig):
        self.rig = rig
        self.points = []
        self.finishes = []
        self.groups = defaultdict(list)
        self.faces = []
        self.attach("Hatchet", local=True)

    def attach(self, bone, local=False):
        self.bone = bone
        self.frame = self.rig.data.bones[bone].matrix_local if local else Matrix.Identity(4)

    def vertex(self, p, paint, shade=1):
        index = len(self.points)
        self.points.append(self.frame @ Vector(p))
        self.finishes.append((paint, shade))
        self.groups[self.bone].append(index)
        return index

    def bands(self, rings, caps=True):
        if caps:
            self.faces.append(rings[0][::-1])
        for a, b in pairwise(rings):
            for i in range(len(a)):
                self.faces.append([a[i - 1], a[i], b[i], b[i - 1]])
        if caps:
            self.faces.append(rings[-1])

    def tube(self, path, radii, paint, sides=8):
        """Parallel-transport a polygon around a curved horn, binding or handle."""
        path = [Vector(p) for p in path]
        rings = []
        u = None
        for i, (p, r) in enumerate(zip(path, radii, strict=True)):
            tangent = (path[min(len(path) - 1, i + 1)] - path[max(i - 1, 0)]).normalized()
            if u is None:
                u = X if abs(tangent.x) < 0.91 else Y
            v = tangent.cross(u).normalized()
            u = v.cross(tangent)
            color = paint[i] if isinstance(paint, list) else paint
            rings.append(
                [
                    self.vertex(
                        p + r * (u * cos(tau * j / sides) + v * sin(tau * j / sides)),
                        color,
                        0.86 + 0.07 * ((j * 7 + i) % 4),
                    )
                    for j in range(sides)
                ]
            )
        self.bands(rings)

    def rod(self, a, b, r, paint, tip=None, sides=8):
        self.tube([a, b], [r, r if tip is None else tip], paint, sides)

    def shell(self, center, rows, paint, sides=12, start=0):
        """Stack horizontal elliptical rings. Each row is (height, half width, depth)."""
        rings = []
        for i, (height, width, depth) in enumerate(rows):
            color = paint[i] if isinstance(paint, list) else paint
            ring = []
            for j in range(sides):
                t = start + tau * j / sides
                ring.append(
                    self.vertex(
                        Vector(center) + Vector((width * cos(t), depth * sin(t), height)),
                        color,
                        0.90 + 0.05 * ((i * 3 + j) % 4),
                    )
                )
            rings.append(ring)
        self.bands(rings)

    def gem(self, center, scale, paint, sides=7):
        x, y, z = scale
        self.shell(
            center,
            [(-z, 0.06 * x, 0.06 * y), (-0.18 * z, x, y), (0.32 * z, 0.93 * x, 0.93 * y), (z, 0.14 * x, 0.14 * y)],
            paint,
            sides,
        )

    def plate(self, outline, normal, width, paint, rim=None, bevel=0.12):
        """Closed forged plate. The outline may lie in any plane."""
        corners = [Vector(p) for p in outline]
        n = Vector(normal).normalized()
        center = sum(corners, Vector()) / len(corners)
        if sum((a - center).cross(b - center).dot(n) for a, b in zip(corners, corners[1:] + corners[:1])) < 0:
            corners.reverse()
        if rim is None:
            rows = [(-0.5, 0, paint), (0.5, 0, paint)]
        else:
            rows = [(-0.5, bevel, paint), (-0.26, 0, rim), (0.26, 0, rim), (0.5, bevel, paint)]
        self.bands(
            [
                [
                    self.vertex(p.lerp(center, shrink) + n * (depth * width), color, 0.92 + 0.04 * (i % 4))
                    for i, p in enumerate(corners)
                ]
                for depth, shrink, color in rows
            ]
        )

    def mesh(self, name):
        data = bpy.data.meshes.new(name)
        data.from_pydata(self.points, [], self.faces)
        data.update()
        obj = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = self.rig
        obj.modifiers.new("Skin", "ARMATURE").object = self.rig
        for bone, ids in self.groups.items():
            obj.vertex_groups.new(name=bone).add(ids, 1.0, "REPLACE")
        data.materials.append(bpy.data.objects["Cinder"].data.materials[0])
        color = data.color_attributes.new("Patina", "FLOAT_COLOR", "POINT")
        for i, ((hex_rgb, _, _), shade) in enumerate(self.finishes):
            color.data[i].color_srgb = [min(1.0, c * shade / 255.0) for c in bytes.fromhex(hex_rgb)] + [1.0]
        data.color_attributes.active_color = color
        data.uv_layers.new(name="Grain")
        data.uv_layers.new(name="Finish")
        uv, finish = data.uv_layers
        for loop in data.loops:
            x, y, z = self.points[loop.vertex_index]
            (_, metal, rough), _ = self.finishes[loop.vertex_index]
            uv.data[loop.index].uv = (x * 0.94 + y * 0.64, z * 0.98 - y * 0.53)
            finish.data[loop.index].uv = (metal, 1.0 - rough)
        return obj


def dress_body(body, variant):
    """Remove the original weapon and shoulder guard, preserving the skin and UVs."""
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    weights = mesh.verts.layers.deform.active

    def attached(v, bone):
        return v[weights].get(body.vertex_groups[bone].index, 0) > 0.999

    # The pauldron is built of disconnected plates. Keep the arm itself.
    shoulder = {v for v in mesh.verts if attached(v, "Arm.L") and v.co.z > 0.74}
    discard = {v for v in mesh.verts if attached(v, "Hatchet")}
    while shoulder:
        seed = shoulder.pop()
        part, queue = {seed}, [seed]
        while queue:
            for edge in queue.pop().link_edges:
                for v in edge.verts:
                    if v not in part:
                        part.add(v)
                        queue.append(v)
        shoulder.difference_update(part)
        if all(attached(v, "Arm.L") and v.co.z > 0.74 for v in part):
            discard.update(part)
    if variant != "shaman":
        # The bow and the long axe require a second closed fist.
        discard.update(v for v in mesh.verts if attached(v, "Hand.L"))
        fist = [f for f in mesh.faces if all(attached(v, "Hand.R") for v in f.verts)]
        mirrored = bmesh.ops.duplicate(mesh, geom=fist)["geom"]
        for item in mirrored:
            if isinstance(item, bmesh.types.BMVert):
                item.co.x *= -1
                item[weights].clear()
                item[weights][body.vertex_groups["Hand.L"].index] = 1.0
        bmesh.ops.reverse_faces(mesh, faces=[f for f in mirrored if isinstance(f, bmesh.types.BMFace)])
    bmesh.ops.delete(mesh, geom=list(discard), context="VERTS")
    mesh.to_mesh(body.data)
    mesh.free()
