"""Shared brushwork for the road encounters. Blender metres, Y forward, Z up."""

from collections import defaultdict
from functools import lru_cache
from itertools import pairwise
from math import cos, pi, sin, sqrt, tau

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
SIDES = ((1, "R"), (-1, "L"))

# The matching Godot shader reads these from Finish.x. Each part uses one
# constant tag, including all its bevels. Finish.y controls the roughness.
PLAIN, FUR, SKIN, METAL, HIDE, LINEN, EYE, BONE, WET, GOLD, WOOD, MAIL, TAIL, HUMAN_EYE = range(14)
ROUGH = (.58, .74, .53, .34, .57, .81, .21, .4, .29, .31, .62, .46, .57, .22)


def clamp(f):
    return min(1., max(0., f))


def smooth(f):
    t = clamp(f)
    return t * t * (3 - 2 * t)


@lru_cache(maxsize=None)
def rgb(code):
    return tuple(c / 255 for c in bytes.fromhex(code))


def tint(value):
    return rgb(value) if isinstance(value, str) else value


def mix(a, b, weight):
    k = clamp(weight)
    return tuple(p + (q - p) * k for p, q in zip(tint(a), tint(b)))


def along(a, b, c, t):
    return Vector(a).lerp(b, t).lerp(Vector(b).lerp(c, t), t)


def path(a, b, c, n=8):
    return [along(a, b, c, i / n) for i in range(n + 1)]


def radial(n):
    return (tau * j / n for j in range(n))


def at(t, n):
    return max(0, min(n - 1, round(t * (n - 1))))


def basis(normal):
    """Right and up vectors on the face of an ornament or eye socket."""
    n = Vector(normal).normalized()
    right = n.cross(Z if abs(n.z) < .96 else Y).normalized()
    return right, right.cross(n), n


def _perpendicular(d, across):
    x = Vector(across) - d * d.dot(across)
    return x.normalized() if x.length > .0001 else d.orthogonal().normalized()


def _occlusion(data, length):
    """Short, cosine-weighted rays bake contact shadows into the bind pose."""
    tree = BVHTree.FromPolygons([v.co for v in data.vertices], [p.vertices[:] for p in data.polygons])
    rays = []
    for i in range(13):
        r = sqrt((i + .5) / 13)
        a = i * 2.39996323
        rays.append((r * cos(a), r * sin(a), sqrt(1 - r*r)))
    for point in data.vertices:
        normal = point.normal
        origin = point.co + normal * .0011
        u = normal.orthogonal().normalized()
        v = normal.cross(u)
        occluded = 0.
        for x, y, z in rays:
            distance = tree.ray_cast(origin, x * u + y * v + z * normal, length)[3]
            if distance is not None:
                occluded += 1 - distance / length
        yield 1.0 - occluded * .56 / len(rays)


class Sculpt:
    def __init__(self):
        self.points = []
        self.paint = []
        self.groups = []
        self.faces = []
        self.seam = {}
        self.flow = {}
        self.frame = Matrix.Identity(4)
        self.bind("Hips")

    def bind(self, bone, kind=PLAIN):
        self.bone = bone
        self.kind = kind

    def v(self, p, color, shade=1., weights=None, uv=None, kind=None):
        i = len(self.points)
        p = self.frame @ Vector(p)
        self.points.append(p)
        if uv is None:
            uv = p.x + p.y * .67, p.z - p.y * .73
        self.paint.append((tint(color), shade, uv, self.kind if kind is None else kind))
        self.groups.append(weights or self.bone)
        return i

    def bands(self, rings, caps=True, wrap=True, repeat=0):
        """Join open sheets or closed contours. Split cylindrical UVs at export only."""
        start = len(self.faces)
        if caps:
            self.faces.append(rings[0][::-1])
        for a, b in pairwise(rings):
            assert len(a) == len(b)
            if repeat:
                self.seam[frozenset((a[-1], a[0], b[-1], b[0]))] = (a[0], b[0], repeat)
            for i in range(0 if wrap else 1, len(a)):
                self.faces.append((a[i - 1], a[i], b[i], b[i - 1]))
        if caps:
            self.faces.append(rings[-1])
            # Choose the winding of the entire shell by signed volume. The
            # tallest point can be on the inside of a curled hood or eyelid.
            ref = self.points[rings[0][0]]
            volume = 0.
            for face in self.faces[start:]:
                a = self.points[face[0]]-ref
                b = self.points[face[1]]-ref
                for index in face[2:]:
                    c = self.points[index]-ref
                    volume += a.dot(b.cross(c))
                    b = c
            if volume < 0:
                self.faces[start:] = [face[::-1] for face in self.faces[start:]]

    def tube(self, points, radii, color, sides=9, across=X, weights=None, caps=True, kind=None):
        """Parallel-transport elliptical sections along a bone, a horn or a cord."""
        line = [Vector(p) for p in points]
        assert len(line) > 1
        rings = []
        side = Vector(across)
        distance = 0.
        width = 0.
        for i, p in enumerate(line):
            d = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
            if i:
                distance += (p - line[i - 1]).length
            side = _perpendicular(d, side)
            up = d.cross(side)
            r = radii[i] if isinstance(radii, list) else radii
            a, b = r if isinstance(r, tuple) else (r, r)
            width = max(width, a, b)
            paint = color[i] if isinstance(color, list) else color
            w = weights[i] if isinstance(weights, list) else weights
            ring = []
            for t in radial(sides):
                v = side * (a * cos(t)) + up * (b * sin(t))
                ring.append(self.v(p + v, paint, 1 + .055 * v.z / max(.001, a, b), w,
                                   (t / tau, distance), kind))
            rings.append(ring)
        span = max(.01, width * tau)
        for ring in rings:
            for j in ring:
                c, light, uv, tag = self.paint[j]
                self.paint[j] = c, light, (uv[0] * span, uv[1]), tag
        self.bands(rings, caps, repeat=span)
        return rings

    def oval(self, center, size, color, sides=12, steps=8, turn=None, weights=None, kind=None):
        center = Vector(center)
        rings = []
        for i in range(steps + 1):
            t = (i / steps - .5) * (pi - .14)
            ring = []
            for a in radial(sides):
                q = Vector((size[0] * cos(t) * cos(a), size[1] * cos(t) * sin(a), size[2] * sin(t)))
                if turn is not None:
                    q = turn @ q
                ring.append(self.v(center + q, color, .94 + .09 * sin(t), weights, kind=kind))
            rings.append(ring)
        self.bands(rings)

    def spike(self, a, b, c, radius, colors, n=6, sides=9, kind=None, power=.86):
        sizes = [radius * (1 - .975 * i/n)**power for i in range(n + 1)]
        paints = [colors[at(i/n, len(colors))] for i in range(n + 1)] if isinstance(colors, list) else colors
        self.tube(path(a, b, c, n), sizes, paints, sides, kind=kind)

    def plate(self, outline, normal, width, face, edge, bevel=.13, kind=METAL):
        corners = list(map(Vector, outline))
        mid = sum(corners, Vector()) / len(corners)
        rings = []
        for z, k, paint in ((-.55, bevel, face), (-.34, 0, edge), (.22, 0, edge), (.5, bevel, face)):
            rings.append([self.v(p.lerp(mid, k) + Vector(normal) * (z * width), paint, kind=kind) for p in corners])
        self.bands(rings)

    def hoop(self, p, normal, size, wire, color, sides=14, kind=GOLD):
        u, v, _ = basis(normal)
        points = [Vector(p) + u * (size[0] * cos(a)) + v * (size[1] * sin(a)) for a in radial(sides)]
        self.tube(points + [points[0]], wire, color, 6, across=normal, kind=kind)

    def finish(self, rig, ao=.08):
        data = bpy.data.meshes.new("Skin")
        data.from_pydata(self.points, [], self.faces)
        data.update()
        assert not data.validate(verbose=True), "Invalid mesh"
        # Keep soft contours, with sharper breaks on worked metal and wood.
        bm = bmesh.new()
        bm.from_mesh(data)
        bm.normal_update()
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            kind = self.paint[e.verts[0].index][3]
            angle = .76 if kind in (METAL, GOLD, WOOD) else 1.4
            e.smooth = e.is_manifold and e.calc_face_angle(3.14) < angle
        bm.to_mesh(data)
        bm.free()
        data.update()
        obj = bpy.data.objects.new("Skin", data)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = rig
        obj.modifiers.new("Weights", "ARMATURE").object = rig
        groups = defaultdict(list)
        for i, weights in enumerate(self.groups):
            if isinstance(weights, str):
                groups[weights, 1.].append(i)
            else:
                total = sum(weights.values())
                assert total > 0 and len(weights) <= 4
                for name, w in weights.items():
                    if w > 0:
                        groups[name, round(w/total, 5)].append(i)
        for (bone, weight), ids in groups.items():
            assert bone in rig.data.bones, bone
            group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
            group.add(ids, weight, "REPLACE")
        base = bpy.data.materials.new("Patina")
        base.diffuse_color = (1, 1, 1, 1)
        data.materials.append(base)
        colors = data.color_attributes.new("Pigment", "FLOAT_COLOR", "POINT")
        light = list(_occlusion(data, ao)) if ao else [1.] * len(data.vertices)
        for i, ((c, shade, _, tag), a) in enumerate(zip(self.paint, light, strict=True)):
            if tag in (EYE,HUMAN_EYE):
                a = 1.
            colors.data[i].color_srgb = [clamp(ch * shade * a) for ch in c] + [1.]
        data.color_attributes.active_color = colors
        data.uv_layers.new(name="Grain")
        data.uv_layers.new(name="Finish")
        grain, finish = data.uv_layers
        for face in data.polygons:
            seam = self.seam.get(frozenset(face.vertices))
            for j in face.loop_indices:
                idx = data.loops[j].vertex_index
                _, _, (u, v), kind = self.paint[idx]
                if seam and idx in seam[:2]:
                    u += seam[2]
                grain.data[j].uv = (u, 1 - v)
                finish.data[j].uv = (kind/16., 1 - ROUGH[kind])
        if self.flow:
            # Comb the normals of finer hairs with the parent tuft. Defer this
            # until after the UV and colour writes to avoid rebuilding normals.
            data.normals_split_custom_set([self.flow.get(loop.vertex_index, (0,0,0)) for loop in data.loops])
        return obj
