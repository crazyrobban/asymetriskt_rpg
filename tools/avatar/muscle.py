"""Muscle groups sculpted in rest space, in millimetres. See detail.py for the bake."""

import numpy as np
from anatomy import KNEE_LIFT, SIDES, bell, ramp


def landmarks(x, z):
    """Fixed landmarks. Let the moving deltoid take over near the shoulder."""
    front = np.zeros_like(x + z)
    back = np.zeros_like(x + z)
    # Collarbone, supraclavicular hollow, and paired tendons of the neck.
    collar = 1.437 + 0.156 * x + 0.009 * np.sin(23 * x - 0.68)
    clavicle = ramp(0.005, 0.033, x) * ramp(0.191, 0.142, x)
    front += clavicle * (3.4 * bell(z - collar, 0.0088) - 2.35 * bell(z - collar - 0.022, 0.016))
    front -= 3.8 * bell(x, 0.021) * bell(z - 1.433, 0.016)
    tendon = x - 0.016 - 0.047 * ramp(1.434, 1.58, z)
    throat = ramp(1.426, 1.462, z) * ramp(1.573, 1.529, z)
    front += throat * (
        3.25 * bell(tendon, 0.012) - 2.5 * bell(tendon - 0.014, 0.009) - 0.9 * bell(tendon + 0.012, 0.006)
    )
    front += 2.4 * bell(x, 0.013) * bell(z - 1.502, 0.014)
    front -= 1.95 * clavicle * bell(z - collar + 0.012, 0.007)
    front -= 2.8 * bell(x - 0.071, 0.024) * bell(z - 1.471, 0.038)
    front -= 3.2 * bell(z - 1.075, 0.008) * bell(x, 0.008)
    back -= 1.65 * bell(x, 0.013) * bell(z - 1.285, 0.23)
    return front, back


def definition(x, z):
    """Return front and back displacement and the shading of their recesses."""
    front = np.zeros_like(x + z)
    back = np.zeros_like(x + z)
    # Pectorals. The lower edge sweeps up into the shoulder.
    pec = 0.98 * bell(x - 0.09, 0.079) * ramp(0.003, 0.028, x) * ramp(0.202, 0.142, x)
    lower = 1.264 + 0.041 * ((x - 0.083) / 0.087) ** 2
    front += pec * (6.8 * bell(z - lower - 0.048, 0.057) - 3.0 * bell(z - lower, 0.015))
    front -= 3.7 * bell(x, 0.011) * bell(z - 1.3, 0.118)
    front -= 2.2 * bell(x - 0.165 + 0.43 * (z - 1.394), 0.01) * bell(z - 1.4, 0.05)
    front += 1.5 * pec * bell(z - 1.401 + 0.15 * x, 0.024)
    front -= 0.94 * pec * bell(z - 1.376 + 0.12 * x, 0.009)
    # Four paired segments, with a shallower and longer lowest row.
    for y, h, width, tilt in (
        (1.228, 0.023, 0.044, -0.24),
        (1.17, 0.029, 0.049, -0.22),
        (1.106, 0.031, 0.037, 0.136),
        (1.038, 0.041, 0.039, 0.21),
    ):
        local = z - y - tilt * (x - 0.033) - 3.6 * (x - width) ** 2
        panel = bell(x - width, 0.036) * ramp(0.098, 0.069, x)
        front += (7.4 if y > 1.06 else 4.1) * panel * bell(local, h)
        front -= 2.9 * panel * bell(local + h, 0.009)
    front -= 2.6 * bell(x, 0.007) * bell(z - 1.149, 0.137)
    oblique = x - 0.077 - 0.15 * (z - 1.08)
    front -= 3.7 * bell(oblique, 0.011) * bell(z - 1.14, 0.093)
    front += 4.7 * bell(oblique - 0.036, 0.026) * bell(z - 1.11, 0.104)
    front -= 4.3 * bell(z - 1.017 - 0.66 * (x - 0.105), 0.009) * bell(x - 0.117, 0.047)
    for i in range(3):
        curve = z - 1.162 - 0.034 * i - 0.57 * (x - 0.104)
        front -= 2.3 * bell(curve, 0.009) * bell(x - 0.125 - 0.009 * i, 0.031)
    # Trapezius, scapula and latissimus on either side of the spine.
    back -= 3.1 * bell(x, 0.009) * bell(z - 1.298, 0.162)
    back += 5.3 * bell(x - 0.033, 0.022) * bell(z - 1.173, 0.132)
    back += 5.5 * bell(z - 1.315 - 1.22 * x, 0.067) * bell(x - 0.066, 0.071)
    back += 5.3 * bell(z - 1.246 - 0.43 * x, 0.085) * bell(x - 0.127, 0.055)
    back -= 2.9 * bell(x - 0.092 - 0.42 * (z - 1.375), 0.015) * bell(z - 1.382, 0.065)
    back -= 2.3 * bell(z - 1.231 - 0.794 * x, 0.011) * bell(x - 0.102, 0.053)
    # Rear deltoid to infraspinatus, with a shallower teres fold below.
    blade = bell(x - 0.134, 0.052)
    back += 4.1 * blade * bell(z - 1.339 - 0.39 * x, 0.032)
    back -= 2.45 * blade * bell(z - 1.315 - 0.37 * x, 0.012)
    back += 2.7 * blade * bell(z - 1.294 - 0.36 * x, 0.019)
    back += 3.2 * bell(x - 0.119 - 0.388 * (z - 1.256), 0.034) * bell(z - 1.265, 0.08)
    back -= 2.6 * bell(x - 0.08 - 0.305 * (z - 1.247), 0.012) * bell(z - 1.251, 0.076)
    back -= 2.9 * bell(z - 1.288 - 1.48 * x, 0.014) * bell(x - 0.068, 0.043)
    # Deltoid, biceps, triceps and tapered forearm.
    shoulder = x - 0.214 + 0.16 * (z - 1.397)
    cap = bell(shoulder, 0.046) * bell(z - 1.382, 0.074)
    # Place the tendon groove between the two heads of the deltoid, then
    # let the fibres converge toward the insertion on the outer arm.
    front += 7.3 * cap
    front -= 1.83 * bell(shoulder - 0.001 - 0.36 * (z - 1.327), 0.009) * bell(z - 1.39, 0.069)
    front += 1.24 * bell(shoulder + 0.016 - 0.31 * (z - 1.327), 0.012) * bell(z - 1.384, 0.049)
    back += 6.1 * cap
    front += 7.8 * bell(shoulder + 0.002, 0.034) * bell(z - 1.261, 0.098)
    front -= 3.2 * bell(z - 1.324 + 1.12 * shoulder, 0.013) * bell(shoulder, 0.055)
    front -= 2.9 * bell(z - 1.127 - 0.25 * shoulder, 0.017) * bell(shoulder, 0.037)
    front += 3.3 * bell(z - 1.17, 0.048) * bell(shoulder + 0.009, 0.024)
    back += 5.5 * bell(shoulder, 0.039) * bell(z - 1.29, 0.097)
    back -= 2.5 * bell(shoulder + 0.21 * (z - 1.233), 0.011) * bell(z - 1.227, 0.079)
    forearm = x - 0.266 + 0.19 * (z - 1.06)
    front += 5.7 * bell(forearm - 0.014, 0.021) * bell(z - 1.046, 0.085)
    front -= 3.1 * bell(forearm + 0.009, 0.009) * bell(z - 1.014, 0.09)
    back += 3.7 * bell(forearm, 0.038) * bell(z - 1.01, 0.087)
    back -= 1.48 * bell(forearm - 0.004, 0.006) * bell(z - 1.022, 0.08)
    for k in (-1, 0, 1):
        tendon = x - 0.284 - 0.014 * k + 0.129 * (z - 0.918) - 0.062 * k * (z - 0.92)
        front += 1.28 * bell(tendon, 0.0041) * bell(z - 0.929, 0.061)
    back += 1.66 * bell(forearm + 0.022, 0.011) * bell(z - 0.96, 0.093)
    # Quadriceps converging on the patella and the two calf heads.
    leg = x - 0.105
    front += 4.7 * bell(leg - 0.16 * (z - 0.55), 0.042) * bell(z - 0.678, 0.146)
    front += 5.2 * bell(leg + 0.038, 0.025) * bell(z - 0.565, 0.069)
    front -= 2.5 * bell(leg - 0.24 * (z - 0.56) + 0.012, 0.013) * bell(z - 0.627, 0.093)
    front += 4.6 * bell(leg, 0.029) * bell(z - 0.501, 0.033)
    front -= 3.2 * bell(leg, 0.043) * bell(z - 0.465 - 16 * leg**2, 0.011)
    front -= 2.8 * bell(leg, 0.039) * bell(z - 0.532 - 14 * leg**2 - 0.26 * leg, 0.014)
    front -= 2.9 * bell(leg - 0.024, 0.008) * bell(z - 0.376, 0.095)
    front += 2.2 * bell(leg - 0.032, 0.009) * bell(z - 0.426, 0.061)
    tibia = leg - 0.022 - 0.109 * (z - 0.36)
    front += 3.5 * bell(tibia - 0.007, 0.015) * bell(z - 0.33, 0.113)
    front -= 3.9 * bell(tibia + 0.016, 0.008) * bell(z - 0.308, 0.132)
    front += 2.8 * bell(tibia + 0.029, 0.012) * bell(z - 0.31, 0.13)
    back += 4.3 * bell(leg + 0.026, 0.032) * bell(z - 0.345, 0.073)
    front -= 2.3 * bell(leg + 0.013, 0.009) * bell(z - 0.593, 0.067)
    front += 2.5 * bell(leg + 0.029, 0.018) * bell(z - 0.538, 0.046)
    back += 4.4 * bell(leg - 0.024, 0.029) * bell(z - 0.337, 0.096)
    back -= 2.2 * bell(leg, 0.013) * bell(z - 0.392, 0.042)
    back -= 2.2 * bell(leg, 0.024) * bell(z - 0.631, 0.095)
    return front, back


def hinge_weights(surface):
    """Distribute the compression on the inside of a bent elbow or knee."""
    _, y, z = surface.rest.T
    for _, side in SIDES:
        for upper, lower, pivot, spread in (
            ("Thigh", "Shin", 0.485, 0.068 + 0.124 * ramp(0.041, -0.034, y)),
            ("Arm", "Forearm", 1.11, 0.056 + 0.067 * ramp(-0.027, 0.035, y)),
        ):
            a, b = surface.weights[side + upper], surface.weights[side + lower]
            weight = ramp(pivot - spread, pivot + spread, z)
            delta = (a + b) * weight - a
            a += delta
            b -= delta


def arm_shapes(body):
    """Pose corrections for the elbow and shoulder after the grip solver."""
    x, y, z = body.rest.T
    radius = abs(x)
    arm = 1 - body.colors[:, 2]
    # The contracting biceps shortens towards the shoulder. Keep an
    # elbow point on the outside as the forearm folds into the inside.
    axis = 0.237 - 0.198 * (z - 1.22)
    front = ramp(-0.006, 0.052, y)
    back = ramp(0.004, -0.037, y)
    biceps = bell(z - 1.249, 0.072) * arm
    crease = bell(z - 1.115, 0.035) * arm
    tendon = bell(z - 1.158, 0.041) * arm
    lower = bell(z - 1.039, 0.05) * arm
    radial = np.clip((radius - axis) / 0.045, -1, 1)
    bend = np.zeros_like(body.p)
    bend[:, 0] = radial * (0.0048 * biceps + 0.0032 * lower + 0.0047 * crease)
    bend[:, 1] = front * (0.012 * biceps - 0.006 * tendon - 0.012 * crease - 0.004 * lower)
    bend[:, 1] -= back * (0.016 * crease + 0.0025 * biceps)
    bend[:, 2] = 0.008 * front * biceps - 0.004 * crease
    bend *= ramp(0.976, 1.045, z)[:, None]

    # The shoulder blade slides out around the rib cage. Lift the deltoid
    # cap and carry a little of the pectoral volume towards the reaching arm.
    scapula = bell(z - 1.364, 0.091) * bell(radius - 0.104, 0.063) * back
    cap = bell(z - 1.391, 0.06) * bell(radius - 0.222, 0.049)
    pec = bell(z - 1.354, 0.066) * bell(radius - 0.147, 0.047) * front
    reach = np.zeros_like(body.p)
    reach[:, 0] = 0.012 * scapula + 0.007 * pec + 0.006 * cap * ramp(0.196, 0.265, radius)
    reach[:, 1] = -0.012 * scapula + 0.005 * pec + 0.009 * cap * (front - back)
    reach[:, 2] = 0.012 * cap + 0.008 * scapula + 0.013 * pec
    reach *= (ramp(0.008, 0.064, radius) * ramp(1.48, 1.436, z) * ramp(1.08, 1.17, z))[:, None]
    for delta in (bend, reach):
        delta[np.max(abs(delta), axis=1) <= 0.00004] = 0

    for side, sign in (("Left", -1), ("Right", 1)):
        mask = (x * sign > 0)[:, None] * (sign, 1, 1)
        body.keys["Flex_" + side] = bend * mask
        body.keys["Reach_" + side] = reach * mask


def knee_shapes(legs):
    """Keep the kneecap rounded when the thigh folds against the calf."""
    x, y, z = legs.rest.T
    front = ramp(-0.01, 0.04, y)
    cap = bell(z - 0.482, 0.041)
    tendon = bell(z - 0.446, 0.038)
    for sign, side in SIDES:
        # Linear skinning loses most volume where both bones have equal weight.
        joint = 4 * legs.weights[side + "Thigh"] * legs.weights[side + "Shin"]
        rim = (x - 0.105 * sign) / 0.056
        bend = np.zeros_like(legs.p)
        bend[:, 0] = 0.006 * rim * cap
        bend[:, 1] = front * (0.018 * cap + 0.011 * tendon)
        bend[:, 1] += 0.029 * (1 - front) * bell(z - 0.487, 0.075)
        bend[:, 2] = -0.009 * front * cap + 0.004 * tendon
        # Restore the inside radius lost to skinning. Move vertices up
        # the thigh or down the shin as well so the fold stays open.
        radius = 0.065 * (1 - front) * bell(z - 0.488, 0.081)
        blend = legs.weights[side + "Thigh"] - legs.weights[side + "Shin"]
        bend[:, 1] -= radius
        bend[:, 2] += 1.65 * blend * radius
        bend *= joint[:, None]
        bend[np.max(abs(bend), axis=1) < 0.00004] = 0
        legs.keys["Knee_" + side] = bend


def instep(x, y, z):
    """Shape the arch and fan the extensor tendons out towards the toes."""
    base = np.zeros((len(x), 3))
    fit = np.zeros_like(base)
    side = np.sign(x)
    dx = abs(x) - 0.105
    ankle = bell(z - 0.095, 0.021) * bell(y + 0.004, 0.018)
    base[:, 0] += 0.004 * side * np.clip(dx / 0.03, -1, 1) * ankle
    base[:, 0] += 0.008 * side * np.clip(dx / 0.044, -1, 1) * bell(y - 0.159, 0.056)
    base[:, 2] -= 0.0027 * ramp(0.032, 0.0, z)
    top = ramp(0.021, 0.042, z) * ramp(0.148, 0.096, z)
    for k in range(4):
        tendon = dx + 0.023 - 0.014 * k - (0.127 * k - 0.089) * (y - 0.106)
        fit[:, 2] += 0.0039 * bell(tendon, 0.006) * bell(y - 0.109, 0.067) * top
    return base, fit


def build_volume(surface):
    """Sculpt across the whole surface before cutting the fitted clothing."""
    x, y, z = surface.rest.T
    r = abs(x)
    side = np.sign(x)
    arm = (1 - surface.colors[:, 2]) * ramp(1.51, 1.402, z)
    leg = (1 - arm) * ramp(0.984, 0.804, z)
    chest = (1 - arm) * ramp(1.53, 1.45, z) * ramp(0.95, 1.04, z)
    front = ramp(0.008, 0.091, y)
    back = ramp(-0.005, -0.071, y)
    fit = np.zeros_like(surface.p)
    base = np.zeros_like(surface.p)
    feet = z < 0.2
    base[feet], fit[feet] = instep(x[feet], y[feet], z[feet])

    # Narrow wrists and ankles need enough bone even on a lean character.
    # Measure each radius around the limb centre, not the character origin.
    axis = np.interp(z, (0.826, 0.93, 1.11, 1.27, 1.408), (0.29, 0.278, 0.256, 0.225, 0.213))
    across = np.clip((r - axis) / 0.036, -1, 1)
    along = np.clip((y - 0.038 * ramp(1.112, 0.85, z)) / 0.046, -1, 1)
    wrist = bell(z - 0.874, 0.055) * arm
    base[:, 0] += 0.006 * side * across * wrist
    base[:, 1] += 0.003 * along * wrist
    forearm = bell(z - 1.034, 0.096)
    biceps = bell(z - 1.236, 0.086)
    deltoid = bell(z - 1.38 + 0.029 * across, 0.067)
    # The radial side of the forearm widens above the wrist and arcs
    # towards the elbow. Keep the elbow itself visibly narrower.
    volume = 0.016 * forearm + 0.012 * biceps + 0.013 * deltoid + 0.005 * bell(z - 0.923, 0.083)
    drift = 0.024 * bell(z - 1.052, 0.141) + 0.003 * bell(z - 1.23, 0.108)
    fit[:, 0] += side * arm * (volume * across + drift)
    fit[:, 0] -= side * arm * 0.013 * bell(z - 1.242, 0.088) * ramp(0.224, 0.276, r)
    outside = ramp(0.219, 0.271, r)
    # Round off the deltoid and carry the inside edge of the biceps into
    # the elbow. Neither shape moves the wrist socket or weapon grip.
    outside_cap = bell(z - 1.395, 0.055) * outside
    base[:, 0] -= side * arm * 0.004 * outside_cap
    fit[:, 0] += side * arm * (
        0.006 * bell(z - 1.143, 0.032) * outside
        - outside * (0.010 * bell(z - 1.404, 0.052) + 0.020 * bell(z - 1.339, 0.044))
        - 0.009 * bell(z - 1.116, 0.064) * ramp(0.267, 0.231, r)
    )
    fit[:, 1] += arm * (volume * along + 0.002 * biceps + 0.001 * bell(z - 1.11, 0.052))
    fit[:, 2] -= arm * (0.010 * outside_cap + 0.003 * bell(z - 1.32, 0.05))
    # Keep a convex shoulder cap above the insertion on the humerus.
    cap = bell(z - 1.398, 0.061) - 0.59 * bell(z - 1.329, 0.048)
    fit[:, 0] += 0.005 * side * arm * outside * cap
    fit[:, 2] += 0.006 * bell(z - 1.451, 0.043) * bell(r - 0.206, 0.033)
    front_arm = arm * ramp(0.01, 0.055, y)
    sweep = r - 0.273 + 0.245 * (z - 1.05)
    fit[:, 1] += front_arm * (
        0.011 * biceps + 0.015 * deltoid + 0.010 * forearm * bell(sweep - 0.013, 0.018)
        + 0.011 * bell(r - 0.210 - 0.21 * (z - 1.35), 0.051) * bell(z - 1.373, 0.063)
        - 0.004 * bell(r - 0.245, 0.025) * bell(z - 1.285, 0.036)
        - 0.006 * bell(sweep + 0.014, 0.011) * bell(z - 1.05, 0.076)
        - 0.002 * bell(z - 1.12 - 0.01 * across, 0.017)
        + 0.009 * bell(r - 0.239 + 0.26 * (z - 1.32), 0.029) * bell(z - 1.313, 0.064)
        - 0.005 * bell(r - 0.249 + 0.17 * (z - 1.24), 0.013) * bell(z - 1.25, 0.058)
    )

    # Thigh adductors, teardrop above the inside of the knee, patella and
    # the two calf heads. Raise the knee together with its weights and
    # landmarks, leaving the bind coordinates for the skin maps intact.
    lateral = np.clip((r - 0.105) / 0.049, -1, 1)
    depth = np.clip((y + 0.025 * bell(z - 0.32, 0.16)) / 0.061, -1, 1)
    thigh = bell(z - 0.706, 0.156)
    inner = bell(z - 0.582, 0.07) * ramp(0.107, 0.045, r)
    outer = bell(z - 0.657, 0.108) * ramp(0.11, 0.157, r)
    calf = bell(z - 0.347 - 0.018 * lateral, 0.102)
    ankle = bell(z - 0.152, 0.092) * ramp(0.044, 0.096, z)
    knee = bell(z - 0.485, 0.109)
    base[:, 2] += KNEE_LIFT * leg * ramp(0.122, 0.46, z) * ramp(0.855, 0.532, z)
    base[:, 0] += side * leg * (lateral * 0.0045 * ankle - 0.005 * knee)
    width = 0.013 * thigh + 0.008 * outer + 0.009 * inner + 0.016 * calf + 0.012 * ankle
    drift = 0.007 * thigh - 0.0015 * knee - 0.010 * bell(z - 0.19, 0.089)
    fit[:, 0] += side * leg * (width * lateral + drift) * ramp(0, 0.032, r)
    fit[:, 0] -= side * leg * 0.007 * bell(z - 0.814, 0.101) * ramp(0.063, 0.011, r) * ramp(0, 0.012, r)
    fit[:, 1] += leg * depth * (0.013 * thigh + 0.012 * calf + 0.005 * ankle + 0.012 * inner)
    fit[:, 1] += leg * ramp(0.012, 0.048, y) * (
        0.004 * bell(z - 0.505, 0.029) * bell(r - 0.103, 0.036)
        + 0.003 * bell(z - 0.469, 0.039) * bell(r - 0.113, 0.019)
        + 0.015 * inner - 0.008 * bell(z - 0.531 - 0.59 * (r - 0.106), 0.017) * bell(r - 0.118, 0.036)
        - 0.010 * bell(r - 0.092 - 0.36 * (z - 0.55), 0.015) * bell(z - 0.598, 0.087)
        + 0.012 * bell(r - 0.104, 0.014) * bell(z - 0.35, 0.115)
        - 0.006 * bell(r - 0.123 - 0.089 * (z - 0.379), 0.011) * bell(z - 0.364, 0.113)
    )
    # The calf tapers into the back of the knee, leaving room for the
    # hamstrings in a low stance. Keep its fullest part below the fold.
    base[:, 1] += 0.006 * leg * back * bell(z - 0.377, 0.072)
    fit[:, 1] -= leg * back * (0.012 * bell(z - 0.29, 0.082) + 0.024 * bell(z - 0.829, 0.145))
    fit[:, 1] += 0.008 * leg * back * bell(z - 0.376, 0.068)
    fit[:, 0] += 0.006 * side * leg * ramp(0.103, 0.17, r) * bell(z - 0.84, 0.111)

    # Fan the chest out from the sternum to the front of the upper arm.
    # Round the lower insertion separately so it reads in profile too.
    bottom = 1.27 + 0.026 * ((r - 0.09) / 0.092) ** 2 + 0.011 * ramp(0.121, 0.178, r)
    span = ramp(0.0, 0.034, r) * ramp(0.195, 0.14, r)
    pec = bell(r - 0.098, 0.103) * span
    sweep = 0.018 * bell(z - bottom - 0.044, 0.069) - 0.005 * bell(z - bottom + 0.014, 0.022)
    fit[:, 1] += chest * front * (pec * sweep - 0.009 * bell(r, 0.015) * bell(z - 1.323, 0.068))
    fit[:, 1] += chest * front * 0.017 * bell(z - 1.409 + 0.12 * r, 0.052)
    fit[:, 1] += chest * front * 0.017 * bell(r - 0.14, 0.037) * bell(z - 1.346, 0.052)
    fold = 1.269 + 0.038 * ((r - 0.083) / 0.079) ** 2
    fit[:, 1] -= 0.006 * chest * front * span * bell(z - fold, 0.013)
    fit[:, 1] -= 0.012 * front * bell(r - 0.151, 0.026) * bell(z - fold + 0.014, 0.036)
    fit[:, 1] += 0.009 * front * bell(r - 0.025, 0.029) * bell(z - 1.354, 0.06)
    fit[:, 1] -= 0.011 * front * bell(r - 0.161 + 0.67 * (z - 1.37), 0.019) * bell(z - 1.389, 0.065)
    # Fuller lats above the waist, leaving a hollow beneath the rib cage.
    lats = bell(z - 1.235, 0.105) * ramp(0.085, 0.171, r)
    waist = bell(z - 1.098, 0.076) * ramp(0.084, 0.145, r)
    fit[:, 0] += side * chest * (0.011 * lats - 0.005 * waist)
    fit[:, 1] -= 0.011 * chest * lats * back
    fit[:, 1] -= 0.010 * chest * front * bell(z - 1.162, 0.122) * bell(r - 0.069, 0.14)
    fit[:, 1] += 0.006 * chest * front * bell(r - 0.046, 0.034) * bell(z - 1.17, 0.083)
    fit[:, 1] -= 0.009 * chest * back * bell(r - 0.12, 0.057) * bell(z - 1.36, 0.134)
    fit[:, 0] -= 0.008 * side * chest * bell(r - 0.144, 0.043) * bell(z - 1.181, 0.043)

    surface.p += base
    surface.keys["Fit"] += fit
    surface.keys["Soft"] -= 0.36 * fit
    # Keep the sports top smooth and the narrower frame distinct.
    softer = 0.43 + 0.11 * leg
    support = chest * ramp(1.13, 1.17, z) * ramp(1.455, 1.41, z) * front
    surface.keys["Soft"][:, 1] *= 1 - 0.68 * support
    surface.keys["Female"][:, 1] += 0.006 * support * bell(z - 1.227, 0.053) * bell(r - 0.094, 0.072)
    surface.keys["Female_Fit"] += fit * (softer * (1 - support) - 1)[:, None]
