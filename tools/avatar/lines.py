"""Fine relief on the facial projection, in millimetres from the eyes."""

import numpy as np
from anatomy import bell, ramp


def bake_lines():
    # Keep these coordinates in step with complexion.gdshader.
    x = (np.arange(720)[None, :] + 0.5) * 0.25 - 90.0
    z = (np.arange(1024)[:, None] + 0.5) * 0.25 - 128.0
    u = np.abs(x)
    a = 0.53 * np.sin(0.29 * x + 0.4 * z)
    b = 0.82 * np.cos(0.15 * x + 0.071 * z)
    wave = 0.32 * a + 0.36 * b + 0.17 * np.sin(0.86 * x - 0.26 * z)
    detail = np.zeros_like(x + z)
    tone = np.zeros_like(detail)
    tissue = np.zeros_like(detail)

    def furrow(line, limit, width, depth):
        ridge = bell(line - width * 1.52, width * 1.48)
        groove = bell(line, width)
        detail[:] += (0.53 * ridge - groove) * limit * depth
        tone[:] -= (0.12 * groove + 0.056 * bell(line, width * 3.2)) * limit * depth

    # Forehead wrinkles taper into the temples, with a shallower secondary line.
    for i, (h, span, depth) in enumerate(
        ((24, 26, 0.38), (32, 34, 0.5), (39, 47, 0.44), (49, 42, 0.35), (55, 32, 0.21))
    ):
        l = z - h - 0.94 * np.cos(0.11 * x + 0.6 * i) + 0.0023 * x * x + wave
        mask = bell(x + 5 * np.sin(i), span) * (0.76 + 0.22 * np.cos(0.25 * x + i))
        furrow(l, mask, 0.46, depth)
        furrow(l - 2.0 + 0.45 * b, mask, 0.32, depth * 0.29)
    # Pinch above the nose and crease where the eyelids meet the orbit.
    furrow(u - 4.4 - 0.004 * (z - 8) ** 2 + 0.42 * a, bell(z - 16.0, 9.0), 0.84, 0.88)
    furrow(u - 7.5 - 0.24 * (z - 17) + 0.25 * b, bell(z - 17.0, 8.0), 0.65, 0.43)
    furrow(z - 6 - 0.055 * u * u + 0.6 * a, bell(x, 6.0), 0.54, 0.48)
    eye = u - 32.0
    upper = z - 8 + 0.022 * eye**2 + 0.32 * wave
    furrow(upper, bell(eye, 13.8), 0.56, 0.84)
    lower = z + 11.1 - 0.017 * eye**2 - 0.092 * eye + wave * 0.42
    furrow(lower, bell(eye, 14.4), 0.56, 0.88)
    furrow(lower + 2.6 + 0.21 * eye, bell(eye - 4, 9.3), 0.43, 0.44)
    for i, slope in enumerate([0.19, -0.12, -0.38]):
        furrow(z + 1.6 + i * 1.9 - slope * (u - 47.0) + 0.69 * wave, bell(u - 52.0, 7.1), 0.43, 0.49)
    tone -= 0.15 * bell(z + 0.7, 9.2) * bell(eye, 18.3)
    tone -= 0.095 * bell(z + 4.0, 3.8) * bell(eye + 11, 8.0)
    tone -= 0.16 * bell(z - 9.0 - 0.19 * (u - 21.0), 4.7) * bell(eye + 8.0, 14.0)
    tone += 0.052 * bell(z + 14.0, 6.1) * bell(eye - 8.0, 12.6)
    # Cheek plane, subtle nasolabial and philtrum folds and narrow lip grooves.
    cheek = z + 35.0 - 0.27 * (u - 47.0)
    tone -= 0.118 * bell(cheek + 10, 11.0) * bell(u - 58.0, 13.0)
    tone += 0.049 * bell(cheek - 5.0, 12.0) * bell(u - 42.0, 22.0)
    fold = u - 21.0 + 0.56 * (z + 58) + 0.004 * (z + 58) ** 2 + 0.4 * wave
    furrow(fold, bell(z + 63.0, 14.0), 1.13, 0.53)
    furrow(u - 4.3 + 0.19 * (z + 62), bell(z + 62, 6.0), 0.71, 0.32)
    furrow(z + 92.5 - 0.008 * x * x, bell(x, 14.0), 1.4, 0.74)
    lip = bell(z + 78.7, 7.2) * bell(x, 21.0)
    detail += lip * 0.095 * np.cos(x * 3.81 + 0.38 * x * np.sin(0.2 * z) + wave)
    tissue += 0.38 * lip + 0.26 * bell(z + 30, 17.0) * bell(u - 49.0, 17.0)
    tissue += 0.43 * bell(z + 39.0, 12.3) * bell(x, 16.0)
    # Smooth masks run out before the back of the head or the neck seam.
    weight = ramp(85.0, 68.0, u) * ramp(-124.0, -100.0, z) * ramp(96.0, 71.0, z)
    return np.stack((0.5 + 0.47 * detail * weight, 0.5 + tone * weight, tissue * weight), 2)
