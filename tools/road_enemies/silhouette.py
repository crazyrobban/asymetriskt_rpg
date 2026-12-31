"""Bake the outer reach of each action so the field guide can turn the
camera without chasing a swinging weapon or clipping a long tail.
"""

from math import pi, sqrt
from pathlib import Path

import numpy as np


def directions(count):
    # Evenly spaced support directions on a sphere.
    i = np.arange(count, dtype=np.float32)
    a = i * (pi * (sqrt(5.) - 1.))
    z = 1. - (i + .5) * (2. / count)
    r = np.sqrt(1. - z*z)
    return np.array([np.sin(a)*r, np.cos(a)*r, z])


def outside(points, axes):
    indices = np.argmax(points @ axes, axis=0)
    return points[np.unique(indices)]


class Silhouette:
    def __init__(self, sculpt):
        # Bound each rigid piece first. Preserve weight-blended seams
        # only where they form part of the outside of a limb.
        points = np.asarray(sculpt.points, np.float32)
        parts = {}
        for i, group in enumerate(sculpt.groups):
            name = group if isinstance(group, str) else max(group, key=group.get)
            parts.setdefault(name, []).append(i)
        axes = directions(96)
        self.samples = {name: outside(points[ids], axes) for name, ids in parts.items()}
        self.shapes = {}

    def add(self, name, poses):
        points = []
        for pose in poses:
            for bone, piece in self.samples.items():
                m = np.asarray(pose.frame(bone), np.float32)
                scale = pose.sizes.get(bone, 1.)
                if scale != 1.:
                    joint = np.asarray(pose.joint[bone], np.float32)
                    piece = joint + (piece-joint)*scale
                points.append(piece @ m[:3,:3].T + m[:3,3])
        cloud = outside(np.vstack(points), directions(220))
        # Blender +Y forward to Godot -Z forward.
        self.shapes[name.removesuffix("-loop")] = cloud[:,[0,2,1]] * (1., 1., -1.)

    def save(self, folder, actor):
        folder = Path(folder)
        folder.mkdir(parents=True, exist_ok=True)
        lines = ['[gd_resource type="Resource" format=3]', '', '[resource]']
        for action, points in self.shapes.items():
            values = ', '.join(f'{v:.3f}' for v in points.flat)
            lines.append(f'metadata/{action} = PackedVector3Array({values})')
        (folder / (actor + '.tres')).write_text('\n'.join(lines)+'\n')
