"""Layered waves and corkscrew curls. All guide positions are millimetres."""

import numpy as np

from anatomy import ramp, unit
from groom import coords, curve, ribbons
from hair_rig import bind, collar
from surface import join


def lock(points, facing, rng, width, curly, front=False):
    """Twist overlapping strips about one guide. Fan out fine flyaways at the tips."""
    guide = curve(points, 10 if curly else 6)
    t = np.linspace(0, 1, len(guide))
    phase = rng.uniform(-np.pi, np.pi)
    frequency = rng.uniform(20, 27) if curly else rng.uniform(12, 16)
    turn = phase + frequency * t
    wave = width * ramp(0.06, 0.53, t) * (0.8 if curly else 0.66)
    across = np.cross((0, 0, 1), facing)
    guide += np.outer(wave * np.sin(turn), across) + np.outer(wave * np.cos(turn), facing)

    if not front and not curly:
        # Gradual S-bends at the free ends, with the longer locks falling
        # toward the centre instead of splitting at the shoulders.
        sweep = ramp(0.45, 0.96, t)
        guide[:, 0] += sweep * (13 * np.sin(turn * 1.36) - 0.16 * guide[:, 0])

    tangent = unit(np.gradient(guide, axis=0))
    # Follow the crown first. A horizontal reference alone flips the
    # ribbon if the roots happen to point in the same direction.
    rise = 1.0 - ramp(0.07, 0.43, t)
    radial = unit(guide - (0, 0, 1680))
    reference = facing + (radial - facing) * rise[:, None]
    side = unit(np.cross(tangent, reference))
    out = unit(np.cross(side, tangent))
    count = 10 if curly else 14
    layer = rng.uniform(0.47, 1.0, (count, 1))
    twist = np.arange(count)[:, None] * (2 * np.pi / count) + phase + 1.7 * t
    twist += 0.31 * np.sin(turn + layer)
    normal = side * np.sin(twist)[:, :, None] + out * np.cos(twist)[:, :, None]
    taper = ramp(-0.2, 0.25, t) * (1.0 - 0.98 * t**(3 if front else 5))
    radius = width * layer * taper * (1.0 - 0.38 * rise)
    radius[::6] += 3.2 * np.sin(turn + phase)**2
    path = guide + normal * radius[:, :, None]
    path[:, :, 2] += rng.normal(0, 8 if front else 17, layer.shape) * t**2
    # Separate the ends of individual locks as they taper.
    spread = (1.0 - taper) * ramp(0.61, 0.98, t)
    path[:, :, 0] += width * (layer - 0.76) * np.sin(turn + 9 * layer) * 2.3 * spread
    w = width * rng.uniform(0.63, 1.15, layer.shape) * taper * (1.0 - 0.36 * rise)
    w[::6] *= 0.069
    if front:
        w[2::4] *= 0.21
    w *= 1.0 - 0.56 * ramp(0.79, 0.98, t)
    shade = rng.uniform(0.29, 0.78, layer.shape)
    return ribbons(path * 0.001, normal, w * 0.001, shade, fibers=9)


def undercoat(curly):
    """A darker layer below the locks as they separate at the nape."""
    x = np.linspace(-1, 1, 34)[:, None]
    t = np.linspace(0, 1, 18)
    height = 1720 - t * ((189 if curly else 348) + 32 * np.cos(13 * x))
    spread = 84 + 24 * np.sin(2.4 * t)
    depth = 89 - 53 * x**2 + (40 + 44 * x**2) * ramp(1660, 1490, height)
    path = coords(x * spread + 10 * np.sin(11 * t + 3 * x), -depth, height)
    normal = unit(coords(x * 0.84, -1.0, 0.41 - t))
    width = 17 * (1.0 - 0.96 * t**6)
    return ribbons(path * 0.001, normal, width * 0.001, 0.32, fibers=10)


def cascade(rng, curly):
    # Stagger the parting, fullness and tips, so the layers overlap even
    # when the three chains swing away from one another.
    parts = [undercoat(curly)]
    count = 27 if curly else 19
    for i, angle in enumerate(np.linspace(-1.41, 1.41, count)):
        x, y = np.sin(angle), -np.cos(angle)
        layer = (i % 3) / 2.0
        top = [
            (x * 9, y * 35, 1795),
            (x * 45, y * 69, 1791 + 8 * layer),
            (x * 87, y * 103, 1751 + 12 * layer),
        ]
        if curly:
            end = 1509 + 35 * layer + rng.uniform(-17, 18)
            tips = [(x * 103, y * 113 - 7, 1694), (x * 108, y * 113 - 11, 1615),
                    (x * 103, y * 98 - 23, end)]
        else:
            end = 1255 + 49 * abs(x) + 77 * layer + rng.uniform(-31, 25)
            tips = [(x * 103, y * 113, 1694), (x * 105, y * 97 - 27, 1595),
                    (x * 111, y * 30 - 109, 1501), (x * 113, y * 19 - 124, 1415),
                    (x * 106, y * 22 - 117, end)]
        width = rng.uniform(13, 18) if curly else rng.uniform(18, 24)
        parts.append(lock(top + tips, (x, y, 0), rng, width, curly))
    drape = join(parts)
    return bind(collar(drape, curly=True) if curly else drape, "Drape")


def framing(rng, curly):
    parts = []
    for sign in (-1, 1):
        # A deeper sweep to one side of the part and shorter pieces at
        # the temple. Keep the nose and the opening of the eye clear.
        for u in np.linspace(0, 1, 6 if curly else 4):
            length = rng.uniform(1543, 1609) if curly else 1548 + u * 36 + 15 * sign
            line = [
                (10, 61 - 62 * u, 1767 + 22 * u),
                (sign * 31, 85 - 66 * u, 1775 + 28 * u),
                (sign * (76 + 11 * u), 80 - 63 * u, 1737 + 20 * u),
                (sign * (77 + 27 * u), 72 - 70 * u, 1669),
                (sign * (68 + 33 * u), 60 - 61 * u, 1610),
                (sign * (68 + 41 * u), 50 - 68 * u, length),
            ]
            width = (9 if curly else 12) * (0.56 + 0.66 * u)
            normal = unit(np.array([sign * (0.42 + u), 1.0 - u, 0.08]))
            parts.append(lock(line, normal, rng, width, curly, True))
    parts = [collar(join(parts))]
    if not curly:
        # Bring a group of longer locks over one shoulder. The fore and
        # rear chains can then separate naturally around the collar.
        for i in range(6):
            line = [
                (17, 22, 1786), (57, 55, 1782), (89, 49, 1729),
                (94 + 3 * i, 41, 1675), (86 + 3 * i, 45, 1599),
                (80 + 7 * i, 97, 1520), (78 + 7 * i, 137, 1441),
                (78 + 7 * i, 155, 1326 + 14 * i),
            ]
            parts.append(lock(line, (0.42, 0.91, 0), rng, 14 + i, False))
    return bind(join(parts), "Curl")


def styles():
    parts = {}
    for name, seed, curly in (("LooseWaves", 809, False), ("Ringlets", 403, True)):
        rng = np.random.default_rng(seed)
        parts[name] = join([cascade(rng, curly), framing(rng, curly)])
    return parts
