"""An articulated facial shell for the Cinder King.

Follow the imp's bind coordinates until applying SKULL. Angle runs from
the bridge (0) over the temples to the nape (pi). A single grid continues
from the crown down the face, into the mouth and out over the chin.
"""

from math import cos, exp, pi, sin, sqrt, tau

from anatomy import SKULL
from kit import BRASS, SIDES, Matrix, Vector, Z

# Height, half width, muzzle plane, nape. Extra sections around the gums
# make it possible to pull the lips back without rotating the whole muzzle.
PROFILE = (
    (.782, .009, .214, .195), (.806, .051, .269, .119),
    (.835, .091, .292, .066), (.865, .121, .298, .048),
    (.892, .136, .298, .037), (.918, .148, .299, .025),
    (.943, .156, .302, .002), (.970, .160, .313, -.026),
    (.984, .159, .316, -.046), (1.016, .161, .294, -.064),
    (1.059, .181, .274, -.082), (1.109, .182, .267, -.082),
    (1.154, .163, .248, -.065), (1.195, .128, .215, -.039),
    (1.226, .094, .171, -.007), (1.244, .035, .126, .045),
    (1.247, .005, .092, .074),
)

# Centre angle, level, half width, half height, cant, iris radius.
EYES = (
    (.435, 1.062, .251, .0146, .0188, .0176),
    (.524, 1.162, .178, .0105, .013, .0110),
    (1.015, 1.109, .150, .0102, .0138, .0102),
)
HIDE = .99
WET = .96
ENAMEL = .93
IRIS = (.995, .980, .969)


def sat(x):
    return min(1., max(0., x))


def fade(low, high, x):
    t = sat((x - low) / (high - low))
    return t * t * (3 - 2 * t)


def bell(x, radius):
    return exp(-(x / radius) ** 2)


def flesh(hex_color, rough=.54):
    return hex_color, HIDE, rough


def skin_uv(a, z):
    return .5 + a * .256, .5 - (z - 1.04) * 1.66


def section(a, z, relief=0.):
    """Cubic interpolation through the horizontal sections of the skull."""
    i = next((i for i in range(len(PROFILE) - 1) if z <= PROFILE[i + 1][0]), len(PROFILE) - 2)
    b, c = PROFILE[i:i + 2]
    h = c[0] - b[0]
    t = sat((z - b[0]) / h)
    p = PROFILE[max(0, i - 1)]
    q = PROFILE[min(len(PROFILE) - 1, i + 2)]
    mid = t * t * (3 - 2 * t)
    left = h * t * (1 - t)**2 / (c[0] - p[0])
    right = -h * t*t * (1 - t) / (q[0] - b[0])
    w, y, back = (b[j] + (c[j] - b[j]) * mid + (c[j] - p[j]) * left +
                  (q[j] - b[j]) * right for j in (1, 2, 3))
    return Vector(((w + relief) * sin(a), .5 * (y + back) + (.5 * (y - back) + relief) * cos(a), z))


def arch(a, upper):
    """The scalloped margin of each jaw, shared with the teeth."""
    x = abs(a)
    if upper:
        return .959 + .016 * bell(x - .46, .190) - .016 * bell(x - 1.00, .21) + .005 * fade(1, 2, x)
    return .913 + .010 * bell(x - .60, .24) + .022 * fade(.66, 1.36, x)


def facial_weight(a, z, hinge=0.):
    # The jaw corner is skin, not a second hinge. Keep the back of the
    # skull pinned and share the web nearest the teeth between both bones.
    jaw = hinge * (1 - fade(1.19, 2.44, abs(a)))
    brow = bell(z - (1.074 + .052 * abs(a)), .028) * (1 - fade(.83, 1.36, abs(a)))
    lip = bell(z - .988, .025) * (1 - fade(.59, 1.1, abs(a)))
    return skin_weights(a, jaw, brow, lip)


def skin_weights(a, jaw=0., brow=0., lip=0.):
    side = "R" if a > 0 else "L"
    near = fade(.0, .32, abs(a)) * (1 - jaw)
    return {"Head": max(.0, 1 - jaw - (brow + lip) * near), "Mandible": jaw,
            "Brow." + side: brow * near, "Snarl." + side: lip * near}


def nostril(x, z):
    # Inverse of the two sloping axes of the nostril rings.
    u = (x - .161) / .075
    v = (z - 1.003) / .0132
    return (u + .52 * v) / .922, (v + .15 * u) / .922


def bridge(x, z):
    root = .039 * bell(x, .160) * bell(z - 1.041, .043)
    tip = .047 * bell(x, .159) * bell(z - 1.004, .019)
    cleft = .005 * bell(x, .027) * bell(z - 1.039, .048)
    wing = .038 * bell(x - .20, .138) * bell(z - 1.003, .021)
    wrinkle = .0032 * cos(438 * z - 11 * x) * bell(z - 1.047, .023) * bell(x, .22)
    notch = .005 * bell(x - .24 + (z - 1.03) * 4.7, .028) * bell(z - 1.022, .025)
    return root + tip - cleft + wing + wrinkle - notch


def planes(a, z):
    """Carve the six orbits into one continuous field of brow and cheek planes."""
    x = abs(a)
    bulge = bridge(x, z)
    shadow = .32 * bell(x, .20) * bell(z - 1.004, .019)
    # Bony cheekbone, hollow below it and the tendons that pull the lip.
    ridge = 1.019 + .046 * x - .019 * sin(2.74 * x)
    peak = bell(z - ridge, .016) * bell(x - .87, .55)
    hollow = bell(z - ridge + .025, .019) * bell(x - .84, .36)
    bulge += .027 * peak - .015 * hollow
    bulge += .004 * bell(x - .72, .43) * bell(z - ridge, .005)
    bulge -= .005 * bell(x - .59, .39) * bell(z - ridge + .012, .003)
    shadow += .54 * hollow
    pull = x - .357 - 4.7 * (1.017 - z)
    muzzle = bell(z - .994, .029)
    bulge += muzzle * (.023 * bell(pull, .16) - .008 * bell(pull + .142, .031))
    bulge += .012 * bell(x - 1.28, .17) * bell(z - .993, .04)
    # A thin, raised cord runs from the flare of the nose to the root of
    # the fang. The crease below it catches shadow in the pulled-back lip.
    fold = bell(z - .997, .015)
    bulge += fold * (.007 * bell(pull, .044) - .005 * bell(pull - .082, .026))
    shadow += .29 * fold * bell(pull - .082, .026)
    shadow += .41 * muzzle * bell(pull + .142, .047)
    # Fluted forehead ridges run up into the horns, split by a central furrow.
    crest = x - .058 - (z - 1.076) * 2.29
    brow = 1.056 + .083 * x + .012 * sin(2.9 * x)
    bulge += .020 * bell(crest, .133) * bell(z - 1.128, .071)
    bulge += .034 * bell(z - brow, .020) * bell(x - .315, .464)
    bulge += .014 * bell(z - brow + .006, .012) * bell(x - .591, .34)
    bulge -= .008 * bell(z - brow - .036, .007) * bell(x - .39, .32)
    shadow += .37 * bell(z - brow - .036, .007) * bell(x - .39, .32)
    bulge -= .014 * bell(x, .054) * bell(z - 1.10, .031)
    bulge += .013 * bell(x - .87, .27) * bell(z - 1.181, .019)
    for ca, level, width, height, tilt, _ in EYES:
        t = (x - ca) / width
        if abs(t) > 2.6:
            continue
        v = (z - level - tilt * t) / height
        r = sqrt(t*t + (v * (.87 + .44 * abs(t)))**2)
        depth = .026 if width > .2 else .021
        bulge -= (1 - fade(.81, 1.54, r)) * (depth + max(0, bulge) * .94)
        shadow += .81 * (1 - fade(.79, 1.73, r))
        bulge += .004 * bell(r - 1.71, .28)
    bulge += .0028 * sin(32 * a - 100 * z) * bell(z - 1.121, .051) * bell(x - .57, .51)
    scar = a + .66 + (z - 1.064) * 2.92
    bulge -= .004 * bell(scar, .023) * bell(z - 1.068, .089)
    return bulge, max(.22, 1 - shadow), peak


def forehead(f, a, height):
    z = arch(a, True) + height
    # Flatten the top rows across the skull above the cheek crease.
    z += (.971 - arch(a, True)) * fade(.015, .068, height)
    depth, shade, peak = planes(a, z)
    depth += gum(a, 0) * (1 - fade(.002, .033, height))
    p = section(a, z, depth * (1 - fade(1.205, 1.244, z)))
    color = "833025"
    if peak > .42:
        color = "54222b"
    if height < .004:
        color = "49101a"
    paint = flesh(color)
    # Turn the surface back into the nostrils, retaining the width of
    # the bridge. Only the depth changes as the opening falls into shadow.
    u, v = nostril(abs(a), z)
    radius = sqrt(u*u + v*v)
    if radius < 1.98:
        blend = 1 - fade(1.09, 1.98, radius)
        hole = 1 - fade(.63, 1.02, radius)
        ridge = bell(radius - 1.13, .23)
        pad = .351 + .0045 * v - .008 * u + .0061 * ridge
        p.y += blend * (pad - .033 * hole - p.y)
        p.x += blend * (.205 * sin(a) - p.x)
        shade *= .98 + .23 * ridge - .88 * hole
        if radius < 1.03:
            paint = ("320d17", WET, .45 + .32 * hole)
        elif radius < 1.28:
            paint = flesh("72212a", .41)
    return f.v(p, paint, shade, facial_weight(a, z), skin_uv(a, z))


def chin(f, a, drop):
    x = abs(a)
    z = arch(a, False) - drop
    z += (.914 - arch(a, False)) * fade(.004, .104, drop)
    cleft = .017 * bell(x - .29, .20) * bell(drop - .041, .024)
    edge = .013 * bell(x - 1.22, .29) * bell(drop - .045, .031)
    lip = .011 * bell(drop - .011, .008) * (1 - fade(.78, 1.23, x))
    hollow = bell(drop - .027 - .003 * cos(a * 14), .008) * bell(x, .92)
    socket = gum(a, 1.) * (1 - fade(.003, .024 + .049 * bell(x - .722, .226), drop))
    p = section(a, z, cleft + edge + lip - .003 * hollow + socket)
    shade = .86 + .07 * cos(x * 13) - .29 * hollow
    color = "6a1621" if drop < .012 else "732421"
    return f.v(p, flesh(color), shade, facial_weight(a, z, 1.), skin_uv(a, z))


def gum(a, t):
    x = abs(a)
    upper = t < .5
    crown = .020 * bell(x - .468, .147) if upper else .041 * bell(x - .718, .162)
    scallop = .003 * cos(49*a + (pi if upper else .25))
    recess = 0 if upper else .019 * fade(.74, .94, x)
    return (.013 + crown + scallop - recess) * (1 - fade(.98, 1.31, x))


def cavity(f, a, t):
    """Continue both lips behind the dental arch and over the jaw hinge."""
    x = abs(a)
    edge = min(t, 1 - t)
    upper = t < .5
    blend = fade(.12, .88, t)
    top = arch(a, True)
    low = arch(a, False)
    z = (1 - t) * top + t * low
    mouth = 1 - fade(1.02, 1.31, x)
    r = sin(pi*t)
    retreat = fade(.093, .424, edge)
    # The gum hugs each fang before falling away into the pharynx.
    line = abs(cos(24 * a + (.12 if upper else .86)))
    bulge = gum(a, t) + .0025 * bell(edge - .105, .038)
    relief = bulge - .026 * fade(.087, .154, edge)
    relief += .006 * cos(a * 89 + 3 * r) * bell(x - 1.08, .11) * r
    relief *= mouth
    relief += bell(x - 1.44, .23) * (.009 - .007 * r)
    p = section(a, z, relief)
    # Recede into the mouth along its length. Shrinking the entire
    # ring past the midline would fold both cheeks into the throat.
    cheek = bell(x - .94, .31)
    pleat = sin(39 * t - 8 * x + 1.9 * sin(5 * x)) + .61 * cos(64 * t - 17 * x)
    p.y += mouth * retreat * (.165 + .014 * cheek - p.y)
    p.x *= 1 - mouth * retreat * (.161 - .043 * cheek)
    p.y += .0021 * pleat * r * mouth
    p.z += mouth * (-.004 if upper else .004) * (1 - line) * bell(edge - .104, .061)
    p.z += r * mouth * (.008 if upper else -.006) * bell(edge - .27, .11)
    base = "881b27" if edge < .157 else "4a0f1e"
    damp = fade(.11, .26, edge)
    # Bounce a little of the furnace light along the lower gum, particularly
    # behind the tusks where the outer fangs cast a heavy shadow.
    socket = bell(x - .799, .22) * bell(t - .775, .14)
    color = flesh("712923") if x > 1.24 else (base, WET - .00112 * socket, .34 + damp * .24)
    shade = 1 - mouth * (.37 * fade(.13, .32, edge) + .21 * line - .085 * pleat * damp)
    return f.v(p, color, shade, facial_weight(a, z, blend), skin_uv(a, z))


def orbit(f, sign, index, spec):
    """The cornea and lids follow the same curved orbit, including in profile."""
    ca, level, width, height, tilt, radius = spec
    scale = height / .0149
    n = 48 if width > .20 else 32
    # Size, projection, paint. The first six rings have their own iris UV.
    iris = ("ffd483", IRIS[index], .99)
    eye = [(r, .017 - .013 * r*r, iris) for r in (.015, .18, .38, .62, .83, 1.)]
    lid = [
        (.985, .0062, ("190611", WET, .39)),
        (.999, .0083, ("37101b", WET, .31)),
        (1.045, .0093, ("6b2026", WET, .32)),
        (1.125, .0071, ("7d2020", WET, .31)),
        (1.19, .004, ("2b0b11", WET, .41)),
        (1.26, .004, flesh("320e1d")),
        (1.35, .006, flesh("732823")),
        (1.55, .004, flesh("632425")),
        (1.72, -.005, flesh("581c1c")),
        (1.58, -.019, flesh("391322")),
        (.84, -.023, ("240817", WET, .38)),
    ]
    for lining, profile in [(False, eye), (True, lid)]:
        rings = []
        for r, depth, paint in profile:
            ring = []
            for j in range(n):
                theta = tau * j / n
                u = cos(theta) * r
                v = sin(theta) * r * (1 - .51 * abs(cos(theta))**1.6)
                v *= (1 - .13 * cos(theta)) if v > 0 else (1 + .34 * cos(theta))
                v += (.035 * sign - .075) * abs(v) if width > .2 else 0
                a = sign * (ca + u * width)
                z = level + tilt * u + height * v
                d = depth * scale
                if lining:
                    # Hood the outer edge, roll the lower lid in towards the nose.
                    d += scale * (.008 * max(v, 0) - .003 * abs(u)) * fade(.96, 1.31, r)
                p = section(a, z, d)
                if lining:
                    shade = .87 - .19 * max(0., v)
                    slide = .824 * abs(v) / r * (1 - fade(.99, 1.38, r)) if r >= .98 else 0
                    weights = skin_weights(a, brow=fade(-.25, .92, v))
                    weights = {bone: w * (1 - slide) for bone, w in weights.items() if w > 0}
                    if slide > 0:
                        lid = "Upper" if v > 0 else "Lower"
                        side = "R" if sign > 0 else "L"
                        weights[f"Lid{index}{lid}.{side}"] = slide
                    uv = skin_uv(a, z)
                else:
                    shade = 1
                    weights = None
                    uv = (sign * (u + .06) * width * .174 / radius,
                          (level - z) / radius)
                ring.append(f.v(p, paint, shade, weights, uv))
            rings.append(ring)
        if lining:
            # Close the rim behind the cornea so the normals on both sides agree.
            f.bands(rings + [rings[0]], caps=False)
        else:
            f.bands(rings)


def ridges(f, sign):
    """Overlapping brow shields and the knife-edge under each socket.

    The section is asymmetric. A flat underside throws the eye into shadow,
    while three ribs on the upper surface catch the light as he turns.
    Each station follows the skull in angle, height and radial projection.
    """
    blade = (
        (-.88, -.50, .41), (-.34, -.88, .53), (.04, -1.0, .56),
        (.51, -.91, .69), (.93, -.71, .97), (1., -.47, 1.21),
        (.78, -.30, .68), (.96, -.015, .96), (.87, .21, 1.21),
        (.53, .28, .53), (.71, .52, .78), (.49, .75, .91),
        (.24, .69, .61), (.19, .94, .94), (-.17, .98, .83),
        (-.75, .49, .54), (-1., .07, .47),
    )
    # Angle, elevation, projection, half depth, half height, pigment.
    eyebrow = (
        (.032, 1.058, .015, .011, .004, "551c1c"),
        (.083, 1.061, .031, .014, .009, "672320"),
        (.150, 1.067, .036, .015, .011, "7b2b22"),
        (.225, 1.074, .036, .018, .013, "6e2421"),
        (.318, 1.085, .034, .020, .014, "5c1f1b"),
        (.420, 1.095, .032, .021, .016, "692424"),
        (.518, 1.104, .029, .020, .017, "571e22"),
        (.631, 1.111, .028, .021, .017, "622325"),
        (.726, 1.117, .026, .019, .016, "451f26"),
        (.800, 1.124, .023, .017, .014, "49202a"),
        (.882, 1.132, .020, .014, .012, "311c27"),
        (.990, 1.142, .014, .012, .008, "261723"),
        (1.110, 1.158, .012, .005, .006, "4b2930"),
        (1.193, 1.178, .011, .001, .001, "b7845d"),
    )
    temple = (
        (.236, 1.093, .032, .006, .004, "591917"),
        (.288, 1.108, .026, .014, .012, "6d201e"),
        (.374, 1.118, .026, .015, .013, "71302b"),
        (.481, 1.125, .024, .012, .012, "4f2021"),
        (.569, 1.132, .022, .014, .010, "642e27"),
        (.677, 1.139, .021, .014, .010, "432023"),
        (.753, 1.145, .025, .012, .008, "36202a"),
        (.882, 1.158, .030, .006, .004, "301b24"),
        (1.021, 1.177, .038, .001, .001, "976444"),
    )
    cheek = (
        (.282, 1.015, .014, .008, .005, "6c2321"),
        (.373, 1.016, .016, .011, .006, "682223"),
        (.543, 1.020, .018, .013, .010, "752723"),
        (.702, 1.029, .019, .016, .011, "532226"),
        (.839, 1.043, .020, .018, .013, "5f2021"),
        (.977, 1.056, .021, .017, .014, "3b2027"),
        (1.133, 1.067, .024, .018, .015, "522025"),
        (1.266, 1.075, .032, .014, .013, "2c1622"),
        (1.402, 1.081, .045, .011, .010, "331c28"),
        (1.575, 1.094, .061, .004, .006, "462737"),
        (1.684, 1.104, .065, .001, .001, "bf8658"),
    )
    for stations in (eyebrow, temple, cheek):
        if sign < 0:
            stations = chisel(stations)
        rings = []
        for x, level, projection, depth, width, color in stations:
            ring = []
            for u, v, tint in blade:
                a = x - v * width * 2.8
                z = level + v * width + .0007 * sin(21 * x + 7 * v + sign)
                d = projection + depth * u
                if sign < 0:
                    scar = a - .66 - (z - 1.064) * 2.92
                    cut = bell(scar, .027)
                    d -= .009 * cut
                    tint *= 1 - .54 * cut + .22 * bell(abs(scar) - .036, .015)
                a *= sign
                p = section(a, z, d)
                ring.append(f.v(p, flesh(color, .47), tint, facial_weight(a, z), skin_uv(a, z)))
            rings.append(ring)
        f.bands(rings)


def chisel(stations):
    """Slice the shield ridges more finely along the old cut."""
    yield stations[0]
    for start, end in zip(stations, stations[1:]):
        if .45 < end[0] < 1.13:
            for i in range(1, 6):
                dims = [a + (b - a) * (i / 6) for a, b in zip(start[:5], end[:5])]
                yield (*dims, start[-1] if i < 3 else end[-1])
        yield end


def ears(f, sign):
    """A curled rim and torn inner folds continue the imp's swept ear."""
    f.frame = SKULL @ Matrix.Diagonal((sign, 1, 1, 1))
    rings = []
    for i in range(19):
        t = i / 18
        # Keep a small final cross-section so the cap has non-zero area.
        u = 1.014 - t
        ring = []
        for j in range(24):
            a = tau * j / 24
            depth = cos(a)
            h = sin(a)
            width = (.064 + .032 * sin(t * pi)) * (1.008 - t)**.70
            helix = bell(abs(h) - .81, .21)
            if depth > 0:
                depth *= .21 + .95 * helix + .48 * bell(h + .36, .14)
            tear = .021 * bell(t - .67, .033) * bell(h + 1, .32) if sign < 0 else 0
            p = (.129 + .265 * t, .088 - .142 * t + .054 * u * depth,
                 1.044 + .022 * t + .081 * t*t + h * width + tear)
            shade = .71 + .21 * depth - .32 * bell(h, .37) + .21 * helix
            ring.append(f.v(p, flesh("75201d"), shade, uv=(.035 + t * .229, .56 + .09 * h)))
        rings.append(ring)
    f.bands(rings)
    if sign > 0:
        f.link((.261, .019, .996), Z, (.46, 1, 0), .017, .026, .0031, BRASS)
    f.frame = SKULL


def stitch(f, rows):
    """Match rings by angle. A single triangle ends an extra edge loop
    where a high-detail region meets a coarser one, without a T-junction.
    """
    f.faces.append(list(reversed(rows[0].values())))
    for upper, lower in zip(rows, rows[1:]):
        a, b = upper[max(upper)], lower[max(lower)]
        for angle in sorted(upper.keys() | lower.keys()):
            face = [a]
            if angle in upper:
                a = upper[angle]
                face.append(a)
            if angle in lower:
                face.append(lower[angle])
            face.append(b)
            f.faces.append(face)
            b = lower.get(angle, b)
    f.faces.append(list(rows[-1].values()))


def sculpt(f):
    f.attach("Head")
    f.frame = SKULL
    # Keep dense rows over the lips, eyes and nostrils, then spend fewer
    # triangles inside the mouth, under the chin and behind the crown.
    half = [i * .021 for i in range(66)]
    half += [half[-1] + (pi - half[-1]) * i / 18 for i in range(1, 19)]
    face = [-a for a in reversed(half)] + half[1:-1]
    skull = face[::2]
    muzzle = sorted(face + [i * .0105 for i in range(-31, 32, 2)])
    heights = [i * .003 for i in range(6)] + [i * .0015 for i in range(12, 46)]
    heights += [i * .003 for i in range(23, 66)] + [.205, .216, .228, .24, .25, .26, .268, .273, .276]
    rows = []
    for h in reversed(heights):
        angles = muzzle if .018 <= h <= .069 else face
        if h > .20:
            angles = skull
        rows.append({a: forehead(f, a, h) for a in angles})
    for i in range(1, 28):
        angles = skull if 5 < i < 23 else face
        rows.append({a: cavity(f, a, i / 28) for a in angles})
    drops = [.0, .003, .006, .009, .013, .018, .023, .027, .031, .035,
             .041, .047, .055, .063, .073, .082, .092, .101, .109, .118, .125, .132]
    for d in drops:
        angles = skull if d > .018 else face
        rows.append({a: chin(f, a, d) for a in angles})
    stitch(f, rows)
    for sign, _ in SIDES:
        for i, spec in enumerate(EYES):
            orbit(f, sign, i, spec)
        ridges(f, sign)
        ears(f, sign)
