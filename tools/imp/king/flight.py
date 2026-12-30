"""Paired wings. Two long arm bones carry a fan of five two-joint digits.

The spar, its skin and its fire ribbons share the same bind curves. The
scallops are in the mesh, while tiny pinholes and sparks live in Godot.
"""

from math import asin, cos, pi, sin

import bpy
from kit import (
    ANTIQUE, BASALT, BONE, CALCITE, COAL, CORE, HORN, MAGMA, SCAR, SCORIA, SIDES,
    Matrix, Smith, Vector, X, Y, Z,
)
from motions import rot

BASE = Vector((.141, -.119, .941))
ELBOW = Vector((.450, -.269, 1.235))
WRIST = Vector((.850, -.173, 1.814))
# Leading claw to innermost spur. The last seam returns to the elbow.
RAYS = [
    ((1.514, -.201, 1.631), (2.165, -.412, .789)),
    ((1.335, -.360, 1.328), (1.902, -.584, .272)),
    ((1.105, -.475, 1.245), (1.365, -.765, .184)),
    ((.807, -.550, 1.172), (.849, -.762, .318)),
    ((.582, -.483, 1.114), (.413, -.647, .502)),
    (ELBOW, BASE),
]


def mirror(p, s):
    return Vector((p[0] * s, p[1], p[2]))


def extend_rig(rig):
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    edit = rig.data.edit_bones
    for s, side in SIDES:
        def add(name, start, end, parent):
            b = edit.new(name + "." + side)
            b.head, b.tail = mirror(start, s), mirror(end, s)
            b.parent = parent
            return b
        arm = add("Wing", BASE, ELBOW, edit["Spine"])
        wrist = add("Pinion", ELBOW, WRIST, arm)
        for i, (k, tip) in enumerate(RAYS[:-1]):
            digit = add("Ray%d" % i, WRIST, k, wrist)
            add("Spur%d" % i, k, tip, digit)
    bpy.ops.object.mode_set(mode="OBJECT")


def curve(i, t):
    """Cubic arc through the wrist, a joint at t=.5 and the terminal claw."""
    a = WRIST
    b, c = (Vector(p) for p in RAYS[i])
    return a * ((1 - t) * (1 - 2*t)) + b * (4 * t * (1 - t)) + c * (t * (2*t - 1))


def weight(i, t, side):
    # The inner seam follows the arm rather than the fingers.
    a, b = ("Ray%d" % i, "Spur%d" % i) if i < 5 else ("Pinion", "Wing")
    k = max(0, min(1, (t - .36) / .28))
    k = k * k * (3 - 2*k)
    return {a + "." + side: 1-k, b + "." + side: k}


def web_point(i, u, v, s, side):
    arc = sin(pi * u) ** .68
    scallop = (.157, .206, .164, .184, .127)[i]
    t = v * (1 - arc * (scallop + .024 * cos(13 * u + i)))
    between = curve(i, t).lerp(curve(i + 1, t), u)
    between.y -= .09 * arc * sin(t * pi * .86)
    between.y += .017 * sin(u * pi * 6 + t * 5 + i) * arc * t
    weights = {}
    for j, k in [(i, 1-u), (i+1, u)]:
        for name, value in weight(j, t, side).items():
            weights[name] = k * value
    return mirror(between, s), weights


def wing_web(f, fire, s, side):
    f.attach("Pinion." + side)
    fire.attach("Pinion." + side)
    cols = 18
    for i in range(len(RAYS) - 1):
        previous = []
        for j in range(24):
            row = []
            v = .024 + .976 * j / 23
            for k in range(cols + 1):
                u = k / cols
                pos, weights = web_point(i, u, v, s, side)
                row.append(f.v(pos, SCAR, weights=weights, uv=(i + u, v), smooth=True))
                if j and k:
                    f.faces.append((previous[k - 1], previous[k], row[k], row[k - 1]))
            previous = row
        # The shader extrudes these narrow lips in world up, even mid-flap.
        for back in (False, True):
            previous = []
            for j in range(3):
                row = []
                for k in range(cols + 1):
                    u = k / cols
                    pos, w = web_point(i, u, .985 if back else .928, s, side)
                    pos.y += -.023 if back else .021
                    pos.z += .01 * j
                    row.append(fire.v(pos, MAGMA if not back else COAL, weights=w, uv=(i + u, j * .5)))
                    if j and k:
                        fire.faces.append((previous[k-1], previous[k], row[k], row[k-1]))
                previous = row
    previous = []
    for j in range(3):
        row = []
        for k in range(39):
            t = k / 38
            p = mirror(curve(0, t), s)
            p.z += j * .018
            row.append(fire.v(p, CORE, weights=weight(0, t, side), uv=(6.0 + 2.8 * t, j * .5)))
            if j and k:
                fire.faces.append((previous[k-1], previous[k], row[k], row[k-1]))
        previous = row


def spar(f, i, s, side):
    rings = []
    for j in range(23):
        t = j / 22
        p = mirror(curve(i, t), s)
        axis = mirror(curve(i, t + .008) - curve(i, t - .008), s).normalized()
        a = axis.cross(Y).normalized()
        b = a.cross(axis).normalized()
        ring = []
        w = weight(i, t, side)
        r = (.024 + .03 * (1 - t) ** 2) * (1.35 if i == 0 else .7)
        r *= 1 + .26 * max(0, 1 - abs(t - .5) * 11)
        r *= max(.04, min(1, (1.0 - t) * 8))
        for index in range(9):
            angle = index * 2 * pi / 9
            color = [HORN, ANTIQUE, HORN, SCORIA, SCAR, SCORIA, HORN, ANTIQUE, HORN][index]
            if j == 11:
                color = SCORIA
            if t > .932:
                color = CALCITE
            p1 = p + (a * cos(angle) + b * sin(angle)) * r
            ring.append(f.v(p1, color, weights=w))
        rings.append(ring)
    f.bands(rings)
    f.attach("Spur%d.%s" % (i, side))
    f.frame = Matrix.Diagonal((s, 1, 1, 1))
    p = curve(i, .53)
    if i == 0:
        for j in range(5):
            k = .552 + .068 * j
            p = curve(i, k)
            f.horn(p, p + Vector((.05, -.018, .12)), p + Vector((.175 - j * .02, -.04, .142 - j * .02)),
                   .038 - j * .0045, [HORN, SCORIA, HORN, CALCITE], 7, 7)
    else:
        f.horn(p, p + Vector((.014, .069, -.003)), p + Vector((.02, .10, -.102)),
               .023, [SCAR, HORN, CALCITE], 6, 6)
    p = curve(i, .527)
    f.collar(p, curve(i, .81), .045 if i == 0 else .027, .028, HORN, ANTIQUE, 9)


def wings(rig, f):
    skin, fire = Smith(rig), Smith(rig)
    for s, side in SIDES:
        f.attach("Wing." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        f.tube([BASE, (.256, -.191, 1.1), ELBOW], [.112, .079, .082], [SCAR, HORN, SCORIA], 11)
        f.horn(ELBOW, (.603, -.31, 1.25), (.694, -.36, 1.328), .06, [SCAR, HORN, ANTIQUE])
        f.attach("Pinion." + side)
        f.frame = Matrix.Diagonal((s, 1, 1, 1))
        f.tube([ELBOW, curve(5, .325), curve(5, .15), WRIST],
               [.081, .06, .048, .068], [SCAR, HORN, SCORIA, HORN], 11)
        for j in range(4):
            p = curve(5, .29 - .066 * j)
            f.horn(p, p + Vector((-.081, .022, .057)), p + Vector((-.124, .041, .16 + .031 * j)),
                   .031, [SCAR, HORN, ANTIQUE, CALCITE], 8, 7)
        f.horn(WRIST, (.842, -.119, 2.04), (1.011, -.08, 2.156),
               .083, [SCAR, HORN, SCORIA, CALCITE, BONE], 14, 11)
        f.horn(WRIST, (1.042, -.155, 1.924), (1.209, -.101, 1.943),
               .051, [HORN, SCORIA, CALCITE], 11, 7)
        f.gem(WRIST, (.122, .078, .106), BASALT, 10)
        f.almond((.85, -.103, 1.81), .090, .042, .017, Y, -.22, CORE)
        for i in range(5):
            f.frame = Matrix.Identity(4)
            spar(f, i, s, side)
        wing_web(skin, fire, s, side)
    skin.mesh("Membrane")
    fire.mesh("Blaze")


def pose_wings(rest, pose, chest, yaw, gesture, p):
    fold, lift, press = gesture
    rad = pi / 180
    for s, side in SIDES:
        root = mirror(BASE, s)
        joint = mirror(ELBOW, s)
        palm = mirror(WRIST, s)
        wave = sin(p + s * .49)
        # Counter-rotate at the scapula so a committed sword turn doesn't
        # sweep five metres of wing through the player in front of the boss.
        turn = rot(Z, -rad * (.27 * yaw + s * (39 * fold + 27 * press + 2.4 * wave)))
        turn @= rot(Y, s * rad * (4 * fold - .56 * lift))
        arm = Matrix.Translation(chest @ root) @ turn @ Matrix.Translation(-root)
        turn = rot(X, rad * (12 * fold + 3 * wave))
        turn @= rot(Y, s * rad * (-16 * fold - .37 * lift))
        elbow = arm @ Matrix.Translation(joint) @ turn @ Matrix.Translation(-joint)
        pose["Wing." + side] = arm @ rest["Wing." + side]
        pose["Pinion." + side] = elbow @ rest["Pinion." + side]
        for i in range(5):
            lag = sin(p - .73 - i * .31 + s * .24)
            turn = rot(Y, s * rad * ((48 - 9 * i) * fold + .50 * lift + 2.6 * lag))
            turn @= rot(Z, -s * rad * ((31 - 7 * i) * fold + 10 * press))
            finger = elbow @ Matrix.Translation(palm) @ turn @ Matrix.Translation(-palm)
            knuckle = mirror(RAYS[i][0], s)
            bend = rot(Y, s * rad * (fold * (21 - 3 * i) + .21 * lift + 3 * lag))
            bend @= rot(X, rad * (-8 * fold - 13 * press + 3 * wave))
            tip = finger @ Matrix.Translation(knuckle) @ bend @ Matrix.Translation(-knuckle)
            ray, spur = "Ray%d.%s" % (i, side), "Spur%d.%s" % (i, side)
            pose[ray] = finger @ rest[ray]
            pose[spur] = tip @ rest[spur]
        clear_floor(pose, side)


def clear_floor(pose, side):
    """Lift the whole fan about its shoulder as the body drops to a knee."""
    shoulder = pose["Wing." + side].translation.copy()
    claws = []
    for i, (start, end) in enumerate(RAYS[:-1]):
        bone = pose["Spur%d.%s" % (i, side)]
        claws.append(bone @ (Y * (Vector(end) - Vector(start)).length))
    low = min(claws, key=lambda p: p.z)
    if low.z >= .11:
        return
    # Ease the last few centimetres so that a wing doesn't snap off the floor.
    h = max(0, low.z + .03)
    goal = .04 + h * h / .28
    reach = low - shoulder
    turn = asin((goal - shoulder.z) / reach.length) - asin(reach.z / reach.length)
    lift = rot(reach.cross(Z).normalized(), turn)
    adjust = Matrix.Translation(shoulder) @ lift @ Matrix.Translation(-shoulder)
    for name in ("Wing", "Pinion", *(f"Ray{i}" for i in range(5)), *(f"Spur{i}" for i in range(5))):
        key = name + "." + side
        pose[key] = adjust @ pose[key]
