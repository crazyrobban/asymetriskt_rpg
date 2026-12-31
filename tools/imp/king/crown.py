"""Layered keratin, a torn horn and the king's split-sun diadem."""

from math import atan, cos, sin, tau

from kit import ANTIQUE, BASALT, BRASS, GOLD, RUNE, VOID, Matrix, Vector, X, Y, Z, quadratic


def spline(values, t):
    """Catmull-Rom through the original silhouette landmarks."""
    pos = (len(values) - 1) * t
    i = min(len(values) - 2, int(pos))
    u = pos - i
    a, b = values[max(0, i - 1)], values[i]
    c, d = values[i + 1], values[min(len(values) - 1, i + 2)]
    return (b + (c - b) * (3 - 2 * u) * u**2
            + (c - a) * .5 * u * (1 - u)**2 - (d - b) * .5 * u**2 * (1 - u))


def grow(f, path, width, colors, segments, sides, broken=False):
    """Sweep fine longitudinal flutes over slower transverse growth rings."""
    rows = []
    end = .64 if broken else 1.
    pitch = min(1., (path(.5) - path(0)).length * 3.2)
    axis = Y.copy()
    for i in range(segments + 1):
        t = end * i / segments
        center = path(t)
        tangent = (path(min(1., t + .003)) - path(max(0., t - .003))).normalized()
        if abs(axis.dot(tangent)) > .96:
            axis = Z if abs(tangent.z) < .96 else X
        cross = tangent.cross(axis).normalized()
        axis = cross.cross(tangent).normalized()
        r = width(t)
        ring = []
        for j in range(sides):
            a = tau * j / sides
            flute = cos(5 * a + 1.7 * t) + .36 * sin(7 * a - 4.1 * t)
            seam = cos(1.37 * i + .59 * sin(4 * a + 3.1 * t) + .54 * cos(i * .83))
            tooth = .070 * flute + (.092 - .061 * t) * seam
            if segments > 30:
                # Irregular growth bands taper towards the old, worn tip.
                tooth += .059 * max(0, seam)**3 * (1 - 1.1 * t)
            p = center + (axis * cos(a) + cross * sin(a)) * r * (1 + tooth)
            tone = colors[round(t * (len(colors) - 1))]
            if broken and i >= segments - 1:
                if i == segments:
                    tone = "c39a73"
                p += tangent * (r * (.43 * cos(3 * a) + .37 * sin(a)) * (i - segments + 1))
            ring.append(f.v(p, (tone, .920, .45), .84 + .151 * flute + .228 * seam,
                            uv=(.49 * cos(a) + .21 * sin(a), t * pitch + .005 * sin(3 * a + 1.7 * t))))
        rows.append(ring)
    if broken:
        # Pale splinters around a darker core, recessed below the break.
        for scale, tone in ((.73, "97664a"), (.51, "59302a"), (.20, "27111a")):
            rows.append([
                f.v(center + (axis * cos(a) + cross * sin(a)) * r * scale - tangent * r * (.77 - scale),
                    (tone, .92, .6), uv=(.45 * cos(a), end * pitch))
                for a in (tau * j / sides for j in range(sides))
            ])
    f.bands(rows)


def rack(f, path, widths):
    """Retain the silhouette, with bronze straps following the new curvature."""
    guide = [Vector(p) for p in path]

    def center(t):
        return spline(guide, t)

    colors = ("731d1c", "5a1c1e", "351822", "201522", "341f2d", "251c2c",
              "352638", "47313a", "634438", "ae7350", "e6c793")
    grow(f, center, lambda t: spline(widths, t), colors, 65, 28)
    for t in (.255, .543):
        for offset, width, metal, trim in [(0, .018, ANTIQUE, BRASS), (.026, .006, BRASS, GOLD)]:
            k = t + offset
            f.collar(center(k), center(k + .008), spline(widths, k) * 1.14,
                     width, metal, trim, 24)


def tine(f, root, bend, tip, radius, broken=False, depth=16):
    colors = ("4b1920", "612023", "391921", "241622", "35212b", "472730", "b68764")
    grow(f, lambda t: quadratic(root, bend, tip, t), lambda t: radius * max(.015, 1 - t)**.88,
         colors, depth, 15, broken)


def diadem(f):
    """A dark backing, raised gold wire and a recessed stone on the same axis."""
    save = f.frame
    f.frame = save @ Matrix.Translation((0, .266, 1.171)) @ Matrix.Rotation(atan(.44), 4, "X")
    outline = (
        (0, -.093), (-.025, -.030), (-.034, .000), (-.022, .067),
        (0, .154), (.022, .067), (.034, .000), (.025, -.030),
    )
    bezel = (
        (.89, -.026, VOID), (1., -.013, ANTIQUE), (.99, -.006, BRASS),
        (.935, -.004, GOLD), (.90, -.005, VOID), (.83, .003, BASALT),
        (.74, .005, BASALT), (.70, .004, VOID),
    )
    f.bands([[f.vertex((x * k, depth, z * k), color) for x, z in outline]
             for k, depth, color in bezel])
    # Echo the split sun on the blade and breastplate.
    f.plate([(0, .008, -.062), (.026, .008, 0), (0, .008, .067), (-.026, .008, 0)],
            Y, .006, ANTIQUE, GOLD, .07)
    f.almond((0, .011, .001), .0235, .057, .010, Y, 0, RUNE)
    for s in (-1, 1):
        for i in range(3):
            z = .014 * i
            f.tube([(s * (.029 - i * .0032), .000, .010 + z),
                    (s * (.021 - i * .0036), .008, .018 + z)],
                   [.0014, .0009], [ANTIQUE, GOLD], 6)
    f.frame = save
