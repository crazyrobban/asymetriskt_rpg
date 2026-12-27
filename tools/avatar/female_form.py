"""Adult female proportions on the shared rig. Landmarks below are in millimetres."""

import numpy as np

from anatomy import bell, ramp
from surface import relax_region


def face(surface, defaults, edges):
    """Work on the neutral female face after subdivision. Leave slider ranges intact."""
    keys = surface.keys
    neutral = surface.p + keys["Female"] + sum(keys[name] * value for name, value in defaults.items())
    x, y, z = (neutral * 1000).T
    r, sign = abs(x), np.sign(x)
    front = ramp(24, 80, y)
    side = ramp(5, 50, r) * ramp(-3, 37, y)
    # Carry the lower face down from the bridge. Ease into the ear and neck
    # so the contour remains continuous below the angle of the jaw.
    dz = -8.7 * ramp(1690, 1651, z) * ramp(1545, 1581, z) * (0.32 + 0.68 * front)
    angle = bell(z - 1610 - 0.18 * (r - 44), 36) * side
    chin = bell(z - 1592, 24) * ramp(12, 72, y)
    cheek = bell(z - 1660, 22) * front
    cheek_pad = bell(z - 1651, 38) * bell(r - 46, 26) * ramp(11, 64, y)
    dx = -2.1 * angle - 2.6 * chin * ramp(8, 34, r)
    dx += 3.35 * cheek_pad + 3.7 * side * bell(z - 1681, 44)
    dy = 2.29 * cheek * bell(r - 39, 23) + 3.99 * cheek_pad
    dy -= 1.15 * chin * bell(x, 19)
    dz += 1.8 * angle + 1.1 * chin

    # Bring the lids and globes forward together and soften the brow shelf.
    # Use a broad plateau so the wet line stays closed through a blink.
    orbit = ramp(6, 17, r) * ramp(60, 44, r) * ramp(1665, 1680, z) * ramp(1706, 1696, z) * front
    brow = bell(z - 1706, 9.5) * bell(r - 32, 25) * front
    dx += (1.29 + 0.092 * (r - 30)) * orbit
    dz -= (0.011 * (r - 31) + 1.92) * orbit + 0.22 * brow
    dy += 3.96 * orbit - 5.1 * brow
    dy += 1.35 * bell(z - 1677, 4.7) * bell(r - 32, 18) * front
    dy -= 0.39 * bell(z - 1671, 4.1) * bell(r - 31, 16) * front
    dy += 1.86 * bell(z - 1670, 10.1) * bell(r - 29, 21) * front
    dz += 1.44 * bell(z - 1693, 5.7) * bell(r - 32, 13) * front
    dy += 1.28 * bell(z - 1669, 9.0) * bell(r - 29, 19) * front
    dy -= 0.75 * bell(z - 1686, 11) * bell(r - 18, 8) * front

    # A continuous dorsum, rounded tip and distinct alar wings. Rotate the
    # nostril rims down over the opening instead of painting on a dark spot.
    bridge = bell(z - 1679, 18) * bell(x, 11) * front
    tip = bell(z - 1660, 10.1) * ramp(108, 121, y) * bell(x, 12)
    ala = bell(z - 1654, 6.7) * bell(r - 13.7, 4.4) * ramp(99, 108, y)
    rim = bell(z - 1654, 5.0) * ramp(111, 121, y) * bell(r - 8, 5.5)
    dx += 2.28 * ala + (0.64 * tip + 0.51 * rim) * ramp(0, 6, r)
    dy += 0.27 * tip + 3.94 * ala - 3.12 * bridge
    dx -= 0.89 * ramp(1, 7, r) * bell(r - 8, 7.3) * bridge
    dy -= 2.85 * bell(r - 10.1, 3.2) * bell(z - 1661, 7.6) * ramp(105, 113, y)
    dz -= 2.68 * tip + 1.57 * ala + 1.56 * rim
    dz -= 1.37 * bell(r, 5.5) * bell(z - 1651, 6.8) * front
    dy -= 1.9 * bell(z - 1644, 6.0) * bell(r, 11) * front
    dz += 0.47 * bell(z - 1644, 4.5) * bell(r, 12) * front
    # Break the straight line from tip to cheek with a rounded rim and
    # an inset crease at its attachment. Leave the septum in the centre.
    wing = bell(r - 14.5, 5.3) * bell(z - 1657, 5.6) * ramp(100, 109, y)
    crease = bell(r - 18.5, 2.9) * bell(z - 1653, 5.9) * ramp(91, 103, y)
    dy += 2.0 * wing - 1.86 * crease
    dx -= 0.73 * bell(r - 11.4, 4.6) * bell(z - 1654, 5) * ramp(113, 119, y)
    dz -= 0.87 * bell(r - 10.3, 6.7) * bell(z - 1655, 4.1) * ramp(110, 117, y)

    # Shape the philtrum, Cupid's bow and lower lip without separating the
    # two matching edge loops along the mouth.
    mouth = bell(z - 1626, 15) * bell(x, 27) * front
    bow = bell(z - 1634, 5.4) * ramp(101, 112, y)
    dx += 2.98 * mouth * ramp(3, 20, r)
    dy -= 2.11 * mouth
    dy += 2.85 * bell(z - 1620, 5.7) * bell(x, 16) * front
    dy += bow * (0.95 * bell(r - 5, 3.6) - 0.61 * bell(x, 3.1))
    dz += bow * (0.95 * bell(r - 5, 3.6) - 0.43 * bell(x, 3.1))
    dz += 3.25 * bell(r - 21, 8) * bell(z - 1626, 12) * front
    dz += 2.02 * mouth
    dz -= 0.94 * np.tanh((z - 1626) * 0.25) * mouth
    dy -= 0.93 * bell(z - 1621, 7.7) * bell(x, 21) * front
    seam = surface.rest[:, 2] * 1000 - 1610 + 1.3 * ramp(9, 21, r)
    dz -= 0.84 * np.tanh(seam * 1.6) * bell(seam, 5.5) * ramp(28, 20, r) * front
    sculpt = neutral + np.column_stack((dx * sign, dy, dz)) * 0.001
    nose = bell(z - 1656, 9.4) * ramp(22, 14, r) * ramp(97, 113, y)
    jaw = bell(z - 1601, 25) * bell(r - 33, 22) * front * ramp(17, 26, r)
    relax_region(edges, sculpt, nose + 0.6 * jaw, 9)
    refine_nose(sculpt)
    relax_region(edges, sculpt, nose + 0.39 * bell(z - 1653, 10.1) * bell(r - 15, 5.2) * front, 6)
    # Round the lower edge of the nostril away from the dome of the nose.
    a, b, c = (sculpt * 1000).T
    width = abs(a)
    lobule = bell(width - 13.9, 3.8) * bell(c - 1648, 4.7) * ramp(103, 113, b)
    fold = bell(width - 9.4, 3.7) * bell(c - 1644, 6.4) * ramp(105, 113, b)
    sill = bell(width - 11.6, 6.7) * bell(c - 1641, 4.1) * ramp(104, 113, b)
    dome = bell(width, 7.7) * bell(c - 1648, 6.3) * ramp(113, 120, b)
    sculpt[:, 0] += 0.001 * np.sign(a) * (1.64 * lobule - 0.37 * fold)
    sculpt[:, 1] += 0.001 * (1.12 * lobule - 2.33 * fold - 3.03 * sill + 0.92 * dome)
    sculpt[:, 2] += 0.001 * (0.06 * lobule + 0.28 * sill + 0.42 * fold - 1.17 * dome)
    # Ease the straight side of the bridge into the alar crease.
    slope = bell(width - 13, 6.0) * bell(c - 1658, 8.0) * ramp(96, 111, b)
    sculpt[:, 1] -= 0.00244 * slope
    relax_region(edges, sculpt, nose, 4)
    keys["Female"] += sculpt - neutral

    # Keep the movable lower face and cheek pads independent of the skull,
    # lashes and brow roots. Oval is the neutral, zero-weight contour.
    pad = bell(z - 1639, 33) * bell(r - 41, 26) * front * ramp(1675, 1664, z)
    edge = ramp(3, 36, r) * bell(z - 1603, 39) * ramp(22, 72, y)
    keys["Contour_Heart"] = np.column_stack((
        sign * (1.4 * cheek * side - 1.65 * angle - 1.26 * edge),
        0.72 * pad + 1.5 * chin, -1.6 * chin + 0.84 * angle,
    )) * 0.001
    fullness = bell(z - 1633, 46) * bell(r - 43, 36) * side * ramp(1679, 1661, z)
    shorten = ramp(1665, 1594, z) * ramp(1543, 1581, z) * ramp(7, 51, y)
    keys["Contour_Round"] = np.column_stack((
        sign * (1.1 * angle + 2.9 * fullness + 1.2 * edge),
        1.73 * fullness, 2.9 * shorten,
    )) * 0.001
    keys["Contour_Angular"] = np.column_stack((
        sign * (3.4 * angle + 2.1 * edge + 1.6 * cheek * side),
        2.0 * chin - 1.8 * pad, -2.6 * angle - 1.4 * chin,
    )) * 0.001


def refine_nose(sculpt):
    """Keep the rounded tip distinct from the softer wings after relaxing the bridge."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    ridge = bell(z - 1651, 8.8) * bell(x, 6.4) * ramp(110, 122, y)
    wing = bell(z - 1649, 5.1) * bell(r - 13.8, 3.2) * ramp(99, 110, y)
    groove = bell(z - 1650.5, 6.1) * bell(r - 10.7, 2.7) * ramp(104, 118, y)
    rim = bell(z - 1644, 4.7) * bell(r - 10, 5.8) * ramp(111, 118, y)
    base = bell(z - 1646, 8.3) * ramp(7.5, 14.0, r) * ramp(100, 114, y)
    sculpt[:, 0] += 0.001 * np.sign(x) * (1.44 * wing - 0.86 * groove - 1.7 * base)
    sculpt[:, 1] += 0.001 * (0.66 * ridge + 1.3 * wing - 2.4 * groove - 4.0 * base)
    sculpt[:, 2] += 0.001 * (0.92 * ridge - 0.75 * rim + 1.09 * wing + 1.1 * base)
    dome = bell(z - 1651, 14) * ramp(103, 120, y) * bell(r, 18)
    sculpt[:, 1] -= 0.0043 * dome
    sculpt[:, 2] += 0.0018 * dome
    # Turn the alar rim under the wing and soften the columella. The
    # outer edge of the nostril sits below the middle of the rounded tip.
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    wing = bell(r - 14, 7.6) * bell(z - 1649, 10.1) * ramp(96, 109, y)
    outer = bell(r - 12, 4.2) * bell(z - 1645, 5.8) * ramp(107, 112, y)
    tip = bell(r, 9.5) * bell(z - 1649, 6.1) * ramp(110, 120, y)
    sill = bell(z - 1639, 6.3) * bell(r, 17) * ramp(96, 105, y)
    flare = bell(r - 15.1, 4.1) * bell(z - 1646, 5.2) * ramp(96, 106, y)
    bevel = bell(r - 9.6, 3.2) * bell(z - 1649, 6.1) * ramp(106, 113, y)
    arch = bell(r - 8.7, 3.9) * bell(z - 1643, 4.7) * ramp(103, 113, y)
    sculpt[:, 0] -= 0.001 * np.sign(x) * (2.15 * wing + 1.95 * outer - 2.21 * flare)
    sculpt[:, 1] += 0.001 * (1.85 * tip + 0.58 * outer + 1.09 * sill + 3.16 * flare - 1.47 * bevel)
    sculpt[:, 2] += 0.001 * (1.1 * sill - 1.94 * outer + 0.6 * tip - 1.29 * flare + 0.79 * arch)


def physique(surface):
    """Shape complete builds before splitting off the sleeves and trouser legs."""
    x, y, z = (surface.rest * 1000).T
    r, sign = abs(x), np.sign(x)
    # Use the weights of the fitted arm, so fingers hanging at thigh level
    # never acquire hip width. Keep both wrists on the existing grip sockets.
    arm = 1 - surface.colors[:, 2]
    trunk = 1 - arm
    front, back = ramp(5, 75, y), ramp(0, -70, y)
    shoulder = ramp(1150, 1330, z) * ramp(1545, 1455, z)
    upper = arm * ramp(882, 1120, z) * ramp(1525, 1440, z)
    side = ramp(35, 155, r) * trunk
    waist = bell(z - 1115, 114)
    hip = bell(z - 863, 119) * side
    seat = bell(z - 876, 109) * trunk * back
    thigh = bell(z - 697, 140) * trunk
    medial = ramp(110, 38, r) * ramp(0, 29, r)
    elbow = arm * bell(z - 1185, 142)
    deltoid = arm * bell(z - 1398, 92)
    chest = trunk * bell(z - 1309, 79) * front
    flank = front * trunk * ramp(186, 120, r)
    knee = bell(z - 494, 77) * trunk
    quad = bell(r - 92 - 0.36 * (z - 550), 16) * bell(z - 598, 90)
    inner = bell(z - 582, 70) * ramp(107, 45, r)
    patella = bell(z - 531 - 0.59 * (r - 106), 18) * bell(r - 118, 36)
    shin = bell(z - 342, 102) * front * trunk
    lateral = np.clip((r - 105) / 54, -1, 1)
    calf = bell(z - 322 - 18 * lateral, 91) * trunk
    tendon = bell(r - 114, 22) * bell(z - 450, 49) * front
    cap = bell(r - 108, 27) * bell(z - 494, 31) * front
    for key, fit, fat in (
        ("Female", 0, 0), ("Female_Fit", 1, 0),
        ("Female_Fat", 0, 1), ("Female_Soft", 0.44, 1),
    ):
        # A narrower rib cage, a round cap over the shoulder and a gentler
        # transition from the clavicle into the side of the neck.
        dx = -(13 + 3 * fit) * side * shoulder - (29 + 3 * fit - 5 * fat) * upper
        dx -= shoulder * (7 + 3 * fit) * ramp(127, 244, r)
        dx += 12.0 * bell(z - 1466, 70) * ramp(151, 221, r)
        dx -= (5 + 6 * fit) * side * bell(z - 1240, 125)
        dx -= (17 + 7 * fat - 8 * fit) * side * waist
        dx -= (5 + 6 * fit) * ramp(10, 52, r) * bell(z - 1520, 60) * ramp(165, 70, r)
        dx -= 4 * upper * bell(z - 1100, 114) * fit
        dy = 6.1 * (1 - fat) * flank * waist + 15.0 * back * trunk * bell(z - 1138, 136)
        dz = -3.0 * bell(z - 1466, 78) * bell(r - 154, 78)
        dz -= 7.3 * shoulder * ramp(172, 235, r)
        dx -= 4.5 * elbow * ramp(222, 288, r)
        dy -= (10 * elbow + 5.3 * deltoid) * np.clip(y / 51, -1, 1)
        dz += 23 * elbow + 7.0 * arm * bell(z - 974, 110)

        # A continuous fabric panel over the rib cage, with a tighter
        # elastic band where it comes back to the ribs.
        dy += chest * (9.3 + 16 * bell(r - 73, 52) - 7.0 * bell(r, 18))
        dy -= 6.5 * flank * bell(z - 1207, 26)
        dz += 14 * chest

        # Spread weight around the pelvis and upper leg, keeping the
        # adductors clear of the opposite leg when the feet pass each other.
        dx += (14 + 6 * fit + 22 * fat) * hip
        dx += (-9 + 11 * fat) * side * bell(z - 996, 79)
        dx += (1 + 20 * fat) * thigh * ramp(93, 164, r)
        dx -= (22 - 3 * fat - 6 * fit) * thigh * medial
        dx -= (8 - 3 * fat - 4 * fit) * ramp(82, 16, r) * ramp(0, 28, r) * bell(z - 786, 88)
        dx -= 10 * bell(z - 777, 54) * ramp(0, 20, r) * ramp(70, 30, r) * (1 - fat) * (1 - 0.35 * fit)
        dx += (5.0 + 2.4 * fit) * knee + 3.9 * calf * lateral
        dx += 4.9 * ramp(84, 150, r) * bell(z - 558, 81) * trunk
        dx -= 3.1 * ramp(86, 145, r) * bell(z - 409, 60) * trunk
        dy -= (11 + 7 * fit + 22 * fat) * seat * (0.34 + 0.66 * bell(r - 84, 66))
        dy += (9.0 * bell(r, 19) + 10 * bell(z - 791 + 0.13 * r, 22)) * seat
        dy -= (16 + 11 * fat - 3 * fit) * back * thigh
        dy += (6 + 5 * fat) * thigh * front
        dy += 2.9 * front * trunk * bell(z - 1040, 66)
        dz += trunk * (18 * bell(z - 877, 145) + 29 * bell(z - 490, 180))
        dy -= trunk * (18 * bell(z - 438, 160) + 7.1 * bell(z - 638, 115))
        # Round the patella, then taper into the tendon and the higher
        # outer calf. Ease the deep quadriceps cleft at full fitness.
        dy -= 4.2 * fit * front * knee * bell(r - 73, 21)
        dy += fit * ramp(12, 48, y) * (8.9 * quad + 6.7 * patella - 15.0 * inner)
        dy += 3.8 * cap + 3.2 * tendon - 3.7 * calf * back
        dy += (6.9 - 3.7 * fit) * front * bell(z - 568, 74) * bell(r - 101, 57)
        dy -= 4.2 * fit * shin * bell(r - 104, 17)
        delta = np.column_stack((sign * dx, dy, dz)) * 0.001
        surface.keys[key] += delta * (ramp(1546, 1510, z) * ramp(179, 295, z))[:, None]
