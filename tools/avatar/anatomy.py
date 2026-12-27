"""Fit the CC0 adult forms to the existing game skeleton, in Blender metres."""

from pathlib import Path

import numpy as np

with np.load(Path(__file__).with_name("anatomy.npz")) as source:
    quads = source["faces"].astype(np.int32)
    uv = source["uv"] / 65535.0
    weights = {k[7:]: source[k] / 65535.0 for k in source if k.startswith("weight_")}
    data = {
        k: source[k] * 0.00001
        for k in source
        if k not in ("uv", "faces", "joints") and not k.startswith("weight_")
    }
    joints = {gender: dict(zip(source["joints"], data[gender + "_joints"])) for gender in ("male", "female")}


SIDES = [(-1, "Left"), (1, "Right")]
FINGERS = ("thumb", "index", "middle", "ring", "pinky")
KNEE_LIFT = 0.032


def unit(a):
    return a / np.maximum(1e-10, np.linalg.norm(a, axis=-1, keepdims=True))


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def bell(x, width):
    return np.exp(-((x / width) ** 2))


def frame(forward, across):
    x = unit(forward)
    z = unit(np.cross(x, across))
    return np.stack((x, np.cross(z, x), z))


def align(p, a, b, dst_a, dst_b, ref, direction, radius=1.0):
    """Match both joint centres while scaling the cross section independently."""
    begin, end = np.array(dst_a), np.array(dst_b)
    local = (p - a) @ frame(b - a, ref).T
    length = np.linalg.norm(end - begin) / np.linalg.norm(b - a)
    return begin + (local * (length, radius, radius)) @ frame(end - begin, direction)


def fingers(p, j, side, sign, wrist, female, hand_pose):
    # The handle runs through (0.285, 0.064, 0.779) along Y in the right fist.
    # Preserve the knuckle topology and bend each segment about its own pivot.
    digit = np.array([[j[f"{side}-finger-{k}-{n}"] for n in range(1, 5)] for k in range(1, 6)])
    spread = digit[1, 0] - digit[4, 0]
    cx = 0.285 - 0.016 * female
    radius = 0.031
    paths = []
    for k in range(4):
        y = 0.095 - 0.021 * k
        lengths = np.linalg.norm(np.diff(digit[k + 1], axis=0), axis=1)
        if hand_pose == "open":
            root = np.array([sign * (cx + 0.022), y, 0.781 + 0.004 * k])
            angles = [0.015 + 0.032 * k, 0.395 + 0.087 * k, 1.07 + 0.064 * k]
            steps = [np.array([-sign * np.sin(a), 0.094 - 0.064 * k, -np.cos(a)]) for a in angles]
            paths.append(root + np.vstack((np.zeros(3), np.cumsum(steps * lengths[:, None], 0))))
        elif hand_pose == "fist":
            # Fold the last joints back into the palm. The little finger starts
            # closer to the wrist and has a shorter reach than the index.
            y = 0.092 - 0.0192 * k
            reach = 1.0 - 0.052 * k
            x = cx + np.array([0.022, 0.017, -0.011, -0.006]) * reach
            z = 0.779 + 0.002 * k + np.array([0.01, -0.022, -0.016, 0.011]) * reach
            paths.append(np.stack((sign * x, y + np.array([0.0, 0.0, -0.0005, -0.001]), z), 1))
        else:
            angles = [0.53 + 0.07 * k, -0.69 + 0.10 * k, -1.78 + 0.12 * k, -2.86 + 0.25 * k]
            paths.append(
                np.array([[sign * (cx + radius * np.cos(a)), y, 0.779 + radius * np.sin(a)] for a in angles])
            )
    thumb = np.array(
        [
            [cx - 0.006, 0.087, 0.825],
            [cx - 0.026, 0.103, 0.81],
            [cx - 0.037, 0.09, 0.788],
            [cx - 0.039, 0.069, 0.768],
        ]
    )
    if hand_pose == "fist":
        thumb = np.array(
            [
                [cx - 0.006, 0.087, 0.825],
                [cx - 0.021, 0.104, 0.795],
                [cx - 0.026, 0.089, 0.764],
                [cx - 0.010, 0.064, 0.756],
            ]
        )
    if hand_pose == "open":
        thumb = np.array(
            [
                [cx - 0.006, 0.085, 0.823],
                [cx - 0.015, 0.103, 0.799],
                [cx - 0.016, 0.116, 0.772],
                [cx - 0.010, 0.115, 0.751],
            ]
        )
    thumb[:, 0] *= sign
    paths = np.array([thumb, *paths])
    rest = j[side + "-hand"]
    palm = align(
        p, rest, digit[1:, 0].mean(0), wrist, paths[1:, 0].mean(0), spread, paths[1, 0] - paths[4, 0], 1.03
    )
    w = weights["hand_" + side]
    result = palm * w[:, None]
    for k, name in enumerate(FINGERS):
        path = paths[k]
        for n in range(3):
            weight = weights[f"{name}_0{n + 1}_{side}"]
            region = weight > 0
            src_side, dst_side = spread, (0, 1, 0)
            if k == 0:
                src_side, dst_side = digit[2, 0] - rest, (sign * 0.61, -0.13, -1)
            shaped = align(p[region], digit[k, n], digit[k, n + 1], path[n], path[n + 1], src_side, dst_side, 1.02)
            result[region] += shaped * weight[region, None]
            w = w + weight
    return result, w


def relax_wrist(open_hand):
    """Turn the thumb inwards and let the fingers hang away from the thigh.

    Only the open-hand morph does this. Grips and fists retain their sockets.
    """
    x, y, z = open_hand.copy().T
    sign = np.sign(x)
    amount = ramp(1.025, 0.845, z) * ramp(0.193, 0.237, abs(x))
    angle = 0.59 * amount
    axis = 0.060 - 0.039 * ramp(0.779, 0.985, z)
    across, along = abs(x) - 0.29, y - axis
    open_hand[:, 0] += sign * (0.018 * amount + across * (np.cos(angle) - 1) - along * np.sin(angle))
    open_hand[:, 1] += 0.011 * amount + along * (np.cos(angle) - 1) + across * np.sin(angle)
    return open_hand


def fit_form(gender, p, hand_pose="grip"):
    """Map all forms through the same bind pose, including clothing attachment seams."""
    j = joints[gender]
    female = float(gender == "female")
    pelvis = j["pelvis"]
    shoulder = j["l-shoulder"]
    ankle = j["l-ankle"]
    knee = j["l-knee"]
    hip = j["l-upper-leg"]
    z = p[:, 2]
    base = data[gender]
    top = base[:, 2].max()
    # Keep the head length and the ankle-to-floor distance constant across builds.
    levels = [0, ankle[2], knee[2], hip[2], shoulder[2], top]
    heights = [0.002, 0.092, 0.485, 0.914, 1.416 - 0.012 * female, 1.80]
    y0 = np.interp(
        z, levels, [ankle[1], ankle[1], knee[1], pelvis[1], 0.016 + 0.01 * female, 0.045 - 0.012 * female]
    )
    y0 += (0.005 + 0.023 * female) * bell(z - (hip[2] + 0.16), 0.17)
    xx = p[:, 0] * np.interp(z, levels, [1, 1, 1, 1.05, 1.08 + 0.05 * female, 1.06])
    yy = (p[:, 1] - y0) * (1.02 + 0.055 * female)
    zz = np.interp(z, levels, heights)
    rest = np.stack((xx, yy, zz), 1)
    # Centre the cranium on the head pivot. Preserve the nasal bridge in profile.
    skull = ramp(shoulder[2] + 0.037, j["neck"][2] + 0.026, z)[:, None]
    head = (p - j["head"]) * (1.06 - 0.025 * female)
    head[:, 2] += 1.80 - (top - j["head"][2]) * (1.06 - 0.025 * female)
    head[:, 1] += 0.003
    rest += (head - rest) * skull
    # Straighten the relaxed legs, leaving a separate ankle and toe pivot.
    reach = np.interp(z, levels[1:4], -np.array([ankle[0], knee[0], hip[0]]))
    centre = np.interp(z, levels[1:4], [ankle[1], knee[1], hip[1]])
    limit = ramp(hip[2] + 0.012, hip[2] - 0.16, z)
    leg = p[:, 0] + np.sign(p[:, 0]) * (0.105 - reach)
    rest[:, 0] += (leg - rest[:, 0]) * limit
    rest[:, 1] += ((p[:, 1] - centre) * 1.03 - rest[:, 1]) * limit
    # Arm assignments follow the original shoulder fan. The forearm twists
    # progressively from the elbow to the grip instead of rotating the biceps.
    for sign, label in SIDES:
        side = label[0].lower()
        a, b, c = [j[side + "-" + joint] for joint in ["shoulder", "elbow", "hand"]]
        dst_a = [sign * (0.211 - 0.018 * female), 0.003, 1.416 - 0.012 * female]
        dst_b = [sign * (0.258 - 0.015 * female), 0.0, 1.11]
        dst_c = [sign * (0.290 - 0.016 * female), 0.04, 0.852]
        arm = weights["upperarm_" + side]
        lower = weights["lowerarm_" + side]
        palm, hand = fingers(p, j, side, sign, dst_c, female, hand_pose)
        upper = align(p, a, b, dst_a, dst_b, (0, 1, 0), (0, 1, 0), 1.04 + 0.04 * female)
        fore = align(p, b, c, dst_b, dst_c, (0, 1, 0), (0, 1, 0), 1.02 + 0.04 * female)
        rest = rest * (1 - arm - lower - hand)[:, None] + palm + upper * arm[:, None] + fore * lower[:, None]
    return rest


def skin_weights():
    """Collapse the source weights onto the small shared combat rig."""
    slots = {
        "Hips": ["pelvis"],
        "Torso": ["spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01"],
        "Head": ["head"],
    }
    for sign, name in SIDES:
        side = name[0].lower()
        for bone, parts in (
            ("Thigh", ["thigh"]),
            ("Shin", ["calf"]),
            ("Foot", ["foot"]),
            ("Toes", ["ball"]),
            ("Arm", ["upperarm"]),
            ("Forearm", ["lowerarm"]),
        ):
            slots[name + bone] = [part + "_" + side for part in parts]
        slots[name + "Hand"] = ["hand_" + side] + [f"{k}_0{n}_{side}" for k in FINGERS for n in (1, 2, 3)]
    result = {key: sum(weights[p] for p in parts) for key, parts in slots.items()}
    return result
