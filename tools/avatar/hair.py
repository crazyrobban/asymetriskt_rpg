"""Hairlines, swept locks and tied styles that share the same projected scalp."""

import numpy as np
from anatomy import bell, ramp, unit
from groom import bezier, coords, paired, ribbons
from hair_rig import bind, collar
from surface import join, rigid, strips
from wardrobe import lathe


def radial(theta, phi):
    return coords(np.sin(theta) * np.cos(phi), np.cos(theta) * np.cos(phi), np.sin(phi))


def hairline(a):
    # Forehead, temple, short sideburn, ear clearance and the nape.
    return (
        np.interp(
            abs(a),
            [0, 0.39, 0.58, 0.77, 0.87, 0.97, 1.09, 1.21, 1.38, 1.74, 1.94, 2.19, 2.56, np.pi],
            [0.542, 0.584, 0.611, 0.556, 0.326, 0.018, -0.125, 0.158, 0.315, 0.312, 0.095, -0.426, -0.655, -0.686],
        )
        + 0.011 * np.sin(19 * a)
        + 0.005 * np.sin(37 * a + 0.4)
    )


def project(head, directions):
    centre = np.broadcast_to(np.array([0.0, 0.0, 1.68]), directions.shape)
    p, normal, keys = head.bind(centre, directions, ("Female",))
    # Round the female hairline over the forehead, fading back to the
    # original projection by the crown. The cap and every root row use
    # this same angular shift so all of them follow the new contour.
    theta = np.arctan2(directions[..., 0], directions[..., 1])
    phi = np.arcsin(np.clip(directions[..., 2], -1, 1))
    fall = 0.014 * bell(theta, 0.15) + 0.125 * bell(abs(theta) - 0.67, 0.215)
    fall *= ramp(1.28, 0.59, phi) * ramp(0.02, 0.31, phi)
    edge = fall > 0.0004
    if edge.any():
        shifted = radial(theta[edge], phi[edge] - fall[edge])
        roots, _, offset = head.bind(centre[edge], shifted, ("Female",))
        keys["Female"][edge] = roots + offset["Female"] - p[edge]
    return p, unit(0.55 * directions + 0.45 * normal), keys


def foundation(head):
    n, m = 112, 21
    theta = -np.linspace(-np.pi, np.pi, n, endpoint=False)[None, :]
    u = np.linspace(0, 1, m)[:, None]
    phi = (1 - u) * hairline(theta) + u * 1.57075
    p, normal, keys = project(head, radial(theta, phi))
    p += normal * (0.0028 * ramp(0, 0.265, u) - 0.00084)[:, :, None]
    return rigid(p.reshape(-1, 3), strips(1, m, n, True), "Roots", keys={"Female": keys["Female"].reshape(-1, 3)})


def comb(head, rng, tied=False):
    count = 604 if tied else 665
    theta = np.linspace(-np.pi, np.pi, count, endpoint=False)[:, None]
    start = hairline(theta)
    v = rng.random(theta.shape)
    v[::2] = rng.uniform(-0.067, 0.057, v[::2].shape)
    phi = start + (1.56 - start) * np.sign(v) * abs(v) ** 1.39
    roots = radial(theta, phi)
    end = unit(coords(0.015 if tied else 0.35, -1.0, 0.70 if tied else 0.41))
    length = 1.0 if tied else rng.uniform(0.28, 0.569, theta.shape)
    # Give the first few millimetres more segments. The first strip should
    # already be visible as it emerges through the root cap.
    t = np.linspace(0, 1, 16 if tied else 8)[None, :] ** (1.36 if tied else 1.08)
    fraction = (length * t)[:, :, None]
    # Follow the scalp at near-constant angular speed. Linear interpolation
    # would skip the crown on strips starting opposite the ponytail.
    angle = np.arccos(np.clip(roots @ end, -1.0, 1.0))[:, :, None]
    direction = unit(roots * np.sin(angle * (1 - fraction)) + end * np.sin(angle * fraction))
    if not tied:
        # Keep the rows on the back of the head flowing down into the nape.
        fall = ramp(1.43, 2.61, abs(theta)) * ramp(1.49, 0.56, phi)
        back = radial(theta + 0.19 * t, phi - 0.61 * t * ramp(start - 0.02, start + 0.5, phi) + 0.016 * t)
        direction = unit(direction + (back - direction) * fall[:, :, None])
    flow = unit(np.cross(direction, np.gradient(direction, axis=1)))
    wave = 0.021 * np.sin(7.0 * t + 14.0 * theta) + 0.0075 * np.sin(12.0 * t + 27.0 * theta)
    if tied:
        wave += 0.041 * np.sin(10.2 * t + 8.1 * theta)
    direction = unit(direction + flow * (wave * np.sin(2.86 * t))[:, :, None])
    # Keep sideburns away from the top of the ears when combing back.
    a = np.arctan2(direction[:, :, 0], direction[:, :, 1])
    phi = np.arcsin(np.clip(direction[:, :, 2], -1, 1))
    clearance = 0.189 - 0.98 * ramp(0.168, 0.378, abs(abs(a) - 1.51))
    direction = radial(a, np.maximum(phi, clearance))
    p, normal, keys = project(head, direction)
    # A shorter edge around the ears, with overlapping locks up to the crown.
    top = ramp(0.12, 0.91, direction[:, :, 2])
    volume = rng.uniform(0.0044, 0.0106, theta.shape) * (0.34 + top * 0.66)
    lift = (0.0027 + volume) * (0.87 + 0.52 * np.sin(t * np.pi))
    lift -= 0.0026 * ramp(0.72, 1.0, t)
    if tied:
        # Sweep the front up in soft overlapping sections before the
        # hair gathers at the back. Retain the short edge above each ear.
        height = top * (0.005 + 0.0025 * np.sin(20 * theta + 4 * t))
        height += 0.0048 * bell(abs(a) - 1.2, 0.48) * ramp(0.23, 0.45, phi)
        lift += height * (1.0 - ramp(0.58, 0.92, t))
    else:
        lift += 0.007 * top * np.sin(t * 2.33)
    # Let the first row grow through the scalp. A visibly flat strip at a
    # temple or above the ear otherwise makes a very angular hairline.
    start = ramp(-0.04, 0.18, v)
    lift *= ramp(-0.017, 0.122 if tied else 0.222, t + start * 0.115)
    lift -= (0.00092 if tied else 0.002) * ramp(0.102, 0.0, t)
    p += normal * lift[:, :, None]
    if tied:
        # Fan the drawn-back locks away from the centre of the forehead.
        fan = np.sin(6.7 * t) * ramp(0.52, 0.24, t) * ramp(1.34, 0.75, phi[:, :1])
        fan *= ramp(1.19, 0.48, abs(theta))
        sweep = 0.008 * np.tanh(6 * theta) + 0.0016 * np.sin(19 * theta + 6 * t)
        keys["Female"] += coords(fan * sweep, -0.35 * fan * abs(sweep), 0.002 * fan)
        # Smooth the silhouette where the forehead curves up into the crown.
        crest = ramp(1.735, 1.80, p[:, :, 2]) * ramp(-0.02, 0.073, p[:, :, 1])
        narrow = ramp(0.026, 0.082, abs(p[:, :, 0]))
        keys["Female"] -= normal * ((0.006 * narrow + 0.42 * (volume - 0.007)) * crest)[:, :, None]
    start_width = 0.36 if tied else 0.32
    width = rng.uniform(0.0075, 0.0153, theta.shape) * (start_width + 0.89 * np.sin(t * 2.87)) * (1 - 0.96 * t**4)
    locks = ribbons(p, normal, width, rng.uniform(0.29, 0.83, theta.shape), keys, fibers=9)
    # Let loose hairs arch away from the top layer before rejoining it.
    select = np.arange(2, count, 3)
    r = np.random.default_rng(974)
    phase = r.uniform(0.0, 6.28, (len(select), 1))
    arch = (0.0026 + 0.0035 * r.random(phase.shape)) * np.sin(t * 2.9)
    if tied:
        arch += 0.0048 * np.sin(t * 3.1 + 0.3) * np.sin(8 * t + phase) ** 2
    drift = 0.0026 * np.sin(t * 9 + phase) + 0.0018 * np.cos(17 * t + theta[select] * 3)
    path = p[select] + normal[select] * arch[:, :, None] + flow[select] * drift[:, :, None]
    female = keys["Female"][select]
    female -= normal[select] * (0.00175 * ramp(0.18, 0, t) * bell(theta[select], 0.53))[:, :, None]
    strands = ribbons(
        path,
        normal[select],
        (0.0004 + 0.00013 * np.sin(phase)) * (1.0 - 0.94 * t * t),
        r.uniform(0.4, 0.99, phase.shape),
        {"Female": female},
        fibers=1,
    )
    fringe = join([flyaways(head, rng, tied), strands])
    if tied:
        return join([locks, fringe, temples(head, rng)])
    # Short layered rows fall from the crown towards the nape.
    a = rng.uniform(1.63, 4.64, (217, 1))
    u = rng.random(a.shape)
    b = hairline(np.where(a > np.pi, a - 2 * np.pi, a))
    t = np.linspace(0, 1, 9)[None, :]
    direction = radial(a + 0.077 * t, (1.36 - b) * (0.22 + 0.78 * u) * (1 - 0.97 * t) + b)
    path, normal, keys = project(head, direction)
    path += normal * ((0.004 + 0.005 * u + 0.006 * np.sin(t * np.pi)) * ramp(0.0, 0.22, t))[:, :, None]
    return join(
        [
            locks,
            fringe,
            ribbons(path, normal, 0.012 * (1 - 0.98 * t**3), rng.uniform(0.34, 0.82, a.shape), keys, fibers=8),
        ]
    )


def flyaways(head, rng, tied):
    """Short tapered tufts between the projected comb and the forehead."""
    theta = rng.uniform(-1.39, 1.39, (352, 1))
    phi = hairline(theta) + rng.normal(-0.007, 0.019, theta.shape)
    t = np.linspace(0, 1, 7)[None, :]
    tilt = np.sign(theta) * ramp(0.32, 1.08, abs(theta))
    arc = theta + t * (0.25 * tilt + rng.uniform(-0.11, 0.16, theta.shape))
    up = t * (0.36 - 0.16 * abs(tilt) + rng.random(theta.shape) * 0.16)
    direction = radial(arc, np.maximum(phi + up, 0.21 - 1.6 * ramp(0.14, 0.41, abs(abs(arc) - 1.51))))
    path, normal, keys = project(head, direction)
    volume = rng.uniform(0.0028, 0.0095, theta.shape) * (0.87 - 0.38 * abs(tilt))
    lift = volume * np.sin(2.09 * t) - 0.00027
    if not tied:
        lift += 0.003 * t
    growth = 0.0026 * bell(theta, 0.58) * ramp(0.45, 0, t)
    keys["Female"] -= normal * growth[:, :, None]
    path += normal * lift[:, :, None]
    width = rng.uniform(0.00017, 0.00072, theta.shape) * (0.29 + 0.78 * np.sin(3 * t)) * (1 - 0.92 * t**3)
    return ribbons(path, normal, width, rng.uniform(0.22, 0.75, theta.shape), keys, fibers=1)


def sweep(rng):
    # Long front locks lift off a side part, then fold back across the crown.
    u = rng.uniform(0.0, 1.0, (156, 1))
    v = rng.random(u.shape)
    x = 0.066 - 0.122 * u
    root = coords(x, 0.066 - 0.009 * (x / 0.06) ** 2, 1.732 + 0.028 * v)
    lift = 0.031 * bell(x, 0.057) * (0.45 + 0.55 * v)
    b = coords(x + 0.047, 0.154 - 0.045 * (x / 0.06) ** 2, 1.748 + lift)
    c = coords(x - 0.045, 0.113, 1.84 + lift)
    end = coords(-0.015 + 0.078 * (0.5 - u), -0.042 - 0.018 * v, 1.791 + 0.01 * v)
    path = bezier(root, b, c, end, 14)
    t = np.linspace(0, 1, 14)[None, :]
    path[:, :, 0] += 0.005 * np.sin(t * 9 + v * 11)
    normal = unit(path - (0.0, 0.0, 1.695))
    width = (0.009 + 0.008 * v) * (0.34 + 0.99 * np.sin(t * 3)) * (1 - t**4 * 0.99)
    locks = ribbons(path, normal, width, rng.uniform(0.35, 0.82, u.shape), fibers=9)
    path += normal * ((0.0065 + 0.003 * np.sin(9 * u)) * np.sin(np.pi * t))[:, :, None]
    return join([locks, ribbons(path, normal, 0.00042 * (1 - t**3), 0.48 + 0.38 * v, fibers=1)])


def temples(head, rng):
    """Finer swept strands at the leading edge of a tied hairstyle."""
    side = paired(94)
    a = side * rng.uniform(0, 1.26, side.shape)
    t = np.linspace(0, 1, 13)[None, :]
    u = rng.random(side.shape)
    temple = ramp(0.61, 1.09, abs(a))
    angle = a + side * t * (0.17 + 0.29 * temple + 0.15 * u)
    angle += 0.036 * np.sin(7 * t + u * 6) * t
    start = hairline(a) - 0.071 * bell(a, 0.23) - 0.034 * temple
    rise = start + rng.normal(0.0, 0.024, side.shape) + t * (0.62 - 0.23 * temple)
    path, normal, keys = project(head, radial(angle, rise))
    volume = 0.006 + 0.012 * u
    height = volume * (1.0 - 0.54 * temple) * np.sin(2.42 * t) - 0.00072
    path += normal * height[:, :, None]
    width = rng.uniform(0.0006, 0.0026, side.shape) * (0.21 + np.sin(t * 3.08))
    width[1::3] *= 0.24
    # Let the first few millimetres emerge more gradually over the forehead.
    shade = rng.uniform(0.38, 0.92, side.shape)
    locks = ribbons(path, normal, width, shade, keys, fibers=5)
    lift = (0.0042 * bell(a, 0.28) + 0.00046) * ramp(0.32, 0, t)
    target = path + keys["Female"] - normal * lift[:, :, None]
    target[:, :, 2] += 0.0034 * bell(a, 0.25) * ramp(0.4, 0, t)
    locks.keys["Female"] = ribbons(target, normal, 0.48 * width, shade).p - locks.p
    return locks


def fringe(rng):
    side = paired(43)
    u = rng.random(side.shape)
    v = rng.random(side.shape)
    root = coords(side * 0.043, 0.065, 1.753 + 0.014 * v)
    b = coords(side * (0.078 + 0.012 * v), 0.109 - 0.037 * v, 1.74)
    c = coords(side * (0.065 + 0.024 * v), 0.043, 1.619 - 0.016 * u)
    tip = coords(side * (0.067 + 0.021 * v), 0.077 - 0.035 * v, 1.614 - 0.052 * u)
    path = bezier(root, b, c, tip, 21)
    t = np.linspace(0, 1, 21)[None, :]
    path[:, :, 0] += 0.009 * side * np.sin(t * 11 + 3.8 * v + side * 0.6) * t
    path[:, :, 1] += 0.012 * np.cos(t * 11 + 3 * u) * t
    path[:, :, 0] += side * 0.004 * np.sin(t * 18 + 5.1 * u) * t
    normal = unit(coords(side, 0.69, 0.2 - t))
    width = np.where(v < 0.31, 0.0026, 0.00054) * (1 - t**1.25 * 0.98)
    shade = 0.39 + 0.4 * u
    locks = ribbons(path, normal, width, shade, fibers=5)

    # Curve short wisps toward the ear and let a few fine locks fall
    # alongside the cheek. Keep the rig and existing collar adjustment.
    root = coords(side * (0.042 + 0.012 * v), 0.063, 1.745 + 0.014 * v)
    b = coords(side * (0.071 + 0.011 * v), 0.096 - 0.021 * v, 1.745 - 0.015 * u)
    c = coords(side * (0.071 + 0.008 * u), 0.039 + 0.019 * u, 1.668 - 0.046 * u)
    tip = coords(side * (0.064 + 0.019 * v), 0.060 - 0.011 * v, 1.656 - 0.108 * u**1.5)
    fringe = bezier(root, b, c, tip, t.size)
    phase = 0.41 * side + 2.4 * v
    fringe[:, :, 0] += side * t * (0.012 * np.sin(10.8 * t + phase) + 0.003 * np.sin(17 * t + 4.4 * u))
    fringe[:, :, 1] += 0.015 * np.cos(t * 9.7 + 4.3 * u) * t
    fine = (0.00033 + 0.00048 * v) * (1 - 0.96 * t**1.5)
    fine[::4] *= 1.94
    locks.keys["Female"] = ribbons(fringe, normal, fine, shade).p - locks.p
    return collar(locks)


def bob(rng):
    """Side part with overlapping waves, an uneven hem and finer face framing locks."""
    t = np.linspace(0, 1, 21)[None, :]

    def grow(count, fine):
        side = paired(count)
        u = (np.repeat(np.arange(count), 2)[:, None] + rng.random(side.shape)) / count
        layer = rng.random(side.shape)
        if fine:
            layer = 0.88 + 0.35 * layer
        # The part starts inside the crown, then opens over the forehead.
        a = 0.695 + 2.533 * u + 0.036 * np.sin(20.0 * u) + 0.075 * side * (1.0 - u)
        part = coords(0.018 - 0.028 * u, 0.091 - 0.163 * u, 1.761 + 0.041 * np.sin(np.pi * u))
        x = side * np.sin(a)
        y = np.cos(a)
        arc = np.sin(u * np.pi)
        curl = np.sin(29 * u + 1.7 * side)
        sweep = np.sin(17 * u + 0.89 * side)
        high = 1.78 + 0.015 * layer + 0.017 * arc - 0.014 * u**4
        shoulder = coords(0.062 * x + 0.005, 0.099 * y, high)
        temple = coords(
            (0.090 + 0.016 * layer) * x, (0.110 + 0.008 * layer) * y, 1.747 + 0.006 * sweep - 0.017 * u**3
        )
        cheek = coords((0.092 + 0.018 * layer) * x, (0.113 + 0.01 * layer) * y - 0.003, 1.686 + 0.014 * curl)
        base = coords((0.096 + 0.020 * layer) * x, (0.113 + 0.011 * layer) * y - 0.006, 1.612 + 0.014 * sweep)
        hem = 1.516 + 0.049 * u + 0.032 * layer + 0.009 * curl + rng.normal(0.0, 0.0054, side.shape)
        tip = coords((0.082 + 0.023 * layer) * x, (0.095 + 0.014 * layer) * y - 0.008, hem)
        # Interpolate through each landmark. A shared phase keeps the locks
        # moving together, with loose ends turned in under the cheekbones.
        controls = [part - coords(0.0, 0.0, 0.045), part, shoulder, temple, cheek, base, tip, tip]
        groups = []
        for i in range(5):
            p, q, r, s = controls[i : i + 4]
            v = np.linspace(0, 1, 5)[: 5 if i == 4 else 4][None, :, None]
            groups.append(q + 0.5 * v * ((r - p) + v * (2 * p - 5 * q + 4 * r - s + v * (3 * (q - r) + s - p))))
        path = np.concatenate(groups, 1)
        travel = ramp(0.12, 0.68, t)
        wave = 0.009 * np.sin(13.2 * t + 0.67 * side + 1.6 * sweep + 0.47 * layer)
        wave += 0.005 * np.sin(t * 21 + 0.8 * curl + 9 * u)
        ripple = 0.0096 * np.sin(12 * t + 2.1 * sweep + 0.72 * layer)
        ripple += 0.0048 * np.cos(14 * t + curl + 4.23 * u)
        path[:, :, 0] += travel * (wave * x + ripple * y * side)
        path[:, :, 1] += travel * (wave * y - ripple * x * side)
        normal = unit(coords(x, y, 2.1 * ramp(0.49, 0, t) - 0.42 * ramp(0.72, 1.0, t)))
        width = rng.uniform(0.008, 0.017, side.shape) if not fine else rng.uniform(0.00027, 0.00079, side.shape)
        width = width * (0.54 + 0.79 * np.sin(t * 2.85)) * (1 - 0.96 * t**4)
        shade = 0.31 + 0.36 * layer + rng.uniform(-0.09, 0.1, side.shape)
        return ribbons(path, normal, width, shade, fibers=1 if fine else 11)

    locks = grow(170, False)
    loose = grow(56, True)
    # A shorter section turns outward over the brow, framing the face.
    side = paired(46)
    u = rng.random(side.shape)
    v = rng.random(side.shape)
    root = coords(0.017 + side * 0.003 * u, 0.066, 1.762)
    b = coords(0.015 + side * 0.023, 0.133 + 0.009 * v, 1.841 + 0.019 * u)
    c = coords(side * (0.088 + 0.021 * u), 0.083 - 0.011 * v, 1.694 + 0.031 * v)
    tip = coords(side * (0.078 + 0.015 * v), 0.031 + 0.024 * u, 1.672 - 0.095 * u)
    path = bezier(root, b, c, tip, t.size)
    path[:, :, 0] += side * 0.007 * np.sin(13 * t + 1.4 * u) * t
    path[:, :, 1] += 0.011 * np.sin(t * 10 + u * 2 + v) * t
    normal = unit(coords(side * np.sin(t * 1.6), 0.84 * np.sin(t * 3), np.cos(t * 2)))
    bangs = ribbons(path, normal, 0.009 * (1 - 0.98 * t**3), 0.31 + 0.49 * v, fibers=8)
    return join([locks, loose, bangs])


def bun(rng):
    core = lathe(
        "Head",
        [
            (1.736, 0.001, 0.001, 0, -0.099),
            (1.755, 0.040, 0.035, 0, -0.103),
            (1.809, 0.054, 0.044, 0, -0.104),
            (1.841, 0.039, 0.037, 0, -0.097),
            (1.85, 0.001, 0.001, 0, -0.092),
        ],
        "Roots",
    )
    start = rng.uniform(-np.pi, np.pi, (188, 1))
    v = rng.random(start.shape)
    t = np.linspace(0, 1, 15)[None, :]
    angle = t * (5.14 + v) + start
    radius = (0.057 + 0.017 * v) * np.sin(0.12 + 2.93 * t) ** 0.55
    path = coords(radius * np.sin(angle), -0.103 + radius * np.cos(angle), 1.726 + 0.129 * t + 0.009 * v)
    normal = unit(path - (0.0, -0.103, 1.793))
    locks = ribbons(path, normal, 0.014 * (1 - 0.87 * t**4), 0.33 + 0.52 * v, fibers=8)
    return join([core, locks])


def ponytail(rng):
    # Gather the hair into a narrow leather cuff at the occiput. The tie
    # follows the axis of the tail, leaving the first arch visible behind it.
    def tilt(p, u, v):
        y, z = p[:, 1:].T.copy()
        p[:, 1] = -0.098 + 0.348 * y - 0.938 * z
        p[:, 2] = 1.745 + 0.938 * y + 0.348 * z

    tie = lathe(
        "Head",
        [
            (-0.024, 0.012, 0.012),
            (-0.017, 0.034, 0.031),
            (-0.008, 0.031, 0.028),
            (-0.006, 0.032, 0.029),
            (-0.004, 0.032, 0.029),
            (-0.003, 0.030, 0.027),
            (0.008, 0.029, 0.026),
            (0.009, 0.030, 0.027),
            (0.011, 0.03, 0.027),
            (0.012, 0.027, 0.024),
            (0.012, 0.013, 0.013),
        ],
        ["Leather", "Leather", "Seams", "Trim", "Seams", "Leather", "Seams", "Trim", "Seams", "Leather"],
        warp=tilt,
    )
    a = rng.uniform(-np.pi, np.pi, (197, 1))
    v = rng.random(a.shape)
    t = np.linspace(0, 1, 32)[None, :]
    b = coords(0.004, -0.206, 1.831)
    c = coords(-0.02, -0.198, 1.554 + 0.017 * np.sin(6.0 * a))
    end = coords(0.012, -0.165, 1.371 + 0.072 * v)
    path = bezier(coords(0, -0.094, 1.745), b, c, end, t.size)
    twist = a + 0.87 * t + 0.2 * np.sin(t * 8 + 0.43 * a)
    across = unit(np.gradient(path, axis=1))
    normal = coords(np.sin(twist), -across[:, :, 2] * np.cos(twist), across[:, :, 1] * np.cos(twist))
    fan = ramp(0.066, 0.36, t)
    radius = (0.007 + 0.015 * v) * (1.0 + fan * 1.25) * (1 - 0.84 * t**5)
    path += normal * radius[:, :, None]
    path[:, :, 0] += (0.009 * np.sin(17 * t + 4 * a) + 0.006 * np.sin(16 * t)) * fan
    path[:, :, 1] += (0.013 * np.sin(15 * t + 7 * a) + 0.013 * np.cos(16 * t)) * fan
    width = (0.005 + 0.004 * v) * (1 - 0.97 * t**4)
    width[1::4] *= 0.09
    locks = ribbons(path, unit(normal), width, 0.29 + 0.49 * v, fibers=8)
    return join([locks, tie])


def styles(head, rng):
    return {
        "Tucked": foundation(head),
        "Crop": comb(head, rng),
        "Sweep": sweep(np.random.default_rng(864)),
        "Bob": bind(collar(bob(np.random.default_rng(429))), "Bob"),
        "Tied": comb(head, np.random.default_rng(45), True),
        "Fringe": bind(fringe(np.random.default_rng(123)), "Curl"),
        "Bun": bun(np.random.default_rng(162)),
        "Ponytail": bind(ponytail(np.random.default_rng(654)), "Back"),
    }
