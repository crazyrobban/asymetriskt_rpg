"""Bake prop-led poses onto the existing 18-bone rig. No IK solver needed in game."""

from math import cos, sin, tau

import bpy
from forge import X, Y, Z
from mathutils import Matrix, Vector


def rot(axis, angle):
    return Matrix.Rotation(angle, 4, axis)


def at(point, rotation):
    return Matrix.Translation(point) @ rotation


def curve(keys, frame):
    # Cubic Hermite with tangents shared across keys. End poses come to rest.
    for index in range(len(keys) - 1):
        a, b = keys[index : index + 2]
        if frame > b[0]:
            continue
        prev = keys[max(0, index - 1)]
        after = keys[min(len(keys) - 1, index + 2)]
        dt = b[0] - a[0]
        t = (frame - a[0]) / dt
        out = []
        for i in range(1, len(a)):
            up = dt * (b[i] - prev[i]) / (b[0] - prev[0]) if index else 0
            down = dt * (after[i] - a[i]) / (after[0] - a[0]) if b != after else 0
            out.append(a[i] + (b[i] - a[i]) * t * t * (3 - 2 * t) + t * (1 - t) * ((1 - t) * up - t * down))
        return out
    return keys[-1][1:]


# Right-hand position, pitch, tilt, yaw, twist, torso yaw, lean and support grip.
# The hands follow the prop, including through the release and the heavy follow-through.
BOW = (0.112, 0.274, 0.583, -0.31, -0.13, 0.37, 0, 0.13, 0.03, 0.184)
AXE = (0.128, 0.295, 0.547, 1.13, -1.02, 0.04, 0.78, 0.13, 0.046, 0.311)
STAFF = (0.338, 0.203, 0.613, 1.48, 0.10, 0.01, 0, 0.075, 0.035, 0)
SHOOT = [
    (0, *BOW),
    (8, 0.153, 0.245, 0.681, -0.07, 0, 0.118, 0, 0.24, 0.043, 0.19),
    (17, 0.151, 0.248, 0.736, 0.041, 0, 0.018, 0, 0.33, 0.067, 0.189),
    (27, 0.151, 0.258, 0.738, 0.043, 0, 0.005, 0, 0.32, 0.061, 0.189),
    (30, 0.18, 0.185, 0.764, 0.245, -0.118, -0.035, 0.051, 0.18, 0.149, 0.185),
    (39, 0.135, 0.257, 0.622, -0.111, -0.295, 0.29, 0.012, 0.128, -0.09, 0.205),
    (50, 0.098, 0.252, 0.553, 0.151, -0.412, 0.36, 0.226, 0.18, -0.171, 0.253),
    (64, 0.085, 0.276, 0.566, 0.191, -0.262, 0.435, 0.242, 0.17, -0.141, -0.009),
    (73, 0.118, 0.254, 0.595, -0.056, -0.12, 0.387, 0.03, 0.14, -0.014, 0.175),
    (80, *BOW),
]
CHOP = [
    (0, *AXE),
    (8, 0.123, 0.285, 0.488, 1.02, -1.13, 0.1, 0.79, 0.29, -0.12, 0.295),
    (19, -0.046, 0.299, 0.855, 1.778, -1.14, 0.14, 0.49, 0.59, 0.207, 0.241),
    (24, -0.094, 0.313, 0.953, 1.916, -0.898, -0.108, 0.28, 0.62, 0.226, 0.221),
    (29, 0.024, 0.365, 0.893, 1.014, -0.805, 0.092, 0.142, 0.33, 0.144, 0.186),
    (33, 0.029, 0.336, 0.718, -0.037, -0.23, 0.035, 0.021, 0.19, -0.203, 0.166),
    (37, 0.173, 0.359, 0.572, -0.226, -0.186, -0.30, 0.07, -0.25, -0.32, 0.194),
    (40, 0.19, 0.346, 0.568, -0.233, -0.14, -0.38, 0.16, -0.32, -0.3, 0.202),
    (45, 0.199, 0.336, 0.551, -0.181, -0.1, -0.38, 0.26, -0.32, -0.3, 0.215),
    (54, 0.179, 0.318, 0.538, 0.345, -0.4, -0.19, 0.369, -0.21, -0.104, 0.263),
    (66, *AXE),
]
BASH = [
    (0, *STAFF),
    (8, 0.416, 0.075, 0.786, 1.239, 0.477, 0.132, 0, -0.353, 0.117, 0),
    (15, 0.425, 0.039, 0.833, 1.515, 0.532, 0.164, 0, -0.41, 0.148, 0),
    (22, 0.119, 0.489, 0.712, 0.13, 0.08, 0.105, 0.0, 0.364, -0.17, 0),
    (26, -0.022, 0.42, 0.685, 0.018, 0.011, 0.484, -0.132, 0.58, -0.177, 0),
    (33, 0.265, 0.359, 0.619, 0.628, 0.11, 0.162, 0.09, 0.43, -0.04, 0),
    (46, *STAFF),
]
MEND = [
    (0, *STAFF),
    (11, 0.414, 0.216, 0.758, 1.62, 0.217, 0.022, 0.034, -0.157, 0.101, 0),
    (25, 0.382, 0.246, 0.874, 1.338, 0.12, 0.108, 0.107, -0.187, 0.158, 0),
    (32, 0.307, 0.357, 0.744, 0.901, -0.053, 0.218, 0.019, 0.106, -0.084, 0),
    (37, 0.3, 0.374, 0.694, 0.814, -0.109, 0.233, 0.061, 0.164, -0.084, 0),
    (55, *STAFF),
]
RAISE = [
    (0, *STAFF),
    (12, 0.413, 0.303, 0.654, 1.44, 0.107, 0, 0.01, 0.19, -0.129, 0),
    (25, 0.412, 0.297, 0.59, 1.488, 0.121, 0.09, 0.009, 0.147, -0.228, 0),
    (44, 0.45, 0.174, 0.866, 1.609, 0.196, 0.1, 0.041, -0.183, 0.189, 0),
    (61, 0.40, 0.133, 1.076, 1.476, 0.131, 0, 0.019, -0.253, 0.236, 0),
    (68, 0.373, 0.161, 1.036, 1.466, 0.124, 0, 0.018, -0.255, 0.217, 0),
    (75, 0.317, 0.386, 0.699, 0.846, 0.044, 0.127, 0, 0.218, -0.148, 0),
    (81, 0.329, 0.367, 0.683, 0.918, 0.091, 0.121, 0, 0.147, -0.101, 0),
    (105, *STAFF),
]
CAST_HAND = {
    "Mend": [
        (0, -0.29, 0.336, 0.52),
        (12, -0.346, 0.382, 0.729),
        (26, -0.315, 0.331, 0.923),
        (33, -0.184, 0.552, 0.891),
        (42, -0.225, 0.512, 0.788),
        (55, -0.29, 0.336, 0.52),
    ],
    "Raise": [
        (0, -0.29, 0.336, 0.52),
        (15, -0.312, 0.412, 0.49),
        (25, -0.418, 0.32, 0.473),
        (47, -0.511, 0.204, 0.915),
        (61, -0.424, 0.221, 1.174),
        (69, -0.334, 0.278, 1.155),
        (76, -0.17, 0.54, 0.754),
        (86, -0.224, 0.504, 0.68),
        (105, -0.29, 0.336, 0.52),
    ],
}

# Hip offset, hip yaw, lead foot advance and height. Both feet are solved
# back to the floor in armature space so the stance does not slide as it loads.
GATHER = (0, 0, 0, 0, 0, 0)
WEIGHT = {
    "Chop": [
        (0, *GATHER),
        (9, 0.035, -0.028, -0.045, 0.085, 0.006, 0.003),
        (18, 0.028, -0.031, 0.003, 0.15, 0.058, 0.068),
        (25, 0.018, -0.012, 0.025, 0.135, 0.12, 0.038),
        (31, -0.025, 0.075, -0.014, -0.044, 0.173, 0),
        (37, -0.057, 0.115, -0.088, -0.21, 0.173, 0),
        (43, -0.052, 0.107, -0.085, -0.24, 0.173, 0),
        (49, -0.029, 0.069, -0.051, -0.16, 0.173, 0),
        (56, 0.017, 0.007, -0.011, -0.038, 0.102, 0.056),
        (63, 0.009, -0.008, -0.008, 0.01, 0.004, 0.003),
        (66, *GATHER),
    ],
    "Jab": [
        (0, *GATHER),
        (8, 0.023, -0.019, -0.034, -0.088, 0.029, 0.03),
        (15, 0.036, -0.02, -0.016, -0.11, 0.071, 0.032),
        (20, -0.009, 0.055, -0.049, 0.042, 0.148, 0),
        (24, -0.035, 0.093, -0.055, 0.16, 0.148, 0),
        (31, -0.029, 0.069, -0.035, 0.137, 0.148, 0),
        (38, 0.008, -0.009, -0.003, 0.012, 0.066, 0.042),
        (46, *GATHER),
    ],
    "Shoot": [
        (0, *GATHER),
        (8, 0.018, -0.013, -0.024, 0.028, 0.052, 0.04),
        (14, 0.009, 0.014, -0.039, 0.101, 0.1, 0),
        (26, -0.011, 0.036, -0.052, 0.113, 0.1, 0),
        (30, 0.027, -0.038, -0.014, 0.092, 0.1, 0),
        (37, 0.016, -0.018, -0.032, 0.04, 0.1, 0),
        (50, -0.03, 0.024, -0.082, 0.041, 0.1, 0),
        (64, 0.009, -0.018, -0.027, -0.053, 0.1, 0),
        (72, 0.023, -0.002, -0.018, -0.05, 0.047, 0.034),
        (80, *GATHER),
    ],
    "Mend": [
        (0, *GATHER),
        (9, 0.017, -0.008, -0.024, -0.012, 0.012, 0.014),
        (18, 0.019, -0.012, -0.008, -0.104, 0.088, 0),
        (26, -0.009, 0.005, 0.017, -0.113, 0.088, 0),
        (34, -0.03, 0.058, -0.064, 0.024, 0.088, 0),
        (40, -0.021, 0.052, -0.057, 0.019, 0.088, 0),
        (49, 0.008, -0.009, -0.012, 0.023, 0.042, 0.037),
        (55, *GATHER),
    ],
    "Raise": [
        (0, *GATHER),
        (12, 0.024, -0.021, -0.039, 0.057, 0.044, 0.036),
        (27, -0.036, 0.047, -0.082, 0.155, 0.095, 0),
        (46, -0.008, 0.01, -0.007, 0.003, 0.095, 0),
        (61, 0.024, -0.024, 0.031, -0.072, 0.095, 0),
        (69, 0.021, -0.02, 0.024, -0.054, 0.095, 0),
        (77, -0.026, 0.061, -0.092, 0.106, 0.095, 0),
        (85, -0.017, 0.041, -0.072, 0.089, 0.095, 0),
        (96, 0.019, -0.008, -0.021, 0.023, 0.053, 0.036),
        (105, *GATHER),
    ],
}


def capture(rig, name):
    action = bpy.data.actions[name]
    rig.animation_data.action = action
    clips = []
    for frame in range(int(action.frame_range[0]), int(action.frame_range[1]) + 1):
        bpy.context.scene.frame_set(frame)
        clips.append({b.name: b.matrix.copy() for b in rig.pose.bones})
    return clips


def solve(pose, rest, chain, target, rotation, pole):
    upper, lower, tip = chain
    root = pose[upper].translation.copy()
    lengths = [(rest[b].translation - rest[a].translation).length for a, b in [(upper, lower), (lower, tip)]]
    direction = (target - root).normalized()
    bend = (pole - direction * pole.dot(direction)).normalized()
    distance = min((target - root).length, sum(lengths) - 0.0001)
    target = root + distance * direction
    a = (distance**2 + lengths[0] ** 2 - lengths[1] ** 2) / (2 * distance)
    joint = root + direction * a + bend * max(0, lengths[0] ** 2 - a * a) ** 0.5
    for bone, base, end in [(upper, root, joint), (lower, joint, target)]:
        rest_basis = rest[bone].to_3x3()
        turn = (rest_basis @ Y).rotation_difference((end - base).normalized())
        pose[bone] = at(base, (turn.to_matrix() @ rest_basis).to_4x4())
    pose[tip] = at(target, rotation)


def arm(pose, rest, side, wrist, palm):
    chain = [b + "." + side for b in ("Arm", "Elbow", "Hand")]
    pole = Vector((0.44 if side == "R" else -0.44, -0.235, -0.445))
    solve(pose, rest, chain, wrist, palm, pole)


def brace(rest, base, motion, tick):
    keys = WEIGHT[motion]
    x, y, z, yaw, advance, lift = curve(keys, tick)
    shift = Vector((x, y, z))
    pivot = base["Hips"].translation
    delta = at(pivot + shift, rot(Z, yaw)) @ Matrix.Translation(-pivot)
    pose = {name: delta @ transform for name, transform in base.items()}
    for side in ["L", "R"]:
        chain = [b + "." + side for b in ("Thigh", "Shin", "Foot")]
        # Matrix.translation is a live view. Each baked frame must start
        # from the same planted feet rather than accumulating the step.
        hip, knee, foot = [base[b].translation.copy() for b in chain]
        pole = knee - hip
        axis = (foot - hip).normalized()
        pole = (pole - axis * pole.dot(axis)).normalized()
        if side == "L":
            foot += Vector((-0.209 * advance, advance, max(0, lift)))
        # Move the knees apart slightly as the hips sink.
        pole.x += max(-z, 0) * (-2.2 if side == "L" else 2.2)
        solve(pose, rest, chain, foot, base[chain[2]].to_3x3().to_4x4(), pole)
    # Counterbalance a loaded shoulder with a delayed sweep of the tail.
    phase = tau * tick / keys[-1][0]
    for i, bone in enumerate(["Tail", "TailTip"]):
        joint = pose[bone].translation
        turn = rot(Z, -yaw * 0.73 + 0.11 * sin(phase * (i + 1))) @ rot(X, z * 0.61 + 0.11 * sin(phase * 2))
        swing = at(joint, turn) @ Matrix.Translation(-joint)
        if not i:
            pose["Tail"] = swing @ pose["Tail"]
        pose["TailTip"] = swing @ pose["TailTip"]
    return pose, shift


def frame_pose(rest, base, carry, phase, stride, gesture, tick):
    x, y, z, pitch, tilt, yaw, roll, twist, lean, span = carry
    origin = Vector((x, y, z))
    if gesture:
        motion = ("Chop" if span else "Jab") if gesture == "Attack" else gesture
        base, shift = brace(rest, base, motion, tick)
        origin += shift
        twist -= 0.83 * curve(WEIGHT[motion], tick)[3]
        if not span and gesture in CAST_HAND:
            origin.z = max(origin.z, 0.595)
    else:
        origin += Vector(
            (
                0.013 * stride * sin(phase),
                0.009 * cos(phase),
                (0.016 * stride * cos(2 * phase) if stride else 0.011 * sin(phase)),
            )
        )
        pitch += (0.056 if stride else 0.019) * sin(phase)
        twist += (0.1 if stride else 0.028) * cos(phase)
    pose = base.copy()
    pivot = base["Spine"].translation
    delta = at(pivot, rot(Z, twist) @ rot(X, lean)) @ Matrix.Translation(-pivot)
    for name in ("Spine", "Arm.L", "Arm.R", "Head"):
        pose[name] = delta @ base[name]
    head = pose["Head"].translation
    pose["Head"] = at(head, rot(Z, -0.72 * twist) @ rot(X, -0.48 * lean)) @ Matrix.Translation(-head) @ pose["Head"]
    tool = rot(Z, yaw) @ rot(Y, tilt) @ rot(X, pitch) @ rot(Y, roll)
    bow = gesture == "Shoot" or carry is BOW
    two_handed = span > 0 or bow
    grips = {}
    for side in ("R", "L"):
        if side == "L" and not two_handed:
            break
        if bow:
            palm = rot(Z, yaw) @ rot(X, -0.20 + pitch * 0.45) @ rot(Y, roll + tilt)
            if side == "L":
                palm = palm @ rot(Z, -0.79) @ rot(Y, -1.19)
        else:
            palm = tool @ rot(X, -1.12) @ rot(Z, 0.02 if side == "R" else -0.19)
        offset = Vector((0.003, 0.067, 0.002))
        if side == "L":
            offset.x *= -1
        wrist = -(palm.to_3x3() @ offset)
        if side == "L":
            hook = 0
            if gesture == "Shoot":
                hook = curve([(0, 0), (39, 0), (50, 1), (64, 1), (73, 0), (80, 0)], tick)[0]
                hook = min(1, max(0, hook))
            wrist += tool.to_3x3() @ Vector((-0.034 * hook, span, 0.025 + 0.124 * hook if bow else 0))
        grips[side] = (wrist, palm)
    # Project the two grip targets onto the reachable intersection, keeping
    # a rigid shaft between both hands even when the spine turns away.
    limit = (
        sum(
            (rest[b + ".R"].translation - rest[a + ".R"].translation).length
            for a, b in [("Arm", "Elbow"), ("Elbow", "Hand")]
        )
        - 0.003
    )
    for _ in range(9):
        for side, (wrist, palm) in grips.items():
            dv = origin + wrist - pose["Arm." + side].translation
            if dv.length > limit:
                origin -= dv.normalized() * (dv.length - limit)
    for side, (wrist, palm) in grips.items():
        arm(pose, rest, side, origin + wrist, palm)
    if not two_handed:
        if gesture in CAST_HAND:
            fingers = Vector(curve(CAST_HAND[gesture], tick)) + shift
            arm(pose, rest, "L", fingers, rot(X, 0.14) @ rot(Y, -0.44))
        else:
            for name in ("Elbow.L", "Hand.L"):
                pose[name] = delta @ base[name]
    pose["Hatchet"] = at(origin, tool)
    return pose


def bake(rig, variant):
    """Reuse the original footwork and tail. Key rotations in parent space."""
    still = capture(rig, "Idle-loop")
    stride = capture(rig, "Walk-loop")
    rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
    carry, extra = {
        "crossbow": (BOW, {"Shoot": SHOOT}),
        "shaman": (STAFF, {"Attack": BASH, "Mend": MEND, "Raise": RAISE}),
        "axeman": (AXE, {"Attack": CHOP}),
    }[variant]
    rig.animation_data.action = None
    for action in list(bpy.data.actions):
        if action.name != "Hit":
            bpy.data.actions.remove(action)
    clips = {"Idle-loop": still, "Walk-loop": stride}
    clips.update({name: still[:1] * (curve_keys[-1][0] + 1) for name, curve_keys in extra.items()})
    for name, samples in clips.items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        rig.animation_data.action = action
        previous = {}
        for i, base in enumerate(samples):
            phase = tau * i / (len(samples) - 1)
            key = curve(extra[name], i) if name in extra else carry
            pose = frame_pose(rest, base, key, phase, name == "Walk-loop", name if name in extra else "", i)
            for b in rig.pose.bones:
                bind = rest[b.name]
                if b.parent:
                    bind = pose[b.parent.name] @ rest[b.parent.name].inverted() @ bind
                local = bind.inverted() @ pose[b.name]
                b.rotation_mode = "QUATERNION"
                q = local.to_quaternion()
                if b.name in previous:
                    q.make_compatible(previous[b.name])
                previous[b.name] = q
                b.rotation_quaternion = q
                b.location = local.translation
                b.scale = (1, 1, 1)
                b.keyframe_insert(data_path="rotation_quaternion", frame=i)
                if b.name in ("Hips", "Hatchet"):
                    b.keyframe_insert(data_path="location", frame=i)
    rig.animation_data.action = bpy.data.actions["Idle-loop"]
    bpy.context.scene.frame_set(0)
