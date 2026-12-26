"""Rest-space portrait geometry for the shared avatar. Dimensions in metres, +Y forward."""
from math import exp, sin, cos, pi, sqrt


def falloff(distance, width):
    return exp(-(distance / width) ** 2)


def jaw(p, u, v):
    """Also applied to the beard. Keep the lips fixed as the chin lengthens."""
    x, y, z = p
    width = falloff(z - 1.596, .046)
    tip = max(0, min(1, (1.589 - z) / .037))
    return {
        "Jaw": (x * .20 * width, .004 * width * v, -.003 * width),
        "Chin": (0, .003 * tip, -.019 * tip),
        "Female": (-x * .12 * width, 0, .005 * width),
    }


# Height, half width, depth, centre, bridge projection and bridge half width.
# The same rings form the nose, cheek and eye sockets, including the side profile.
HEAD = [
    (1.559, .027, .031,  .060, .000, .013),
    (1.565, .045, .052,  .047, .000, .013),
    (1.576, .063, .073,  .028, .000, .013),
    (1.585, .072, .082,  .016, .000, .013),
    (1.597, .080, .090,  .012, .000, .013),
    (1.608, .084, .094,  .008, .000, .013),
    (1.616, .086, .096,  .005, .001, .012),
    (1.621, .087, .097,  .004, .009, .015),
    (1.626, .089, .099,  .002, .018, .016),
    (1.632, .091, .100,  .001, .022, .014),
    (1.640, .093, .101,  .000, .020, .012),
    (1.649, .095, .102, -.001, .012, .011),
    (1.659, .095, .101, -.003, .009, .011),
    (1.667, .094, .101, -.004, .007, .012),
    (1.675, .094, .104, -.004, .004, .014),
    (1.684, .095, .108, -.004, .002, .016),
    (1.693, .096, .109, -.004, .000, .016),
    (1.712, .097, .108, -.004, .000, .016),
    (1.735, .094, .105, -.006, .000, .016),
    (1.757, .088, .098, -.007, .000, .016),
    (1.779, .070, .079, -.009, .000, .016),
    (1.795, .044, .054, -.009, .000, .016),
    (1.803, .015, .020, -.010, .000, .016),
]


def head(face):
    bridge = {z: (projection, width) for z, _, _, _, projection, width in HEAD}

    def contour(p, u, v):
        x, y, z = p
        if v <= 0:
            return p
        height, radius = bridge[z]
        nose = height * falloff(x, radius)
        flare = .006 * falloff(z-1.626, .006) * falloff(abs(x)-.015, .006)
        cheek = .0038 * falloff(abs(x)-.05, .025) * falloff(z-1.641, .016)
        orbit = .0038 * falloff(abs(x)-.037, .024) * falloff(z-1.665, .011)
        return x, y+nose+flare+cheek-orbit, z

    def shape(p, u, v):
        x, _, z = p
        keys = jaw(p, u, v)
        cheek = falloff(z-1.641, .023) * falloff(abs(x)-.071, .032)
        keys["Cheeks"] = (x*.095*cheek, .003*cheek*max(v, 0), 0)
        if v > 0:
            height, radius = bridge[z]
            keys["Nose"] = (0, height*.54*falloff(x, radius+.003),
                            -.004*falloff(z-1.627, .014)*falloff(x, .02))
            keys["Nose_Width"] = (.53*x*falloff(x, .024)*falloff(z-1.63, .024), 0, 0)
        return keys

    face.ring("Head", [(z, w, d, 0, y) for z, w, d, y, *_ in HEAD], "Skin", 72, shape, contour)
    for side in (-1, 1):
        # The inset beneath the tip follows the same bridge deformations.
        def nare(u, v):
            x = .011*side + .004*u
            z = 1.623 - .0007*u*side + .0021*(v-.5)*(1-u*u)
            y = .112 - .002*u*side + .003*(v-.5)
            return x, y, z

        def flare(p, u, v):
            x, _, z = p
            return {"Nose": (0, .0052-.0018*u*side, -.0036),
                    "Nose_Width": (.53*x*falloff(x, .024)*.92, 0, 0),
                    "Jaw": (0, .003, -.002), "Female": (0, 0, .0035)}
        face.patch("Crease", 10, 2, nare, flare)


def ear(face, side):
    def size(p, u, v):
        x, y, z = p
        return {"Ears": ((x-side*.089)*.47, (y+.009)*.33, (z-1.64)*.39)}

    face.ring("Head", [(1.613,.006,.008,.093*side,0), (1.622,.01,.012,.095*side,-.001),
                       (1.638,.012,.014,.096*side,-.006), (1.659,.013,.017,.098*side,-.009),
                       (1.672,.009,.012,.099*side,-.012), (1.675,.004,.006,.098*side,-.012)],
              "Skin", 14, size)
    # Tuck the inner fold into the rim, leaving a separate lobe beneath it.
    face.ring("Head", [(1.628,.002,.003,.107*side,-.003), (1.638,.003,.008,.107*side,-.004),
                       (1.651,.003,.011,.109*side,-.008), (1.662,.002,.009,.110*side,-.011),
                       (1.667,.001,.005,.108*side,-.012)], "Concha", 14, size)
    face.ring("Head", [(1.634,.001,.002,.110*side,-.009), (1.644,.002,.003,.112*side,-.011),
                       (1.652,.002,.003,.112*side,-.012), (1.661,.001,.002,.112*side,-.009)],
              "Skin", 10, size)


def eye(face, side):
    center = .033 * side
    level = 1.664

    def plane(x):
        return .0975 - 5.85*x*x

    def shape(p, u, v):
        x, y, z = p
        dx = x - center
        spread = .009 * side
        return {
            "Eye_Spacing": (spread, -11.7*x*spread - .00047, 0),
            "Eye_Size": (.26*dx, -11.7*x*.26*dx + .0007, .39*(z-level)),
            "Eye_Tilt": (0, 0, .26 * side * dx),
            # Retract the eye behind the closing lid, including the glint.
            # Otherwise a tilted corner can leave an ivory line at full blink.
            "Blink": (0, -.009, level-z),
        }

    def globe(x, h):
        return plane(x) + .0067 * (1-((x-center)/.02)**2) - 33*h*h

    def white(u, v, offset=0):
        x = center + .018*u
        h = (.0111*v-.0056) * (1-.97*u*u) - .0010*side*u
        return x, globe(x, h) + offset, level+h

    face.patch("Ivory", 20, 6, white, shape)

    def disc(radius, color, depth, shift=0, up=0):
        def surface(u, v):
            h = radius * (2*v-1)
            x = center + shift + radius*u*sqrt(max(.004, 1-(2*v-1)**2))
            return x, globe(x, h+up) + depth, level+h+up
        def iris(p, u, v):
            keys = shape(p, u, v)
            keys["Eye_Tilt"] = (0, 0, 0)
            return keys
        face.patch(color, 6, 12, surface, iris)

    disc(.00585, "Lash", .0003)
    disc(.00515, "Iris", .00065)
    disc(.00315, "Pupil", .001)
    disc(.0011, "Spark", .0014, -.0018, .0021)
    for upper in (False, True):
        def rim(u, v):
            x, y, z = white(u, float(upper))
            line = (.0026 if upper else -.0012) * (1-.8*u*u)
            return x, y+.00065, z+line*(v if upper else 1-v)
        def lash(p, u, v):
            keys = shape(p, u, v)
            if upper:
                keys["Blink"] = (0, 0, level-p[2]+(.002*v-.003)*(1-u*u))
            return keys
        face.patch("Lash" if upper else "Concha", 20, 2, rim, lash)

        def lid(u, v):
            x, y, z = rim(u, v)
            t = v if upper else 1-v
            fold = (.0058 if upper else -.005) * (1-.6*u*u)
            return x, y-.0004 + .001*sin(pi*t)-.009*t*t, z+fold*t
        face.patch("Skin", 20, 5, lid, shape)

    def brow(u, v):
        x = .035*side + .025*u
        arch = .0045 * (1 - (u*side-.25)**2)
        return x, .107 - 6.1*x*x + .001*sin(pi*v), 1.678 + arch + .007*v*(1-.83*u*u)

    def eyebrow(p, u, v):
        x = p[0]
        return {
            "Eye_Spacing": (.006*side, -12.2*x*.006*side, 0),
            "Brow_Height": (0, -.001, .012),
            "Brow_Angle": (0, 0, .006*u*side),
            # Draw the inner ends in and down as the fighter braces.
            "Focus": (-.002*side, .0008, .004*u*side-.0028),
        }

    face.patch("Hair", 18, 3, brow, eyebrow)


def mouth(face):
    def shape(p, u, v):
        x, _, z = p
        return {
            "Mouth": (.46*x, -3.2*x*x, 0),
            "Lips": (0, .002*(1-u*u), (z-1.597)*.86),
            "Jaw": (0, .003, -.003),
            "Female": (0, 0, .005),
            "Focus": (.0016*u, -.0008*(1-u*u), -.0026*u*u-.20*(z-1.597)),
        }

    for band in (-1, 0, 1):
        def surface(u, v):
            soft = 1-u*u
            h = 1.597 + .0016*u*u
            depth = .1064 - .008*u*u
            if band == 0:
                return .024*u, depth, h+(v-.5)*.0015*soft
            if band > 0:
                bow = .0038+.0016*falloff(abs(u)-.28, .18)
                h += soft*(.0007 + bow*v)
            else:
                h -= soft*(.0007 + .005*(1-v))
            edge = v if band > 0 else 1-v
            return .024*u, depth + soft*(.003*sin(pi*edge) - .011*edge**3), h
        face.patch("Crease" if band == 0 else "Lip", 20, 4, surface, shape)


def sculpt(part_type, sides):
    face = part_type("Face")
    head(face)
    for side, _ in sides:
        ear(face, side)
        eye(face, side)
    mouth(face)
    face.finish()
