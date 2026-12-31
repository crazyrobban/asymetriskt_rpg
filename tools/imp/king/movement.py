"""Prop-led combat clips baked into ImpRig at 30 fps. No run-time IK."""

from math import cos, radians, sin, tau

import bpy
import expression
import flight
from blade import GRIP, TIP
from kit import Matrix, Vector, X, Y, Z, SIDES
from motions import at, rot, solve
from sequences import CLIPS


def about(point, turn):
    return at(point, turn) @ Matrix.Translation(-point)


def leg_pose(rest, pose, sign, side, foot, turn, pitch, yaw):
    chain = [b + "." + side for b in ("Thigh", "Shin", "Foot")]
    toe = rot(Z, -radians(sign * 13 + turn)) @ rot(X, radians(pitch))
    pole = Vector((sign * .54 + yaw * .009, .95, -.25))
    solve(pose, rest, chain, foot, toe @ rest[chain[-1]].to_quaternion().to_matrix().to_4x4(), pole)


def grip(rest, pose, center, azimuth, elevation, roll, yaw, roll_hint=0):
    """Project the rigid sword onto the reach of both arms.

    Each palm's orientation relative to its handle is measured once from
    the original imp's right fist. Mirror that grip for the trailing hand.
    """
    basis = rot(Z, -radians(azimuth)) @ rot(X, radians(elevation)) @ rot(Y, radians(roll))
    sockets = {}
    local = rest["Greatsword"].inverted() @ rest["Hand.R"]
    for s, side in SIDES:
        flip = Matrix.Diagonal((s, 1, 1, 1))
        twist = rot(Y, radians((roll_hint + 14) * s))
        sockets[side] = basis @ Matrix.Translation(Y * s * GRIP * .5) @ twist @ flip @ local @ flip
    reach = sum((rest[a].translation - rest[b].translation).length
                for a, b in [("Arm.R", "Elbow.R"), ("Elbow.R", "Hand.R")]) - .0015
    for _ in range(12):
        for side, socket in sockets.items():
            offset = center + socket.translation - pose["Arm." + side].translation
            if offset.length > reach:
                center -= offset.normalized() * (offset.length - reach)
    for s, side in SIDES:
        chain = [b + "." + side for b in ("Arm", "Elbow", "Hand")]
        wrist = sockets[side]
        pole = Vector((s * .56, -.37, -.69))
        pole.rotate(rot(Z, -radians(yaw)).to_quaternion())
        solve(pose, rest, chain, center + wrist.translation, wrist.to_quaternion().to_matrix().to_4x4(), pole)
    pose["Greatsword"] = Matrix.Translation(center) @ basis @ Matrix.Translation(Y * GRIP * .5)


def body_pose(rest, body, weapon, feet, wings, phase, float_height=0.0, gaze=0):
    dx, dy, dz, yaw, lean, tilt, jaw, nod = body
    x, y, z, az, el, roll = weapon
    push, rise, trail, foot_twist = feet
    # Cubic tangents can extend a takeoff below the flagstones.
    # Compress the pelvis during the crouch but keep both soles planted.
    rise = max(0, rise)
    float_height = max(0, float_height)
    move = Vector((dx, dy, dz + float_height))
    pelvis = rest["Hips"].translation.copy()
    lower = Matrix.Translation(move) @ about(pelvis, rot(Z, -radians(.37 * yaw)))
    pose = {name: lower @ m for name, m in rest.items()}
    center = pose["Spine"].translation.copy()
    twist = rot(Z, -radians(.63 * yaw)) @ rot(X, -radians(lean)) @ rot(Y, radians(tilt))
    upper = about(center, twist) @ lower
    for key in ["Spine", "Arm.L", "Arm.R", "Head"]:
        pose[key] = upper @ rest[key]
    # Keep the eyes on the victim while the leading shoulder winds up.
    neck = pose["Head"].translation.copy()
    face = rot(Z, -radians(.23 * yaw + gaze)) @ rot(X, -radians(nod)) @ rot(Y, radians(.40 * tilt))
    delta = at(neck, face) @ Matrix.Translation(-rest["Head"].translation)
    pose["Head"] = delta @ rest["Head"]
    pose["Mandible"] = delta @ about(rest["Mandible"].translation, rot(X, -radians(jaw))) @ rest["Mandible"]
    for s, side in SIDES:
        p = rest["Foot." + side].translation.copy()
        p.x += s * (.036 + .041 * abs(push))
        p.y += .011 - s * .067 + (push if s == -1 else trail)
        p.z += float_height + (rise if s == -1 else 0)
        leg_pose(rest, pose, s, side, p, foot_twist if s < 0 else .19 * yaw,
                 -rise * 92 if s < 0 else 0, yaw)
        name = "Pennon." + side
        cloth = pose[name]
        flutter = 8 * sin(phase + s * .9) - 5.0 * dz
        turn = rot(X, radians(19 - dz * 67 + flutter + 47 * max(0, push)))
        pose[name] = about(cloth.translation, rot(Y, -s * .09) @ turn) @ cloth
    for j, tail in enumerate(["Tail", "TailTip"]):
        turn = rot(Z, radians(-12 * sin(phase + j * 1.3) + .36 * yaw))
        turn @= rot(X, radians(7 * cos(phase - j * .8) + dz * 70))
        swing = about(pose[tail].translation, turn)
        if not j:
            pose["Tail"] = swing @ pose["Tail"]
        pose["TailTip"] = swing @ pose["TailTip"]
    grip(rest, pose, Vector((x, y, z + float_height)), az, el, roll, yaw)
    flight.pose_wings(rest, pose, upper, yaw, wings, phase)
    return pose


def walk_feet(rest, pose, phase, yaw):
    # 0.70 m per stride in bind space. During stance the foot moves back
    # at constant world speed, while the other heel rolls through the air.
    for s, side in SIDES:
        t = (phase / tau + (.5 if s == 1 else 0)) % 1
        p = rest["Foot." + side].translation.copy()
        p.x += s * .019
        lift = pitch = 0.0
        if t < .55:
            slide = .1925 - .7 * t
        else:
            k = (t - .55) / .45
            lift = sin(k * tau * .5)
            stride = k * k * (3 - 2 * k)
            slide = -.1925 - .315 * k + .7 * stride
            # Push off the long claws, then roll up to clear the ground
            # as the foot passes the standing leg. Land heel first.
            pitch = lift * (-17 + 27 * stride)
        p.y += slide
        p.z += .097 * lift
        leg_pose(rest, pose, s, side, p, 0, pitch, yaw)
        name = "Pennon." + side
        pose[name] = about(pose[name].translation, rot(X, radians(88 * slide))) @ pose[name]


def pivot_pose(rest, tick, frames, sign):
    """Turn 120 degrees in place. The outer foot braces while the
    inner foot opens, then the weight transfers for the second step.
    """
    t = tick / frames
    wave = sin(tau * t)
    yaw = 12 - sign * (13 + 5 * wave)
    body = (.028 * wave * sign, 0, -.047 - .016 * cos(tau * 2 * t),
            yaw, 12, 3 * sign, 7, 9)
    weapon = (.100, .34, .70 + .022 * wave, 71 - 18 * sign, -19, 52)
    wings = (.52 + .034 * wave, 1, -.11 * sign)
    pose = body_pose(rest, body, weapon, PLANT, wings, t * tau, gaze=-17 * sign)
    for s, side in SIDES:
        phase = (t + (.5 if s == -sign else 0)) % 1
        k = max(0, (phase - .54) / .46)
        lift = sin(k * tau * .5)
        # Counter-rotate the planted ankle at exactly the actor's speed.
        angle = sign * 120 * (.27 - phase + k * k * (3 - 2 * k))
        p = rest["Foot." + side].translation.copy()
        p.x += s * .044
        p.y += .011 - s * .067
        p = rot(Z, radians(angle)) @ p
        p.z += .074 * lift
        leg_pose(rest, pose, s, side, p, -angle, -lift * 7, yaw)
    return pose


PLANT = (0, 0, 0, 0)


def rest_pose(rest, tick, frames, walk):
    p = tau * tick / frames
    h = sin(p)
    yaw = 12 + (13 * cos(p) if walk else 1.7 * h)
    lift = -.046 - .017 * cos(2 * p - 1.1) if walk else -.025 + .007 * h
    body = (.032 * h if walk else .005 * h, 0, lift, yaw, 12 if walk else 9 - 2 * h,
            -3 * h if walk else h * 1.3, 5 + 2 * cos(p), 10 + 2.4 * cos(p))
    weapon = (.100 + (.046 if walk else .008) * cos(p), .377, .72 + lift, 73 + (10 if walk else 2) * cos(p),
              -21 + (3 * sin(p * 2) if walk else 1.8 * cos(p)), 56 + 2 * h)
    wing = (.48 + .04 * h if walk else .41 + .066 * h, (3 if walk else 5) * cos(p), .045 * sin(p - .7))
    pose = body_pose(rest, body, weapon, PLANT, wing, p, gaze=-2 * h)
    if walk:
        walk_feet(rest, pose, p, yaw)
    return pose


def bake(rig):
    rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
    rig.animation_data_create()
    scene = bpy.context.scene
    scene.render.fps = 30
    scene.frame_start = 0
    scene.frame_end = 90
    clips = {"Idle-loop": 90, "Walk-loop": 36, "PivotL-loop": 30, "PivotR-loop": 30}
    clips.update({name: seq.end for name, seq in CLIPS.items()})
    for clip, frames in clips.items():
        action = bpy.data.actions.new(clip)
        action.use_fake_user = True
        rig.animation_data.action = action
        previous = {}
        tip_heights = []
        for tick in range(frames + 1):
            if clip in CLIPS:
                pose = body_pose(rest, *CLIPS[clip].pose(tick))
            elif clip.startswith("Pivot"):
                pose = pivot_pose(rest, tick, frames, 1 if clip == "PivotL-loop" else -1)
            else:
                pose = rest_pose(rest, tick, frames, clip == "Walk-loop")
            expression.animate(pose, rest, clip, tick, frames)
            tip_heights.append((pose["Greatsword"] @ (Y * TIP)).z)
            for b in rig.pose.bones:
                bind = rest[b.name]
                if b.parent:
                    bind = pose[b.parent.name] @ rest[b.parent.name].inverted() @ bind
                local = bind.inverted() @ pose[b.name]
                q = local.to_quaternion()
                if b.name in previous:
                    q.make_compatible(previous[b.name])
                previous[b.name] = q
                b.rotation_mode = "QUATERNION"
                b.rotation_quaternion = q
                b.location = local.translation
                b.scale = (1, 1, 1)
                b.keyframe_insert(data_path="rotation_quaternion", frame=tick)
                if b.name in ("Hips", "Greatsword") or b.name.startswith(("Brow.", "Snarl.", "Lid")):
                    b.keyframe_insert(data_path="location", frame=tick)
        print("Action %s: %d frames, lowest tip %.3f" % (clip, frames, min(tip_heights)))
    rig.animation_data.action = bpy.data.actions["Idle-loop"]
    scene.frame_set(0)
