"""Blender 5.3 control animation for the two-handed greataxe chop.
Positions are metres in player rig axes. Frames index pose percent, not wall time.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
OFFSET = '--offset' in sys.argv
TO_BLENDER = Matrix.Rotation(math.pi / 2, 3, 'X')
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 0, 100
scene.render.fps = 100


def control(name):
    obj = bpy.data.objects.new(name, None)
    scene.collection.objects.link(obj)
    obj.empty_display_type = 'ARROWS'
    obj.empty_display_size = 0.13
    obj.rotation_mode = 'QUATERNION'
    return obj


def key(obj, frame, location, basis=None):
    obj.location = TO_BLENDER @ Vector(location)
    obj.keyframe_insert('location', frame=frame)
    if basis is not None:
        q = (TO_BLENDER @ basis @ TO_BLENDER.transposed()).to_quaternion()
        q.make_compatible(obj.rotation_quaternion)
        obj.rotation_quaternion = q
        obj.keyframe_insert('rotation_quaternion', frame=frame)


def export(path):
    scene.frame_set(0)
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / path), export_format='GLB', export_animation_mode='SCENE',
        export_frame_range=True, export_anim_scene_split_object=False,
        export_force_sampling=True, export_optimize_animation_size=False,
    )


if '--body' in sys.argv:
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(Path(__file__).parent))
    from body_study import animate
    animate(control, key)
    export('tools/combat_lab/body_study.glb')
    sys.exit(0)


body = control('Body')
foot = control('LeadFoot')
haft = control('Haft')
# Load the back leg, rise under the weight, then start the hips downhill
# while the head of the axe is still behind the hands.
# frame, pelvis displacement, torso pitch / yaw / bank in degrees
# In the lab variant, dip over the rear leg, open the chest while
# the hips shift forward, then fold deeply over the planted lead foot.
load = [
    (0, (0, 0, 0), (-14, -16, 0)),
    (6, (.042, -.045, .045), (-20, -34, -6)),
    (12, (.102, -.105, .11), (-22, -61, -12)),
    (17, (.129, -.128, .135), (-11, -78, -14)),
    (21, (.11, -.087, .105), (4, -81, -12)),
    (25, (.061, -.023, .048), (16, -71, -9)),
    (29, (-.01, .019, -.027), (19, -51, -6)),
    (33, (-.065, -.028, -.096), (9, -23, -3)),
    (37, (-.108, -.083, -.148), (-15, 6, 1)),
    (41, (-.154, -.151, -.209), (-39, 31, -3)),
    (46, (-.184, -.206, -.244), (-54, 48, -7)),
    (52, (-.192, -.225, -.254), (-60, 55, -10)),
    (58, (-.184, -.221, -.246), (-59, 57, -11)),
    (64, (-.151, -.193, -.207), (-52, 48, -7)),
] if OFFSET else [
    (0, (0, 0, 0), (-14, -16, 0)),
    (7, (.044, -.067, .055), (-23, -32, -6)),
    (15, (.078, -.025, .098), (-4, -41, -9)),
    (22, (.052, .043, .06), (12, -30, -5)),
    (28, (.01, .022, -.012), (8, -14, -2)),
    (34, (-.044, -.042, -.092), (-10, 4, 3)),
    (41, (-.079, -.108, -.117), (-32, 19, 6)),
    (49, (-.094, -.156, -.12), (-47, 28, 8)),
    (57, (-.09, -.164, -.12), (-51, 30, 8)),
    (64, (-.076, -.15, -.113), (-47, 26, 6)),
]
for f, offset, angles in load + [
    (73, (-.012, -.084, -.06), (-32, 9, 2)),
    (81, (.042, -.048, .03), (-23, -12, -4)),
    (92, (0, 0, 0), (-14, -16, 0)),
    (100, (0, 0, 0), (-14, -16, 0)),
]:
    key(body, f, offset, Euler(tuple(map(math.radians, angles)), 'ZXY').to_matrix())

# Lift before advancing, plant before contact, unweight before drawing back.
for f, lift, depth in [
    (0, 0, 0), (12, 0, 0), (18, .076, .023), (23, .09, .09),
    (30, 0, .14), (72, 0, .14), (78, .063, .105), (86, .04, .01),
    (90, 0, 0), (100, 0, 0),
]:
    key(foot, f, (0, lift, -depth))

# Midpoint of the two palms. The cutting edge is tangent to the downswing.
# Roll the head out to the weapon side on the way back to avoid retracing the cut.
# Tip circles out past the right hip, then climbs beside the ear.
# The backswing reverses low and the successive angular gaps widen.
swing = [
    (0, (.10, 1.21, -.40), 101, .65),
    (5, (.265, 1.19, -.357), 121, 1.65),
    (10, (.46, 1.075, -.22), 168, 1.4),
    (14, (.545, 1.01, -.085), 195, .73),
    (17, (.56, 1.038, -.02), 200, .4),
    (20, (.57, 1.08, .02), 197, .29),
    (23, (.58, 1.21, .03), 187, .24),
    (28, (.55, 1.55, -.085), 157, .16),
    (32, (.448, 1.782, -.226), 118, .105),
    (36, (.307, 1.67, -.475), 76, -.005),
    (39, (.18, 1.45, -.58), 43, -.052),
    (41, (.075, 1.245, -.672), 21, -.09),
] if OFFSET else [
    (0, (.10, 1.21, -.40), 101, .65),
    (7, (.235, 1.155, -.39), 78, .90),
    (14, (.346, 1.51, -.298), 104, .65),
    (23, (.252, 1.835, -.165), 131, .24),
    (28, (.172, 1.87, -.22), 128, .06),
    (33, (.097, 1.73, -.475), 97, -.06),
    (38, (.04, 1.45, -.605), 49, -.09),
    (41, (.042, 1.253, -.64), 20, -.095),
]
# Continue the cut beyond contact. Gather the haft low on the left before
# the unchained recovery draws it back across the front of the stance.
finish = [
    (44, (.014, 1.073, -.719), -1, -.135),
    (48, (-.045, .974, -.754), -7, -.176),
    (54, (-.092, .959, -.763), -8, -.214),
    (60, (-.103, .967, -.724), -8, -.232),
    (65, (-.056, 1.007, -.697), -6, -.179),
    (70, (.087, 1.063, -.668), 1, .104),
] if OFFSET else [
    (46, (.115, 1.078, -.65), -3, -.09),
    (53, (.164, .96, -.668), -11, -.04),
    (60, (.185, .955, -.682), -12, .01),
    (68, (.225, .978, -.70), -8, .26),
]
for f, point, tilt, side in swing + finish + [
    (77, (.256, 1.06, -.584), 18, .78),
    (85, (.216, 1.17, -.453), 78, .92),
    (92, (.10, 1.21, -.40), 101, .65),
    (100, (.10, 1.21, -.40), 101, .65),
]:
    a = math.radians(tilt)
    y = Vector((side, math.sin(a), -math.cos(a))).normalized()
    x = y.cross(Vector((1, 0, 0))).normalized()
    if f in (0, 92, 100):
        y = Vector((.54, .83, .16)).normalized()
        x = y.cross(Vector((0, 0, -1)).cross(y)).normalized()
    key(haft, f, point, Matrix((x, y, x.cross(y))).transposed())

export('tools/combat_lab/offset.glb' if OFFSET else 'player/greataxe_overhead.glb')
