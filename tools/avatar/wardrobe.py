"""Fitted skin replacements and accessories. All cuts share the body edge loops."""

import numpy as np
from anatomy import bell, ramp
from body import fold_mask, relax
from surface import Surface, Topology, join, normals, rigid, strips


def garment(part, name):
    """Keep the original weights and morphs on every boundary, even at full extension."""
    topo = Topology(part.f, len(part.p))
    inside = (topo.degree == topo.valence).astype(float)
    for _ in range(3):
        inside *= topo.smooth(inside) ** 0.42
    inside = inside[:, 0]
    p = part.p
    x, y, z = part.rest.T
    normal = part.normal
    if name == "Shirt":
        sleeve = ramp(0.155, 0.218, abs(x))
        ease = 0.009 + 0.004 * bell(z - 1.10, 0.12)
        ease += 0.004 * bell(z - 1.067 + 0.007 * np.cos(38 * x), 0.009)
        ease += 0.004 * bell(z - 1.127 - 0.1 * y + 0.024 * np.sin(29 * x), 0.008)
        ease += 0.003 * bell(z - 0.989 - 0.14 * x, 0.022) * sleeve
    elif name == "Pants":
        ease = 0.011 + 0.004 * bell(z - 0.24 + 0.02 * np.sin(29 * x), 0.018)
        ease += 0.004 * bell(z - 0.453 + 0.019 * np.cos(31 * x), 0.022)
        # Cloth flattens at the front of the hip and back of the knee.
        ease *= 1 - 0.8 * ramp(0.01, 0.056, y) * bell(z - 0.892, 0.091)
        ease *= 1 - 0.62 * ramp(-0.006, -0.049, y) * bell(z - 0.49, 0.066)
        # Reduce the allowance at the inseam so the legs can pass each other.
        ease *= 0.18 + 0.82 * ramp(0.010, 0.048, abs(x))
    else:
        ease = 0.0018 + 0.003 * ramp(0.835, 0.893, z)
    # Bridge the navel and spine with fabric and keep
    # clearance in narrow folds where outward offsets would cross.
    if name == "Shirt":
        centre = bell(z - 1.07, 0.037) * bell(x, 0.023) * ramp(0.06, 0.1, y)
        centre += bell(z - 1.21, 0.17) * bell(x, 0.031) * ramp(-0.02, -0.07, y)
        normal = normal + ((0, 1, 0) * np.sign(y[:, None]) - normal) * np.minimum(1, 2 * centre[:, None])
    inside *= 1 - fold_mask(part.rest)
    p = relax(topo, p, inside, 5, 0.25) + normal * (ease * inside)[:, None]
    return Surface(
        p, part.f, "Linen", part.weights, part.keys, part.uv, part.rest, part.colors, normals(p, part.f)
    )


def lathe(bone, rows, slots, count=36, warp=None, shape=None):
    """Sections are (height, half width, half depth[, centre X, centre Y])."""
    a = 2 * np.pi * np.arange(count) / count
    u, v = np.cos(a), np.sin(a)
    points = []
    for row in rows:
        z, rx, ry, x, y = (*row, 0, 0)[:5]
        points.append(np.stack((x + rx * u, y + ry * v, z + 0 * u), 1))
    p = np.concatenate(points)
    f = strips(1, len(rows), count, True)
    mat = np.repeat(slots, count) if not isinstance(slots, str) else slots
    u = np.tile(u, len(rows))
    v = np.tile(v, len(rows))
    if warp:
        warp(p, u, v)
    keys = shape(p, u, v) if shape else {}
    return rigid(p, f, mat, bone, keys=keys)


def hat():
    def brim(p, u, v):
        p[:, 2] += 0.023 * u * u * bell(p[:, 2] - 1.736, 0.023)

    return lathe(
        "Head",
        [
            (1.714, 0.01, 0.01),
            (1.714, 0.118, 0.125),
            (1.729, 0.190, 0.205),
            (1.736, 0.192, 0.207),
            (1.743, 0.122, 0.129),
            (1.753, 0.115, 0.126),
            (1.779, 0.113, 0.126),
            (1.785, 0.112, 0.125),
            (1.859, 0.098, 0.103, -0.012, -0.01),
            (1.872, 0.068, 0.084, -0.016, -0.009),
            (1.875, 0, 0, -0.016, -0.009),
        ],
        ["Oak", "Oak", "Seams", "Oak", "Leather", "Leather", "Seams", "Oak", "Oak", "Oak"],
        48,
        brim,
    )


def cape():
    """A fitted shoulder yoke over the pinned top row of player/cloak.gd."""
    # The shoulder is almost flat near the neck. Use rounded rectangular
    # sections there, with the hem lower in front and under the arm openings.
    # (height, half width, depth in front, depth behind, side lift)
    sections = [
        (1.365, 0.288, 0.185, 0.19, 0.053),
        (1.365, 0.295, 0.19, 0.195, 0.053),
        (1.372, 0.294, 0.189, 0.194, 0.054),
        (1.381, 0.293, 0.187, 0.192, 0.054),
        (1.385, 0.292, 0.186, 0.19, 0.054),
        (1.411, 0.286, 0.17, 0.18, 0.046),
        (1.437, 0.279, 0.152, 0.157, 0.043),
        (1.471, 0.26, 0.129, 0.142, 0.034),
        (1.503, 0.229, 0.103, 0.125, 0.024),
        (1.524, 0.175, 0.085, 0.111, 0.018),
        (1.538, 0.106, 0.076, 0.105, 0.011),
        (1.541, 0.102, 0.077, 0.105, 0.012),
        (1.552, 0.094, 0.074, 0.1, 0.011),
        (1.556, 0.09, 0.071, 0.096, 0.01),
        (1.554, 0.076, 0.059, 0.081, 0.01),
        (1.51, 0.063, 0.045, 0.07, 0.01),
    ]
    n = 72
    a = 2 * np.pi * np.arange(n) / n
    u, v = np.cos(a), np.sin(a)
    hem = ramp(0.43, 0.97, abs(u))
    front = ramp(0.05, 0.87, v)
    rings = []
    changes = {key: [] for key in ("Fit", "Fat", "Female", "Soft", "Breast_Size")}

    def offset(dx, dy, dz=0.0):
        return np.stack((dx * u, dy * v, dz + 0.0 * u), 1)

    for z, rx, fy, by, lift in sections:
        side = ramp(1.37, 1.486, z) * ramp(1.545, 1.487, z)
        depth = np.where(v > 0, fy, by)
        # Keep a softly squared shoulder and a circular collar.
        w = ramp(0.114, 0.27, rx)
        power = 1.0 - 0.24 * w
        x = rx * np.sign(u) * np.abs(u) ** power
        y = depth * np.sign(v) * np.abs(v) ** power
        fold = (0.003 * np.cos(14 * a) + 0.0018 * np.cos(25 * a + 0.4)) * w * ramp(1.48, 1.36, z)
        rings.append(np.stack((x + u * fold, y + v * fold, z + lift * hem + 0.014 * (1 - front) * w), 1))
        changes["Fit"].append(offset(0.034 * w + 0.012 * side, 0.026 * w + 0.005 * side, 0.008 * side))
        changes["Fat"].append(offset(0.04 * w + 0.004 * side, 0.017 * w, 0.006 * side))
        changes["Soft"].append(offset(-0.019 * w, -0.016 * w, -0.005 * side))
        changes["Female"].append(offset(-0.019 * w - 0.014 * side, -0.012 * front * w, -0.017 * hem * w))
        changes["Breast_Size"].append(offset(0.0, 0.019 * front * w * ramp(1.487, 1.38, z)))
    mat = (
        ["Leather", "Seams", "Leather", "Seams"]
        + ["Wool"] * 6
        + ["Seams", "Leather", "Seams", "Leather", "Leather"]
    )
    mantle = rigid(
        np.concatenate(rings),
        strips(1, len(sections), n, True),
        np.repeat(mat, n),
        "Torso",
        keys={k: np.concatenate(v) for k, v in changes.items()},
    )

    # Lift the arm openings with the humerus. Leave the collar and clasp
    # fixed, and the back below the pinned seam of the simulated cloth.
    x, y, z = mantle.p.T
    radial = y + 0.022
    height = z - 1.433

    def roll(angle, opening):
        t = angle * opening
        dy = radial * (np.cos(t) - 1) - height * np.sin(t)
        dz = height * (np.cos(t) - 1) + radial * np.sin(t)
        return np.stack((-0.013 * x * angle * opening, dy, dz), 1)

    for sign, side in ((-1, "Left"), (1, "Right")):
        # Wrap the hem around the shoulder. Feather into the fixed back panel.
        opening = ramp(0.024, 0.20, x * sign) * ramp(-0.10, 0.081, y) * ramp(1.562, 1.445, z)
        raised = roll(1.01, opening)
        mantle.keys["Lift_" + side] = raised
        mantle.keys["Overhead_" + side] = roll(1.52, opening) - raised

    # A bronze pin follows the slope of the cloth in front of the sternum.
    pin = lathe(
        "Torso",
        [
            (-0.016, 0.005, 0.005),
            (-0.009, 0.031, 0.031),
            (0.001, 0.033, 0.033),
            (0.006, 0.032, 0.032),
            (0.007, 0.027, 0.027),
            (0.006, 0.026, 0.026),
            (0.009, 0.017, 0.017),
            (0.016, 0.01, 0.01),
            (0.018, 0.001, 0.001),
        ],
        ["Leather", "Leather", "Seams", "Trim", "Leather", "Oak", "Seams", "Trim"],
        32,
    )
    pin.p = pin.p @ np.array([[1, 0, 0], [0, 0.54, -0.84], [0, 0.84, 0.54]]) + (0, 0.162, 1.43)
    depths = {"Fit": 0.027, "Fat": 0.017, "Female": -0.012, "Soft": -0.016, "Breast_Size": 0.012}
    pin.keys = {k: np.tile((0, d, 0), (len(pin.p), 1)) for k, d in depths.items()}
    return join([mantle, pin])


def boot(sign, side):
    # A continuous rounded toe, a stacked sole and a cuff overlapping the shin.
    def profile(p, u, v):
        bottom = ramp(0.112, 0.051, p[:, 2])
        p[:, 0] += 0.112 * sign + 0.008 * u * (v + 0.23) * bottom
        p[:, 1] += 0.021 * v * (1 - abs(v)) * bottom

    def shape(p, u, v):
        h = p[:, 2]
        low = ramp(0.141, 0.087, h)
        return {
            "Female": np.stack((-0.005 * u, -0.026 * low * ramp(-0.04, 0.205, p[:, 1]), 0.009 * (1 - low)), 1),
            "Fit": np.stack((0.004 * u, 0.004 * v * (1 - low), 0.0 * h), 1),
            "Fat": np.stack((0.004 * u, 0.003 * v, 0.0 * h), 1),
        }

    shoe = lathe(
        side + "Foot",
        [
            (0.002, 0.0001, 0.001, 0, 0.068),
            (0.002, 0.059, 0.139, 0, 0.068),
            (0.012, 0.061, 0.142, 0, 0.068),
            (0.019, 0.061, 0.142, 0, 0.068),
            (0.023, 0.062, 0.141, 0, 0.068),
            (0.028, 0.06, 0.139, 0, 0.068),
            (0.051, 0.059, 0.135, 0, 0.068),
            (0.068, 0.054, 0.121, 0, 0.06),
            (0.085, 0.05, 0.101, 0, 0.038),
            (0.105, 0.048, 0.077, 0, 0.009),
            (0.122, 0.048, 0.064, 0, -0.002),
            (0.143, 0.049, 0.062, 0, -0.009),
            (0.157, 0.052, 0.064, 0, -0.01),
            (0.163, 0.052, 0.064, 0, -0.01),
            (0.175, 0.05, 0.063, 0, -0.01),
            (0.18, 0.049, 0.062, 0, -0.01),
            (0.184, 0.016, 0.018, 0, -0.01),
        ],
        ["Sole"] * 3 + ["Oak", "Sole"] + ["Leather"] * 6 + ["Oak", "Seams", "Oak", "Oak", "Leather"],
        32,
        profile,
        shape,
    )
    shin = ramp(0.065, 0.14, shoe.p[:, 2])
    # Flex the leather over the ball of the foot as the heel comes up.
    toes = ramp(0.101, 0.165, shoe.p[:, 1]) * (1 - shin)
    shoe.weights = {side + "Foot": 1 - shin - toes, side + "Shin": shin, side + "Toes": toes}
    return shoe


def seams(surface):
    """Match both directions of every cut, with all possible morph and rig inputs."""
    f = surface.f
    edges = np.stack((f.ravel(), np.roll(f, -1, 1).ravel()), 1)
    _, first, counts = np.unique(np.sort(edges, 1), axis=0, return_index=True, return_counts=True)
    boundary = edges[first[counts == 1]]

    def state(i):
        # A bone or morph may be absent from an entire region if its weight is zero.
        bones = tuple(sorted((k, round(w[i] * 1024)) for k, w in surface.weights.items() if round(w[i] * 1024)))
        deltas = tuple(sorted((k, tuple(d[i])) for k, d in surface.keys.items() if d[i].any()))
        return tuple(surface.p[i]), bones, deltas

    points = {i: state(i) for i in np.unique(boundary)}
    return {(points[i], points[j]) for i, j in boundary}


def validate_seams(body, outfit):
    cuts = {name: seams(s) for name, s in body.items()}
    all_edges = set.union(*cuts.values())
    if not all((b, a) in all_edges for a, b in all_edges):
        raise ValueError("Body sections disagree along a cut")
    for skin, cloth in (("Body", "Shirt"), ("Hands", "Gloves"), ("Legs", "Pants")):
        if seams(outfit[cloth]) != cuts[skin]:
            raise ValueError(f"{cloth} does not meet the skin on every shape")


def clothes(parts):
    fitted = {
        name: garment(parts[slot], name)
        for name, slot in (("Shirt", "Body"), ("Gloves", "Hands"), ("Pants", "Legs"))
    }
    return dict(fitted, Hat=hat(), Cape=cape(), Shoes=join([boot(-1, "Left"), boot(1, "Right")]))
