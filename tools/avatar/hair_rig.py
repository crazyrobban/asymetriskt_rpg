"""Short, reusable chains for the moving ends of locks. Roots stay on Head."""

import numpy as np

from anatomy import ramp


# Rest pivots in Blender millimetres. Falls hang behind the ears, curls
# in front. Their different anchors let hair drape over either shoulder.
CHAINS = {
    "Back": [(0, -100, 1690), (0, -111, 1615), (0, -120, 1540), (0, -136, 1465), (0, -147, 1390)],
}
for sign, side in ((-1, "Left"), (1, "Right")):
    CHAINS[side + "Fall"] = [
        (sign * x, y, z) for x, y, z in
        [(76, -69, 1690), (85, -98, 1615), (92, -126, 1540), (97, -148, 1465), (102, -160, 1390)]
    ]
    CHAINS[side + "Curl"] = [
        (sign * x, y, z) for x, y, z in
        [(70, -55, 1660), (84, 18, 1588), (89, 94, 1516), (94, 129, 1444), (100, 146, 1372)]
    ]


def bones(add):
    for chain, points in CHAINS.items():
        parent = "Head"
        for i, (x, y, z) in enumerate(points):
            name = f"Hair{chain}{i + 1}"
            add(name, x * 0.001, z * 0.001, parent, y * 0.001)
            parent = name


def collar(part, curly=False):
    """Gather short locks over the raised collar without moving the roots."""
    x, y, z = part.p.T
    low = np.maximum(0, 1.617 - z)
    back = ramp(0, -0.114, y)
    sweep = low * ramp(0.0, 0.067, low)
    # Gather the outer curls higher than the nape, where the shoulders
    # lift the mantle when the wearer leans forward.
    curl = low * ramp(0.020, 0.070, abs(x)) if curly else 0
    part.keys["Collar"] = np.column_stack((
        0.17 * np.sign(x) * sweep,
        (0.20 - 0.58 * back) * sweep - 0.095 * curl,
        (0.716 - 0.23 * back) * low + 0.29 * curl,
    ))
    return part


def bind(part, group):
    """Blend each vertex between the two bones around its rest height."""
    x, y, z = part.p.T
    if group == "Drape":
        # A soft parting between the centre and side chains on loose hair.
        side = ramp(0.018, 0.083, abs(x))
        groups = {"Back": 1 - side, "LeftFall": side * (x < 0), "RightFall": side * (x >= 0)}
    elif group in ("Curl", "Fall"):
        groups = {"Left" + group: x < 0, "Right" + group: x >= 0}
    elif group == "Bob":
        front = ramp(-0.02, 0.025, y)
        groups = {}
        for label, amount in (("Curl", front), ("Fall", 1 - front)):
            groups["Left" + label] = amount * (x < 0)
            groups["Right" + label] = amount * (x >= 0)
    else:
        groups = {group: np.ones(len(x))}
    weights = {"Head": np.zeros(len(x))}
    for chain, mask in groups.items():
        previous, remaining = "Head", mask
        for i, (_, _, pivot) in enumerate(CHAINS[chain]):
            moving = mask * ramp(pivot + 31, pivot - 31, z * 1000)
            weights[previous] += remaining - moving
            previous = f"Hair{chain}{i + 1}"
            weights[previous] = np.zeros(len(x))
            remaining = moving
        weights[previous] = remaining
    part.weights = {name: w for name, w in weights.items() if w.max() > 0}
    return part
