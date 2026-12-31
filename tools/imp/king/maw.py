"""Interlocking dental arches, palate and throat of the Cinder King."""

from math import ceil, cos, pi, radians, sin, tau

from mathutils.bvhtree import BVHTree

from anatomy import HINGE, SKULL
from crown import tine
from kit import BRASS, GOLD, SIDES, Matrix, Vector
from sequences import CLIPS
from visage import ENAMEL, WET, arch, bell, fade, section

# Position along the jaw, radius, length, forward bow, sweep, root offset.
# The lower incisors close inside the top row. The tusks pass outside.
UPPER = (
    (.059, .0087, .036, .005, .002, .005),
    (.178, .0093, .047, .007, -.001, .007),
    (.297, .0084, .041, .007, -.005, .008),
    (.468, .0206, .124, .040, .011, .013),
    (.642, .0105, .065, .018, -.002, .003),
    (.759, .0091, .051, .012, -.003, .003),
    (.863, .0088, .044, .014, -.001, .003),
    (.965, .0080, .032, .007, .002, .005),
    (1.057, .0067, .024, .003, .004, .003),
)
LOWER = (
    (.000, .0081, .035, .006, .001, .004),
    (.125, .0084, .041, .005, -.002, .005),
    (.245, .0086, .033, .002, -.005, .006),
    (.373, .0091, .044, .003, -.003, .005),
    (.514, .0099, .039, .005, -.004, .003),
    (.718, .0167, .079, .034, .041, .046),
    (.868, .0094, .040, .004, -.008, -.011),
    (.991, .0072, .034, .003, -.009, -.016),
)


def tissue(color, roughness, facing):
    """Encode how much of the furnace is visible from the inner cheek.

    Keep the weight in the wet tissue band of Finish.x. The surface at
    the lips sees no fire. Inner folds facing the throat catch the most.
    """
    return color, WET - .003 * min(1., max(0., facing)), roughness


def tooth(f, spec, sign, i, upper):
    """Grow a fluted edge from a stout root. The cracked incisor ends
    early, with an uneven wear line across the exposed dentine.
    """
    a, r, h, bow, sweep, offset = spec
    seed = sign * (i * 3.78 + (3 if upper else .52))
    h *= 1 + .111 * sin(seed)
    n = 24 if r > .015 else 12
    p = section(a, arch(a, upper), offset)
    forward = Vector((sin(a), cos(a), 0))
    across = Vector((cos(a), -sin(a), 0))
    along = Vector((0, 0, -1 if upper else 1))
    broken = i == 2 and upper and sign < 0

    def shaft(t):
        center = p + along * (h * t)
        center.x += sweep * t + .00064 * sin(seed + 4.1 * t)
        center.y += bow * t * (2.31 - 1.77 * t) - .095 * h * t ** 3
        if not upper and r > .015:
            center.y += .011 * t
            center.x += .009 * sin(t * 3.14)
        if upper and r > .015:
            center.x += .012 * sin(t * 3.14)
            center.y -= .018 * t**4
        return center

    rings = []
    for t, width, color in (
        (-.26, .48, "42171b"), (-.09, .83, "593226"), (.027, .94, "764331"),
        (.12, .98, "b67b50"), (.23, .93, "d6ad75"), (.36, .86, "e3c28b"),
        (.48, .74, "ecd0a0"), (.63, .56, "fae5be"), (.76, .39, "fff4d7"),
        (.87, .24, "fdefce"), (.96, .096, "eec791"), (1., .015, "ddb48b"),
    ):
        if broken and t > .63:
            break
        center = shaft(t)
        ring = []
        for j in range(n):
            angle = tau * j / n
            ribs = cos(7 * angle + seed + .44 * t)
            bevel = 1 - .043 * ribs + .028 * sin(seed + 4 * angle)
            v = center + (across * cos(angle) + forward * sin(angle) * .81) * width * r * bevel
            v.z += .01 * h * sin(angle * 4 + seed)
            if broken:
                v.z += max(0, 3 * (t - .31)) * (.0021 * cos(angle * 3) + .002 * cos(angle))
            # Translucent ivory catches firelight on the inside and at the
            # fine tip. Root, back and broken dentine transmit less light.
            inner = .5 - .5 * sin(angle)
            through = fade(.03, .48, t) * (inner**2 * .7 + fade(.40, 1., t) * .34)
            if r > .015:
                through *= .36
            ivory = (color, ENAMEL + .012 * min(1., through), .28 + .11 * (1 - t))
            ring.append(f.v(v, ivory, .94 + .067 * cos(angle * 3 + seed) - .046 * ribs,
                            uv=(.32 * cos(angle) + .13 * sin(angle) + .28 * seed, t)))
        rings.append(ring)
    start = len(f.faces)
    f.bands(rings)
    enamel = f.faces[start:]

    # A scalloped cuff rolls over the root of each tooth and casts a
    # fine shadow into the gap where wet gum meets the enamel.
    rolls = []
    for t, scale, color in (
        (-.21, .92, "48171b"), (-.066, 1.17, "641926"), (.052, 1.25, "81212a"),
        (.101, 1.14, "a93732"), (.123, 1.02, "731620"), (.08, .83, "330814"),
    ):
        ring = []
        for j in range(n):
            angle = tau * j / n
            margin = t + .021 * sin(3 * angle + seed) - .024 * sin(angle)
            # The inner cheek climbs on both sides of the tall tusk.
            # Raise the gum collars to follow its slope at the rear molars.
            if not upper and i in (4, 6, 7):
                collar = .108 if i == 4 else .13 + .034 * cos(2 * angle)
                margin += collar * fade(-.21, .03, t)
            center = shaft(margin)
            base = 1.0 if t > 0 else .44
            v = p.lerp(center, base) + along * (margin * h * (1 - base))
            v += (across * cos(angle) + forward * sin(angle) * .83) * r * scale
            v -= forward * max(0, -t) * r * 4.7
            back = .17 * fade(.73, .94, a) * fade(-.13, .04, t)
            gum = tissue(color, .34, .12 * (1 - sin(angle)) + back)
            ring.append(f.v(v, gum, .86 + .12 * sin(angle)))
        rolls.append(ring)
    f.bands(rolls)
    return enamel


def throat(f):
    """The back of the mouth stretches with the jaw. Keep the hot interior
    in its own set of rings so that the lip never interpolates emissive UVs.
    """
    f.attach("Head")
    f.frame = SKULL
    # Give both pieces a back wall. Normal recalculation on an open ring
    # can reverse the entire mouth when one of the folds changes shape.
    tonsils = (
        (1.15, .137, "1b0610"), (1.22, .224, "240414"), (1.05, .252, "430917"), (.921, .244, "290717"),
        (.82, .246, "5f0d1d"), (.71, .235, "2a0611"), (.66, .240, "481322"),
        (.58, .237, "671823"), (.54, .223, "490c16"), (.47, .215, "3d090e"), (.389, .145, "28050d"),
    )
    ember = ((.66, .138, None), (.71, .213, None), (.44, .208, None), (.28, .202, None), (.045, .192, None))
    for profile in (tonsils, ember):
        rows = []
        for r, depth, color in profile:
            row = []
            for j in range(48):
                a = tau * j / 48
                ridge = cos(9 * a - 3.8 * r) + .25 * cos(17 * a + 5.3 * r)
                k = r * (1 + .027 * ridge + .073 * sin(3 * a) + .034 * sin(4 * a + r))
                x, z = cos(a) * k, sin(a) * k
                y = depth - .059 * x*x + (.0032 * ridge if color else 0) + .008 * max(0., -z)
                p = (.121 * x, y, .936 + .039 * z + .009 * x*x)
                tug = .5 - .50 * max(-1, min(1, z * 1.36))
                # The back folds disappear into the tongue as the jaw drops.
                # Fade the light before the fold intersects the lower palate.
                inner = (1 - fade(.27, .79, r))**1.6 * (.56 + .23 * ridge)
                inner *= .06 + .94 * fade(-.40, .12, z)
                paint = tissue(color, .55, inner) if color else ("ff3808", .938, .99)
                row.append(f.v(p, paint, .80 + .12 * ridge, {"Head": 1 - tug, "Mandible": tug},
                               uv=(x * 2.27, -z * 2.39)))
            rows.append(row)
        if profile == ember:
            f.bands(rows)
        else:
            f.bands(rows + [rows[0]], caps=False)


def tongue(f):
    """The tongue rises up out of the jaw and curls behind the incisors."""
    f.attach("Mandible")
    f.frame = SKULL
    rings = []
    for i in range(23):
        t = i / 22
        width = .074 * (1.04 - .93 * t ** 4)**.58
        ring = []
        for j in range(36):
            a = tau * j / 36
            high = sin(a)
            x = cos(a) * width
            crease = bell(x, .007)
            y = .182 + .106 * t - .004 * crease - .007 * high * cos(x * 69 + 1.7 * t)
            z = .904 + .006 * cos(t * 5.92) + .023 * high * (1 - .66 * t**4)
            z += high * (.004 - .006 * crease + .00058 * cos(35 * t + x * 113))
            z += .012 * t * t + .055 * x - .042 * (1 - t)**2 + .0043 * sin(pi * t)
            shade = (.77 + .17 * high - .36 * crease + .08 * sin(a * 7 + t * 1.8)) * (.41 + .59 * t)
            wet = tissue("9e1d2b", .32, max(0., high) * (.24 - .18 * t))
            ring.append(f.v((x + .014 * t, y, z), wet, shade))
        rings.append(ring)
    f.bands(rings)


def webs(f, sign):
    """Thin bridges of spit stretch between the moving gums. The two
    shorter drops stay with the upper lip as the lower jaw falls away.
    """
    f.attach("Head")
    f.frame = SKULL @ Matrix.Diagonal((sign, 1, 1, 1))
    long = (
        (.0, .0028), (.09, .0011), (.19, .00052), (.43, .00038), (.56, .00038),
        (.64, .00063), (.686, .00112), (.724, .00061), (.83, .00045), (.92, .00088), (1, .003),
    )
    drop = (
        (.0, .0028), (.15, .001), (.39, .00054), (.74, .00068),
        (.86, .00162), (.92, .00189), (.97, .00147), (1, .00042),
    )
    angles = (.238, .814, .445) if sign > 0 else (.558, .325)
    for i, a in enumerate(angles):
        short = i == len(angles) - 1
        p = section(a, arch(a, True) + .002, .010 + (.020 if short and sign > 0 else 0))
        q = section(a + .055, arch(a + .055, False) - .002, .012)
        if short:
            q = p + Vector((.003 * sign, .009, -.039 if sign > 0 else -.022))
        rings = []
        for t, width in drop if short else long:
            center = p.lerp(q, t)
            center.y += (.006 if short else .013) * sin(3.14 * t)
            center.x += sign * .004 * sin(3.14 * t)
            pull = 0 if short else t
            rings.append([f.v(center + Vector((cos(u) * width, sin(u) * width, 0)),
                              ("966864", .951, .18), .72, {"Head": 1 - pull, "Mandible": pull},
                              uv=(cos(u), t + 6 * a)) for u in (k * tau / 8 for k in range(8))])
        f.bands(rings)


def check_bite(points, upper, lower):
    """Test actual enamel, excluding the intentionally overlapping gums.

    Rotation is monotonic in jaw angle even while blending two clips.
    Sweep the full range every half degree including a fully closed bite.
    """
    def arch_mesh(row):
        vertices = []
        faces = []
        for tooth_faces in row:
            ids = {}
            for face in tooth_faces:
                for i in face:
                    if i not in ids:
                        ids[i] = len(vertices)
                        vertices.append(points[i])
                faces.append([ids[i] for i in face])
        return vertices, faces

    fixed = BVHTree.FromPolygons(*arch_mesh(upper))
    moving, faces = arch_mesh(lower)
    widest = max(seq.pose(tick)[0][6] for seq in CLIPS.values() for tick in range(seq.end + 1))
    steps = ceil(widest * 2)
    for i in range(steps + 1):
        turn = Matrix.Rotation(radians(-i * .5), 3, "X")
        pose = [turn @ (v - HINGE) + HINGE for v in moving]
        if fixed.overlap(BVHTree.FromPolygons(pose, faces)):
            raise ValueError(f"Tooth collision at {i * .5} degrees")
    print(f"Bite: {len(upper) + len(lower)} teeth, {steps + 1} openings up to {steps * .5} degrees")


def teeth(f):
    top, bottom = [], []
    throat(f)
    tongue(f)
    for sign, _ in SIDES:
        webs(f, sign)
        for upper, teeth in [(True, UPPER), (False, LOWER)]:
            f.attach("Head" if upper else "Mandible")
            f.frame = SKULL @ Matrix.Diagonal((sign, 1, 1, 1))
            for i, spec in enumerate(teeth):
                if sign > 0 or spec[0] != 0:
                    row = top if upper else bottom
                    row.append(tooth(f, spec, sign, i, upper))
        for i in range(3):
            x = .037 + .037 * i
            y = .284 - .033 * i
            tine(f, (x, y, .869 + .009 * i), (x + .027, y + .030, .819 + .016 * i),
                 (x + .026, y - .014, .746 + .038 * i), .031, broken=i == 1 and sign < 0, depth=11)
        if sign > 0:
            f.collar((.052, .295, .817), (.056, .291, .800), .0224, .012, BRASS, GOLD, 15)
    check_bite(f.points, top, bottom)
    f.frame = SKULL
    tine(f, (0, .279, .864), (0, .335, .799), (0, .302, .701), .041, depth=17)
