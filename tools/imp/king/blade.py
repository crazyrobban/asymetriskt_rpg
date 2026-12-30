"""Two-handed executioner's sword. The right fist is at the origin.

The wide cutting edges run along local Y. The trailing fist is on the
other side of the leather grip. Keep these coordinates with weapon_frame.
"""

from math import cos, sin, tau

from kit import (
    ANTIQUE, BASALT, BIND, BRASS, COAL, CORE, EDGE, EYE, GOLD, HORN, IRON, NICKEL,
    RUNE, SCORIA, VOID, Vector, Z,
)

TIP = 1.29
GRIP = .16


def rune(y):
    """Reserve .70–.79 of the emissive strip for distance along the blade."""
    return RUNE[0], .70 + .09 * y / TIP, RUNE[2]


def fuller(f):
    # Blade sections: outside width, central ridge and the glowing vein.
    profile = [
        (.097, .072, .029, .028), (.156, .094, .034, .023),
        (.217, .110, .032, .019), (.269, .092, .029, .021),
        (.302, .110, .028, .016), (.347, .089, .026, .014),
        (.393, .102, .024, .012), (.448, .078, .022, .009),
        (.910, .070, .018, .008), (1.082, .062, .015, .006),
        (1.202, .033, .010, .002), (TIP, .0009, .0007, .0001),
    ]
    rings = []
    for i, (y, w, h, gap) in enumerate(profile):
        color = rune(y)
        flat = IRON if i % 3 else BASALT
        half = [
            (w, 0, EDGE), (.92 * w, .29 * h, NICKEL), (.75 * w, .62 * h, flat),
            (min(.54 * w, gap + .02), h, BASALT), (gap * 1.42, .78 * h, VOID),
            (gap * .68, .68 * h, color),
        ]
        # X, Z form a clockwise loop when looking up Y.
        face = half + [(-x, z, c) for x, z, c in reversed(half)]
        rings.append([f.vertex((x, y, -z), paint) for x, z, paint in face] +
                     [f.vertex((x, y, z), paint) for x, z, paint in face[-2:0:-1]])
    f.bands(rings)
    # Serrated lugs at the root and two hollow guards protect the hands.
    for sign in (-1, 1):
        for i in range(3):
            y = .155 + i * .083
            width = .165 - i * .018
            outline = [(.064, y - .018), (width, y + .099), (.068, y + .067)]
            f.plate([(sign * x, height, 0) for x, height in outline], Z, .032, BASALT, NICKEL)
        for side in (-1, 1):
            # Chevron-shaped runes are inlaid on both faces. Use short
            # tapered cuts to retain the spacing when viewed edge-on.
            for i in range(8):
                y = .468 + .077 * i
                size = .022 - .00092 * i
                z = side * (.024 - (y - .468) * .010)
                code = (.009, -.007, .004, .013, -.004, .011, -.013, .006)[i]
                a = (sign * .012, y + .013, z)
                b = (sign * (.012 + size), y + code, z - side * .004)
                c = (sign * (.011 + size * .63), y + code + .016, z - side * .001)
                f.tube([a, b, c], [.0024, .0031, .0007], rune(y), 5)
                if i % 3 != 1:
                    f.rod((sign * .012, y - .010, z), (sign * (.019 + size), y - .023, z - side * .005),
                          .0024, ANTIQUE if i == 6 else rune(y), .0005, 5)
            f.plate([(sign * x, y, side * z) for x, y, z in
                     [(.018, .139, .032), (.081, .211, .024), (.026, .407, .026), (.032, .256, .032)]],
                    Z, .007, ANTIQUE, GOLD)


def blade(f):
    f.attach("Hatchet", local=True)
    f.rod((0, -.26, 0), (0, .13, 0), .026, BIND, .029, 12)
    # Raised helical wraps roll beneath both fists.
    path = []
    for i in range(128):
        t = i / 127
        p = Vector((.027 * cos(tau * 12 * t), -.232 + t * .313, .027 * sin(tau * 12 * t)))
        path.append(p)
    f.tube(path, [.0046] * len(path), SCORIA, 5)
    for y in [-.229, -.088, .068, .092]:
        f.collar((0, y, 0), (0, y + 1, 0), .036, .017, ANTIQUE, BRASS)
    # Tapered pommel and blackened counterweight.
    f.gem((0, -.265, 0), (.061, .043, .048), IRON, 9)
    f.rod((0, -.275, 0), (0, -.358, 0), .034, BRASS, .001, 8)
    f.collar((0, -.286, 0), (0, 0, 0), .046, .016, ANTIQUE, GOLD)
    for side in (-1, 1):
        f.gem((0, -.267, side * .044), (.018, .021, .010), COAL)
    fuller(f)
    for s in (-1, 1):
        # The main quillon and inner tusk leave a long eye of negative space.
        f.horn((s * .012, .113, 0), (s * .265, .029, .0), (s * .324, .261, 0),
               .062, [BASALT, IRON, HORN, IRON, NICKEL], 13, 9, .07, .87)
        f.horn((s * .053, .121, 0), (s * .209, .133, 0), (s * .221, .244, 0),
               .034, [ANTIQUE, BRASS, GOLD], 9, 7)
        f.horn((s * .216, .111, 0), (s * .299, .093, 0), (s * .353, .035, 0),
               .022, [BASALT, IRON, NICKEL], 7, 7)
        for z in (-1, 1):
            f.plate([(s * x, y, z * .041) for x, y in
                     [(.023, .149), (.091, .065), (.224, .104), (.141, .122)]],
                    Z, .022, BASALT, BRASS, .18)
            f.tube([(s * .06, .105, z * .058), (s * .123, .093, z * .053), (s * .202, .106, z * .051)],
                   [.006, .004, .001], RUNE, 5)
    for z in (-1, 1):
        f.plate([(0, .032, z * .054), (.104, .13, z * .056), (0, .273, z * .051), (-.104, .13, z * .056)],
                Z, .039, HORN, BRASS)
        f.plate([(0, .054, z * .069), (.082, .126, z * .074), (0, .221, z * .066), (-.082, .126, z * .074)],
                Z, .019, ANTIQUE, GOLD)
        f.almond((0, .132, z * .081), .080, .041, .021, Z * z, 0, EYE)
        for x in (-.032, 0, .032):
            f.horn((x, .177, z * .072), (x * 1.2, .218, z * .076), (x * .9, .29 - abs(x), z * .045),
                   .011, [BRASS, GOLD, CORE], 5, 6)
