"""Furnace ribs, broken shackles, trophy armour and two cloth pennons."""

from math import cos, sin, tau

from kit import (
    ANTIQUE, ASH, BASALT, BIND, BONE, BRASS, CALCITE, CLOTH, COAL, CORE, GOLD, HORN, IRON,
    NICKEL, RUNE, SCORIA, SIDES, Matrix, X, Y, Z,
)


# Aged bone stays cold, even when the metal beneath it is red-hot.
IVORY = ("d1b993", .912, .69)
STAIN = ("865c42", .912, .73)
HOLLOW = ("150c12", .912, .81)


def orbit(f):
    """The brow projects forward above a recessed, hollow orbit."""
    rings = []
    for radius, y, color in [(1.37, .311, STAIN), (1.24, .471, STAIN), (1.14, .529, IVORY),
                             (1., .553, IVORY), (.95, .542, STAIN), (.88, .507, HOLLOW), (.73, .477, HOLLOW)]:
        row = []
        for i in range(26):
            a = tau * i / 26
            u, v = cos(a), sin(a)
            x = .273 + .202 * radius * u * (1 + .21 * v)
            z = .072 + radius * (.17 * v + .076 * u - .056 * u * u)
            depth = y + .03 * v - .49 * x * x + .012 * sin(a * 5 + radius * 2)
            row.append(f.vertex((x, depth, z), color, .90 + .1 * v))
        rings.append(row)
    f.bands(rings, caps=False)
    center = f.vertex((.273, .431, .07), HOLLOW, .47)
    for i, index in enumerate(rings[-1]):
        f.faces.append([rings[-1][i - 1], index, center])


def skull(f, center, size, broken=False):
    """Two war trophies, a broken imp skull on the pauldron and a fanged one at the waist."""
    save = f.frame.copy()
    base = save @ Matrix.Translation(center) @ Matrix.Scale(size, 4)
    f.frame = base
    f.shell((0, -.035, 0), [(-.44, .24, .26), (-.24, .43, .314), (.02, .557, .326),
                            (.32, .613, .441), (.462, .59, .467), (.554, .53, .44), (.644, .452, .377),
                            (.716, .34, .288), (.782, .187, .162), (.796, .08, .086)],
            [STAIN, STAIN, STAIN, IVORY, IVORY, IVORY, IVORY, IVORY, IVORY, STAIN], 24)
    # Upper jaw tapers from beneath the cheekbones. No lower jaw survives.
    f.shell((0, .26, 0), [(-.53, .297, .194), (-.48, .34, .258), (-.365, .357, .265),
                          (-.173, .41, .168), (.091, .237, .153), (.276, .113, .14)],
            [HOLLOW, STAIN, IVORY, STAIN, IVORY, IVORY], 20)
    for s, _ in SIDES:
        f.frame = base @ Matrix.Diagonal((s, 1, 1, 1))
        orbit(f)
        f.tube([(.011, .44, .154), (.059, .486, .153), (.128, .504, .209), (.217, .484, .273),
                (.29, .455, .299), (.377, .411, .315), (.457, .36, .298), (.545, .18, .181)],
               [.064, .074, .082, .083, .089, .072, .057, .045], [STAIN] + [IVORY] * 6 + [STAIN], 12)
        f.tube([(.527, -.008, .067), (.56, .197, -.033), (.473, .334, -.102),
                (.313, .383, -.193), (.253, .389, -.374)],
               [.058, .078, .097, .082, .049], [STAIN, IVORY, IVORY, IVORY, STAIN], 12)
        if broken and s < 0:
            f.tube([(.44, .093, .403), (.611, .066, .477), (.69, -.008, .561)],
                   [.151, .121, .084], [STAIN, HORN, STAIN], 8)
        else:
            f.horn((.44, .093, .403), (.765, .025, .481), (.799, -.162, .786 + .09 * s),
                   .148, [STAIN, HORN, SCORIA, STAIN], 9, 7, .15)
        # Recessed paired nasal openings, divided by the last strip of bone.
        f.plate([(.012, .54, -.278), (.059, .539, -.31), (.111, .518, -.283),
                 (.107, .516, -.201), (.032, .536, -.066), (.004, .538, -.127)], Y, .026, HOLLOW)
        f.tube([(.026, .517, .079), (.05, .532, -.062), (.139, .498, -.248), (.103, .49, -.312)],
               [.067, .038, .036, .020], [IVORY, IVORY, STAIN, IVORY], 9)
        for i in range(4):
            x = .050 + .09 * i
            y = .483 - x * x * 1.41
            if i == 2:
                tip = -.593 if broken and s > 0 else -.796
                f.horn((x, y, -.404), (x + .021, y + .106, -.523), (x - .034, y + .024, tip),
                       .062, [STAIN, IVORY, IVORY], 9, 10, 0, .66)
            else:
                h = .187 + .018 * sin(s + 2.45 * i)
                if i == 1 and s < 0 and not broken:
                    h *= .42
                if i == 3:
                    h *= .72
                f.shell((x, y, -.432), [(-h, .022, .019), (-.95 * h, .035, .031),
                                         (-.64 * h, .046, .051), (-.31 * h, .047, .054), (0, .042, .046)],
                        [STAIN, IVORY, IVORY, STAIN, HOLLOW], 9)
    f.frame = save


def breast(f):
    # The exposed furnace sits inside the sternum. A pair of tapering ribs
    # recur on the guard and greaves, always framing the same three-prong sun.
    f.attach("Spine")
    f.gem((0, .191, .853), (.137, .063, .173), BASALT, 12)
    f.plate([(0, .216, 1.037), (.124, .217, .88), (0, .196, .655), (-.124, .217, .88)],
            Y, .039, HORN, ANTIQUE, .09)
    f.almond((0, .245, .855), .076, .129, .028, Y, 0, CORE)
    for s, _ in SIDES:
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        for i in range(4):
            x = .243 - .016 * i
            z = .98 - .062 * i
            end = .025 + (.017 if i in (1, 2) else 0)
            curve = [(x, -.044, z + .018), (x + .005, .103, z + .014),
                     (x - .066, .185, z + .019), (.099, .230, z - .012),
                     (end + .013, .256, z - .05), (end, .271, z - .084)]
            f.tube(curve, [.029, .042, .039, .026, .016, .001],
                   [HORN, BASALT, IRON, HORN, ANTIQUE, GOLD], 9)
            f.tube([(a, b + .029, c + .012) for a, b, c in curve[1:4]],
                   [.006, .004, .002], BRASS, 6)
            f.gem((x - .066, .224, z + .019), (.009, .008, .010), COAL, 6)
        f.plate([(.055, .221, .93), (.112, .202, 1.002), (.276, .125, 1.05), (.173, .215, .952)],
                (.43, 1, .31), .037, BASALT, BRASS, .11)
        f.chain((.237, .121, 1.016), (.202, .275, .917), (.08, .258, .983), 8, .013, BRASS)
        f.horn((.242, .025, 1.0), (.208, .015, 1.162), (.23, -.032, 1.29),
               .048, [BASALT, HORN, SCORIA, CALCITE], 9, 8)
    f.attach("Spine")
    for i in range(5):
        h = 1.077 - i * .074
        f.gem((0, -.18, h), (.068, .038, .055), IRON, 8)
        f.horn((0, -.19, h), (0, -.30, h + .038), (0, -.344 + .013 * i, h + .106),
               .044, [SCORIA, HORN, CALCITE], 8, 8)


def shoulders(f):
    for s, side in SIDES:
        f.attach("Spine")
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        for i in range(3):
            x = .295 + .035 * i
            z = 1.025 - .060 * i
            w = .186 - .023 * i
            d = .186 - .015 * i
            # Scalloped lamellae break up the hard lower edge.
            rows = []
            for h, k, paint in [(-.01, .94, HORN), (.0, 1, BRASS), (.013, 1.01, ANTIQUE),
                                (.031, .99, BASALT), (.096, .65, IRON), (.124, .14, BASALT)]:
                ring = []
                for j in range(18):
                    a = j * tau / 18
                    t = (1 - 4.6 * h) * (.023 * (j % 2) + .018 * sin(2 * a))
                    ring.append(f.vertex((x + w * k * cos(a), d * k * sin(a), z + h - t), paint, .9 + .09 * (j % 3)))
                rows.append(ring)
            f.bands(rows)
        f.horn((.317, .003, 1.102), (.365, -.012, 1.203), (.518, -.038, 1.292),
               .057, [SCORIA, HORN, HORN, ANTIQUE, CALCITE], 14, 8, .17)
        f.horn((.408, .008, 1.043), (.49, .043, 1.138), (.64, .05, 1.156),
               .053, [HORN, SCORIA, HORN, CALCITE], 12, 9)
        for i in range(4):
            y = .119 - i * .073
            f.horn((.408, y, .989), (.509, y * 1.27, 1.03), (.548 + .01 * i, y * 1.52, 1.08 - .03 * i),
                   .025, [HORN, SCORIA, CALCITE], 7, 7)
        if side == "L":
            skull(f, (.333, .175, .992), .114, broken=True)
            f.chain((.288, .18, 1.046), (.395, .287, .711), (.483, .067, .929), 13, .015, ANTIQUE)
        else:
            f.plate([(.206, .177, 1.04), (.348, .162, 1.1), (.48, .121, .994), (.327, .2, .888)],
                    (.26, 1, .1), .042, HORN, BRASS)
            f.almond((.337, .193, 1.01), .093, .045, .023, (.26, 1, .1), 0, RUNE)
            f.chain((.265, .19, .998), (.369, .215, .812), (.497, .071, .936), 9, .012)


def gauntlets(f):
    """Claws and overlapping knuckle plates around the original imp's fists."""
    wrist = f.rig.data.bones["Hatchet"].matrix_local
    for s, side in SIDES:
        f.attach("Hand." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1)) @ wrist
        # A scalloped leather pad and a separate plate on the back of the hand.
        f.plate([(.061, -.062, .009), (.081, -.041, -.027), (.078, .041, -.023),
                 (.056, .064, .013), (.052, .017, .062), (.05, -.031, .056)],
                X, .024, BIND, ANTIQUE)
        f.plate([(.074, -.073, -.006), (.081, -.03, -.036), (.086, .045, -.019),
                 (.078, .07, .017), (.068, .002, .093)],
                X, .019, BASALT, BRASS)
        f.horn((.082, -.016, .012), (.133, -.035, .043), (.123, -.052, .129),
               .019, [IRON, HORN, ANTIQUE, CALCITE], 7, 7)
        for i in range(4):
            y = (i - 1.5) * .038
            # The visible outside of each fingertip ends in a nail curled
            # around the leather, with the index set below the metal guard.
            f.horn((-.018, y, -.047), (-.069, y - .001, -.041),
                   (-.063 + .003 * i, y, .018 - .002 * i), .012,
                   [SCORIA, HORN, ANTIQUE, CALCITE], 6, 6)
            f.tube([(.068, y, -.012), (.062, y, -.033), (.031, y, -.059), (.007, y, -.066)],
                   [.011, .017, .018, .009], [BIND, IRON, BASALT, ANTIQUE], 7)
            f.gem((.037, y, -.069), (.011, .011, .01), BRASS if i % 2 else IRON)
            f.horn((.012, y, -.064), (.016, y, -.084), (.04, y - .006, -.094 + .002 * i),
                   .012, [HORN, ANTIQUE, CALCITE], 4, 6)
        # Opposable thumb, with a split guard and a darker tip.
        f.tube([(-.049, .021, .055), (-.063, .047, .029), (-.053, .065, .004)],
               [.021, .018, .015], [BIND, BASALT, IRON], 8)
        f.horn((-.054, .061, .003), (-.062, .066, -.018), (-.035, .069, -.038),
               .014, [HORN, ANTIQUE, CALCITE], 7, 7)


def cuffs(f):
    for s, side in SIDES:
        f.attach("Elbow." + side, local=True)
        for t in [.026, .199]:
            f.collar((0, t, 0), Y, .114 if t < .1 else .093, .045, IRON, BRASS, 13)
        f.rod((0, .051, 0), (0, .194, 0), .106, BASALT, .088, 12)
        for j in range(7):
            a = tau * j / 7
            outer = X * cos(a) + Z * sin(a)
            f.rod(outer * .104 + Y * .044, outer * .089 + Y * .188, .008, IRON, .004, 5)
            f.gem(outer * .112 + Y * .026, (.011, .012, .012), BRASS, 6)
        for i in range(3):
            f.horn((s * .079, .02 + .064 * i, .06), (s * .157, -.013 + .061 * i, .081),
                   (s * (.196 - .019 * i), -.077 + .083 * i, .048), .023,
                   [BASALT, IRON, NICKEL], 6, 6)
        f.attach("Shin." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        f.shell((.181, 0, 0), [(.103, .077, .103), (.116, .092, .112), (.158, .098, .110),
                               (.211, .087, .122), (.29, .113, .142), (.309, .118, .142), (.32, .112, .133)],
                [BRASS, BASALT, IRON, BASALT, IRON, BRASS, BASALT], 11)
        f.plate([(.181, .128, .428), (.278, .129, .304), (.181, .140, .150), (.083, .129, .304)],
                Y, .053, BASALT, ANTIQUE)
        f.plate([(.181, .16, .402), (.243, .16, .312), (.181, .16, .231), (.116, .16, .312)],
                Y, .025, IRON, BRASS)
        f.gem((.181, .183, .308), (.024, .012, .042), COAL, 6)
        f.horn((.258, .032, .31), (.322, .056, .377), (.351, .086, .399),
               .038, [BASALT, HORN, ANTIQUE, NICKEL], 7, 7)
        f.attach("Foot." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        for i in range(3):
            x = .124 + i * .065
            y = .199 - .026 * (i != 1)
            f.horn((x, .115, .072), (x, y + .021, .083), (x, y + .07, .006),
                   .034, [SCORIA, HORN, ANTIQUE, CALCITE], 9, 7, .07)


def tassets(f):
    f.attach("Hips")
    for h in (.598, .666):
        f.shell((0, 0, h), [(-.013, .226, .176), (-.008, .234, .179), (.008, .234, .179), (.013, .226, .176)],
                [GOLD, ANTIQUE, ANTIQUE, BRASS], 18)
    for i in range(18):
        t = i * tau / 18
        f.gem((.211 * cos(t), .165 * sin(t), .632), (.014, .014, .024), BRASS, 6)
    for s, side in SIDES:
        f.attach("Hips")
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        f.chain((.068, .177, .64), (.207, .254, .423), (.23, .052, .617), 12, .012, ANTIQUE)
        for j in range(3):
            f.horn((.078 + .026 * j, .192 - .017 * j, .594),
                   (.092 + .025 * j, .204 - .016 * j, .540), (.083 + .023 * j, .216 - .021 * j, .475 + .01 * j),
                   .012, [ANTIQUE, BONE, CALCITE], 6, 6)
        f.attach("Thigh." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        for j in range(3):
            y = .105 + .025 * j
            z = .640 - .058 * j
            f.plate([(.103, y, z), (.215, y + .021, z + .01), (.296, .036 + .024 * j, z - .02),
                     (.311, .016 + .024 * j, z - .114), (.207, y + .062, z - .086), (.147, y + .051, z - .083)],
                    (.58, .86, 0), .031, BASALT, BRASS if j != 1 else IRON)
        f.attach("Pennon." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        # Two separate hanging pieces can swing away from the rising knees.
        strips = []
        for i in range(8):
            row = []
            for j in range(10):
                u, v = j / 9, i / 7
                x = -.018 + u * .178 + .02 * v
                z = .616 - (.37 - .086 * u + .033 * cos(j * 9 + s)) * v
                y = .151 + .086 * v + .011 * cos(u * 15 + i * .27) + .014 * sin(6 * v)
                paint = ANTIQUE if j in (0, 9) or i == 6 else (CLOTH if i < 6 else ASH)
                row.append(f.vertex((x, y + s * .006, z), paint, .71 + .19 * cos(j * 1.21) + .11 * v))
            if strips:
                for j in range(9):
                    a, b = strips[-1], row
                    f.faces.append((a[j], a[j + 1], b[j + 1], b[j]))
            strips.append(row)
    f.attach("Hips")
    f.gem((0, .165, .62), (.112, .048, .095), HORN, 10)
    skull(f, (0, .209, .623), .093)
