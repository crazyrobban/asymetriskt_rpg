"""Adult female proportions on the shared rig. Landmarks below are in millimetres."""

import numpy as np

from anatomy import bell, ramp
from surface import relax_region

EYE_SPREAD = 0.74
EYE_LIFT = -0.31


def face(surface, edges):
    """Work on the neutral female face after subdivision. Leave slider ranges intact."""
    keys = surface.keys
    neutral = surface.p + keys["Female"]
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
    dy = 1.77 * cheek * bell(r - 39, 23) + 2.37 * cheek_pad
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

    # Soften the transition from the base of the nose to the philtrum.
    dz -= 1.23 * bell(r, 7.5) * bell(z - 1651, 6.8) * front
    dy -= 1.9 * bell(z - 1644, 6.0) * bell(r, 11) * front
    dz += 0.47 * bell(z - 1644, 4.5) * bell(r, 12) * front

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
    relax_region(edges, sculpt, nose, 5)
    finish_face(sculpt, edges)
    profile(sculpt, edges)
    alar_rim(sculpt, edges)
    round_ear(sculpt)
    fit_blink(keys, sculpt)
    orbital_arc(sculpt, keys)
    support_cheeks(keys, sculpt)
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


def orbital_arc(sculpt, keys):
    """Shift the eye, lash roots and socket together, including the closed pose."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    orbit = ramp(3, 17, r) * ramp(69, 51, r) * ramp(42, 78, y)
    orbit *= ramp(1657, 1678, z) * ramp(1728, 1696, z)
    # Open the almond at its centre. Reverse the added aperture on closure
    # so both rims still land together at the end of the blink.
    centre = bell(r - 33.3, 12.5) * orbit
    arch = z - 1691.7 + 0.020 * (r - 34)**2
    shelf = z - 1681.9 - 0.012 * (r - 33)**2
    aperture = (0.63 * bell(arch, 4.4) - 0.46 * bell(shelf, 3.7)) * centre
    keys["Lid_Seal"][:, 2] -= aperture * 0.001
    sculpt[:, 0] += 0.001 * EYE_SPREAD * np.sign(x) * orbit
    sculpt[:, 2] += 0.001 * (EYE_LIFT * orbit + aperture)


def profile(sculpt, edges):
    """Flow the chin into the jaw, the upper cheeks into the temple."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    lower = ramp(8, 44, y) * ramp(1549, 1580, z)
    jaw = bell(z - 1600, 20.5) * bell(r - 47, 21) * ramp(13, 36, r) * lower
    chin = bell(z - 1592, 15) * bell(r, 24) * ramp(45, 93, y)
    underside = bell(z - 1581, 21) * bell(y - 54, 27) * ramp(47, 17, r) * lower
    temple = bell(r - 63, 24) * bell(z - 1697, 44) * ramp(11, 58, y)
    cheek = bell(r - 46, 23) * bell(z - 1658, 17.4) * ramp(25, 82, y)
    mid_face = bell(r - 56, 20) * bell(z - 1634, 25.8) * ramp(6, 51, y)
    brow = bell(r - 26, 34) * bell(z - 1706, 13) * ramp(1692, 1702, z) * ramp(55, 93, y)
    dx = 2.84 * jaw + 2.45 * temple + 1.47 * cheek + 1.94 * mid_face
    dy = 6.45 * chin + 2.74 * jaw + 2.05 * cheek - 0.92 * underside
    dy += 2.18 * brow + 0.91 * mid_face
    dz = -0.91 * jaw - 3.89 * chin + 4.21 * underside
    # Move the closed edges as a pair, easing the corners back into the cheeks.
    mouth = bell(r - 21.4, 10.1) * bell(z - 1621, 8.5) * ramp(79, 99, y)
    upper = bell(r, 18.5) * bell(z - 1628.7, 5.2) * ramp(90, 106, y)
    cushion = bell(r, 18) * bell(z - 1616, 5.8) * ramp(92, 102, y)
    dx += 0.21 * mouth
    dy += 0.94 * cushion + 0.83 * upper + 0.18 * mouth
    dz -= 3.08 * mouth + 0.13 * upper + 1.29 * cushion
    # Roll the lip forward between the two philtral columns. Ease the ridge
    # into the upper lip and let the lower lip curve down into a soft fold.
    front = ramp(91, 107, y)
    centre = bell(r, 5.2) * bell(z - 1625.5, 5.2) * front
    bow = bell(r - 5.3, 4.1) * bell(z - 1630, 4.4) * front
    dy += 1.04 * centre - 0.51 * bow
    dz -= 0.78 * bow + 0.21 * centre
    dy += (1.47 * bell(r, 19) + 0.47 * bell(r - 12, 5.5)) * bell(z - 1609, 5.2) * front
    dz -= (1.88 - 0.72 * bell(r, 7.9)) * bell(r, 21.3) * bell(z - 1606.5, 9.4) * ramp(79, 98, y)
    # A shallow dip between two small contact points, then one continuous
    # curve from the lower lip to the corner on each side.
    contact = bell(z - 1621.1, 5.45) * ramp(91, 104, y)
    dz += contact * (0.26 * bell(r - 5.6, 3.3) - 0.79 * bell(r, 8.6))
    dz += contact * (1.03 * bell(r - 13.7, 6.7) - 1.00 * bell(r - 21.8, 4.7))
    dy += contact * (2.03 * bell(r, 13.7) - 0.19 * bell(r - 16.4, 5.6))
    sculpt += np.column_stack((dx * np.sign(x), dy, dz)) * 0.001
    relax_region(edges, sculpt, np.maximum(jaw, underside), 4)


def round_ear(sculpt):
    """Turn the rim forward at the top and tuck the lobe toward the jaw."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    ear = ramp(59, 78, r) * ramp(36, 12, y) * ramp(-44, -15, y) * bell(z - 1665, 48)
    lobe = bell(z - 1643, 17)
    dx = -0.14 * (y - 5) - 5.41 * lobe + 0.48
    dy = 0.14 * (r - 73) + 2.64 * lobe - 3.20
    dz = 2.91 + 1.87 * lobe - 2.4 * ramp(1674, 1696, z)
    sculpt += np.column_stack((dx * np.sign(x), dy, dz)) * (0.001 * ear[:, None])


def fit_blink(keys, sculpt):
    """Match the upper rim to its new resting position on the lower lid."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    # The upper lid travels further around the fuller orbit. Bring the
    # lateral margin back as it descends so it also closes in profile.
    upper = ramp(0.0005, 0.0062, -keys["Blink"][:, 2])
    outer = bell(r - 43, 7.3)
    lower = bell(r - 37, 10.1) * bell(z - 1681.7, 3.2) * ramp(76, 91, y)
    delta = np.zeros_like(sculpt)
    delta[:, 1] = -upper * (0.59 + 0.97 * outer)
    delta[:, 2] = 0.33 * lower - upper * (0.74 + 0.83 * outer)
    keys["Lid_Seal"] = delta * 0.001


def support_cheeks(keys, sculpt):
    """Broader support for the cheek and jaw sliders on the narrower female skull."""
    x, y, z = (sculpt * 1000).T
    r, sign = abs(x), np.sign(x)
    pad = bell(r - 62, 18) * bell(z - 1651, 34) * ramp(16, 51, y) * ramp(1684, 1656, z)
    jaw = bell(r - 41, 28) * bell(z - 1602, 29) * ramp(-2, 47, y)
    jaw *= ramp(4, 29, r) * ramp(1563, 1589, z)
    cheek_delta = np.column_stack((sign * 6.9 * pad, 0.64 * pad, 1.2 * pad)) * 0.001
    jaw_delta = np.column_stack((sign * 8.7 * jaw, -1.6 * jaw, -2.6 * jaw)) * 0.001
    keys["Cheek_Pad"] = cheek_delta - keys["Cheeks"]
    keys["Jaw_Line"] = (jaw_delta - keys["Jaw"]) * ramp(1666, 1621, z)[:, None]


def eyelids(r, y, z, front):
    """Offset the folded margins before projecting the brow and lash roots."""
    # Ease the lower orbital pad into the cheek.
    orbit = bell(r - 35, 22) * front
    dx = 0.051 * (32 - r) * orbit * bell(z - 1686, 12)
    dy = -2.25 * orbit * bell(z - 1676, 7.7) + 0.58 * orbit * bell(z - 1664, 9.2)
    dy -= 3.06 * bell(r - 51, 11.6) * bell(z - 1686, 14) * front
    dy -= 0.87 * bell(r - 40, 14) * bell(z - 1684, 6) * front
    dz = 0.082 * (r - 32) * bell(z - 1688, 12) * ramp(6, 17, r) * ramp(65, 53, r) * front
    dz += 0.53 * bell(r - 44, 9.5) * bell(z - 1683, 5.6) * front
    dz -= 0.13 * bell(r - 31, 11) * bell(z - 1680, 5.6) * front
    dz += 0.18 * bell(r - 32, 13) * bell(z - 1693, 5.9) * front

    # A gentle fold above the eye and a rounded edge below it. The
    # lateral corner stays slightly above the inner corner.
    along = r - 33
    contour = bell(along, 16.4) * ramp(10, 20, r) * ramp(61, 47, r) * front
    upper = z - 1693 + 0.019 * along**2 - 0.048 * along
    lower = z - 1681.6 - 0.020 * along**2
    dy += contour * (0.74 * bell(upper - 1.5, 1.8) - 1.18 * bell(upper - 4.1, 1.7))
    dy += contour * (0.72 * bell(lower + 2.45, 2.51) - 0.38 * bell(lower + 5.3, 2.53))
    dz -= 0.64 * contour * bell(upper, 3.5)
    dz -= 0.82 * bell(r - 38, 6.8) * bell(z - 1692.3, 5) * front
    dz -= 0.08 * bell(r - 31, 7.1) * bell(z - 1681.6, 4.9) * front
    dz += 0.48 * bell(r - 25.0, 5.3) * bell(z - 1689, 4) * front
    dz += 0.64 * contour * bell(lower, 3.1)
    dz -= 0.35 * bell(r - 40, 10.1) * bell(z - 1682, 4.8) * front
    dz -= 0.53 * bell(r - 47, 7.3) * bell(z - 1686, 8.1) * front
    dz += 0.17 * bell(r - 20, 8.3) * bell(z - 1686, 8.5) * front
    corners = bell(z - 1687, 9.2) * front
    dx += (1.57 * bell(r - 17, 7.6) - 1.39 * bell(r - 48, 7.6)) * corners
    dy += 0.68 * bell(z - 1685, 6) * bell(r - 23, 8) * front
    dy += (1.02 * bell(r - 45, 10) + 0.55 * bell(r - 19, 9)) * bell(z - 1687, 9) * front

    temple = ramp(49, 62, r) * bell(z - 1682, 13) * ramp(24, 58, y)
    dx += 1.16 * temple
    dy += 1.48 * temple
    return dx, dy, dz


def finish_face(sculpt, edges):
    """Round the chin and cheeks while preserving the rim of the lips and lids."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    front = ramp(24, 80, y)
    dx, dy, dz = eyelids(r, y, z, front)
    jaw = ramp(4, 28, r) * ramp(15, 60, y)
    dx -= 1.85 * bell(z - 1619, 35) * bell(r - 56, 22) * jaw
    dx += 1.26 * bell(z - 1634, 19) * bell(r - 46, 20) * jaw
    dx += 1.7 * bell(z - 1597, 17) * bell(r - 28, 16) * jaw
    dy += 2.16 * bell(z - 1598, 20) * bell(r - 28, 14) * front
    dy += 1.48 * bell(z - 1606, 6.6) * bell(r, 21) * front
    dz += 2.08 * bell(z - 1580, 18) * ramp(9, 68, y)
    dz += 0.71 * bell(z - 1598, 16) * bell(r - 45, 16) * jaw
    dx += 1.02 * jaw * bell(r - 42, 15) * bell(z - 1603, 12)
    dx -= 0.82 * jaw * bell(r - 30, 17) * bell(z - 1587, 11)
    dy += 0.95 * bell(r, 17) * bell(z - 1594, 8.3) * front
    dy += 1.22 * bell(r - 42, 15) * bell(z - 1629, 18) * front
    dx += 1.04 * bell(r - 59, 14) * bell(z - 1634, 17) * jaw
    dy -= 1.76 * bell(r - 57, 14) * bell(z - 1651, 16) * front

    # Carry the corners out into the cheeks without pinching the mouth.
    mouth = bell(z - 1620, 10) * bell(r - 21, 12) * ramp(85, 100, y)
    dx -= 2.18 * ramp(0, 13, r) * mouth
    dy += 0.88 * mouth
    dy -= 1.43 * bell(z - 1626, 6) * bell(r, 17) * ramp(103, 111, y)
    dz -= 0.85 * mouth
    dz += 0.47 * bell(z - 1614, 7.1) * bell(r, 12) * front
    dz += 0.24 * bell(r - 24, 6.2) * bell(z - 1622, 8.1) * front
    dz += 0.64 * bell(r, 12) * bell(z - 1621, 3.45) * front
    dy += 0.56 * bell(r - 7, 8) * bell(z - 1627, 6) * front
    dz += 0.16 * bell(r - 5, 3.7) * bell(z - 1627, 5) * front
    dy += 1.06 * bell(r - 20, 6.2) * bell(z - 1622, 7.1) * front
    dy -= 0.51 * bell(r - 4.8, 6.4) * bell(z - 1634, 4.4) * front
    dz += 0.68 * bell(r - 2, 24) * bell(z - 1621, 16) * front
    dz += 1.18 * bell(r - 27, 5.6) * bell(z - 1621, 6.4) * front
    sculpt += np.column_stack((dx * np.sign(x), dy, dz)) * 0.001

    # Relax the broad surfaces while leaving the mobile edges alone.
    cheek = ramp(13, 30, r) * ramp(1678, 1663, z) * ramp(1550, 1581, z)
    cheek *= 1 - 0.91 * bell(r - 24, 8) * bell(z - 1620, 10)
    bottom = ramp(1613, 1600, z) * ramp(1555, 1584, z)
    mask = np.maximum(cheek, bottom) * ramp(13, 54, y)
    relax_region(edges, sculpt, mask, 10)
    ridge = bell(z - 1670, 24) * bell(r, 11) * front
    pad = bell(z - 1668, 10) * bell(r - 37, 25) * ramp(1679, 1672, z) * front
    temple = bell(r - 56, 9.5) * bell(z - 1677, 11.4) * ramp(48, 55, r) * front
    relax_region(edges, sculpt, np.maximum.reduce((ridge, pad, temple)), 8)


def refine_nose(sculpt):
    """Scoop the bridge into the tip and roll the alar rim down over each nostril."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    front = ramp(91, 108, y)
    bridge = bell(z - 1675, 23.8) * bell(r, 10.1) * front
    dome = bell(z - 1654, 13) * ramp(103, 120, y) * bell(r, 19.0)
    wall = bell(z - 1655, 12) * bell(r - 11.6, 6.4) * ramp(95, 116, y)
    wing = bell(z - 1647.1, 4.5) * bell(r - 14.6, 4.2) * ramp(98, 110, y)
    groove = bell(z - 1650.5, 6.7) * bell(r - 9.1, 3.3) * ramp(105, 117, y)
    rim = bell(z - 1645, 6.8) * bell(r - 9.3, 5.9) * ramp(110, 117, y)
    sill = bell(z - 1640, 5.3) * bell(r - 10.2, 7.3) * ramp(100, 108, y) * ramp(117, 110, y)
    base = bell(z - 1649, 10.4) * bell(r - 17.1, 10) * ramp(88, 106, y)
    scroll = bell(z - 1645.2, 4.2) * bell(r - 13.6, 3.4) * ramp(102, 111, y)
    crease = bell(z - 1649.4, 7.1) * bell(r - 18.4 + 0.045 * (z - 1645)**2, 2.8) * ramp(95, 105, y)
    tip = bell(r, 8.8) * bell(z - 1655.4, 8.3) * ramp(108, 121, y)

    # Work in the three axes of the neutral face. Positive X is away from
    # the midline, positive Y toward the camera and positive Z up.
    dx = -2.04 * base + 1.21 * wing - 0.32 * groove - 1.94 * rim - 1.04 * bridge + 0.91 * tip
    dy = -3.87 * bridge - 2.69 * dome - 4.68 * wall + 2.04 * wing - 2.56 * groove
    dy += 2.22 * sill - 1.71 * base - 2.18 * crease + 0.27 * tip
    dz = -1.42 * dome - 0.87 * rim + 2.05 * sill + 0.69 * wing - 2.55 * scroll
    dz += 1.21 * bell(r, 6.5) * bell(z - 1641.6, 6.3) * front
    dx += 0.41 * bell(r - 8.6, 4.0) * bell(z - 1649, 3.7) * ramp(110, 117, y)
    dy += 0.92 * bell(r - 6, 4.7) * bell(z - 1649, 5.0) * ramp(109, 119, y)
    dz -= 0.67 * bell(r, 7.3) * bell(z - 1649, 6) * ramp(100, 119, y)

    # Turn the edge under the alar wing where it meets the cheek.
    round_tip = bell(r, 7.9) * bell(z - 1651, 5.4) * ramp(109, 119, y)
    dy += 0.71 * round_tip
    dz -= 0.41 * round_tip
    curl = bell(r - 14.2, 4.6) * bell(z - 1644.1, 3.8) * ramp(99, 110, y)
    dy -= 1.43 * curl
    dx -= 0.94 * curl
    dz -= 0.41 * curl
    # Lead the high bridge into a rounded, slightly lifted tip. Its
    # highlight turns over the dome before meeting the recessed openings.
    cap = bell(z - 1650.8, 8.7) * bell(r, 11) * ramp(100, 117, y)
    arch = bell(z - 1649, 7.3) * bell(r - 11.6, 6.1) * ramp(97, 106, y)
    ala = bell(z - 1646, 6.4) * bell(r - 14.2, 5.4) * ramp(95, 106, y)
    septum = bell(z - 1640, 6.5) * bell(r, 6) * ramp(93, 110, y)
    lip = bell(z - 1644.8, 4.1) * bell(r - 10.1, 4.6) * ramp(103, 113, y)
    dx += 1.85 * cap + 1.18 * ala
    dy += 2.86 * cap + 2.44 * arch + 1.91 * ala + 0.61 * septum
    dz += 3.55 * cap + 1.62 * ala + 0.79 * septum - 1.33 * lip
    # Roll the wing under the nostril. A shallow furrow separates the
    # paired alar cartilages from the softer dome above the openings.
    cup = bell(z - 1646.8, 4.4) * bell(r - 13.9, 3.7) * ramp(103, 111, y)
    rim_edge = bell(z - 1644.8, 4.1) * bell(r - 9.3, 3.6) * ramp(99, 110, y)
    furrow = bell(z - 1649, 7.3) * bell(r - 9.4, 2.8) * ramp(104, 115, y)
    dy += 1.28 * cup - 1.73 * furrow + 0.75 * bell(z - 1658, 8.3) * bell(r, 7.8) * front
    dz += 1.12 * rim_edge - 0.52 * cup
    dy += 0.88 * bell(z - 1634.5, 6.1) * bell(r - 4.8, 2.41) * ramp(99, 109, y)
    sculpt += np.column_stack((dx * np.sign(x) * ramp(0, 6, r), dy, dz)) * 0.001


def alar_rim(sculpt, edges):
    """Round the wings over the nostrils on the finished profile."""
    x, y, z = (sculpt * 1000).T
    r = abs(x)
    front = ramp(98, 109, y)
    wing = bell(r - 13.5, 3.8) * bell(z - 1645.4, 4.4) * front
    dome = bell(r, 8.6) * bell(z - 1651, 7.8) * ramp(110, 122, y)
    sill = bell(r - 11.6, 4.6) * bell(z - 1641.3, 2.8) * ramp(102, 110, y) * ramp(115, 111, y)
    tip = bell(r - 5.9, 5.1) * bell(z - 1647.9, 6.3) * ramp(109, 117, y)
    # Curve the rim around the opening and let the outer edge turn under.
    rim = bell(r - 11.6, 4.3) * bell(z - 1644.5, 3.8) * ramp(109, 115, y)
    column = bell(r, 5.2) * bell(z - 1644, 5.4) * ramp(98, 114, y)
    curl = bell(r - 14.2, 3.1) * bell(z - 1642.1, 2.1) * ramp(103, 110, y)
    dx = 0.68 * tip - 0.72 * rim - 0.81 * curl
    dy = 1.54 * wing + 3.81 * sill + 0.22 * tip - 0.21 * dome
    dy -= 0.58 * rim + 1.33 * column + 1.04 * curl
    dz = 0.62 * dome + 0.83 * sill - 2.41 * tip + 2.55 * rim - 0.51 * wing
    dz -= 1.16 * column
    # Lower the inner edge and bring the sill forward beneath the roof.
    # This leaves an oval recess instead of a slit across the whole wing.
    inner = bell(r - 8.6, 3.6) * bell(z - 1644.9, 3.4) * ramp(110, 115, y)
    lip = bell(r - 10.1, 4.2) * bell(z - 1640.6, 2.4) * ramp(115, 109, y) * front
    dy += 1.83 * lip - 0.52 * inner
    dz -= 1.45 * inner
    sculpt += np.column_stack((dx * np.sign(x) * ramp(0, 3, r), dy, dz)) * 0.001
    side = bell(r - 11.6, 6.8) * bell(z - 1654.7, 9.0) * front
    relax_region(edges, sculpt, np.maximum(side, 0.66 * wing), 8)
    relax_region(edges, sculpt, np.maximum(rim, column), 5)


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
