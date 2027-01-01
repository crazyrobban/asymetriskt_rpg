"""Procedural hair cards, anchored to the sculpt rather than the bounding box."""

import numpy as np
from anatomy import ramp, unit
from mathutils.bvhtree import BVHTree
from surface import normals, rigid, strips


class Scalp:
    """Project roots onto the face and interpolate the morphs from that same triangle."""

    def __init__(self, face, female=False):
        self.face = face
        self.p = face.p + face.keys["Female"] if female else face.p
        self.normals = normals(self.p, face.f)
        self.tri = np.vstack((face.f[:, [0, 1, 2]], face.f[:, [0, 2, 3]]))
        self.tree = BVHTree.FromPolygons(self.p.tolist(), self.tri.tolist(), all_triangles=True)

    def bind(self, points, directions=(0, 1, 0), keys=()):
        p = points.reshape(-1, 3)
        outward = np.broadcast_to(directions, points.shape).reshape(-1, 3)
        hit = []
        ids = []
        for source, ray, point in zip((p + 0.22 * outward).tolist(), (-outward).tolist(), p.tolist()):
            loc, _, index, _ = self.tree.ray_cast(source, ray)
            if loc is None:
                loc, _, index, _ = self.tree.find_nearest(point)
            hit.append(tuple(loc))
            ids.append(index)
        tri = self.tri[ids]
        a, b, c = self.p[tri].transpose((1, 0, 2))

        def dot(u, v):
            return np.sum(u * v, 1)

        n = np.cross(b - a, c - a)
        n /= np.maximum(dot(n, n), 1e-22)[:, None]
        t = dot(np.cross(np.subtract(hit, a), c - a), n)
        s = dot(np.cross(b - a, np.subtract(hit, a)), n)
        factors = np.stack((1 - s - t, t, s), 1)

        def interp(arr):
            return (arr[tri] * factors[:, :, None]).sum(1).reshape(points.shape)

        deltas = {key: interp(self.face.keys[key]) for key in keys}
        return np.array(hit).reshape(points.shape), unit(interp(self.normals)), deltas


def clear_cheeks(face, styles):
    """Fit the free sections of loose styles to the female face, once at bake time."""
    head = Scalp(face, female=True)
    for locks in styles:
        # A high collar can lift the bottom of a curl as far as the
        # lower jaw. Reserve that height for both wardrobe states.
        positions = locks.p.copy()
        positions[:, 2] += locks.keys["Collar"][:, 2]
        x, y, z = positions.T
        # The strand roots belong inside the scalp. Only push the hanging
        # sections away from the face, leaving the collar weights alone.
        free = ramp(1.562, 1.598, z) * ramp(1.759, 1.722, z) * ramp(0.007, 0.035, y)
        free *= ramp(0.023, 0.045, abs(x))
        ids = np.flatnonzero(free > 0)
        points = positions[ids]
        ray = unit(np.column_stack((x[ids], y[ids] - 0.018, np.zeros(len(ids)))))
        hit, _, keys = head.bind(points, ray, ("Cheeks", "Cheek_Pad", "Jaw", "Jaw_Line"))
        # Reserve space for the positive end of each facial control. A
        # soft transition avoids a kink where neighbouring cards clear it.
        width = 0.60 * (keys["Cheeks"] + keys["Cheek_Pad"])
        width += 0.65 * (keys["Jaw"] + keys["Jaw_Line"])
        gap = np.sum((points - hit - width) * ray, axis=1)
        lift = 0.003 * np.logaddexp(0.0, (0.0125 - gap) / 0.003)
        delta = np.zeros_like(positions)
        delta[ids] = ray * (free[ids] * lift)[:, None]
        # A strip can still obscure the outer eye if it hangs just in
        # front of the lash tips. Sweep those sections towards the ears.
        eye = ramp(1.63, 1.674, z) * ramp(1.739, 1.706, z)
        room = 0.004 * np.logaddexp(0.0, (0.066 - abs(x + delta[:, 0])) / 0.004)
        delta[:, 0] += np.sign(x) * room * free * eye
        locks.keys["Female"] = delta


def ribbons(path, outward, width, tint, keys=None, material="Hair", fibers=5):
    """Tapered strips with a strand-space UV for continuous highlights and roots."""
    count, samples = path.shape[:2]
    grid = (count, samples)
    outward = np.broadcast_to(outward, path.shape)
    tangent = unit(np.gradient(path, axis=1))
    across = unit(np.cross(tangent, outward))
    radius = np.broadcast_to(width, grid)[:, :, None] * 0.5
    p = np.stack((path - across * radius, path + across * radius), 2)
    n = np.stack((outward - across * 0.21, outward + across * 0.21), 2)
    f = strips(count, samples, 2)
    # Hue variation, a different strand phase per lock, and root-to-tip coordinate.
    shade = np.broadcast_to(tint, grid)
    seed = np.broadcast_to(np.mod(np.arange(count) * 0.61803, 1.0)[:, None], grid)
    strip = 0 if fibers < 3 else 1 if fibers < 6 else 2 if fibers < 10 else 3
    colors = np.stack((shade, seed, np.full(grid, strip / 3.0), np.ones(grid)), 2)
    uv = np.zeros((count, samples, 2, 2))
    uv[:, :, 1, 0] = 1
    uv[:, :, :, 1] = 1 - np.linspace(0, 1, samples)[None, :, None]
    shapes = {}
    for key, delta in (keys or {}).items():
        if np.max(np.abs(delta)) < 0.00004:
            continue
        d = np.broadcast_to(delta, path.shape)
        shapes[key] = np.repeat(d.reshape(-1, 3), 2, axis=0)
    colors = np.repeat(colors.reshape(-1, 4), 2, axis=0)
    return rigid(
        p.reshape(-1, 3),
        f,
        material,
        keys=shapes,
        uv=uv.reshape(-1, 2)[f],
        colors=colors,
        normal=unit(n.reshape(-1, 3)),
    )


def bezier(a, b, c, d, samples):
    t = np.linspace(0, 1, samples)[None, :, None]
    return a * (1 - t) ** 3 + b * 3 * t * (1 - t) ** 2 + c * 3 * t * t * (1 - t) + d * t**3


def curve(points, steps):
    """Interpolate through a row of control points or a batch of such rows."""
    p = np.asarray(points, dtype=float)
    padded = np.concatenate((p[..., :1, :], p, p[..., -1:, :]), axis=-2)
    t = np.linspace(0, 1, steps, endpoint=False)[:, None]
    parts = []
    for i in range(p.shape[-2] - 1):
        a, b, c, d = (padded[..., j : j + 1, :] for j in range(i, i + 4))
        parts.append(b + 0.5 * t * ((c - a) + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))))
    return np.concatenate([*parts, p[..., -1:, :]], axis=-2)


def coords(x, y, z):
    return np.stack(np.broadcast_arrays(x, y, z), axis=-1)


def paired(count):
    return np.tile([-1.0, 1.0], count)[:, None]
