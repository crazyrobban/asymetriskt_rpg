"""Bake authored motion into ordinary editable actions. No runtime IK dependency."""

from math import cos, radians, sin, sqrt, tau

import bpy
import numpy as np
from mathutils import Matrix, Vector
from sculpt import X, Y, Z, clamp, smooth

FPS = 30
IDENTITY = Matrix.Identity(4)
translate = Matrix.Translation


def rx(degrees):
    return Matrix.Rotation(radians(degrees), 4, 'X')


def ry(degrees):
    return Matrix.Rotation(radians(degrees), 4, 'Y')


def rz(degrees):
    return Matrix.Rotation(radians(degrees), 4, 'Z')


def turn(yaw=0, pitch=0, roll=0):
    """Positive yaw faces the actor's right. Pitch lifts the snout."""
    return rz(-yaw) @ rx(pitch) @ ry(roll)


def pulse(frame, start, peak, end):
    return smooth((frame - start) / (peak - start)) * smooth((end - frame) / (end - peak))


def sample(keys, frame):
    """Monotone Hermite keys keep paws on the floor and avoid overshooting grips."""
    if frame <= keys[0][0]:
        return keys[0][1:]
    if frame >= keys[-1][0]:
        return keys[-1][1:]
    i = next(i for i, row in enumerate(keys) if row[0] > frame) - 1
    a, b = keys[i], keys[i + 1]
    span = b[0] - a[0]
    t = (frame - a[0]) / span

    def slope(j, k):
        if j in (0, len(keys) - 1):
            return 0
        left, mid, right = keys[j-1:j+2]
        s = (mid[k] - left[k]) / (mid[0] - left[0])
        u = (right[k] - mid[k]) / (right[0] - mid[0])
        return 2 * s * u / (s + u) if s * u > 0 else 0

    return [a[k] + (b[k] - a[k]) * smooth(t) + span * t * (1-t) *
            ((1-t)*slope(i,k) - t*slope(i+1,k)) for k in range(1, len(a))]


def step(cycle, stride, contact, lift):
    """The stance travels straight back at ground speed. Ease through toe-off and heel strike."""
    t = cycle % 1.
    flight = clamp((t - contact) / (1. - contact))
    forward = stride * (.5 * contact - t + smooth(flight))
    return forward, lift * sin(flight * tau * .5)**2, flight


class Skeleton:
    def __init__(self):
        self.joints = {}
        self.parents = {}
        self.ends = {}

    def add(self, name, joint, tip, parent=None):
        assert name not in self.joints and (not parent or parent in self.joints)
        self.joints[name] = Vector(joint)
        self.ends[name] = Vector(tip)
        self.parents[name] = parent

    def create(self):
        arm = bpy.data.armatures.new("Rig")
        rig = bpy.data.objects.new("Rig", arm)
        bpy.context.scene.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        rig.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        for name, joint in self.joints.items():
            bone = arm.edit_bones.new(name)
            bone.head = joint
            bone.tail = self.ends[name]
            parent = self.parents[name]
            if parent:
                bone.parent = arm.edit_bones[parent]
        bpy.ops.object.mode_set(mode="OBJECT")
        arm.display_type = "STICK"
        return rig


class Pose:
    """World-space deformations from bind to current pose, with optional child overrides."""
    def __init__(self, skeleton):
        self.joint = skeleton.joints
        self.parents = skeleton.parents
        self.frames = {}
        self.sizes = {}

    def frame(self, name):
        while name is not None:
            if name in self.frames:
                return self.frames[name]
            name = self.parents[name]
        return IDENTITY

    def pos(self, name):
        return self.frame(name) @ self.joint[name]

    def place(self, name, point, rotation=IDENTITY):
        self.frames[name] = translate(Vector(point)) @ rotation @ translate(-self.joint[name])

    def bend(self, name, rotation, shift=(0, 0, 0)):
        parent = self.frame(self.parents[name])
        pivot = self.joint[name]
        self.frames[name] = parent @ translate(pivot + Vector(shift)) @ rotation @ translate(-pivot)

    def aim(self, name, tip, target, roll=0):
        at = self.pos(name)
        direction = Vector(target) - at
        rest = self.joint[tip] - self.joint[name]
        rotation = rest.rotation_difference(direction).to_matrix().to_4x4()
        if roll:
            rotation = Matrix.Rotation(radians(roll), 4, direction) @ rotation
        self.place(name, at, rotation)

    def solve(self, names, target, pole, twist=0):
        """Two-bone chain. Endpoints are joint centres, pole points toward the elbow or knee."""
        first, second, end = names
        self.frames.pop(second,None)
        self.frames.pop(end,None)
        start = self.pos(first)
        a = (self.joint[second] - self.joint[first]).length
        b = (self.joint[end] - self.joint[second]).length
        offset = Vector(target) - start
        axis = offset.normalized()
        d = max(abs(a - b) + .0002, min(offset.length, a + b - .0002))
        along = (a*a - b*b + d*d) / (2*d)
        side = Vector(pole) - axis * Vector(pole).dot(axis)
        elbow = start + axis * along + side.normalized() * sqrt(max(0, a*a - along*along))
        self.aim(first, second, elbow)
        self.aim(second, end, start + axis * d, twist)
        return offset.length - d


def ground_fall(poses, sculpt):
    """Use the actual weighted skin to roll from the supporting foot to the flank."""
    xyz = np.column_stack((np.asarray(sculpt.points, np.float32), np.ones(len(sculpt.points), np.float32)))
    indices = {}
    for i, groups in enumerate(sculpt.groups):
        if isinstance(groups, str):
            groups = {groups:1.}
        total = sum(groups.values())
        for name, weight in groups.items():
            indices.setdefault(name, []).append((i, weight/total))
    weights = {}
    for key, values in indices.items():
        ids, w = zip(*values)
        weights[key] = np.asarray(ids), xyz[list(ids)] * np.array(w)[:,None]
    for pose in poses:
        height = np.zeros(len(xyz))
        for key, (ids, points) in weights.items():
            height[ids] += np.einsum("ij,j->i", points, np.asarray(pose.frame(key)[2]))
        shift = translate(Z * (.001 - float(height.min())))
        for key in pose.frames:
            pose.frames[key] = shift @ pose.frames[key]


def bake(rig, skeleton, clips, sculpt, silhouette):
    """Actions are in-place. Preserve quaternion continuity through large turns."""
    rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
    inv = {name: m.inverted() for name, m in rest.items()}
    rig.animation_data_create()
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 0
    scene.frame_end = clips["Idle-loop"][0]
    for name, (frames, sampler) in clips.items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        rig.animation_data.action = action
        poses = [sampler(skeleton, i, frames) for i in range(frames + 1)]
        if name == "Fall":
            ground_fall(poses, sculpt)
        silhouette.add(name, poses)
        for bone in rig.pose.bones:
            key = bone.name
            parent = skeleton.parents[key]
            matrices = [inv[key] @ p.frame(parent).inverted() @ p.frame(key) @ rest[key] for p in poses]
            if name.endswith("-loop"):
                error = matrices[0].inverted() @ matrices[-1]
                assert error.translation.length < 1e-4 and error.to_quaternion().angle < .001, (name, key)
            translating = any(m.translation.length > .00001 for m in matrices)
            scaling = any(key in p.sizes for p in poses)
            last = None
            bone.rotation_mode = "QUATERNION"
            for tick, local in enumerate(matrices):
                q = local.to_quaternion()
                if last is not None:
                    q.make_compatible(last)
                last = q
                bone.rotation_quaternion = q
                bone.location = local.translation if translating else Vector()
                bone.keyframe_insert(data_path="rotation_quaternion", frame=tick)
                if scaling:
                    bone.scale = (poses[tick].sizes.get(key, 1.),)*3
                    bone.keyframe_insert(data_path="scale",frame=tick)
                if translating:
                    bone.keyframe_insert(data_path="location", frame=tick)
        print(f"  {name} · {frames} frames")
    rig.animation_data.action = bpy.data.actions["Idle-loop"]
    scene.frame_set(0)
    bpy.context.view_layer.update()
