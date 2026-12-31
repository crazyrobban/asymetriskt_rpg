"""Short recoil actions. Overlay the rotations on the live gait in Godot."""

from functools import partial
from motion import Pose, pulse, translate, turn

DURATION = {"goblin": 15, "dire_wolf": 18, "giant_rat": 13, "bandit": 19, "bandit_archer": 17}


def action(actor, idle):
    return DURATION[actor], partial(recoil, actor, idle)


def recoil(actor, idle, skeleton, frame, total):
    """Use the first idle frame as the additive reference. Rotate whole
    subtrees around their joints to keep the feet, string and grip intact.
    """
    base = idle[1](skeleton, 0, idle[0])
    pose = Pose(skeleton)
    pose.sizes = base.sizes.copy()
    t = frame / total
    impact = pulse(t, 0, .145, .51)
    rock = pulse(t, .027, .255, .72)
    sway = pulse(t, .175, .42, .78)
    settle = pulse(t, .385, .64, 1)
    whip = pulse(t, 0, .109, .34) - .72 * pulse(t, .19, .37, .81)
    angles = {}
    if actor in ("dire_wolf", "giant_rat"):
        # The wolf hunches, baring its teeth. The rat jerks its nose up,
        # flattens both ears and snaps the tip of its tail in a wave.
        rat = actor == "giant_rat"
        sign = -1 if rat else 1
        angles["Neck"] = (sign*(18*rock-5*settle), (21 if rat else -13)*rock+3*settle, 0)
        angles["Head"] = (sign*(16*impact-9*sway), 16*impact-12*sway, sign*(-17*rock+6*sway))
        angles["Jaw"] = (0, -(17 if rat else 21)*rock+5*settle, 0)
        for side, s in (("L", -1), ("R", 1)):
            angles["Ear."+side] = (s*17*rock, 34*whip, s*(18*rock-9*settle))
        if rat:
            angles["Whiskers"] = (8*sway, 16*whip, 0)
        count = 13 if rat else 7
        for i in range(count):
            u = t-i*.36/count
            flick = pulse(u, 0, .16, .43) - (.15 if rat else .57)*pulse(u,.20,.41,.62)
            angles["Tail"+str(i)] = (flick*(4.7 if rat else 9), 0, 0)
    else:
        small = actor == "goblin"
        archer = actor == "bandit_archer"
        # Lead with the face, then let the weight reach the spine. The
        # archer twists away with both hands still carrying one bow.
        scale = -1.32 if archer else 1.53 if small else 1
        angles["Spine"] = (scale*9*rock, 10*rock-5*settle, scale*(6*rock-2*settle))
        angles["Chest"] = (scale*(10*rock-4*settle), 7*impact-6*sway, scale*4*sway)
        angles["Neck"] = (scale*7*impact, 5*impact-8*sway, 0)
        angles["Head"] = (scale*(12*impact-7*rock), 12*impact-10*sway, scale*(8*whip-6*sway))
        if small:
            angles["Jaw"] = (0, -19*rock, 0)
            angles["Knot"] = (0, -31*whip, 18*rock-22*sway)
            angles["Ear.R"] = (12*rock, 0, 19*whip)
            angles["Ear.L"] = (-12*rock, 0, -20*whip)
            angles["Arm.L"] = (-19*impact, 15*rock, 0)
            angles["Arm.R"] = (14*rock, -16*sway, 0)
            angles["Hand.R"] = (0, 8*whip, 6*sway)
        elif not archer:
            # Lift the buckler and let the sword lag under its own weight.
            angles["Arm.L"] = (-7*rock, 19*sway, 0)
            angles["Arm.R"] = (11*rock, -24*rock, 0)
            angles["Hand.R"] = (3*rock, 13*sway, 0)
            angles["Hem"] = (-13*sway, -14*whip, -8*settle)

    for name in skeleton.joints:
        parent = skeleton.parents[name]
        world = pose.frame(parent) @ base.frame(parent).inverted() @ base.frame(name)
        if name in angles:
            centre = world @ skeleton.joints[name]
            world = translate(centre) @ turn(*angles[name]) @ translate(-centre) @ world
        pose.frames[name] = world
    return pose
