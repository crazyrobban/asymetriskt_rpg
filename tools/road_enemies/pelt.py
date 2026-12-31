"""Fur contours and raised locks. The longer axis of the strand UV always follows the coat."""

from math import cos, sin, tau

from sculpt import FUR, Vector, X, Y, Z, clamp, mix, smooth


def blend(stops, value):
    """Weights or colour ramp between adjacent landmarks."""
    a, b = stops[0]
    for x, paint in stops[1:]:
        if value <= x:
            t = smooth((value-a)/(x-a))
            return b if t <= 0 else paint if t >= 1 else {b: 1-t, paint: t}
        a, b = x, paint
    return b


def curve(rows, steps):
    """Sample a Catmull-Rom contour through elliptical landmarks."""
    for i, b in enumerate(rows[:-1]):
        a, c, d = rows[max(i-1, 0)], rows[i+1], rows[min(i+2, len(rows)-1)]
        for j in range(steps):
            t = j/steps
            yield tuple(y + .5*t*((z-x) + t*((2*x-5*y+4*z-w) + t*(3*y-3*z+w-x)))
                        for x, y, z, w in zip(a, b, c, d))
    yield rows[-1]


def lock(f, base, tip, normal, width, depth, root, end, weights=None, kink=0.):
    """A tapered tuft with a curved ridge and a dark underside. Closed for side lighting."""
    a, b = Vector(base), Vector(tip)
    axis = (b-a).normalized()
    u = axis.cross(Vector(normal)).normalized()
    n = u.cross(axis)
    if n.length < .1:
        return
    a -= n * (depth*.93)
    sections = []
    length = (b-a).length
    drift = u * width * kink
    for t, w, h, light in [(0, .35, 0, .88), (.34, .83, 1.03, .95), (.69, .493, .85, 1.015)]:
        p = a.lerp(b, t) + n * (depth*h) + drift*h
        ring = []
        for x, y in ((-1, 0), (-.18, 1), (1, 0), (.1, -.62)):
            v = f.v(p + u*(w*width*x) + n*(depth*w*y*.79), mix(root, end, t),
                    light + y*.071, weights, (x*width, t*length), FUR)
            f.flow[v] = (n + u*x*.52 + axis*(t-.38)*.7).normalized()
            ring.append(v)
        sections.append(ring)
    f.bands(sections, caps=False)
    f.faces.append(sections[0][::-1])
    point = f.v(b, end, 1.04, weights, (0, length), FUR)
    f.flow[point] = (n + axis*.51).normalized()
    for i in range(4):
        f.faces.append((sections[-1][i-1], sections[-1][i], point))
    # Narrow guard hairs taper past the clump, rather than a hard sawtooth seam.
    for j in range(3 if width>.013 else 1):
        x = (-.41,.03,.35)[j] + .24*kink
        v = (n+u*x*.69).normalized()
        base = a + u*width*x - n*depth*.45
        tip = b + axis*(.09+.13*sin(37*kink+5*j))*length + u*width*(.72*x+.23*kink)
        mid = a.lerp(b,.6) + drift*.4 + n*depth*1.52 + u*width*x
        strand = []
        for t, center, r in [(0,base,.061),(.61,mid,.105),(1,tip,.009)]:
            row = []
            for side in (-1,1):
                p = center + side * u * r * width
                i = f.v(p,mix(root,end,t),1.01+.10*t+side*.035,weights,
                        (width*(x+side*r), length*t),FUR)
                f.flow[i] = v
                row.append(i)
            strand.append(row)
        f.bands(strand, caps=False, wrap=False)


def coat(f, rows, color, weights, sides=32, steps=3, relief=None, kind=FUR):
    """Join sections (longitudinal Y, centre Z, half width, half height)."""
    rings = []
    span = tau * max(row[2] for row in rows)
    distance = 0.
    last = None
    for y, z, rx, rz in curve(rows, steps):
        if last:
            distance += ((y-last[0])**2 + (z-last[1])**2)**.5
        last = y, z
        rings.append([])
        for j in range(sides):
            a = tau*j/sides
            u, h = sin(a), -cos(a)
            p = Vector((rx*u, y, z + rz*h))
            if relief:
                p = relief(p, u, h)
            rings[-1].append(f.v(p, color(p, u, h), .955 + .065*h,
                                weights(p, u, h), (span*j/sides, distance), kind))
    f.bands(rings, repeat=span)


# Shoulder, narrow flank, haunch and the taper under the root of the tail.
WOLF = [
    (-.772, .904, .071, .106), (-.694, .882, .171, .189), (-.535, .854, .234, .246),
    (-.373, .858, .205, .218), (-.237, .861, .185, .2), (-.045, .84, .227, .264),
    (.158, .829, .257, .322), (.322, .82, .269, .351), (.455, .843, .246, .313),
    (.556, .889, .188, .244), (.62, .923, .096, .129)
]
RAT = [
    (-.54, .344, .046, .075), (-.498, .337, .149, .18), (-.406, .361, .217, .245),
    (-.284, .387, .236, .272), (-.145, .394, .247, .283), (.013, .36, .232, .256),
    (.178, .322, .212, .216), (.29, .33, .183, .175), (.383, .352, .134, .137),
    (.425, .367, .082, .099)
]


def coat_color(rat, p, u, h):
    y = p.y
    swirl = .055 * sin(48*y + 7*h) + .043 * sin(68*y - 14*u) + .038 * sin(26*y + 32*h)
    if rat:
        brown = mix("53383a", "79503d", .4 + swirl*2 + .24*cos(y*18+u*5))
        spine = smooth((h + .04 + swirl)*1.01)
        return mix(mix(brown, "29212a", spine), "cfaa81", smooth((-h-.28+swirl)*1.85))
    saddle = smooth((h-.14 + swirl - .28 * cos(y*7) - .16*sin(y*13+1.6))*1.7)
    ruff = smooth((y-.14)*3) * smooth((.37 - h + swirl)*1.75)
    base = mix("667184", "374254", .48 + .34*cos(10*y - 5*h) + swirl*2)
    return mix(mix(mix(base, "192033", saddle), "b7b7ad", ruff), "d4cdb9", smooth((-h-.54+swirl)*2.6))


def trunk(f, rat, rng):
    rows = RAT if rat else WOLF
    bones = [(-.32, "Hips"), (-.075, "Spine"), (.17, "Chest")] if rat else [
        (-.48, "Hips"), (-.155, "Spine"), (.25, "Chest")]
    def shape(p, u, h):
        p.x *= 1. - h * (.09 if rat else .165)
        if not rat:
            p.z += .02 * smooth((h-.55)*2.8) * sin(10*p.y + .28)
        return p
    weights = lambda p, _u, _h: blend(bones, p.y)
    coat(f, rows, lambda p, u, h: coat_color(rat, p, u, h), weights, relief=shape)
    # Break the silhouette with irregular guard hairs. On the belly they
    # hang down while the longer locks over the spine flow toward the tail.
    for y, z, rx, rz in list(curve(rows, 3))[3:-3]:
        for j in range(11 if rat else 17):
            a = tau * (j + rng.random()) / (11 if rat else 17)
            u, h = sin(a), -cos(a)
            if h < -.55 and y < 0 and rat:
                continue
            root = shape(Vector((rx*u, y, z + rz*h)), u, h)
            n = Vector((u, 0, h))
            l = rng.uniform(.043, .099) if rat else rng.uniform(.123, .217)
            c = coat_color(rat, root, u, h)
            toward = mix(c, "997461" if rat else "d3d5d3", rng.uniform(.035, .26))
            t = Vector((u * .11, -.96, .081*h - .44*abs(u) + rng.uniform(-.17, .14)))
            lock(f, root - n * l*.101, root + t * l + n*.004, n, l*.145, l*.069,
                 c, toward, weights(root, u, h), rng.uniform(-.66, .66))
