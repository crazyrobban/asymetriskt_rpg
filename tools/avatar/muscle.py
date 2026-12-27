"""Muscle groups sculpted in rest space, in millimetres. See detail.py for the bake."""

import numpy as np
from anatomy import bell, ramp


def landmarks(x, z):
    """Fixed landmarks. Let the moving deltoid take over near the shoulder."""
    front = np.zeros_like(x + z)
    back = np.zeros_like(x + z)
    # Collarbone, supraclavicular hollow, and paired tendons of the neck.
    collar = 1.429 + 0.15 * x + 0.009 * np.sin(23 * x - 0.68)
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
    front -= 2.7 * bell(z - 1.063, 0.008) * bell(x, 0.006)
    back -= 1.65 * bell(x, 0.013) * bell(z - 1.285, 0.23)
    return front, back


def definition(x, z):
    """Return front and back displacement and the shading of their recesses."""
    front = np.zeros_like(x + z)
    back = np.zeros_like(x + z)
    # Pectorals. The lower edge sweeps up into the shoulder.
    pec = 0.98 * bell(x - 0.09, 0.079) * ramp(0.003, 0.028, x) * ramp(0.202, 0.142, x)
    lower = 1.262 + 0.041 * ((x - 0.051) / 0.134) ** 2
    front += pec * (5.3 * bell(z - lower - 0.044, 0.052) - 3.4 * bell(z - lower, 0.012))
    front -= 3.7 * bell(x, 0.011) * bell(z - 1.3, 0.118)
    front -= 2.2 * bell(x - 0.165 + 0.43 * (z - 1.394), 0.01) * bell(z - 1.4, 0.05)
    front += 1.5 * pec * bell(z - 1.401 + 0.15 * x, 0.024)
    front -= 0.94 * pec * bell(z - 1.376 + 0.12 * x, 0.009)
    # Four paired segments, with a shallower and longer lowest row.
    for y, h, width, tilt in (
        (1.228, 0.023, 0.044, -0.24),
        (1.17, 0.029, 0.045, -0.06),
        (1.106, 0.031, 0.040, 0.032),
        (1.038, 0.041, 0.039, 0.21),
    ):
        local = z - y - tilt * (x - 0.033)
        panel = bell(x - width, 0.036) * ramp(0.098, 0.069, x)
        front += (5.7 if y > 1.06 else 3.5) * panel * bell(local, h)
        front -= 1.6 * panel * bell(local + h, 0.006)
    front -= 2.6 * bell(x, 0.007) * bell(z - 1.149, 0.137)
    oblique = x - 0.077 - 0.15 * (z - 1.08)
    front -= 2.75 * bell(oblique, 0.009) * bell(z - 1.14, 0.093)
    front += 3.7 * bell(oblique - 0.036, 0.026) * bell(z - 1.11, 0.104)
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
    cap = bell(shoulder, 0.05) * bell(z - 1.4, 0.073)
    # Place the tendon groove between the two heads of the deltoid, then
    # let the fibres converge toward the insertion on the outer arm.
    front += 5.2 * cap
    front -= 1.83 * bell(shoulder - 0.001 - 0.36 * (z - 1.327), 0.009) * bell(z - 1.39, 0.069)
    front += 1.24 * bell(shoulder + 0.016 - 0.31 * (z - 1.327), 0.012) * bell(z - 1.384, 0.049)
    back += 6.1 * cap
    front += 6.4 * bell(shoulder + 0.002, 0.034) * bell(z - 1.266, 0.091)
    front -= 2.7 * bell(z - 1.332 + 1.12 * shoulder, 0.015) * bell(shoulder, 0.055)
    back += 5.5 * bell(shoulder, 0.039) * bell(z - 1.29, 0.097)
    back -= 2.5 * bell(shoulder + 0.21 * (z - 1.233), 0.011) * bell(z - 1.227, 0.079)
    forearm = x - 0.266 + 0.24 * (z - 1.06)
    front += 4.1 * bell(forearm - 0.014, 0.021) * bell(z - 1.031, 0.083)
    front -= 2.0 * bell(forearm + 0.009, 0.009) * bell(z - 1.014, 0.09)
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
    front += 2.3 * bell(leg, 0.026) * bell(z - 0.481, 0.032)
    front += 2.3 * bell(leg - 0.011, 0.016) * bell(z - 0.364, 0.102)
    back += 4.3 * bell(leg + 0.026, 0.032) * bell(z - 0.345, 0.073)
    front -= 2.3 * bell(leg + 0.013, 0.009) * bell(z - 0.593, 0.067)
    front += 2.5 * bell(leg + 0.029, 0.018) * bell(z - 0.538, 0.046)
    back += 4.4 * bell(leg - 0.024, 0.029) * bell(z - 0.337, 0.096)
    back -= 2.2 * bell(leg, 0.013) * bell(z - 0.392, 0.042)
    back -= 2.2 * bell(leg, 0.024) * bell(z - 0.631, 0.095)
    return front, back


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
    bend[:, 1] = front * (0.015 * biceps - 0.005 * tendon - 0.008 * crease + 0.005 * lower)
    bend[:, 1] -= back * (0.011 * crease + 0.0025 * biceps)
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
