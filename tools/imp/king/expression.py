"""Facial controls on ImpRig. All motion is relative to the head.

The two lids share their corners with the orbit. Only the wet edge sweeps
over the cornea. Each bank can open on its own beat during the awakening.
"""

from math import cos, radians, sin, tau

import bpy

from anatomy import SKULL
from kit import Matrix, SIDES, Vector
from visage import EYES, fade, section


def extend_rig(rig):
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    edit = rig.data.edit_bones

    def control(name, anchor):
        bone = edit.new(name)
        bone.parent = edit["Head"]
        bone.head = SKULL @ anchor
        bone.tail = bone.head + Vector((0, .034, 0))

    for sign, side in SIDES:
        control("Brow." + side, Vector((sign * .072, .243, 1.08)))
        control("Snarl." + side, Vector((sign * .072, .243, .99)))
        for i, (a, level, _, height, _, _) in enumerate(EYES):
            for lid, z in (("Upper", level + height), ("Lower", level - height)):
                control(f"Lid{i}{lid}.{side}", section(sign * a, z))
    bpy.ops.object.mode_set(mode="OBJECT")


def closure(clip, t, i):
    """The main eyes lead the challenge. The smaller pairs watch the flanks."""
    def squeeze(start, peak, release):
        return fade(start, peak, t) * (1 - fade(peak, release, t))

    delay = (0, 4, 7)[i]
    if clip == "Dormant-loop":
        return 1.
    if clip == "Wake":
        return (1 - fade(6 + delay, 11 + delay, t)) + .29 * squeeze(20, 30, 35)
    if clip == "Fall":
        return .43 * squeeze(25, 34, 49) + fade(82 - delay, 96 - delay, t)
    if clip == "Idle-loop":
        if i == 0:
            return .09 * (1 - cos(t * tau / 90)) * .5
        blink = 33 if i == 1 else 69
        return squeeze(blink - 2, blink, blink + 4)
    if clip == "Reap":
        return .29 * squeeze(7, 27, 38)
    if clip == "Sunder":
        return .32 * squeeze(14, 35, 44) + .42 * squeeze(48, 51, 56)
    if clip == "Ashfall":
        return .23 * squeeze(4, 13, 29) + .46 * squeeze(98, 102, 111)
    if clip == "Fury":
        return .69 * squeeze(4, 19, 28)
    return 0.


def snarl(pose, rest, head, clip, tick, phase):
    """Lift one side of the muzzle before the jaw opens. The ridges pinch
    towards the bridge on a warning and release as the head tips back.
    """
    jaw = pose["Mandible"] @ rest["Mandible"].inverted()
    angle = head.to_quaternion().rotation_difference(jaw.to_quaternion()).angle
    flare = fade(radians(3), radians(36), min(angle, tau - angle))
    tension = 0.
    if clip in ("Reap", "Sunder", "Ashfall", "Wake", "Fury"):
        tension = min(1., closure(clip, tick, 0) * 2.9)
        if clip == "Wake":
            tension *= fade(13, 20, tick)
    if clip == "Fall":
        flare *= 1 - fade(82, 102, tick)
    for sign, side in SIDES:
        curl = .002 * sin(phase + sign * .9) + flare * (.008 + .002 * sign)
        curl += tension * (.005 - .0027 * sign)
        lift = flare * .005 - .0014 * cos(phase + sign * .7) - tension * .0032
        ridge = (-.002 * sign * (flare + tension), .002 * flare, lift)
        for region, offset in [("Brow.", ridge), ("Snarl.", (.32 * sign * curl, .25 * curl, curl))]:
            key = region + side
            pose[key] = head @ Matrix.Translation(offset) @ rest[key]


def animate(pose, rest, clip, tick, frames):
    head = pose["Head"] @ rest["Head"].inverted()
    snarl(pose, rest, head, clip, tick, tau * tick / frames)
    for i, (a, level, _, height, _, _) in enumerate(EYES):
        shut = closure(clip, tick, i)
        for sign, side in SIDES:
            top = section(sign * a, level + height)
            bottom = section(sign * a, level - height)
            tangent = (top - bottom) / (2 * height)
            for lid, vertical in (("Upper", -1.49), ("Lower", 1.17)):
                # Project the lid away from the socket to follow the dome.
                # Follow the slope of the forehead as well as the cheek.
                name = f"Lid{i}{lid}.{side}"
                travel = Vector((sign * sin(a), cos(a), 0)) * 1.59 + tangent * vertical
                motion = SKULL.to_3x3() @ travel * (height * shut)
                pose[name] = head @ Matrix.Translation(motion) @ rest[name]
