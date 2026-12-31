"""Bake sculpt detail, pigment and exposed embers in the skull's bind UVs.

Run with Blender's bundled NumPy. Keep the high-frequency cuts and pores
in a mipmapped texture, leaving the mesh to carry the moving silhouette.
"""

from pathlib import Path

import bpy
import numpy as np


SIDE = 1536


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bell(x):
    return np.exp(-x*x)


def noise(rng, u, v, n):
    """Periodic lattice at n cycles, with cubic interpolation."""
    grid = rng.standard_normal((n, n), dtype=np.float32)
    x, y = u * n, v * n
    ix, iy = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    s = smooth(0, 1, x - ix.astype(np.float32))
    t = smooth(0, 1, y - iy.astype(np.float32))
    a = grid[iy % n, ix % n] * (1 - s) + grid[iy % n, (ix + 1) % n] * s
    b = grid[(iy + 1) % n, ix % n] * (1 - s) + grid[(iy + 1) % n, (ix + 1) % n] * s
    return (a * (1 - t) + b * t) * 1.3


def plates(rng, u, v, n):
    """Two distance fields distinguish the crown from the seam of each scale."""
    seeds = rng.random((n, n, 3), dtype=np.float32) * .82 + .09
    x, y = u * n, v * n
    ix, iy = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    x -= ix
    y -= iy
    nearest, other = np.full_like(x, 8), np.full_like(x, 8)
    stain = np.zeros_like(x)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            cells = seeds[(iy + i) % n, (ix + j) % n]
            d = (x - (cells[:, :, 0] + j))**2 + (y - (cells[:, :, 1] + i))**2
            stain = np.where(d < nearest, cells[:, :, 2], stain)
            other = np.minimum(other, np.maximum(nearest, d))
            nearest = np.minimum(nearest, d)
    return np.sqrt(nearest), np.sqrt(other) - np.sqrt(nearest), stain


def anatomy(a, z, weather):
    """Furrows follow the bone planes. Asymmetry comes from warped skin coordinates."""
    x = abs(a)
    orb = np.hypot((x - .45) / .31, (z - 1.062 - .069 * (x - .45)) / .024)
    sockets = smooth(1.95, .88, orb)
    secondary = np.hypot((x - .524) / .19, (z - 1.162 - .073 * (x - .524)) / .014)
    lateral = np.hypot((x - 1.015) / .166, (z - 1.109 - .092 * (x - 1.015)) / .014)
    sockets = np.maximum(sockets, smooth(1.7, .82, np.minimum(secondary, lateral)))
    cheek = z - (1.019 + .046 * x - .019 * np.sin(2.74 * x))
    hollow = bell((cheek + .024) / .016) * bell((x - .94) / .44)
    brow = z - (1.056 + .083 * x + .012 * np.sin(2.9 * x))
    wrinkle = bell((orb - 1.42) / .059) + .71 * bell((orb - 1.62) / .039)
    wrinkle *= bell((x - .52) / .34)
    # Pleats in the bridge and at the roots of the canines.
    wrinkle += bell((x - .27) / .38) * bell((z - 1.062) / .044) * \
        bell(np.sin((z + .018 * x + .0007 * weather) * 294) * 3.8)
    wrinkle += bell((z - .987) / .03) * bell((x - .46) / .22) * \
        bell(np.sin((x + 4.65 * z + .004 * weather) * 31) * 3.5)
    # Overlapping strata rise from the cheekbone into the temporal horns.
    folds = bell((x - .80) / .53) * (bell(cheek / .029) + bell(brow / .025))
    fold = bell(np.sin((z - x * .06 + .003 * np.sin(7 * x) + .0013 * weather) * 203) * 3.7)
    wrinkle += folds * fold
    dark = .48 * sockets + .32 * hollow + .15 * folds + .23 * wrinkle
    return wrinkle, dark, folds


def bake():
    rng = np.random.default_rng(159)
    pixels = (np.arange(SIDE, dtype=np.float32) + .5) / SIDE
    u, v = np.meshgrid(pixels, pixels)
    wash = noise(rng, u, v, 14)
    bark = noise(rng, u, v, 33)
    rough = noise(rng, u, v, 91)
    grain = noise(rng, u, v, 267)
    grit = noise(rng, u, v, 723)
    a = (u - .5) / .256
    z = (v - .5) / 1.66 + 1.04
    # Draw growth lines along the brow and out towards the ears.
    q = u + .0055 * bark + .0017 * rough + .00054 * grit
    r = v + .0021 * grain + .0013 * rough - .10 * abs(a) + .03 * np.cos(a * 3.7) + .006 * wash
    flatten = 1 - .34 * bell((z - 1.055) / .12)
    radius, seam, tone = plates(rng, q, r / flatten, 29)
    pores, lines, fleck = plates(rng, q, r, 146)
    wrinkle, dark, folds = anatomy(a + .007 * rough, z + .00059 * grain, bark)
    # An old cut follows one side from the temple across the outer eye.
    wound = a + .66 + (z - 1.064) * 2.92 - .007 * rough - .002 * grit + .011 * bark
    length = bell((z - 1.082) / .091)
    # A heavier cut through the broken horn, a finer parallel nick and a
    # few ridges of scar tissue where the wound has healed across the brow.
    scar = length * (bell(wound / .015) + .59 * bell((wound - .068) / .008))
    scar_edges = length * bell((abs(wound) - .025) / .014)
    cross = bell(np.sin(z * 247 - 4.7 * wound + .26 * bark) * 3.2)
    scar_edges += .58 * cross * length * bell(wound / .083)
    scale = smooth(.17, .013, seam)
    pits = bell(pores / .115) * smooth(.48, .82, fleck)
    seams = smooth(.173, .036, lines)
    mask = smooth(.22, 1.14, abs(a)) + .43 * smooth(.0, .051, abs(z - 1.041))
    skin = np.clip(.46 + mask - dark + .13 * wash, .14, 1)
    ridges = skin * (.12 * (1 - radius) - .23 * scale + .081 * (tone - .5))
    height = .51 + ridges - .28 * scar + .149 * scar_edges - .108 * wrinkle
    height += .031 * rough + .029 * grain + .024 * grit - .127 * pits - .054 * seams
    pigment = .58 + .043 * wash + .051 * bark - .063 * rough + .043 * grain
    pigment += .20 * (tone - .5) * skin - .26 * scale * skin - .074 * seams - dark
    pigment += .28 * scar_edges - .56 * scar + .05 * folds
    # Ember is a source mask, independent of the bright outer surface.
    heat = smooth(-.18, 1.39, .75 * bark + .29 * rough + .62 * wash + .11 * grain)
    molten = heat * smooth(.10, .016, seam) * skin
    molten += .91 * scar * smooth(-.51, 1.25, .48 + rough * .43 + .24 * wash)
    molten *= smooth(.953, 1.02, z) * smooth(.19, .41, abs(a))
    return np.clip(np.dstack((height, pigment, molten, np.ones_like(u))), 0, 1)


def save():
    image = bpy.data.images.new("Basalt", SIDE, SIDE, alpha=False, is_data=True)
    image.pixels.foreach_set(bake().ravel())
    image.filepath_raw = str(Path(__file__).resolve().parents[3] / "enemies/cinder_king/basalt.png")
    image.file_format = "PNG"
    image.save()


if __name__ == "__main__":
    save()
