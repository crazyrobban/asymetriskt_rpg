"""Parted roots, woven three-strand plaits and leather ties. Guides in millimetres."""

import numpy as np

from anatomy import ramp, unit
from groom import coords, curve, paired, ribbons
from hair import flyaways, hairline, project, radial
from hair_rig import bind
from surface import join, rigid, strips


def parted(head, rng):
    """Fan the roots from a narrow part, passing just above each ear."""
    side = paired(203)
    u = rng.random(side.shape)
    # First samples cover the millimetres either side of the part.
    t = np.linspace(0, 1, 16)[None, :] ** 1.64
    start = 0.557 + 2.40 * u
    split = 0.026 * np.sin(start * 3.5) + rng.normal(0, 0.018, u.shape) - side * 0.071
    root = coords(split, np.cos(start), np.sin(start))
    angle = side * (2.12 + 1.095 * u)
    end = radial(angle, hairline(angle) + 0.035)
    sweep = unit(coords(side * (0.97 - 0.93 * u**2), 0.71 - 1.85 * u, 0.62 - 0.52 * u))
    s = t[:, :, None]
    direction = unit(root * (1 - s)**2 + 2.32 * sweep * s * (1 - s) + end * s**2)
    a = np.arctan2(direction[:, :, 0], direction[:, :, 1])
    elevation = np.arcsin(direction[:, :, 2])
    # Follow the temples down to the nape, leaving the ear uncovered.
    brim = 0.288 - 0.97 * ramp(0.13, 0.60, abs(abs(a) - 1.59))
    hairline_edge = (0.556 - 0.206 * ramp(0.39, 1.14, abs(a))) * ramp(1.71, 1.01, abs(a))
    elevation = np.maximum(elevation, np.maximum(brim, hairline_edge - ramp(1.64, 2.12, abs(a))))
    path, outward, keys = project(head, radial(a, elevation))
    layer = rng.random(u.shape)
    rise = 0.007 + 0.011 * layer + 0.003 * np.sin(33 * u + 8 * t)
    rise = rise * (0.69 + 0.52 * np.sin(3.0 * t)) * ramp(-0.01, 0.077, t)
    path += outward * (rise - 0.001)[:, :, None]
    width = (0.009 + 0.004 * layer) * (0.65 + np.sin(t * 2.77)) * (1 - 0.91 * t**4)
    width[1::5] *= 0.059
    main = ribbons(path, outward, width, rng.uniform(0.29, 0.83, u.shape), keys, fibers=9)
    return join([main, hairline_locks(head, rng), flyaways(head, rng, True)])


def hairline_locks(head, rng):
    """Shorter overlapping locks at the parting, sideburns and temple."""
    side = paired(107)
    a = side * rng.uniform(0.63, 1.37, side.shape)
    start = hairline(a) + rng.normal(0.008, 0.022, side.shape)
    t = np.linspace(0, 1, 10)[None, :]
    layer = rng.random(side.shape)
    temple = ramp(0.72, 1.01, abs(a))
    angle = a + side * t * (0.32 + 0.33 * layer) * (1.0 - 0.64 * temple)
    angle += 0.047 * np.sin(7 * t + layer * 6) * t
    up = t * (0.32 + 0.38 * layer + 0.16 * temple)
    path, normal, keys = project(head, radial(angle, start + up))
    height = (0.006 + 0.004 * layer) * np.sin(2.94 * t) - 0.001
    height *= 1.0 - 0.39 * temple
    path += normal * height[:, :, None]
    width = rng.uniform(0.001, 0.004, side.shape) * (0.18 + np.sin(3 * t)) * (1.0 - t**4)
    width[1::4] *= 0.12
    return ribbons(path, normal, width, rng.uniform(0.28, 0.79, side.shape), keys, fibers=5)


def forelocks(rng):
    """A loose pair of S-shaped temple locks and a finer curl beside each."""
    parts = []
    for sign in (-1, 1):
        for i in range(2):
            line = curve([
                (3, 63, 1756), (22, 83, 1770), (46, 86, 1762), (64, 85, 1736), (71, 72, 1691),
                (66 + 7 * i, 71, 1658), (74, 63, 1624), (65, 53, 1580 + 26 * i + sign * 14),
            ], 5)
            t = np.linspace(0, 1, len(line))[None, :]
            layer = rng.random((24, 1))
            line[:, 0] *= sign
            width = (1 - t**1.7) * (1.0 if i == 0 else 0.62)
            sweep = 0.62 * i + sign * 0.48 + 0.39 * layer
            x = sign * (rng.normal(0, 4.2, layer.shape) * width + (6 + 4 * i) * np.sin(14 * t + sweep) * t + 5 * i)
            y = (layer - 0.5) * 12 + 5 * np.cos(14 * t + sweep) + 4 * i
            path = line + coords(x, y, t * rng.normal(0, 11, layer.shape))
            normal = unit(coords(sign * (0.6 + 0.39 * np.cos(t * 11)), 1.0, 0.5 - t))
            w = width * rng.uniform(0.4, 4.1, layer.shape)
            parts.append(ribbons(path * 0.001, normal, w * 0.001, 0.41 + 0.38 * layer, fibers=5))
    return bind(join(parts), "Curl")


def frame(line, facing):
    tangent = unit(np.gradient(line, axis=0))
    side = unit(np.cross(tangent, facing))
    return side, unit(np.cross(side, tangent))


def tube(line, facing, radius, material, count=7):
    x, y = frame(line, facing)
    a = np.linspace(0, np.pi * 2, count, endpoint=False)[:, None]
    normal = x[:, None, :] * np.cos(a) + y[:, None, :] * np.sin(a)
    p = line[:, None, :] + np.asarray(radius).reshape(-1, 1, 1) * normal
    return rigid(p.reshape(-1, 3) * 0.001, strips(1, len(line), count, True)[:, ::-1], material,
                 normal=normal.reshape(-1, 3))


def plait(line, facing, radius, turns, rng):
    """Three bundles follow the same figure of eight, offset by a third of a turn."""
    parts = []
    x, y = frame(line, facing)
    distance = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    t = distance / distance[-1]
    radius = np.interp(t, [0, 0.12, 0.75, 1], radius)
    for index in range(3):
        angle = 2 * np.pi * (turns * t + index / 3)
        side = 0.60 * np.sin(angle)
        depth = 0.353 * np.sin(angle * 2)
        centre = line + radius[:, None] * (x * side[:, None] + y * depth[:, None])
        parts.append(tube(centre, y, 0.378 * radius, "Roots"))
        # Wrap fine cards around a dark core so the crossings cast a shadow
        # and retain a solid silhouette when the fine strands fade away.
        n = 10
        a = np.arange(n)[:, None] * (2 * np.pi / n) + t * 1.23 + index
        a += 0.14 * np.sin(t * 30 + index)
        along, out = frame(centre, y)
        normal = along * np.sin(a)[:, :, None] + out * np.cos(a)[:, :, None]
        offset = (0.398 + rng.uniform(0, 0.045, (n, 1))) * radius
        offset[::6] += 1.77 * np.sin(t * 34 + index)**2
        path = centre + normal * offset[:, :, None]
        w = np.broadcast_to(0.49 * radius, a.shape).copy()
        w[::6] *= 0.071
        parts.append(ribbons(path * 0.001, normal, w * 0.001, rng.uniform(0.45, 0.83, (n, 1)), fibers=7))
    return join(parts)


def tie(point, direction, radius):
    """Tapered leather wrap with rolled brass rims."""
    t = np.array([-0.64, -0.57, -0.52, -0.39, -0.34, 0.33, 0.39, 0.51, 0.56, 0.62])
    radii = [0.83, 1.08, 1.12, 1.12, 1.04, 0.988, 1.07, 1.07, 1.0, 0.75]
    metal = ["Leather", "Seams", "Trim", "Seams", "Leather", "Seams", "Trim", "Seams", "Leather"]
    path = point + unit(direction) * (radius * t)[:, None]
    return tube(path, (0, 1, 0), radius * np.array(radii), np.repeat(metal, 24), 24)


def tassel(point, facing, radius, rng):
    t = np.linspace(0, 1, 12)[None, :]
    a = rng.uniform(-np.pi, np.pi, (71, 1))
    layer = rng.uniform(0.2, 1.0, a.shape)
    normal = coords(np.sin(a + 1.1 * t), np.cos(a + 1.1 * t), t * 0.12)
    fan = layer * radius * (0.6 + 0.49 * np.sin(t * 3))
    curl = radius * np.sin(t * 4.1 + 1.91) * t
    path = point + normal * fan[:, :, None]
    path += coords(curl * 0.6, facing * radius * t, -radius * (2.5 + 3.1 * layer) * t)
    w = radius * rng.uniform(0.11, 0.61, a.shape) * (1 - 0.97 * t * t)
    return ribbons(path * 0.001, unit(normal), w * 0.001, 0.38 + 0.42 * layer, fibers=5)


def long_braid(rng):
    parts = []
    # Sweep two small plaits back into a single braid at the nape.
    for sign in (-1, 1):
        path = curve([(18, 67, 1757), (51, 72, 1760), (86, 39, 1737), (95, -9, 1712),
                      (77, -62, 1692), (46, -91, 1672), (0, -99, 1650)], 11)
        path[:, 0] *= sign
        parts.append(plait(path, path - (0, 0, 1680), [6, 12, 14, 11], 4, rng))
    path = curve([(0, -75, 1679), (0, -109, 1631), (3, -114, 1575), (0, -124, 1520),
                  (-4, -137, 1460), (-1, -147, 1395), (4, -147, 1330)], 13)
    braid = plait(path, (0, -1, 0), [21, 33, 26, 14], 3.67, rng)
    band = tie(path[-1], path[-1] - path[-2], 15)
    loose = tassel(path[-1], -0.6, 15, rng)
    parts.append(bind(join([braid, band, loose]), "Back"))
    return join(parts)


def twins(rng):
    parts = []
    for sign in (-1, 1):
        # Route along the outside of the neck to the front of the shoulder.
        path = curve([(47, -58, 1689), (69, -57, 1646), (83, -23, 1610), (84, 36, 1578),
                      (87, 76, 1545), (91, 107, 1491), (95, 131, 1438), (100, 146, 1384)], 10)
        path[:, 0] *= sign
        normal = unit(coords(sign * ramp(1525, 1595, path[:, 2]), ramp(1630, 1525, path[:, 2]), 0))
        parts.append(plait(path, normal, [16, 21, 18, 10], 3.75 * sign, rng))
        parts.append(tie(path[-1], path[-1] - path[-2], 12))
        parts.append(tassel(path[-1], 0.8, 12, rng))
    return bind(join(parts), "Curl")


def crown(rng):
    # A continuous woven circlet folded under itself at the back.
    a = np.linspace(-np.pi, np.pi, 162)
    line = coords(92 * np.sin(a), 94 * np.cos(a) - 8, 1739 + 53 * np.cos(a))
    ring = plait(line, line - (0, 0, 1680), [16, 17, 17, 16], 9, rng)
    a = np.linspace(0, 4.7 * np.pi, 93)
    r = np.linspace(49, 2, len(a))
    line = coords(r * np.sin(a), -82 - 0.62 * (49 - r), 1659 + r * np.cos(a) * 0.72)
    knot = plait(line, (0, -1, 0), [17, 19, 18, 11], 4.25, rng)
    return join([ring, knot])


def styles(head):
    seed = np.random.default_rng
    return {
        "Parted": parted(head, seed(971)),
        "Forelocks": forelocks(seed(163)),
        "LongBraid": long_braid(seed(1983)),
        "TwinBraids": twins(seed(1727)),
        "CrownBraid": crown(seed(544)),
    }
