"""Grow a mature demon from the original Cinder skin and armature."""

from math import cos, sin, tau

import bmesh
import bpy
from forge import dress_body
from kit import (
    ANTIQUE, ASH, BASALT, BONE, BRASS, CALCITE, COAL, CORE, FLESH, GOLD, HORN,
    MAGMA, RUNE, SCAR, SCORIA, SIDES, SIN, VOID, Matrix, Vector,
)

BUILD = Matrix.Diagonal((1.29, 1.20, 1.18, 1.0))
NECK = Vector((0, .055, .87))
SKULL = Matrix.Translation(BUILD @ NECK) @ Matrix.Diagonal((.92, .99, 1.1, 1)) @ Matrix.Translation(-NECK)
HINGE = SKULL @ Vector((0, .162, .947))
# Landmark ranges are on the *original* Cinder datablock, before joining or
# mirroring anything. Never write these changes back to demon_imp.blend.
REMOVE = (
    (331, 385), (452, 565), (856, 862), (932, 1045), (1058, 1088),  # rings & horns
    (641, 657), (1151, 1167),  # pupils and highlights, now painted on the eye surface
    (1276, 1328),  # crest
    (1416, 1473),  # painted mouth cavity, rebuilt for a working jaw
    (2473, 2756),  # belt buckle, rivets and loincloth
    (4493, 4637),  # baldric
)
LOWER = ((176, 239), (267, 278), (792, 803), (1544, 1619), (1695, 1751), (1827, 1883))


def select(i, ranges):
    return any(a <= i < b for a, b in ranges)


def grow(rig, body):
    """Retain the imp's topology and UV markings but change its proportions."""
    data = body.data
    if len(data.vertices) != 5112 or body.vertex_groups[2].name != "Head":
        raise ValueError("Check the Cinder landmarks against the updated imp source")
    rig.animation_data_clear()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    jaw = body.vertex_groups.new(name="Mandible")
    head = body.vertex_groups["Head"]
    patina = data.color_attributes["Patina"]
    discard = []
    for v in data.vertices:
        i = v.index
        x, y, z = v.co
        if select(i, REMOVE):
            discard.append(i)
            continue
        if i < 1883:
            # Thin the temples and lengthen the muzzle, keeping the curved
            # rows of interlocking teeth together.
            if i < 176 and z > 1.14:
                v.co.x *= max(.68, 1 - (z - 1.14) * 2.45)
            if i < 176 and z < .982 and y > .148:
                # Set the palate back behind the new throat.
                v.co.y -= .078 * min(1, (y - .148) * 12)
            if 278 <= i < 320 or 803 <= i < 845:
                v.co.z += max(0, abs(x) - .18) * .46
            if 1619 <= i < 1883:
                v.co.z += (.011 if select(i, LOWER) else -.011) * (.44 + .56 * cos(x * 23) ** 2)
            v.co = SKULL @ v.co
            movable = 1.0 if select(i, LOWER) else 0.0
            if 239 <= i < 267 or 768 <= i < 792:
                movable = min(1.0, max(0.0, (.976 - z) / .082)) * .88
            if movable:
                head.add([i], 1 - movable, "REPLACE")
                jaw.add([i], movable, "REPLACE")
        else:
            v.co = BUILD @ v.co
            # Pull the latissimus and deltoid planes out of the rib cage.
            if 1883 <= i < 2171:
                swell = max(0, 1 - ((z - .795) / .16) ** 2)
                v.co.x *= 1 + .11 * swell
                v.co.y *= 1 + .09 * swell
        r, g, b, _ = patina.data[i].color_srgb
        if select(i, ((599, 641), (1109, 1151))):
            patina.data[i].color_srgb = (1, max(.47, g), .19, 1)
        elif 1619 <= i < 1883:
            patina.data[i].color_srgb = (min(1, r * 1.42), min(1, g * 1.37), b * 1.2, 1)
        elif r > 1.4 * g and g < .39:
            # Charcoal in deep folds, blood-red ridges.
            scale = min(1.13, .45 + r * 1.08)
            patina.data[i].color_srgb = (r * .88 * scale, g * .85, b * 1.05 + .025, 1)
        elif r < .83:
            patina.data[i].color_srgb = (r * .75, g * .73, b * .83, 1)

    # Keep both layers of each almond. Pin the iris to the same point on the
    # cornea even when seen in profile. Furnace uses this part of Finish for
    # the dilating pupil and the radial fibres around it.
    for loop in data.loops:
        if select(loop.vertex_index, ((599, 641), (1109, 1151))):
            x, _, z = data.vertices[loop.vertex_index].co
            u = (abs(x) / .92 - .071) / .019
            v = ((z - SKULL.translation.z) / 1.1 - 1.044) / .019
            data.uv_layers["Grain"].data[loop.index].uv = (u, v)
            data.uv_layers["Finish"].data[loop.index].uv = (.985, .006)

    bm = bmesh.new()
    bm.from_mesh(data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i in discard], context="VERTS")
    bm.to_mesh(data)
    bm.free()
    dress_body(body, "axeman")  # The same two closed fists, without the shoulder guard.

    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    edit = rig.data.edit_bones
    ends = {b.name: (b.head.copy(), b.tail.copy()) for b in edit}
    for b in edit:
        h, t = ends[b.name]
        b.head = BUILD @ h
        b.tail = (SKULL if b.name == "Head" else BUILD) @ t
    bone = edit.new("Mandible")
    bone.parent = edit["Head"]
    bone.head = HINGE
    bone.tail = SKULL @ Vector((0, .30, .877))
    for sign, side in SIDES:
        cloth = edit.new("Pennon." + side)
        cloth.parent = edit["Hips"]
        cloth.head = Vector((sign * .095, .14, .59))
        cloth.tail = Vector((sign * .12, .16, .238))
    bpy.ops.object.mode_set(mode="OBJECT")


def horns(f):
    """A broken crown of nested, fluted horns and hammered bronze cuffs."""
    f.attach("Head")
    for s, side in SIDES:
        f.frame = SKULL @ Matrix.Diagonal((s, 1, 1, 1))
        # Main curled rack. Sweep out, climb, then curl above the temple.
        path = [
            (.09, .12, 1.13), (.155, .095, 1.165), (.214, .066, 1.196),
            (.277, .032, 1.221), (.333, -.001, 1.271), (.369, -.018, 1.344),
            (.368, -.014, 1.41), (.340, .009, 1.48), (.294, .045, 1.539),
            (.276, .105, 1.593), (.283, .138, 1.635),
        ]
        widths = [.085, .093, .090, .074, .059, .048, .038, .029, .019, .008, .001]
        colors = [SIN, SCAR, HORN, SCORIA, HORN, SCORIA, HORN, SCORIA, ANTIQUE, CALCITE, BONE]
        f.tube(path, widths, colors, 15)
        for i in range(1, 8):
            a, b = Vector(path[i]), Vector(path[i + 1])
            f.collar(a.lerp(b, .43), b, (widths[i] + widths[i + 1]) * .555, .013,
                     ANTIQUE if i in (2, 5) else HORN, BRASS if i in (2, 5) else SCORIA)
            if i in (2, 5):
                f.collar(a.lerp(b, .76), b, widths[i] * 1.02, .006, BRASS, GOLD)
        f.horn((.117, .060, 1.168), (.273, -.122, 1.358), (.091, -.06, 1.557),
               .074, [SCAR, HORN, HORN, SCORIA, CALCITE], 18, 10, .15, .84)
        f.horn((.137, .078, 1.13), (.39, -.205, 1.134), (.477, -.215, 1.356),
               .060, [HORN, SCORIA, HORN, CALCITE], 15, 9)
        f.horn((.145, .146, .991), (.215, .147, 1.015), (.304, .108, 1.076),
               .027, [SCAR, HORN, CALCITE])
        f.horn((.090, .224, 1.100), (.149, .260, 1.205), (.243, .193, 1.255),
               .030, [BASALT, HORN, CALCITE])
        # Uneven fragments of chain on the crown.
        n = 5 if side == "L" else 3
        f.chain((.270, .049, 1.22), (.302, .070, 1.193), (.305, .069, 1.19 - .022 * n), n, .009)
        f.horn((.305, .069, 1.19 - .022 * n), (.31, .070, 1.15 - .022 * n),
               (.308, .079, 1.114 - .022 * n), .011, [BRASS, GOLD, ANTIQUE], 4, 5)
    f.frame = SKULL
    for i, y in enumerate([.16, .073, -.024, -.084]):
        f.horn((0, y, 1.178 - .014 * i), (0, y - .005, 1.35 - .03 * i),
               (0, y - .09, 1.463 - .04 * i), .056, [HORN, SCORIA, HORN, CALCITE])


def throat(f):
    """Receding folds of flesh around a coal burning behind the teeth."""
    f.attach("Head")
    f.frame = SKULL
    rings = []
    for radius, depth, color in (
        (1.06, .306, SCAR), (1.00, .313, FLESH), (.92, .297, VOID),
        (.85, .296, FLESH), (.72, .275, VOID), (.62, .28, FLESH),
        (.54, .268, VOID), (.40, .25, SCAR), (.33, .251, VOID),
        (.26, .24, SCAR), (.21, .233, COAL), (.14, .232, MAGMA),
        (.082, .222, CORE), (.003, .215, CORE),
    ):
        ring = []
        for j in range(40):
            a = tau * j / 40
            ripple = max(0, .54 - radius) * (.55 * sin(a * 7) + .5 * cos(a * 4))
            x = cos(a) * radius * (1.0 + ripple)
            h = sin(a) * radius * (1.0 + ripple)
            tug = .5 - .50 * max(-1, min(1, h * 1.08))
            y = depth - .079 * x*x + .0021 * sin(13 * a + radius * 9)
            z = .943 + .036 * h * (1 - .41 * x*x) + .014 * x*x - .015 * max(0, .54 - radius)
            ring.append(f.v((.139 * x, y, z), color, .82 + .15 * cos(13 * a),
                            {"Head": 1 - tug, "Mandible": tug}))
        rings.append(ring)
    f.bands(rings, caps=False)
    # Short, hooked teeth on the inside, behind the imp's original set.
    for s, _ in SIDES:
        f.attach("Head")
        f.frame = SKULL @ Matrix.Diagonal((s, 1, 1, 1))
        for i in range(5):
            x = .012 + .020 * i
            y = .295 - x * x * 4.2
            f.horn((x, y, .97), (x, y - .005, .95), (x - .004, y - .016, .933 + .013 * (i % 2)),
                   .006, [SCAR, CALCITE, BONE], 5, 6)
        # Tendons stretch over the hinge as the jaw opens.
        for i in range(3):
            strand = []
            for j in range(7):
                t = j / 6
                x = .093 + i * .013 + .008 * (t - t*t) + .005 * t
                y = .308 - .077 * (x / .136)**2 - .028 * (t - t*t)
                z = .973 * (1 - t) + t * (.912 + .028 * (x / .137)**2)
                r = (.003 + i * .0018) * (.45 + 3.2 * (t - .48)**2)
                strand.append([f.v((x + cos(a) * r, y + sin(a) * r, z),
                                   FLESH if i % 2 else SIN, .86, {"Head": 1 - t, "Mandible": t})
                               for a in (k * tau / 6 for k in range(6))])
            f.bands(strand)
        # A few fine strands catch the light when the jaw unhinges. Bind
        # the two ends to different gums, with a heavier droplet near one end.
        wet = ("bf8263", .27, .26)
        for i in range(1 if s < 0 else 2):
            rings = []
            offset = (.052 if s < 0 else .031) + .061 * i
            for t, width in [(0, .003), (.08, .00091), (.41, .00053), (.65, .00081),
                             (.71, .00183), (.78, .00084), (.92, .00092), (1, .003)]:
                x = offset + (.009 if s < 0 else -.008) * t + .009 * sin(3.14 * t)
                y = .323 - x * x * 4.12 + .01 * t
                z = .974 * (1 - t) + t * (.912 + .012 * i)
                rings.append([f.v((x + cos(a) * width, y + sin(a) * width, z),
                                  wet, .76 + .23 * cos(a), {"Head": 1 - t, "Mandible": t})
                              for a in (k * tau / 5 for k in range(5))])
            f.bands(rings)
        f.attach("Mandible")
        f.frame = SKULL @ Matrix.Diagonal((s, 1, 1, 1))
        f.tube([(0, .287, .917), (.035, .282, .917), (.078, .264, .92),
                (.098, .249, .923), (.124, .229, .932), (.139, .211, .94)],
               [.015, .015, .015, .018, .016, .01], [FLESH, SCAR, SCAR, FLESH, SCAR, SIN], 9)
        f.tube([(.015, .225, .915), (.022, .266, .925), (.017, .297, .919), (.013, .307, .92)],
               [.027, .023, .017, .006], [VOID, SCAR, FLESH, SIN], 9)


def jaws(f):
    """Hinged second row of teeth, tusks and scorched jowls."""
    throat(f)
    for s, side in SIDES:
        f.attach("Head")
        f.frame = SKULL @ Matrix.Diagonal((s, 1, 1, 1))
        f.horn((.067, .302, .978), (.087, .358, .915), (.064, .333, .858 + .008 * s),
               .016, [ANTIQUE, CALCITE, BONE, BONE], 10, 9)
        f.horn((.103, .278, .982), (.130, .315, .944), (.112, .31, .895),
               .011, [ANTIQUE, BONE, BONE], 8, 7)
        # Hard bony cheek ridges break up the original rounded red planes.
        f.tube([(.042, .283, 1.006), (.095, .255, 1.009), (.161, .20, 1.042), (.202, .115, 1.072)],
               [.005, .020, .025, .001], [SCAR, SCORIA, HORN, ANTIQUE], 7)
        f.tube([(.019, .284, 1.056), (.081, .274, 1.092), (.136, .216, 1.13), (.206, .146, 1.188)],
               [.007, .019, .026, .002], [SCAR, HORN, HORN, SCORIA], 7)
        # The secondary eyes sit above the deep-set originals.
        f.almond((.098, .252, 1.135), .046, .019, .013, (.38, .85, .4), -.50, CORE)
        f.almond((.160, .193, 1.100), .029, .015, .012, (.68, .68, .11), -.47, MAGMA)
        f.horn((.04, .26, 1.097), (.086, .265, 1.169), (.175, .175, 1.224),
               .017, [SCAR, SCORIA, HORN, BASALT])
        f.attach("Mandible")
        f.frame = SKULL @ Matrix.Diagonal((s, 1, 1, 1))
        f.horn((.098, .281, .890), (.150, .312, .939), (.143, .277, 1.01),
               .021, [SCORIA, CALCITE, BONE], 10, 8)
        for i in range(4):
            x = .019 + .021 * i
            y = .291 - x * x * 4
            f.horn((x, y, .915), (x, y + .008, .948), (x - .007, y - .005, .954 + .015 * sin(i * 5 + s)),
                   .009, [FLESH, CALCITE, BONE], 6, 6)
        for i in range(3):
            x = .037 + .037 * i
            y = .284 - .033 * i
            f.horn((x, y, .887 + .009 * i), (x + .031, y + .023, .819 + .016 * i),
                   (x + .022, y - .014, .746 + .038 * i), .031, [SCAR, HORN, SCORIA, HORN])
    f.frame = SKULL
    f.horn((0, .279, .888), (0, .335, .799), (0, .302, .701), .041,
           [SCAR, HORN, HORN, SCORIA, CALCITE], 12, 9)
    f.attach("Head")
    f.frame = SKULL
    # The same split-sun mark appears on the breastplate, blade and crown.
    f.plate([(0, .203, 1.321), (-.043, .235, 1.182), (0, .29, 1.083), (.043, .235, 1.182)],
            (0, 1, .40), .021, BASALT, BRASS)
    f.almond((0, .262, 1.17), .024, .053, .014, (0, 1, .39), 0, RUNE)


def muscles(f):
    """Sinewy transitions from the chest into the armored arms and tail."""
    for s, side in SIDES:
        f.attach("Spine")
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        f.shell((.117, .132, .949), [(-.081, .051, .022), (-.060, .107, .052),
                                     (-.026, .144, .078), (.02, .129, .066), (.068, .081, .032)],
                [ASH, SCAR, SIN, SCAR, SCORIA], 11)
        f.tube([(.012, .165, .94), (.095, .136, 1.012), (.193, .102, 1.017), (.23, 0, .963)],
               [.025, .055, .061, .041], [SCAR, SIN, SCORIA, ASH], 10)
        for i in range(3):
            z = .866 - i * .058
            f.tube([(.053, .185 - .011 * i, z - .048), (.161 - .008 * i, .141, z),
                    (.215 - .013 * i, .078, z + .037), (.206 - .009 * i, -.055, z + .066)],
                   [.017, .029, .027, .012], [ASH, SCAR, SIN, SCAR], 7)
        f.attach("Arm." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        f.tube([(.234, .013, .954), (.288, .016, .89), (.336, .025, .822), (.379, -.020, .735)],
               [.084, .113, .096, .052], [SCAR, SIN, SCAR, ASH], 12)
        f.attach("Thigh." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        f.tube([(.120, .006, .580), (.166, .054, .510), (.189, .071, .456), (.181, .082, .365)],
               [.082, .096, .089, .045], [ASH, SCAR, SIN, SCAR], 10)
    f.attach("TailTip")
    f.horn((0, -.77, .614), (0, -.974, .625), (0, -.951, .877),
           .061, [HORN, SCORIA, HORN, CALCITE], 16, 8, .13)
    for i in range(5):
        f.horn((0, -.521 - .066 * i, .51 + .038 * i),
               (0, -.568 - .066 * i, .58 + .038 * i), (0, -.624 - .066 * i, .61 + .038 * i),
               .023, [HORN, ANTIQUE, CALCITE], 6, 6)
