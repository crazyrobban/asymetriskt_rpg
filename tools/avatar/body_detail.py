"""Bake fine body hair and anatomical landmarks in bind coordinates, in millimetres."""

import numpy as np
from anatomy import bell, ramp

# Same 350 mm by 1500 mm window as the muscle relief. Two samples per mm.
WIDTH, HEIGHT = 700, 3000


def growth(rng):
    """Short tapered arcs follow the chest, belly, forearm and shin."""
    x = rng.uniform(0, 350, 115000)
    z = rng.uniform(100, 1600, len(x))
    breast = bell(x - 68, 81) * bell(z - 1355, 65)
    trail = bell(x, 21 + 10 * np.cos(0.019 * z)) * bell(z - 1200, 223)
    stomach = bell(x - 40, 52) * bell(z - 1072, 51)
    arm = bell(x - 266 + 0.26 * (z - 1018), 49) * bell(z - 1022, 121)
    thigh = bell(x - 98, 86) * bell(z - 671, 138)
    shin = bell(x - 106, 52) * bell(z - 327, 146)
    follicle = breast + 1.7 * trail + 0.81 * stomach + 0.61 * arm + 0.91 * thigh + 1.11 * shin
    keep = np.flatnonzero(rng.random(len(x)) < 0.35 * follicle)
    # Let neighbouring hairs share a general direction without repeating a tile.
    angle = 0.24 * np.sin(x * 0.088 + z * 0.06) + 0.13 * np.cos(z * 0.18)
    angle += 2.45 * ramp(1180, 1375, z) * ramp(181, 108, x)
    angle += 0.96 * bell(z - 1066, 124) * ramp(139, 73, x)
    angle -= 0.6 * arm + 0.35 * shin
    angle = angle[keep] + rng.normal(0.0, 0.205, len(keep))
    length = rng.uniform(5.4, 16.8, len(keep))
    curl = rng.normal(0.265, 0.41, len(keep))
    value = rng.uniform(0.48, 1.0, len(keep))
    pattern = np.zeros((HEIGHT, WIDTH))
    for t in np.linspace(0, 1, 37):
        lateral = curl * (np.sin(4.5 * t) + 0.15 * np.sin(t * 11))
        dx = np.sin(angle) * length * t + np.cos(angle) * lateral
        dz = -np.cos(angle) * length * t + np.sin(angle) * lateral
        u, v = 2 * (x[keep] + dx), 2 * (z[keep] - 100 + dz)
        intensity = value * (1 - 0.97 * t * t)
        for i in [0, 1]:
            for j in [0, 1]:
                a, b = np.floor(u).astype(int) + i, np.floor(v).astype(int) + j
                amount = intensity * (1 - abs(u - a)) * (1 - abs(v - b))
                np.maximum.at(pattern, (b.clip(0, HEIGHT - 1), a.clip(0, WIDTH - 1)), amount)
    return pattern


def landmarks(x, z):
    """Broader recesses mark muscle insertions. Fine creases sit inside them."""
    axilla = bell(x - 164 - 0.175 * (1340 - z), 22) * bell(z - 1311, 61)
    pec = 1266 + 33 * ((x - 81) / 86) ** 2 + 19 * ramp(129, 165, x)
    extent = ramp(3, 34, x) * ramp(182, 149, x)
    fold = -0.54 * axilla - 0.33 * bell(z - pec, 9.9) * extent
    fold -= 0.28 * bell(z - pec + 9, 18) * bell(x - 137, 27)
    fold += 0.092 * bell(z - pec - 35, 38) * extent
    fold -= 0.063 * bell(z - pec + 7, 28) * extent
    fold -= 0.24 * bell(x, 7.3) * bell(z - 1341, 89)
    fold -= 0.21 * bell(x - 162 + 0.67 * (z - 1370), 12) * bell(z - 1391, 54)
    # Rib cage, serratus, lower obliques and pelvic rim.
    fold -= 0.115 * bell(x - 121, 34) * bell(z - 1229 - 0.6 * (x - 120), 44)
    for k in range(3):
        fold -= 0.174 * bell(x - 135 + k * 5, 28) * bell(z - 1230 + k * 33 - 0.61 * (x - 132), 7.6)
    fold -= 0.22 * bell(x - 119, 43) * bell(z - 1023 - 0.68 * (x - 109), 9)
    fold -= 0.114 * bell(x - 105, 34) * bell(z - 1040 - 0.48 * (x - 113), 18)
    for level, tilt in [(1207, -0.3), (1140, -0.14), (1075, -0.06)]:
        fold -= 0.174 * bell(x - 42, 44) * bell(z - level - tilt * (x - 43), 10)
    fold -= 0.143 * bell(x - 84 - 0.14 * (z - 1115), 14) * bell(z - 1151, 78)
    # Elbow pit and brachioradialis. Keep the two heads of the biceps distinct.
    elbow = x - 253 + 0.15 * (z - 1111)
    fold -= 0.143 * bell(elbow + 12, 19) * bell(z - 1181 + elbow, 73)
    fold -= 0.121 * bell(elbow, 34) * bell(z - 1122 + 0.27 * elbow, 12)
    fold -= 0.09 * bell(z - 1123 - 0.021 * elbow**2, 4.5) * bell(elbow, 27)
    fold += 0.239 * bell(elbow, 18) * bell(z - 1185, 65)
    fold -= 0.26 * bell(elbow - 19 - 0.09 * (z - 1193), 8) * bell(z - 1229, 87)
    fold += 0.208 * bell(elbow - 16 + 0.16 * (z - 1065), 14) * bell(z - 1055, 83)
    fold -= 0.22 * bell(elbow + 9 + 0.24 * (z - 1050), 6) * bell(z - 1057, 74)
    fold -= 0.193 * bell(elbow + 22 + 0.05 * (z - 978), 9) * bell(z - 980, 72)
    fold -= 0.31 * bell(x - 225 - 0.21 * (z - 1331), 38) * bell(z - 1320 + 0.85 * (x - 222), 13)
    fold -= 0.24 * bell(x - 219 - 0.39 * (z - 1322), 9) * bell(z - 1367, 42)
    fold -= 0.28 * bell(x - 210 + 0.41 * (z - 1279), 13) * bell(z - 1251, 68)
    fold += 0.15 * bell(x - 222, 34) * bell(z - 1374, 44)
    # Encircle the kneecap with an asymmetric fold. The medial teardrop
    # sits higher than the patellar tendon below the lower edge.
    dx = x - 103
    fold -= 0.202 * bell(dx + 41, 18) * bell(z - 502, 74)
    fold -= 0.213 * bell(dx - 42, 16) * bell(z - 503, 54)
    fold -= 0.296 * bell(dx + 12 - (z - 543) * 0.31, 10) * bell(z - 605, 65)
    fold += 0.258 * bell(dx + 25 - (z - 555) * 0.26, 17) * bell(z - 588, 55)
    fold += 0.159 * bell(dx - 23, 16) * bell(z - 605, 61)
    fold -= 0.267 * bell(dx - 21 - 0.061 * (z - 390), 7) * bell(z - 398, 99)
    fold -= 0.174 * bell(dx - 5 - 0.131 * (z - 350), 7) * bell(z - 319, 116)
    fold -= 0.102 * bell(z - 466 - 0.016 * dx * dx, 9.8) * bell(dx, 37)
    fold -= 0.195 * bell(z - 532 - 0.014 * dx * dx - 0.26 * dx, 9.6) * bell(dx, 39)
    fold += 0.172 * bell(dx + 19, 16) * bell(z - 343, 71)
    fold -= 0.199 * bell(dx + 25 - 0.12 * (z - 544), 15) * bell(z - 529 + 0.73 * dx, 12)
    fold -= 0.193 * bell(dx - 23, 12) * bell(z - 506 - 0.32 * dx, 32)
    fold -= 0.114 * bell(dx + 25, 16) * bell(z - 478 + 0.2 * dx, 26)
    fold += 0.173 * bell(dx - 6 - 0.155 * (z - 355), 7) * bell(z - 329, 87)
    fold -= 0.176 * bell(dx + 34 - 0.37 * (z - 411), 7) * bell(z - 427, 64)
    for i in [0, 1, 2]:
        crease = 489 + 7.8 * i + 0.009 * dx * dx + np.sin(0.22 * dx + i)
        fold -= 0.045 * bell(z - crease, 1.8) * bell(dx, 24)
    return fold


def bake():
    rng = np.random.default_rng(413)
    x = (np.arange(WIDTH)[None, :] + 0.5) * 0.5
    z = 100 + (np.arange(HEIGHT)[:, None] + 0.5) * 0.5
    # Independent strand fields keep the two sides from looking mirrored.
    # Green encodes both raised ridges and creases, with 0.75 at rest.
    return np.stack((growth(rng), 0.75 * (1.0 + landmarks(x, z)), growth(rng)), axis=2)
