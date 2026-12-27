"""Unarmed rehearsal. Pose percent follows the combat lab's editable phase clock."""
from math import radians
from mathutils import Euler, Matrix


def animate(control, key):
    pelvis = control('Pelvis')
    chest = control('Chest')
    lead = control('LeadFoot')
    brace = control('Brace')
    # Push off the right foot first. The belt begins to open while the
    # shoulders are still winding back. Catch the moving mass on the left.
    # frame, shift right/up/back in metres, pelvis yaw in degrees
    for f, x, y, z, yaw in [
        (0, 0, 0, 0, 0), (7, .07, -.043, .048, -14),
        (15, .20, -.106, .164, -43), (18, .228, -.113, .179, -48),
        (22, .207, -.080, .15, -34), (27, .146, -.006, .099, -11),
        (31, .070, .035, .043, 6), (34, -.012, .012, -.042, 24),
        (37, -.093, -.061, -.14, 41), (40, -.142, -.14, -.20, 53),
        (44, -.155, -.218, -.244, 59), (51, -.19, -.304, -.297, 57),
        (57, -.174, -.266, -.263, 51), (68, -.095, -.14, -.143, 30),
        (75, -.012, -.078, -.048, 8), (84, .04, -.03, .025, -5),
        (92, 0, 0, 0, 0), (100, 0, 0, 0, 0),
    ]:
        key(pelvis, f, (x, y, z), Matrix.Rotation(radians(yaw), 3, 'Y'))

    for f, height, depth in [
        (0, 0, 0), (13, 0, 0), (22, .096, .046), (29, .137, .045),
        (33, .116, -.036), (36, .038, -.130), (37, 0, -.145),
        (72, 0, -.145), (79, .085, -.090), (88, 0, 0), (100, 0, 0),
    ]:
        key(lead, f, (0, height, depth))

    # Absolute chest pitch, turn and side bend. The right shoulder stays
    # high through the plant, then dives forward as the pelvis brakes.
    for f, pitch, yaw, bank in [
        (0, -10, -12, 0), (8, -20, -40, -7), (17, -17, -77, -10),
        (21, -8, -83, -5), (26, 10, -77, 5), (31, 16, -60, 5),
        (34, 16, -49, 5), (37, 13, -32, 7), (39, 7, -16, 7),
        (41, -7, 5, 2), (43, -27, 24, -6), (46, -42, 42, -15),
        (51, -48, 58, -22), (55, -45, 54, -20), (62, -32, 49, -14),
        (72, -20, 30, -5), (82, -11, -5, 0), (92, -10, -12, 0),
        (100, -10, -12, 0),
    ]:
        key(chest, f, (0, 0, 0), Euler(tuple(map(radians, (pitch, yaw, bank))), 'ZXY').to_matrix())

    # Arm carriage relative to the shoulder line. No weapon, hand path
    # or impact point. Keep the brace nearly constant during the drive.
    for f, elevation, yaw in [
        (0, -8, -4), (9, -18, -10), (18, -31, -8), (23, -29, -7),
        (28, -4, -10), (33, 25, -14), (37, 48, -17),
        (39, 54, -18), (41, 51, -17), (44, 32, -14), (47, 11, -9),
        (51, -5, -5), (55, -5, -7), (61, 4, -8), (72, -6, -2),
        (84, -12, -4), (92, -8, -4), (100, -8, -4),
    ]:
        rotation = Matrix.Rotation(radians(yaw), 3, 'Y') @ Matrix.Rotation(radians(elevation), 3, 'X')
        key(brace, f, (0, 0, 0), rotation)
