"""Proportions, controlled volume and garment cuts on the shared topology."""

import numpy as np
from anatomy import bell, data, fit_form, quads, ramp, relax_wrist, skin_weights, uv
from muscle import arm_shapes, build_volume, definition, hinge_weights, knee_shapes, landmarks
from panels import smooth_panel
from surface import Surface, Topology, normals


def relax(topo, p, mask, steps, strength):
    out = p.copy()
    for _ in range(steps):
        out += (topo.smooth(out) - out) * (mask * strength)[:, None]
    return out


def physique(gender, p, hand, rest):
    """Accent the muscle bellies without changing the combat bone lengths."""
    female = gender == "female"
    raw = data[gender]
    muscle = data[gender + "_fit"] + 0.35 * data["arms"] + 0.33 * data["dorsi"] + 0.60 * data["tone"]
    if not female:
        muscle += 0.34 * data["pectoral"]
    fit = fit_form(gender, raw + muscle) - p
    fat = fit_form(gender, raw + data[gender + "_fat"]) - p
    x, y, z = rest.T
    sign = np.sign(x)
    front = ramp(0.01, 0.10, y)
    back = ramp(0.0, -0.064, y)
    waist = bell(z - 1.10, 0.161)
    torso = ramp(0.215, 0.148, abs(x))
    # Keep a much wider waist available at maximum body fat, including on a lean class.
    fat[:, 0] += 0.046 * waist * sign * ramp(0.04, 0.16, abs(x)) * torso
    fat[:, 1] += 0.070 * front * waist * torso - 0.029 * back * waist * torso
    arm = ramp(0.16, 0.232, abs(x)) * ramp(1.51, 1.36, z)
    fat[:, 0] += sign * (0.038 - 0.0116 * hand) * arm
    fit[:, 0] += sign * arm * 0.009 * bell(z - 1.33, 0.244)
    # Broaden the rib cage and biceps gradually into the shoulder.
    cx = abs(x)
    fit[:, 0] += 0.017 * sign * bell(z - 1.355, 0.159) * ramp(0.071, 0.189, cx)
    fit[:, 1] += 0.014 * np.clip(y / 0.05, -1, 1) * arm * bell(z - 1.284, 0.135)
    fit[:, 1] -= 0.010 * back * bell(cx - 0.135, 0.069) * bell(z - 1.356, 0.159)
    # Part of the waist stays narrower on a trained build.
    fit[:, 1] -= 0.004 * bell(cx - 0.104, 0.036) * bell(z - 1.135, 0.098) * front
    fit[:, 1] -= 0.005 * bell(cx, 0.014) * bell(z - 1.253, 0.175) * front
    if not female:
        fit[:, 1] += 0.009 * front * bell(cx - 0.079, 0.084) * bell(z - 1.315, 0.058)
        fit[:, 1] -= 0.002 * front * bell(cx - 0.091, 0.073) * bell(z - 1.25 - 0.2 * cx, 0.023)
    # Reduce additive deformation at high fat and fitness, and preserve the wrist centre.
    fit *= 1 - hand[:, None]
    fat += ((sign * 0.0264)[:, None] * (1, 0, 0) - fat) * hand[:, None]
    foot = ramp(0.16, 0.08, z)
    fat[:, 0] += 0.003 * foot * (x - sign * 0.105) / 0.05
    # Keep eyes, eyebrows and ears aligned across all physiques.
    # Broaden the neck into the trapezius, independently of the face sliders.
    neck = ramp(0.14, 0.062, cx) * bell(z - 1.517, 0.078)
    fit[:, 0] += 0.025 * sign * ramp(0.002, 0.047, cx) * neck
    fit[:, 1] += 0.010 * np.clip(y / 0.068, -1, 1) * neck
    # The upper trapezius passes behind the clavicle. Keep a flatter ridge
    # out at the deltoid and a readable hollow just behind the neck tendon.
    trap = bell(z - 1.478, 0.053) * bell(cx - 0.127, 0.063)
    fit[:, 2] += 0.013 * trap * ramp(0.06, -0.035, y)
    fit[:, 2] -= 0.007 * trap * ramp(0.02, 0.068, y)
    fit[:, 2] -= 0.003 * bell(z - 1.475, 0.045) * bell(cx - 0.206, 0.045)
    # The clavicular head of the deltoid thickens in front of the shoulder,
    # leaving a shallow hollow between the collarbone and the trapezius.
    ridge = bell(cx - 0.164, 0.069) * bell(z - 1.462, 0.045)
    fit[:, 2] += 0.016 * ridge * ramp(-0.044, 0.033, y)
    fit[:, 1] += 0.007 * ridge * front
    fit[:, 2] -= 0.011 * bell(cx - 0.163, 0.028) * bell(z - 1.487, 0.037)
    mask = ramp(1.563, 1.486, z)[:, None]
    return fit * mask, fat * mask


def sculpt(topo):
    weights = skin_weights()
    hand = weights["LeftHand"] + weights["RightHand"]
    m = fit_form("male", data["male"])
    f = fit_form("female", data["female"])
    x, y, z = m.T
    arm = hand + sum(weights[k] for k in ("LeftArm", "LeftForearm", "RightArm", "RightForearm"))
    # Smooth the fabric panels into the garment shape. There is no separate
    # underwear layer to lag behind the skinned mesh during posture changes.
    shorts = ramp(1.036, 0.956, z) * ramp(0.68, 0.75, z) * (1 - arm)
    wrap = ramp(1.16, 1.224, z) * ramp(1.433, 1.35, z) * ramp(0.0, 0.08, y) * (1 - arm)
    opened = relax_wrist(fit_form("male", data["male"], "open")) - m
    fist = fit_form("male", data["male"], "fist") - m
    mf, mb = physique("male", m, hand, m)
    ff, fb = physique("female", f, hand, m)
    deltas = {}
    for side in ("Left", "Right"):
        influence = (x > 0) if side == "Right" else (x < 0)
        mask = (influence * ramp(0.898, 0.857, z))[:, None]
        deltas["Relax_" + side] = opened * (influence * arm)[:, None]
        deltas["Clench_" + side] = fist * mask
    # The sports bra has its own volume control. Limit vertical travel so the
    # underband stays put and spread the strain into the straps.
    small = fit_form("female", data["female"] + 0.64 * data["chest_small"])
    large = fit_form("female", data["female"] + 0.72 * data["chest_large"])
    # Distribute the volume over a continuous, supported fabric panel. This
    # avoids projecting a single tip or distorting the underband at full size.
    radius = (np.hypot(x, 0.033) - 0.083) / 0.093
    height = (z - 1.312 + 0.074 * abs(x)) / 0.104
    panel = np.exp(-0.68 * radius**2 - 0.72 * height**2 - 0.10 * np.square(height**2)) * wrap
    size = (large - small) * (0.13, 0.17, 0.11)
    size[:, 1] += 0.039 * panel
    size[:, 0] += 0.007 * panel * ramp(0.039, 0.133, abs(x)) * np.sign(x)
    size = relax(topo, size, wrap, 12, 0.43)
    ff = relax(topo, ff, wrap, 11, 0.38)
    fb = relax(topo, fb, wrap, 11, 0.38)
    m = relax(topo, m, shorts, 6, 0.4)
    f = relax(topo, small, np.maximum(shorts, wrap), 14, 0.42)
    # Width and volume in a fitted garment are not independent. Keep the two
    # builds distinct even when both physique sliders are at their maxima.
    deltas.update(
        Female=f - m, Fit=mf, Fat=mb, Female_Fit=ff - mf, Female_Fat=fb - mb, Breast_Size=size, Soft=-0.56 * mf
    )
    return m, deltas, weights, arm


def shape_ear(definition, x, y, z):
    ear = bell(z - 1.653, 0.047) * ramp(0.061, 0.08, abs(x)) * ramp(0.038, 0.013, y)
    definition[:, 2] -= 0.0048 * ear
    definition[:, 1] += 0.0031 * ear
    definition[:, 0] += 0.0026 * ear * np.sign(x) * ramp(0.077, 0.092, abs(x))
    definition[:, 2] -= 0.0051 * ear * bell(z - 1.678, 0.019)
    # Sculpt along the auricle's outward axis. From the ear canal, the
    # antihelix runs up the back wall and divides before the upper rim.
    u = 0.83 * (abs(x) - 0.080) - 0.56 * (y - 0.006)
    h = z - 1.663
    helix = bell(u - 0.013, 0.0035) * bell(h, 0.019)
    bowl = bell(u + 0.002, 0.0066) * bell(h + 0.001, 0.0091)
    roll = bell(u - 0.008 + 0.007 * ramp(1.659, 1.65, z), 0.0032) * bell(h, 0.015)
    roll += 0.65 * bell(h - 0.011 - 0.47 * u, 0.0034) * bell(u, 0.008)
    lobe = bell(h + 0.023, 0.008) * bell(u, 0.008)
    tragus = bell(u + 0.0091, 0.0037) * bell(h + 0.004, 0.006)
    # The long inner fold turns into the antitragus just above the lobe.
    lower = bell(h + 0.011 + 0.14 * u, 0.0029) * bell(u - 0.004, 0.0066)
    upper = bell(h - 0.006 - 0.38 * u, 0.0026) * bell(u, 0.007)
    outer = bell(u - 0.014 + 0.008 * (h / 0.021) ** 2, 0.0023) * bell(h, 0.019)
    relief = 0.0023 * helix - 0.0023 * bowl + 0.0036 * roll + 0.0059 * tragus + 0.0011 * lobe
    relief += 0.0035 * lower + 0.0022 * upper + 0.0019 * outer
    mask = ramp(0.066, 0.075, abs(x)) * ramp(0.028, 0.016, y) * ramp(-0.013, -0.006, y)
    relief *= mask
    definition[:, 0] += 0.56 * np.sign(x) * relief
    definition[:, 1] += 0.83 * relief
    definition[:, 2] += (0.0013 * helix - 0.0012 * tragus + 0.0018 * bowl) * mask


def nose_form(x, y, z, front):
    """Shape the tip, nostril opening and alar wings separately, in bind space."""
    side = abs(x)
    bridge = bell(z - 1.653, 0.010) * bell(x, 0.019) * front
    tip = bell(z - 1.644, 0.010) * bell(x, 0.014) * front
    rim = bell(z - 1.639, 0.007) * bell(x, 0.015) * ramp(0.128, 0.136, y)
    sill = bell(z - 1.626, 0.005) * bell(x, 0.014) * front
    wing = bell(side - 0.014, 0.0055) * bell(z - 1.640, 0.009) * front
    nostril = bell(side - 0.008, 0.0041) * bell(z - 1.638, 0.0043) * front * ramp(0.137, 0.126, y)
    # The underside of the tip curls down before the raised inner margin.
    width = 0.0027 * wing + 0.0022 * tip * ramp(0.001, 0.009, side)
    depth = 0.0038 * tip - 0.0017 * bridge + 0.0008 * rim - 0.0034 * sill + 0.0097 * wing - 0.0044 * nostril
    height = 0.0040 * nostril - 0.0044 * wing - 0.0042 * rim - 0.00043 * tip
    return np.stack((np.sign(x) * width, depth, height), 1)


def features(p, keys, topo):
    """The slider defaults are centred on the fitted face, rather than one extreme."""
    x, y, z = p.copy().T
    cut = ramp(1.542, 1.57, z)[:, None]

    def delta(code):
        return data[code] * 1.06 * cut

    definition = delta("brow") * 0.03 + delta("mature") * 0.33 + delta("square") * 0.30 + delta("strong") * 0.15
    definition += delta("nose") * 0.01 + delta("bridge") * 0.09 + delta("tip") * 0.26 + delta("cheeks") * 0.16
    # Soften the transition from the glabella to the temples. Sculpt the
    # cheek pads and alar wings separately from the tip and nasal bridge.
    front = ramp(0.035, 0.093, y)
    definition[:, 1] += 0.004 * bell(z - 1.752, 0.034) * front
    definition[:, 1] -= 0.002 * bell(z - 1.709, 0.016) * front
    definition[:, 1] += 0.0023 * bell(z - 1.658, 0.023) * bell(abs(x) - 0.043, 0.028) * front
    # Raise and round the crown and taper the temples.
    definition[:, 2] += 0.008 * ramp(1.735, 1.798, z) * bell(x, 0.091)
    definition[:, 2] += 0.003 * bell(z - 1.747, 0.051) * bell(x, 0.081)
    definition[:, 0] -= 0.004 * np.sign(x) * ramp(1.729, 1.78, z)
    definition[:, 1] -= 0.004 * ramp(1.725, 1.765, z) * front
    definition += delta("ears") * 0.44
    shape_ear(definition, x, y, z)
    definition += nose_form(x, y, z, front)
    # Round off the lower lid before it meets the cheek and shade the crease.
    orbital_pad = bell(abs(x) - 0.033, 0.017) * bell(z - 1.674, 0.0063) * front
    definition[:, 1] += 0.0007 * orbital_pad
    definition[:, 2] -= 0.0007 * orbital_pad
    lid = bell(abs(x) - 0.033, 0.011) * bell(z - 1.68, 0.0048) * front
    definition[:, 2] += 0.00091 * lid
    definition[:, 1] += 0.00036 * lid
    definition[:, 1] += 0.0022 * front * bell(abs(x) - 0.032, 0.018) * bell(z - 1.674, 0.0053)
    definition[:, 1] -= 0.0009 * front * bell(abs(x) - 0.031, 0.016) * bell(z - 1.666, 0.0049)
    definition[:, 0] += 0.0012 * bell(z - 1.657, 0.025) * np.sign(x) * ramp(0.041, 0.071, abs(x)) * front
    definition[:, 0] -= 0.0012 * bell(z - 1.622, 0.032) * np.sign(x) * ramp(0.035, 0.073, abs(x)) * front
    definition[:, 0] += 0.0014 * bell(z - 1.587, 0.030) * np.sign(x) * ramp(0.032, 0.061, abs(x))
    angle = ramp(0.029, 0.059, abs(x)) * ramp(0.089, 0.043, y) * bell(z - 1.585, 0.024)
    definition[:, 2] += 0.0048 * angle
    definition[:, 0] -= 0.0025 * np.sign(x) * angle
    definition[:, 1] += 0.003 * bell(z - 1.582, 0.016) * bell(x, 0.028) * front
    definition[:, 0] -= 0.003 * np.sign(x) * bell(z - 1.708, 0.025) * ramp(0.054, 0.078, abs(x)) * front
    # Lower the brow into the socket. Keep the eyelid margin on the globe.
    brow = bell(z - 1.704, 0.012) * bell(abs(x) - 0.025, 0.028) * front
    definition[:, 2] -= 0.0051 * brow
    definition[:, 1] += 0.0054 * brow
    definition[:, 1] += 0.0018 * front * bell(abs(x) - 0.035, 0.023) * bell(z - 1.713, 0.007)
    # Raise the outer fold and pinch the inner ridge just above the nose.
    orbital = bell(z - 1.696, 0.008) * front
    definition[:, 2] += orbital * (0.0017 * bell(abs(x) - 0.04, 0.019) - 0.00092 * bell(x, 0.021))
    definition[:, 1] += 0.0028 * orbital * bell(abs(x) - 0.045, 0.016)
    definition[:, 1] -= 0.0017 * bell(z - 1.696, 0.015) * bell(x, 0.004) * front
    projected = ramp(0.112, 0.123, y) * bell(z - 1.64, 0.015) * ramp(0.024, 0.014, abs(x))
    definition = relax(topo, p + definition, projected, 4, 0.49) - p
    # Round off the front plane of the nose below the bridge. Preserve
    # a raised alar rim either side of the recessed nostril.
    lateral, depth, h = (p + definition).T
    lateral = abs(lateral)
    dome = bell(h - 1.642, 0.011) * ramp(0.118, 0.134, depth)
    sidewall = bell(lateral - 0.013, 0.006) * ramp(0.112, 0.128, depth)
    opening = bell(lateral - 0.0093, 0.0048) * bell(h - 1.635, 0.0041) * bell(depth - 0.129, 0.007)
    definition[:, 1] -= 0.0023 * dome + 0.0035 * sidewall * bell(h - 1.645, 0.008)
    definition[:, 2] += 0.0011 * opening + 0.0007 * dome
    definition[:, 1] += 0.0012 * bell(h - 1.646, 0.0048) * bell(lateral, 0.009) * front
    definition[:, 2] -= 0.0008 * bell(lateral - 0.016, 0.0053) * bell(h - 1.633, 0.005) * front
    p += definition
    keys["Female"] -= 0.82 * definition
    keys["Jaw"] = 0.86 * delta("jaw") + 0.49 * delta("square")
    keys["Chin"] = 0.65 * delta("chin")
    keys["Cheeks"] = 1.25 * delta("cheeks")
    keys["Nose"] = 1.16 * delta("nose") + 0.38 * delta("bridge")
    keys["Nose_Width"] = 1.53 * delta("nose_width") + 0.62 * delta("tip")
    keys["Ears"] = 1.14 * delta("ears")
    keys["Eye_Size"] = 1.06 * delta("eye_size") + 0.50 * delta("eye_open")
    keys["Eye_Spacing"] = 1.44 * delta("eye_spacing")
    keys["Eye_Tilt"] = 1.91 * delta("eye_tilt")
    keys["Brow_Height"] = 1.09 * delta("brow_height")
    keys["Brow_Angle"] = -0.80 * delta("brow_angle")
    keys["Mouth"] = 1.65 * delta("mouth")
    keys["Lips"] = 1.15 * delta("lips")
    # Keep the wet line closed when the lip volume is at its lowest setting.
    seal = ramp(0.035, 0.015, abs(x)) * bell(z - 1.61, 0.005) * ramp(0.103, 0.116, y)
    keys["Lips"][:, 2] *= 1 - 0.89 * seal
    p[:, 2] -= 0.00114 * seal * np.tanh((z - 1.61) * 1350)
    keys["Blink"] = delta("blink")
    keys["Focus"] = 0.78 * delta("glare") + 0.24 * delta("squint")
    corner = bell(abs(x) - 0.025, 0.014) * bell(z - 1.605, 0.011) * ramp(0.055, 0.105, y)
    keys["Focus"][:, 2] -= 0.0035 * corner
    for name, value in DEFAULTS.items():
        p -= keys[name] * value


DEFAULTS = {
    "Jaw": 0.35,
    "Chin": 0.48,
    "Cheeks": 0.4,
    "Nose": 0.4,
    "Nose_Width": 0.34,
    "Ears": 0.42,
    "Eye_Size": 0.46,
    "Eye_Spacing": 0.42,
    "Eye_Tilt": 0.48,
    "Brow_Height": 0.38,
    "Brow_Angle": 0.4,
    "Mouth": 0.42,
    "Lips": 0.42,
}


def carve(surface):
    """Use the denser surface for real relief, then bake the fine creases separately."""
    x, y, z = surface.rest.T
    valid = (z > 0.16) & (z < 1.55)
    u, v = abs(x[valid]), z[valid]
    front, back = definition(u, v)
    bone_front, bone_back = landmarks(u, v)
    facing = ramp(0.012, 0.073, y[valid])
    behind = ramp(-0.008, -0.063, y[valid])
    strength = ramp(1.548, 1.518, v) * ramp(0.68, 0.77, v) * ramp(0.287, 0.25, u)
    # Below the shorts, the shin also carries physical muscle definition.
    strength += ramp(0.74, 0.67, v) * ramp(0.16, 0.23, v) * ramp(0.21, 0.17, u)
    fixed = (bone_front * facing - bone_back * behind) * strength * 0.00125
    motion = (front * facing - back * behind) * strength * 0.0012
    feminine = 0.64 - 0.45 * bell(v - 1.312, 0.067) * ramp(0.195, 0.145, u)
    # The paired sternocleidomastoids curve from below the ear towards
    # the sternum. Switch to lateral displacement as they wrap around.
    t = ramp(1.434, 1.58, v)
    sc = bell(u - 0.016 - 0.047 * t, 0.012) - 0.59 * bell(u - 0.034 - 0.045 * t, 0.014)
    sc *= ramp(1.434, 1.465, v) * ramp(1.551, 1.518, v) * ramp(-0.024, 0.033, y[valid])
    surface.p[valid, 0] += np.sign(x[valid]) * sc * t * 0.0036
    surface.p[valid, 1] += fixed + motion * 0.17 + sc * 0.0026
    surface.keys["Fit"][valid, 1] += 0.0027 * sc
    surface.keys["Fit"][valid, 1] += motion
    surface.keys["Female_Fit"][valid, 1] += motion * (feminine - 1)
    surface.keys["Fat"][valid, 1] -= 0.16 * motion
    surface.keys["Soft"][valid, 1] -= motion * 0.86


def nail_beds(rest, keys):
    """Find nail beds in millimetres on extended fingers and toes, before subdivision."""
    fingers = rest + keys["Relax_Left"] + keys["Relax_Right"]
    x, y, z = (fingers * 1000).T
    # Thumb to little finger. The last three columns are the radii of the
    # patch. Exclude the pads on the opposite side of each fingertip.
    points = [
        (270, 114, 757, 8, 5, 9),
        (283, 107, 718, 6, 6, 7),
        (289, 83, 711, 6, 6, 7),
        (300, 58, 723, 6, 5, 7),
        (318, 39, 753, 5, 5, 6),
        (81, 194, 27, 9, 8, 6),
        (102, 197, 26, 6, 7, 5),
        (118, 192, 26, 5, 6, 5),
        (134, 177, 24, 5, 6, 5),
        (148, 164, 23, 4, 5, 5),
    ]
    beds = np.zeros(len(x))
    for cx, cy, cz, rx, ry, rz in points:
        radius = ((abs(x) - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2
        beds = np.maximum(beds, ramp(1.45, 0.6, radius))
    return beds


def fold_mask(rest):
    x, y, z = rest.T
    seam = bell(z - 0.841, 0.065) * bell(x, 0.029)
    hollow = bell(z - 1.345, 0.045) * bell(abs(x) - 0.171, 0.034) * bell(y, 0.064)
    return np.minimum(1, (seam + hollow) * 1.75)


def relax_region(edges, points, mask, steps):
    """Smooth only the edges around a compressed fold."""
    pairs = np.concatenate((edges, edges[:, ::-1]))
    a, b = pairs[mask[pairs[:, 0]] > 0.01].T
    ids, index, count = np.unique(a, return_inverse=True, return_counts=True)
    for _ in range(steps):
        total = np.zeros((len(ids), points.shape[1]))
        np.add.at(total, index, points[b])
        points[ids] += (total / count[:, None] - points[ids]) * (0.50 * mask[ids, None])


def soften_creases(surface, edges):
    """Spread shoulder and hip rotation across the loops that meet in a crouch."""
    x, y, z = surface.rest.T
    waist = bell(z - 0.89, 0.129) * ramp(-0.028, 0.058, y) * ramp(0.236, 0.152, abs(x))
    shoulder = bell(z - 1.335, 0.075) * bell(abs(x) - 0.167, 0.048)
    for region, bones in (
        (waist, ["Hips", "Torso", "LeftThigh", "RightThigh"]),
        (shoulder, ["Torso", "LeftArm", "RightArm"]),
    ):
        points = np.column_stack([surface.weights[bone] for bone in bones])
        influence = points.sum(axis=1)
        relax_region(edges, points, region * ramp(0.99, 1, influence), 320)
        points *= (influence / np.maximum(points.sum(axis=1), 1e-8))[:, None]
        for bone, values in zip(bones, points.T):
            surface.weights[bone][:] = values


def finish_physiques(surface):
    """Export the corners of the slider ranges with their own smooth normals.

    Positions add linearly but normals do not. In particular, adding three
    individually shaded deltas can turn the kneecap's normal inside out.
    Interpolating finished physiques also keeps the fitted clothing in sync.
    """
    keys = surface.keys
    keys["Female_Fit"] += keys["Female"] + keys["Fit"]
    keys["Female_Fat"] += keys["Female"] + keys["Fat"]
    keys["Female_Soft"] = keys["Female_Fat"] + 0.44 * (keys["Female_Fit"] - keys["Female"])
    keys["Soft"] += keys["Fit"] + keys["Fat"]

    # Let neighbouring loops share the change in volume at the two
    # tightest folds before the skin is split into clothing slots.
    mask = fold_mask(surface.rest)
    builds = ("Fit", "Fat", "Soft", "Female", "Female_Fit", "Female_Fat", "Female_Soft")
    targets = [surface.p, *(keys[k] for k in builds)]
    points = np.column_stack(targets)
    edges = Topology(surface.f, len(points)).edges
    relax_region(edges, points, mask, 70)
    soften_creases(surface, edges)
    for target, result in zip(targets, np.split(points, len(targets), axis=1)):
        target[:] = result

    # Keep the inseam close on the trained build without creasing the
    # centre loop. The displacement is zero on the midline itself.
    x = surface.p[:, 0] + keys["Fit"][:, 0]
    keys["Fit"][:, 0] -= 0.62 * x * bell(x, 0.026) * bell(surface.rest[:, 2] - 0.805, 0.063)


def build_body(occlusion):
    topo = Topology(quads, len(data["male"]))
    p, keys, skin, arm = sculpt(topo)
    rest = p.copy()
    features(p, keys, topo)
    # Pack rest information with the mesh. It travels with the skin through all morphs.
    ao = occlusion(rest, quads)
    x, y, z = rest.T
    zone = np.where(z > 1.53, 0.0, 1 - arm)
    # Signed distance in the female bind pose avoids twisting the straps where
    # the narrower shoulder turns into the neck.
    fx, fy, fz = (p + keys["Female"]).T
    strap = abs(fx) - 0.109 - 0.11 * fy - 0.065 * (1.477 - fz)
    end = (z < 0.2) | ((arm > 0.1) & (z < 0.95))
    local = np.where(end, nail_beds(rest, keys), np.clip(0.5 + strap * 3.0, 0, 1))
    colors = np.stack((ao, np.clip(0.5 + 3 * y, 0, 1), zone, local), 1)
    whole = Surface(p, quads, "Skin", skin, keys, uv, rest, colors).refine()
    carve(whole)
    smooth_panel(whole)
    build_volume(whole)
    finish_physiques(whole)
    hinge_weights(whole)
    whole.normal = normals(whole.p, whole.f)
    # Prune negligible offsets on the *whole* mesh before cutting it.
    # Otherwise one side of a seam may retain a morph the other side lost.
    for delta in whole.keys.values():
        delta[np.max(abs(delta), axis=1) <= 0.00004] = 0
    centre = whole.rest[whole.f].mean(1)
    x, y, z = centre.T
    arm = (
        whole.weights["LeftForearm"]
        + whole.weights["RightForearm"]
        + whole.weights["LeftArm"]
        + whole.weights["RightArm"]
        + whole.weights["LeftHand"]
        + whole.weights["RightHand"]
    )[whole.f].mean(1) > 0.3
    # Separate clothing slots by the same edge loops on every build.
    parts = np.select(
        [z > 1.55, (z > 1.493) & (abs(x) < 0.099), arm & (z < 0.929), arm, z > 1.01, z > 0.15],
        ["Face", "Neck", "Hands", "Body", "Body", "Legs"],
        "Feet",
    )
    materials = np.select([parts == "Body", parts == "Legs"], ["Bra", "Cloth"], "Skin")
    whole.materials = materials
    result = {name: whole.region(parts == name) for name in np.unique(parts)}
    arm_shapes(result["Body"])
    knee_shapes(result["Legs"])
    return result
