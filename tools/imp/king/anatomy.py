"""Grow a mature demon from the original Cinder skin and armature."""

import bmesh
import bpy
import crown
from forge import dress_body
from kit import (
    ANTIQUE, ASH, BRASS, CALCITE, GOLD, HORN,
    SCAR, SCORIA, SIDES, SIN, Matrix, Vector,
)

BUILD = Matrix.Diagonal((1.29, 1.20, 1.18, 1.0))
NECK = Vector((0, .055, .87))
SKULL = Matrix.Translation(BUILD @ NECK) @ Matrix.Diagonal((.92, .99, 1.1, 1)) @ Matrix.Translation(-NECK)
HINGE = SKULL @ Vector((0, .162, .947))
# Landmark ranges are on the *original* Cinder datablock, before joining or
# mirroring anything. Never write these changes back to demon_imp.blend.
REMOVE = (
    (0, 1883),  # Small imp head. The king uses a continuous jaw and six sockets.
    (2473, 2756),  # belt buckle, rivets and loincloth
    (4493, 4637),  # baldric
)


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
    body.vertex_groups.new(name="Mandible")
    patina = data.color_attributes["Patina"]
    discard = []
    for v in data.vertices:
        i = v.index
        z = v.co.z
        if select(i, REMOVE):
            discard.append(i)
            continue
        v.co = BUILD @ v.co
        # Pull the latissimus and deltoid planes out of the rib cage.
        if 1883 <= i < 2171:
            swell = max(0, 1 - ((z - .795) / .16) ** 2)
            v.co.x *= 1 + .11 * swell
            v.co.y *= 1 + .09 * swell
        # Recess the front of the old neck behind the new pharynx.
        # The spine stays vertical as the king tips his head back to roar.
        if 1883 <= i < 2473 and v.co.y > 0:
            throat = min(1., max(0., (z - .835) / .064))
            v.co.y *= 1 - .41 * throat
        r, g, b, _ = patina.data[i].color_srgb
        if r > 1.4 * g and g < .39:
            # Charcoal in deep folds, blood-red ridges.
            scale = min(1.13, .45 + r * 1.08)
            patina.data[i].color_srgb = (r * .88 * scale, g * .85, b * 1.05 + .025, 1)
        elif r < .83:
            patina.data[i].color_srgb = (r * .75, g * .73, b * .83, 1)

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
        crown.rack(f, path, widths)
        f.horn((.117, .060, 1.168), (.273, -.122, 1.358), (.091, -.06, 1.557),
               .074, [SCAR, HORN, HORN, SCORIA, CALCITE], 18, 10, .15, .84)
        f.horn((.137, .078, 1.13), (.39, -.205, 1.134), (.477, -.215, 1.356),
               .060, [HORN, SCORIA, HORN, CALCITE], 15, 9)
        crown.tine(f, (.116, .144, .991), (.223, .153, 1.015), (.304, .108, 1.076), .028)
        crown.tine(f, (.126, .175, 1.116), (.191, .231, 1.202), (.274, .159, 1.274),
                   .035, broken=side == "L", depth=21)
        # Uneven fragments of chain on the crown.
        n = 5 if side == "L" else 3
        f.chain((.270, .049, 1.22), (.302, .070, 1.193), (.305, .069, 1.19 - .022 * n), n, .009)
        f.horn((.305, .069, 1.19 - .022 * n), (.31, .070, 1.15 - .022 * n),
               (.308, .079, 1.114 - .022 * n), .011, [BRASS, GOLD, ANTIQUE], 4, 5)
    f.frame = SKULL
    for i, y in enumerate([.16, .073, -.024, -.084]):
        f.horn((0, y, 1.178 - .014 * i), (0, y - .005, 1.35 - .03 * i),
               (0, y - .09, 1.463 - .04 * i), .056, [HORN, SCORIA, HORN, CALCITE])

    crown.diadem(f)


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
