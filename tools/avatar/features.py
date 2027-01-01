"""Brows, eyelashes, moustache and beard locks for the shared player face."""

import numpy as np
from anatomy import bell, ramp, unit
from groom import Scalp, bezier, coords, paired, ribbons
from surface import join, rigid, strips


def brows(head, rng):
    # Grow from the inner corner towards a slightly raised arch and a narrow tail.
    side = paired(278)
    t = np.linspace(0, 1, 6)[None, :]
    u = rng.uniform(0.0, 0.935, side.shape)
    thickness = rng.uniform(-1, 1, side.shape)
    progress = u + t * (0.151 + 0.166 * np.sin(u * 2.85) + 0.057 * rng.random(side.shape))
    edge = (1 - progress) ** 2
    x = 0.010 + 0.041 * progress + 0.00084 * thickness
    height = 1.6882 + 0.0071 * np.sin(progress * 2.88) + 0.0071 * progress
    spread = 0.00430 - 0.00317 * progress**2
    height += spread * thickness + (0.0027 + 0.0045 * (t - 0.18)) * edge
    height -= 0.0039 * t * (progress + 0.15)
    height += 0.00040 * np.sin(t * 5 + u * 52)
    height += 0.00185 * bell(u, 0.17) * (1.0 - t)
    p, normal, keys = head.bind(
        coords(x * side, 0.11, height),
        keys=("Eye_Size", "Eye_Spacing", "Brow_Height", "Brow_Angle", "Focus"),
    )
    lift = -0.00032 + (0.0014 + 0.0011 * rng.random(side.shape)) * np.sin(t * 2.49)
    path = p + normal * lift[:, :, None]
    female = Scalp(head.face, female=True)
    # Comb the female brow up at the inside and gradually outward along
    # a low arch. Shorter hairs form the tapered temple end.
    root = u / 0.935
    s = root * 0.84 + (0.16 + 0.092 * np.sin(root * np.pi)) * t
    s += 0.017 * thickness * np.sin(np.pi * s)
    across = thickness * (1.0 - 0.26 * t)
    target_x = 0.0122 + 0.0445 * s + 0.00049 * across + 0.00031 * np.cos(u * 258)
    arch = 0.0096 * np.sin(s * 1.84) - 0.0079 * ramp(0.63, 1.11, s)
    target_height = 1.6995 + arch + 0.00334 * across * (1 - 0.93 * s**2)
    target_height += 0.0031 * (t - 0.31) * bell(s - 0.073, 0.257)
    target_height += 0.00044 * np.sin(2.6 * t + 331 * u)
    target, direction, _ = female.bind(coords(target_x * side, 0.094, target_height))
    target += direction * (lift * 0.39 + 0.00008)[:, :, None]
    width = rng.uniform(0.00014, 0.00051, side.shape) * (0.96 - t**2 * 0.92) * (1.0 - 0.49 * progress**2)
    shade = rng.uniform(0.41, 0.96, side.shape)
    strand = ribbons(path, normal, width, shade, keys, "Brows", 1)
    tapered = (0.000251 + 0.000194 * shade) * (1 - 0.95 * t**2) * (0.94 - 0.61 * s**2)
    tapered *= (0.052 + 0.948 * ramp(0, 0.38, t)) * (0.74 + 0.26 * ramp(0.015, 0.21, s))
    comb = ribbons(target, direction, tapered, shade, material="Brows", fibers=1)
    # Both grooms share the same neutral topology.
    strand.keys["Female"] = comb.p - strand.p
    return strand


def eyelashes(head, rng):
    def sample(p, start, fraction):
        return (p[start] + (p[start + 1] - p[start]) * fraction)[:, None, :]

    # Sample the upper and lower lid loops on the subdivided HM08 head so
    # the lash roots stay attached during blinks and changes to eye tilt.
    upper = [102, 60, 57, 54, 1, 0, 6, 9, 12, 15, 18, 21]
    lower = [72, 53, 1442, 50, 47, 44, 41, 36, 33, 30, 1440, 27, 24]
    result = []
    for side in (-1, 1):
        for lid in (upper, lower):
            top = lid is upper
            loop = head.p[lid]
            if side < 0:
                lid = [int(np.argmin(np.linalg.norm(head.p - p * (-1, 1, 1), axis=1))) for p in loop]
                loop = head.p[lid]
            distance = np.r_[0, np.cumsum(np.linalg.norm(np.diff(loop, axis=0), axis=1))]
            distance /= distance[-1]
            n = 66 if top else 35
            u = (np.arange(n) + rng.random(n)) / n
            start = np.searchsorted(distance, u) - 1
            s = ((u - distance[start]) / (distance[start + 1] - distance[start]))[:, None]

            root = sample(loop, start, s)
            keys = {
                k: sample(v[lid], start, s)
                for k, v in head.face.keys.items()
                if k in ("Female", "Eye_Tilt", "Eye_Size", "Eye_Spacing", "Blink", "Lid_Seal", "Focus")
            }
            u = u[:, None]
            t = np.linspace(0, 1, 6)[None, :]
            length = (
                (0.00326 if top else 0.00246) * rng.uniform(0.62, 1.21, u.shape) * np.sin(0.12 + u * 2.87) ** 0.48
            )
            x = side * length * (u * 1.35 - 0.34 + rng.uniform(-0.25, 0.25, u.shape)) * t
            z = (1.14 if top else -0.84) * length * (t**2 - 0.09 * t)
            path = root + coords(x, length * (1.65 * t - 0.40 * t * t) - 0.0002, z)
            if top:
                keys["Blink"] = keys["Blink"] + coords(0, 0, -length * t * 1.41)
            out = unit(coords(side * (u - 0.42), 0.63, -0.8 if top else 0.8))
            width = (0.00025 if top else 0.00018) * (1 - 0.96 * t)
            strand = ribbons(path, out, width, 0.52, keys, "Lash", 1)

            # Share the attachment and the live expressions, but curl the
            # lashes in small fans. Keep the inner corner fine and short.
            fan = np.sin(u * 128 + 1.16 * np.sin(23 * u))
            fan_length = length * (0.77 + 0.34 * ramp(0.07, 0.74, u))
            sweep = (-0.08 + 1.99 * u - 0.18 * fan * t) * t
            forward = 2.12 * t - 0.74 * t**2
            curl = 1.78 * t**1.85 - 0.33 * t + 0.156 * t * fan
            thickness = (0.000414 + 0.000057 * fan) * (1 - 0.97 * t**1.38)
            if top:
                # The tips turn down as the upper lid rolls over the eye.
                closure = -0.91 * fan_length * t**2
                seal = keys["Lid_Seal"] + coords(0, 0, closure)
                strand.keys["Lid_Seal"] = np.repeat(seal.reshape(-1, 3), 2, axis=0)
            else:
                sweep *= 0.78
                curl = -0.98 * t**1.54 - 0.16 * fan * t
                thickness *= 0.39
            root = root + keys["Female"]
            path = root + coords(sweep * side, forward, curl) * fan_length[:, :, None]
            path[:, :, 1] -= 0.00019
            arch = ribbons(path, out, thickness, 0.52, material="Lash", fibers=1)
            strand.keys["Female"] = arch.p - strand.p
            result.append(strand)
    return join(result)


def moustache(head, rng):
    """Sweep down and out in overlapping layers, turning back into the cheeks."""
    t = np.linspace(0, 1, 9)[None, :]

    def grow(count, fine):
        side = paired(count)
        u = rng.random(side.shape)
        layer = rng.uniform(0.73, 1.09, u.shape) if fine else rng.random(side.shape)
        centre = bell(u, 0.209)
        x = -0.0004 + 0.028 * u**1.16
        z = (
            1.615
            - 0.0097 * u**1.47
            + 0.011 * layer
            + 0.003 * centre
            + 0.0027 * bell(u - 0.39, 0.33)
            + rng.normal(0, 0.00089, u.shape)
        )
        root, n, keys = head.bind(coords(x * side, 0.12, z), keys=("Mouth", "Lips", "Nose", "Nose_Width", "Focus"))
        # Keep the lower edge close to the skin on both sides of the lip.
        tx = 0.0022 + 0.041 * u**0.93 - 0.0007 * layer + rng.normal(0, 0.00112, u.shape)
        ty = 0.121 - 0.025 * (abs(tx) / 0.041) ** 1.9 + 0.0078 * layer
        tz = 1.6065 - 0.012 * u**1.81 + 0.0046 * layer + 0.0046 * centre + rng.normal(0, 0.00099, u.shape)
        tip = coords(side * tx, ty, tz)
        out = unit(coords(side * x * 22, 1.0, -0.12))
        lift = 0.0063 + 0.0113 * layer
        b = root + out * lift[:, :, None] + coords(side * (0.006 - 0.003 * centre), 0, 0.0026)
        c = tip + coords(side * (-0.002 - 0.002 * centre), 0.0049 + 0.003 * layer, 0.0071)
        path = bezier(root - n * 0.00052, b, c, tip, t.size)
        path[:, :, 0] += 0.00127 * np.sin(t * 7 + u * 46) * t
        path[:, :, 1] += 0.0011 * np.sin(t * 6 + u * 37) * t
        path[:, :, 2] += 0.00104 * np.sin(t * 5 + u * 32) * t
        width = (0.000395 if fine else 0.0043) * rng.uniform(0.61, 1.39, u.shape)
        width = width * (0.34 + 0.98 * np.sin(t * 2.87)) * (1 - 0.986 * t**3)
        shade = rng.uniform(0.152, 0.48, u.shape) + layer**3 * 0.25
        return ribbons(path, out, width, shade, keys, "Hair", 1 if fine else 8)

    return join([grow(207, False), grow(173, True)])


def goatee(head, rng):
    """Wrap a continuous undercoat and overlapping locks around the chin."""
    samples = 12
    t = np.linspace(0, 1, samples)[None, :]

    def layer(angle, radius, length):
        u, v = np.sin(angle), np.cos(angle)
        h = 1.5966 - 0.005 * u**2 - 0.0075 * (1 - v) + 0.00185 * np.sin(angle * 53) + 0.00186 * np.sin(angle * 119)
        root, n, keys = head.bind(coords(0.034 * u, 0.102, h), keys=("Chin", "Jaw", "Mouth", "Lips"))
        root[:, :, 1] -= 0.019 * ramp(0.3, -0.84, v)
        # Keep the outline fuller near the chin and taper to a swept point.
        b = coords(0.049 * u * radius, 0.095 + 0.040 * v * radius, 1.575 - 0.014 * u * u)
        c = coords(0.028 * u * radius, 0.095 + 0.036 * v * radius, 1.519 + 0.011 * u * u)
        d = coords(0.0042 * u + 0.001, 0.105 + 0.011 * v, 1.494 + length + 0.01 * u * u)
        path = bezier(root - n * 0.00085, b, c, d, samples)
        return path, unit(coords(u, v, -0.22 * t)), keys

    ring = 52
    a = 2 * np.pi * np.arange(ring)[:, None] / ring
    path, _normal, keys = layer(a, 0.775, 0.012 + 0.018 * (1 - np.cos(a)))
    core = rigid(
        path.transpose(1, 0, 2).reshape(-1, 3),
        strips(1, samples, ring, True),
        "Roots",
        keys={k: np.tile(d[:, 0, :], (samples, 1)) for k, d in keys.items()},
    )

    def coat(count, fine):
        angle = rng.uniform(-np.pi, np.pi, (count, 1))
        if fine:
            angle *= 0.79
        scale = rng.uniform(1.03, 1.195, angle.shape) if fine else rng.uniform(0.82, 1.13, angle.shape)
        end = rng.normal(0, 0.0056, angle.shape) + 0.013 * (1 - np.cos(angle))
        path, normal, keys = layer(angle, scale, end)
        # Loose tips on the front and underneath break up the silhouette.
        path[:, :, 1] += 0.0052 * scale * np.sin(angle * 63 + t * 5.6) * t**3
        # Loose waves grow from a fixed root. Outermost hairs catch the rim.
        phase = angle * 23 + scale * 29
        wave = np.sin(16 * t + phase) + 0.52 * np.cos(31 * t + 7 * phase)
        wave *= (0.00273 if fine else 0.00251) * np.sin(np.pi * t) ** 0.58
        path[:, :, 0] += wave + 0.0032 * np.sin(t * 7 + angle * 64) * t
        path[:, :, 1] += 0.0013 * np.sin(t * 14.5 + angle * 11) * t
        width = rng.uniform(0.000226, 0.000411, angle.shape) if fine else rng.uniform(0.0018, 0.0054, angle.shape)
        width = width * (0.51 + 0.72 * np.sin(2.94 * t)) * (1 - 0.98 * t**4)
        shade = rng.uniform(0.31, 0.88, angle.shape) if fine else rng.uniform(0.19, 0.62, angle.shape)
        return ribbons(path, normal, width, shade, keys, "Hair", 1 if fine else 8)

    # Short, fine hairs on the sides bridge the long growth and the jaw.
    side = paired(153)
    v = rng.random(side.shape)
    x = 0.008 + 0.032 * v
    z = 1.593 + 0.0058 * v + rng.uniform(-0.0058, 0.0051, side.shape)
    root, n, keys = head.bind(coords(side * x, 0.102, z), keys=("Chin", "Jaw", "Mouth", "Lips"))
    path = root + n * (0.006 * np.sin(t * 2.6) - 0.0012)[:, :, None]
    path[:, :, 0] += 0.0064 * np.sin(3.35 * t) * side + 0.0019 * np.sin(v * 49 + 12 * t) * t
    path[:, :, 1] += (0.009 + 0.006 * v) * t + 0.0024 * np.sin(v * 35 + 10 * t) * t
    path[:, :, 2] -= (0.025 + 0.013 * rng.random(side.shape)) * t
    width = 0.00032 * (0.83 + 0.28 * np.sin(t * 3.1)) * (1.0 - 0.91 * t * t)
    wisps = ribbons(path, n, width, rng.uniform(0.14, 0.79, side.shape), keys, "Hair", 1)
    # A shorter, softer row under the lip conceals the coarser inner cards.
    u = rng.uniform(-1, 1, (185, 1))
    z = 1.5991 + rng.normal(0, 0.00116, u.shape) - 0.0059 * u * u
    root, n, keys = head.bind(coords(0.028 * u, 0.101, z), keys=("Chin", "Jaw", "Mouth", "Lips"))
    v = rng.random(u.shape)
    t2 = np.linspace(0, 1, 7)[None, :]
    b = root + n * 0.010 + coords(0.006 * u, 0.004, 0.0)
    c = coords(0.041 * u, 0.132 - 0.023 * u * u + 0.005 * v, 1.581 + 0.004 * v)
    end = coords(0.038 * u, 0.136 - 0.022 * u * u + 0.006 * v, 1.557 + 0.014 * v)
    path = bezier(root - n * 0.00056, b, c, end, t2.size)
    path[:, :, 0] += 0.0013 * np.sin(t2 * 8 + 23 * v) * t2
    path[:, :, 1] += 0.0011 * np.cos(t2 * 11 + 57 * u) * t2
    width = rng.uniform(0.00018, 0.00052, u.shape) * (0.82 + 0.21 * np.sin(4 * t2)) * (1 - 0.98 * t2**2)
    tuft = ribbons(path, unit(coords(u * 0.82, 1.0, 0.04)), width, 0.22 + 0.62 * v, keys, "Hair", 1)
    return join([core, coat(384, False), coat(381, True), wisps, tuft])


def beard_line(u):
    top = 1.598 + 0.029 * ramp(0.15, 0.80, u) + 0.044 * ramp(0.80, 1.0, u)
    top -= 0.010 * bell(u - 0.165, 0.095)
    return top


def beard(head, rng, long):
    """The two jaw styles share a growth line from the chin to the sideburns."""
    side = paired(362 if long else 302)
    u = rng.random(side.shape)
    layer = rng.random(side.shape)
    layer[::3] = rng.uniform(0.91, 1.028, layer[::3].shape)
    angle = 1.294 * u
    outward = coords(side * np.sin(angle), np.cos(angle), 0.0)
    baseline = 1.56 + 0.033 * u + 0.009 * u**6
    top = beard_line(u)
    z = baseline + (top - baseline) * layer - 0.003 + rng.normal(0, 0.0028, side.shape)
    root, normal, keys = head.bind(coords(0.0, 0.0, z), outward, keys=("Chin", "Jaw", "Mouth", "Lips", "Focus"))
    # Project the contour forward at the chin, then taper it into the neck.
    extent = 1.0 - u**1.84
    limit = 0.066 if long else 0.019
    tz = baseline - limit * extent - 0.012 + 0.016 * layer**4 + rng.normal(0, 0.004, side.shape)
    tx = side * ((0.038 if long else 0.060) * np.sin(angle * 1.35) + 0.009 * layer)
    ty = (0.077 + 0.046 * layer) * np.cos(angle)
    tip = coords(tx, ty, tz)
    if long:
        tip[:, :, 0] *= 0.59 + 0.43 * u
        tip[:, :, 1] += 0.017 * extent
        tip[:, :, 2] -= 0.039 * extent
    b = root + outward * (0.005 + (0.025 if long else 0.011) * layer)[:, :, None]
    b[:, :, 2] -= 0.008
    c = coords(
        side * (0.067 * np.sin(1.48 * angle) + 0.014 * layer * u),
        (0.101 + (0.049 if long else 0.029) * layer) * np.cos(angle),
        baseline - 0.005,
    )
    c[:, :, 2] -= (0.025 if long else 0.005) * extent
    count = 11 if long else 7
    path = bezier(root - normal * 0.0023, b, c, tip, count)
    t = np.linspace(0, 1, count)[None, :]
    # Individual waves without a repeated straight fringe.
    phase = angle * 65 + layer * 7
    length = t * (15.0 if long else 8.0)
    w = 0.0032 if long else 0.00156
    path[:, :, 0] += w * np.sin(length + phase) * t + 0.002 * np.sin(t * 6 + layer * 11) * np.sin(2.7 * t)
    path[:, :, 1] += w * np.cos(1.54 * length + phase) * t
    width = rng.uniform(0.0029, 0.0072, side.shape) * (0.16 + 1.05 * np.sin(3 * t)) * (1 - 0.97 * t**4)
    width[::3] *= 0.28
    shade = rng.uniform(0.28, 0.65, side.shape) + layer * 0.22
    locks = ribbons(path, outward, width, shade, keys, "Hair", 9)
    fade = short_roots(head, rng)
    return join([locks, fade])


def short_roots(head, rng):
    # Short fine locks fill the gap between the long beard and the cheek.
    side = paired(223)
    u = rng.uniform(0.12, 1.0, side.shape)
    angle = u * 1.286
    outward = coords(side * np.sin(angle), np.cos(angle), 0.0)
    top = beard_line(u)
    z = top + rng.uniform(-0.016, 0.0052, side.shape)
    root, _n, keys = head.bind(coords(0.0, 0.0, z), outward, keys=("Chin", "Jaw", "Mouth"))
    t = np.linspace(0, 1, 6)[None, :]
    path = root + outward * (0.008 * np.sin(2.94 * t) - 0.0006)[:, :, None]
    path[:, :, 2] -= 0.027 * t
    path[:, :, 0] += 0.003 * side * np.sin(u * 44) * t
    width = rng.uniform(0.00021, 0.00071, side.shape) * (0.31 + 0.82 * np.sin(5.1 * t)) * (1 - 0.96 * t**2)
    return ribbons(path, outward, width, rng.uniform(0.22, 0.69, side.shape), keys, "Hair", 1)
