"""Shared metalwork and skinning primitives for the Cinder King.

Follow the imp's bind coordinates: +Y faces the victim, +Z is up.
Paint is sRGB, metallic, roughness. The last row of Finish is emissive.
"""

from math import cos, sin, tau

from forge import Forge, Matrix, Vector, X, Y, Z

# Keep all of the hardware on one vertex-painted, skinned surface.
VOID = ("120c16", 0.06, 0.73)
HORN = ("251925", 0.22, 0.46)
SCORIA = ("44232a", 0.31, 0.55)
BASALT = ("302a37", 0.68, 0.44)
IRON = ("534958", 0.78, 0.34)
NICKEL = ("92868a", 0.75, 0.36)
EDGE = ("dad2c0", 0.81, 0.26)
ANTIQUE = ("754028", 0.64, 0.55)
BRASS = ("bc7540", 0.74, 0.40)
GOLD = ("e5b870", 0.72, 0.33)
CALCITE = ("c59567", 0.13, 0.47)
BONE = ("ffe2a6", 0.06, 0.35)
SIN = ("952b25", 0.07, 0.54)
SCAR = ("5e161a", 0.01, 0.65)
FLESH = ("571220", 0.02, 0.42)
CLOTH = ("701624", 0.0, 0.83)
ASH = ("37212b", 0.01, 0.75)
BIND = ("412326", 0.06, 0.66)
COAL = ("eb3309", 0.06, 0.99)
MAGMA = ("ff770b", 0.20, 0.99)
CORE = ("ffbc34", 0.43, 0.99)
RUNE = ("ff4a0a", 0.65, 0.99)
EYE = ("ffd982", 0.88, 0.99)
SIDES = ((1, "R"), (-1, "L"))


def axis_frame(center, direction, normal):
    """Align the longitudinal Y axis and provide a stable surface normal."""
    along = Vector(direction).normalized()
    across = along.cross(Vector(normal)).normalized()
    up = across.cross(along)
    frame = Matrix((across, along, up)).transposed().to_4x4()
    frame.translation = Vector(center)
    return frame


def quadratic(a, b, c, t):
    return (Vector(a) * (1 - t) + Vector(b) * t) * (1 - t) + (Vector(b) * (1 - t) + Vector(c) * t) * t


class Smith(Forge):
    """A Forge that also supports webs spanning several bones and hand-painted UVs."""

    def __init__(self, rig):
        super().__init__(rig)
        self.blends = {}
        self.coords = {}
        self.smooth = set()

    def v(self, p, paint, shade=1.0, weights=None, uv=None, smooth=False):
        i = self.vertex(p, paint, shade)
        if weights:
            self.groups[self.bone].pop()
            self.blends[i] = weights
        if uv is not None:
            self.coords[i] = uv
        if smooth:
            self.smooth.add(i)
        return i

    def mesh(self, name):
        obj = super().mesh(name)
        data = obj.data
        uv = data.uv_layers["Grain"]
        for loop in data.loops:
            coord = self.coords.get(loop.vertex_index)
            if coord is not None:
                uv.data[loop.index].uv = (coord[0], 1 - coord[1])
        for polygon in data.polygons:
            if polygon.vertices[0] in self.smooth:
                polygon.use_smooth = True
        for i, weights in self.blends.items():
            total = sum(weights.values())
            assert total > 0 and len(weights) <= 4
            for bone, fraction in weights.items():
                group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                if fraction > 0:
                    group.add([i], fraction / total, "REPLACE")
        return obj

    def horn(self, start, bend, tip, radius, colors, n=10, sides=9, edge=0.1, scale=1.0):
        """Slightly ridged keratin, growing out of a wide, dark base."""
        line = []
        widths = []
        palette = []
        for i in range(n + 1):
            t = i / n
            line.append(quadratic(start, bend, tip, t))
            widths.append(radius * (max(0.021, 1 - t) ** scale) * (1 - edge * (i % 2)))
            palette.append(colors[round(t * (len(colors) - 1))])
        self.tube(line, widths, palette, sides)

    def collar(self, a, b, radius, width, paint=BRASS, bevel=GOLD, sides=10):
        p = Vector(a)
        direction = (Vector(b) - p).normalized() * width
        self.tube([p - direction * 0.5, p - direction * 0.32, p + direction * 0.32, p + direction * 0.5],
                  [radius * .91, radius, radius, radius * .91], [bevel, paint, paint, bevel], sides)

    def link(self, center, axis, normal, width, length, thickness, paint=ANTIQUE):
        basis = axis_frame(center, axis, normal)
        path = [basis @ Vector((width * cos(tau * i / 10), length * sin(tau * i / 10), 0)) for i in range(10)]
        self.tube(path + [path[0]], [thickness] * 11, paint, 5)

    def chain(self, start, bend, end, links, r=.009, paint=ANTIQUE):
        for i in range(links):
            a = quadratic(start, bend, end, i / links)
            b = quadratic(start, bend, end, (i + 1) / links)
            axis = b - a
            normal = Vector((0.2, 1, 0.18)) if not i % 2 else axis.cross(Vector((0.2, 1, 0.18)))
            self.link((a + b) * .5, axis, normal, r, axis.length * .72, r * .38, paint)

    def almond(self, center, width, height, depth, normal, tilt=0.0, iris=EYE):
        """A socket, glowing almond and vertical slit in the same piece of metal."""
        save = self.frame
        n = Vector(normal).normalized()
        u = n.cross(Z)
        if u.length < .01:
            u = X.copy()
        u.normalize()
        v = n.cross(u).normalized()
        basis = Matrix((u, v, n)).transposed().to_4x4() @ Matrix.Rotation(tilt, 4, Z)
        basis.translation = Vector(center)
        self.frame = save @ basis
        profile = [(0.0, 1.08, BASALT), (.18, 1, VOID), (.4, .87, VOID), (.63, .76, COAL), (.89, .67, iris), (1.0, .35, iris)]
        rings = []
        for z, k, color in profile:
            ring = []
            for j in range(16):
                a = tau * j / 16
                ring.append(self.vertex((cos(a) * k * width, sin(a) * k * (1 - .6 * abs(cos(a))) * height, z * depth), color))
            rings.append(ring)
        self.bands(rings)
        self.plate([(0, height * .64, .995 * depth), (-width * .084, 0, depth),
                    (0, -height * .64, .995 * depth), (width * .084, 0, depth)], Z, .0028, VOID)
        self.frame = save

    def band(self, side_a, side_b, color, rim=None, weights=None, uv=None):
        """A curved strip between matching contours. Used on capes, wings and inlays."""
        last = None
        for i, (a, b) in enumerate(zip(side_a, side_b, strict=True)):
            w = weights[i] if weights else None
            first = self.v(a, color, weights=w, uv=uv(i, 0) if uv else None)
            second = self.v(b, rim or color, weights=w, uv=uv(i, 1) if uv else None)
            if last:
                self.faces.append((last[0], first, second, last[1]))
            last = (first, second)
