"""Small offline surface builder for the market. Work in mm, Y up, Z towards customers."""
from contextlib import contextmanager
from math import cos, sin, pi, tau
import numpy as np

# Correspond to the finishes in market.gdshader. Kept in vertex colour alpha.
LINEN, WOOL, VELVET, BRAID, LEATHER, BRASS, METAL, WOOD, PAINT, ROPE, FRUIT, LEAF, \
    EARTH, GLAZE, LAMP, DAMASK, STITCH, HONEY, SCALE, LOAF, CHEESE, WHEAT, SHEARS = range(23)
X, Y, Z = np.eye(3)
I = np.eye(3)
O = np.zeros(3)
SIDES = (-1, 1)


def rgb(color):
    if isinstance(color, str):
        return np.frombuffer(bytes.fromhex(color), dtype=np.uint8) / 255.
    return np.asarray(color)


def tint(color, brightness):
    return rgb(color) * np.asarray(brightness)[..., None]


def unit(v):
    return v / np.maximum(1e-8, np.linalg.norm(v, axis=-1, keepdims=True))


def xyz(x, y, z):
    return np.stack(np.broadcast_arrays(x, y, z), axis=-1)


def smooth(a, b, x):
    s = np.clip((x-a)/(b-a), 0, 1)
    return s*s*(3-2*s)


def rotation(axis, degrees):
    x, y, z = unit(np.asarray(axis))
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    a = degrees * pi / 180
    return I + sin(a)*k + (1-cos(a))*(k @ k)


def rx(a):
    return rotation(X, a)


def ry(a):
    return rotation(Y, a)


def rz(a):
    return rotation(Z, a)


def orient(up, front=Z):
    up = unit(np.asarray(up))
    if abs(np.dot(up, front)) > .995:
        front = X if abs(up[0]) < .8 else Y
    right = unit(np.cross(up, front))
    return np.stack((right, up, np.cross(right, up)), axis=1)


def bezier(points, n=10):
    t = np.linspace(0, 1, n+1)[:, None, None]
    p = np.asarray(points, dtype=float)[None, ...]
    while p.shape[1] > 1:
        p = p[:, 1:]*t + p[:, :-1]*(1-t)
    return p[:, 0]


def distance_along(p, axis):
    d = np.linalg.norm(np.diff(p, axis=axis), axis=-1)
    return np.insert(np.cumsum(d, axis=axis), 0, 0., axis=axis)


def blend(first, second, weight):
    return {first: 1-weight, second: weight}


def _weld(n, axis):
    """Average across the cut UV seam, keeping distinct texture coordinates."""
    a = np.swapaxes(n, 0, axis)
    a[0] = a[-1] = a[0]+a[-1]


class Mesh:
    def __init__(self):
        self.basis = I
        self.origin = O
        self.joints = None
        self.motion = None
        self.binds = []
        self.panels = []
        self.count = 0

    @contextmanager
    def at(self, origin=O, basis=I, skin=None, motion=None):
        state = self.origin, self.basis, self.joints, self.motion
        self.origin = self.origin + self.basis @ origin
        self.basis = self.basis @ basis
        if skin is not None:
            self.joints = skin
        if motion is not None:
            self.motion = motion
        try:
            yield
        finally:
            self.origin, self.basis, self.joints, self.motion = state

    def _skin(self, p):
        if self.joints is None:
            return None, None
        weights = self.joints(p) if callable(self.joints) else {self.joints: 1.}
        assert len(weights) <= 4
        indices = np.zeros((len(p), 4), dtype='<i4')
        values = np.zeros_like(indices, dtype='<f4')
        for col, (name, value) in enumerate(weights.items()):
            if name not in self.binds:
                self.binds.append(name)
            indices[:, col] = self.binds.index(name)
            values[:, col] = value
        assert np.allclose(values.sum(axis=1), 1.) and np.min(values) >= -1.e-6
        return indices, values

    def grid(self, p, color, kind, *, uv=None, flip=False, wrap=False, loop=False,
             extra=0., normals=None):
        """Each row runs left to right, rows from bottom to top when viewed from outside."""
        p = np.asarray(p, dtype=float)
        h, w, _ = p.shape
        idx = np.arange(h*w).reshape(h, w)[:-1, :-1].ravel()
        tri = (idx[:, None] + [0, 1, w, 1, w+1, w]).reshape(-1, 3)
        if flip:
            tri = tri[:, ::-1]
        if normals is None:
            a, b, c = p.reshape(-1, 3)[tri].transpose(1, 0, 2)
            normal = unit(np.cross(b-a, c-a))
            n = np.zeros_like(p)
            np.add.at(n.reshape(-1, 3), tri, normal[:, None])
            if wrap:
                _weld(n, 1)
            if loop:
                _weld(n, 0)
            for i in (0, -1):
                if np.max(abs(p[i]-p[i, 0])) < .001:
                    n[i] = n[i].sum(axis=0)
            normals = unit(n)
        world = p @ self.basis.T + self.origin
        if uv is None:
            u = distance_along(world, 1)
            if wrap:
                # The front of a tapered surface stays straight as the radius changes.
                u -= u[:, w//2:w//2+1]
            uv = np.stack((u, distance_along(world, 0)), axis=-1)
        elif isinstance(uv, tuple):
            uv = np.stack([np.broadcast_to(v, (h, w)) for v in uv], axis=-1)
        colors = np.empty((h, w, 4))
        colors[..., :3] = rgb(color)
        colors[..., 3] = kind / 255.
        if np.linalg.det(self.basis) < 0:
            tri = tri[:, ::-1]
        points = world.reshape(-1, 3)
        n = unit(np.reshape(normals, (-1, 3)) @ np.linalg.inv(self.basis))
        bones, weights = self._skin(points)
        if self.motion is not None:
            extra = np.asarray(self.motion(points)).reshape(-1, w) if callable(self.motion) else self.motion
        self.panels.append((points, n, colors.reshape(-1, 4), np.reshape(uv, (-1, 2))*.001,
                            np.broadcast_to(extra, (h, w)).ravel(), bones, weights, tri+self.count))
        self.count += h*w

    def lathe(self, profile, color, kind, n=20, *, warp=None, **kw):
        """Ring profile entries are (height, radius[, depth radius, x centre, z centre])."""
        profile = np.asarray(profile, dtype=float)
        y = profile[:, :1]
        x = profile[:, 1:2]
        z = profile[:, 2:3] if profile.shape[1] >= 3 else x
        # Put the texture seam on the back of a turned part.
        a = (np.arange(n+1)[None, :] - n//2) * (tau/n)
        p = xyz(x*np.sin(a), y, z*np.cos(a))
        if profile.shape[1] == 5:
            p[:, :, ::2] += profile[:, None, 3:5]
        if warp is not None:
            p = warp(p, a, y)
        self.grid(p, color, kind, wrap=True, **kw)

    def oval(self, center, radii, color, kind, n=12, m=7, basis=I, **kw):
        a = np.linspace(-pi/2, pi/2, m+1)[:, None]
        b = (np.arange(n+1)[None, :] - n//2) * (tau/n)
        sphere = xyz(np.cos(a)*np.sin(b), np.sin(a), np.cos(a)*np.cos(b))
        with self.at(center, basis @ np.diag(np.broadcast_to(radii, 3))):
            self.grid(sphere, color, kind, normals=sphere, **kw)

    def tube(self, path, r, color, kind, n=6, *, loop=False, cap=False, **kw):
        """Sweep along a curve, transporting the cross section to avoid twisting."""
        path = np.asarray(path)
        v = np.gradient(path, axis=0)
        if loop:
            v[0] = v[-1] = path[1]-path[-2]
        up = unit(v)
        right = [orient(up[0])[:, 0]]
        for k in up[1:]:
            right.append(unit(right[-1]-np.dot(right[-1], k)*k))
        right = np.array(right)
        front = np.cross(right, up)
        a = np.linspace(0, tau, n+1)[None, :, None]
        offsets = np.sin(a)*right[:, None] + np.cos(a)*front[:, None]
        p = path[:, None] + offsets*np.asarray(r).reshape(-1, 1, 1)
        if loop:
            p[-1] = p[0]
        if cap:
            p = np.concatenate((p[:1]*0+path[0], p, p[-1:]*0+path[-1]))
        self.grid(p, color, kind, wrap=True, loop=loop, **kw)

    def ring(self, center, radius, r, color, kind, n=18, m=6, basis=I, **kw):
        a = np.linspace(0, tau, n+1)
        path = xyz(np.sin(a), 0, np.cos(a))*np.broadcast_to(radius, 3)
        self.tube(path @ basis.T+center, r, color, kind, m, loop=True, **kw)

    def bar(self, start, end, size, color, kind, bevel=0, front=Z, **kw):
        d = np.subtract(end, start)
        w, depth = np.broadcast_to(size, 2)
        self.box(start+d*.5, (w, np.linalg.norm(d), depth), color, kind, bevel, orient(d, front), **kw)

    def box(self, center, size, color, kind, bevel=0, basis=I, *, cuts=1, top_cuts=None, **kw):
        # Rounded edge normals are shared between the six individually UV-mapped faces.
        half = np.array(size)*.5
        b = min(bevel, min(half)*.93)
        with self.at(center, basis):
            for face in range(3):
                u, v = (face+1) % 3, (face+2) % 3
                if half[u] > half[v]:
                    u, v = v, u
                for sign in SIDES:
                    def steps(i, count):
                        a = np.linspace(-half[i]+b, half[i]-b, count+1)
                        return np.r_[-half[i], a, half[i]] if b else a
                    long, short = top_cuts if top_cuts and face == 1 and sign == 1 else (cuts, 1)
                    l = steps(u, short)
                    h = steps(v, long)
                    p = np.empty((len(h), len(l), 3))
                    p[:, :, u] = l
                    p[:, :, v] = h[:, None]
                    p[:, :, face] = sign*half[face]
                    norm = np.zeros_like(p)
                    norm[..., face] = sign
                    if b:
                        core = np.clip(p, b-half, half-b)
                        norm = unit(p-core)
                        p = core+b*norm
                    # Nearby boards are cut from different parts of the tree.
                    offset = np.dot(self.origin, [.78, .43, .28]) if kind == WOOD else 0
                    self.grid(p, color, kind, flip=(u != (face+1) % 3) != (sign < 0),
                              normals=norm, uv=(l+offset, h[:, None]), **kw)
