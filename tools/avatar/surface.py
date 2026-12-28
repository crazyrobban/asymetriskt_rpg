"""Small quad-mesh helpers for building a seamless skinned GLB with Blender."""

import numpy as np
from anatomy import unit


def normals(p, f):
    result = np.zeros_like(p)
    n = np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, 3]] - p[f[:, 1]])
    for indices in f.T:
        np.add.at(result, indices, n)
    return unit(result)


def relax_region(edges, points, mask, steps):
    """Relax neighbouring vertices in the masked region without changing topology."""
    pairs = np.concatenate((edges, edges[:, ::-1]))
    a, b = pairs[mask[pairs[:, 0]] > 0.01].T
    ids, index, count = np.unique(a, return_inverse=True, return_counts=True)
    for _ in range(steps):
        total = np.zeros((len(ids), points.shape[1]))
        np.add.at(total, index, points[b])
        points[ids] += (total / count[:, None] - points[ids]) * (0.50 * mask[ids, None])


class Topology:
    """Share one subdivision table across all shape keys, attachments and bone weights."""

    def __init__(self, f, count):
        self.f = f
        self.count = count
        corners = f.ravel()
        pairs = np.stack((corners, np.roll(f, -1, 1).ravel()), 1)
        self.edges, inverse = np.unique(np.sort(pairs, 1), axis=0, return_inverse=True)
        self.edge_map = inverse.reshape(f.shape)
        self.degree = np.bincount(self.edges.ravel(), minlength=count)[:, None]
        self.valence = np.bincount(corners, minlength=count)[:, None]
        self.shared = np.bincount(inverse.ravel())[:, None]
        self.adjacent = np.repeat(np.arange(len(f))[:, None], 4, axis=1)
        edge_ids = self.edge_map + count
        child = np.stack((f, edge_ids, self.adjacent + count + len(self.edges), np.roll(edge_ids, 1, axis=1)), 2)
        self.child = child.reshape(-1, 4)

    def smooth(self, p):
        result = np.zeros_like(p)
        a, b = self.edges.T
        np.add.at(result, a, p[b])
        np.add.at(result, b, p[a])
        return result / np.maximum(1, self.degree)

    def refine(self, p):
        # Catmull-Clark. Keep boundary points of open strips in place.
        centers = p[self.f].mean(1)
        edge_sum = p[self.edges].sum(1)
        faces = np.zeros_like(p)
        mid = edge_sum.copy()
        for i in range(4):
            np.add.at(faces, self.f[:, i], centers)
            np.add.at(mid, self.edge_map[:, i], centers)
        mid /= 2 + self.shared
        n = np.maximum(1, self.degree)
        corners = p + (faces / n + self.smooth(p) - 2 * p) / n
        corners = np.where(self.valence == n, corners, p)
        return np.concatenate((corners, mid, centers))

    def refine_uv(self, uv):
        mid = 0.5 * (uv + np.roll(uv, -1, 1))
        center = np.broadcast_to(uv.mean(1, keepdims=True), uv.shape)
        return np.stack((uv, mid, center, np.roll(mid, 1, 1)), 2).reshape(-1, 4, 2)


class Surface:
    def __init__(self, p, f, materials, weights, keys=None, uv=None, rest=None, colors=None, normal=None):
        self.p = np.asarray(p)
        self.f = np.asarray(f, dtype=np.int32)
        self.materials = np.broadcast_to(materials, (len(f),))
        self.weights = weights
        self.keys = keys or {}
        self.uv = uv
        self.rest = rest
        self.colors = colors
        self.normal = normal

    def region(self, selection, material=None):
        f = self.f[selection]
        ids, indices = np.unique(f, return_inverse=True)

        def cut(attribute):
            return attribute[ids] if attribute is not None else None

        def subset(attributes):
            return {k: v[ids] for k, v in attributes.items() if np.max(np.abs(v[ids])) > 0.00004}

        mat = self.materials[selection] if material is None else material
        return Surface(
            self.p[ids],
            indices.reshape(f.shape),
            mat,
            subset(self.weights),
            subset(self.keys),
            None if self.uv is None else self.uv[selection],
            cut(self.rest),
            cut(self.colors),
            cut(self.normal),
        )

    def reduce_extremities(self):
        """Keep the smoothed finger and toe contours, but drop most of the new vertices.

        Four successive child faces share a face point at corner 2. Merge only
        complete sets. Preserve every midpoint on a sleeve or ankle boundary,
        fanning out from the face point where the two resolutions meet.
        """
        _, first, counts = np.unique(self.f[:, 2], return_index=True, return_counts=True)
        groups = first[counts == 4, None] + np.arange(4)
        other = np.ones(len(self.f), bool)
        other[groups] = False
        # Work with loop indices so UV seams survive even at shared vertices.
        loops = np.arange(self.f.size).reshape(self.f.shape)
        corners = loops[groups, 0]
        mid = loops[groups, 1]
        ids = self.f[groups, 1]
        seam = np.bincount(ids.ravel())[ids] < 2
        border = seam.any(1)
        quads = np.concatenate((loops[other], corners[~border]))
        triangles = [quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]]
        a, b, c = corners[border], mid[border], loops[groups[border], 2]
        next_a = np.roll(a, -1, 1)
        split = seam[border]
        first_half = np.stack((a, np.where(split, b, next_a), c), -1)
        second_half = np.stack((b, next_a, c), -1)
        triangles.extend((first_half.reshape(-1, 3), second_half[split]))
        keep = np.concatenate(triangles)
        indices, f = np.unique(self.f.ravel()[keep], return_inverse=True)
        self.f = f.reshape(keep.shape)
        self.materials = self.materials[keep[:, 0] // 4]
        self.uv = self.uv.reshape(-1, 2)[keep]
        self.p, self.rest = self.p[indices], self.rest[indices]
        self.normal, self.colors = self.normal[indices], self.colors[indices]
        self.keys = {k: v[indices] for k, v in self.keys.items()}
        self.weights = {k: v[indices] for k, v in self.weights.items()}

    def refine(self):
        topo = Topology(self.f, len(self.p))
        p = topo.refine(self.p)
        keys = {k: topo.refine(v) for k, v in self.keys.items()}
        weights = {k: topo.refine(v[:, None])[:, 0] for k, v in self.weights.items()}
        uv = topo.refine_uv(self.uv) if self.uv is not None else None
        rest = topo.refine(self.rest) if self.rest is not None else None
        colors = topo.refine(self.colors) if self.colors is not None else None
        return Surface(
            p, topo.child, np.repeat(self.materials, 4), weights, keys, uv, rest, colors, normals(p, topo.child)
        )


def strips(count, rows, columns, wrap=False):
    """Quads along a batch of parametric grids."""
    a = np.arange(count * rows * columns).reshape(count, rows, columns)[:, :-1]
    b = np.roll(a, -1, axis=2)
    if not wrap:
        a, b = a[:, :, :-1], b[:, :, :-1]
    return np.stack([a, b, b + columns, a + columns], -1).reshape(-1, 4)


def join(parts):
    """Combine small parts before export so each material costs just one draw."""
    offsets = np.cumsum([0] + [len(m.p) for m in parts])

    def concat(key, shape):
        if all(getattr(m, key) is None for m in parts):
            return None
        return np.concatenate([getattr(m, key) if getattr(m, key) is not None else shape(m) for m in parts])

    def fields(key, dims):
        names = sorted({name for m in parts for name in getattr(m, key)})
        return {
            k: np.concatenate([getattr(m, key).get(k, np.zeros((len(m.p), *dims))) for m in parts]) for k in names
        }

    return Surface(
        np.concatenate([m.p for m in parts]),
        np.concatenate([m.f + o for m, o in zip(parts, offsets)]),
        np.concatenate([m.materials for m in parts]),
        fields("weights", ()),
        fields("keys", (3,)),
        concat("uv", lambda m: np.zeros((len(m.f), 4, 2))),
        concat("rest", lambda m: m.p),
        concat("colors", lambda m: np.ones((len(m.p), 4))),
        concat("normal", lambda m: normals(m.p, m.f)),
    )


def rigid(p, f, material, bone="Head", **attributes):
    return Surface(p, f, material, {bone: np.ones(len(p))}, **attributes)
