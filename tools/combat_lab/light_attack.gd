extends "res://tools/combat_lab/braced_slash.gd"
## Lab-only guard and compact right-handed cut. Keep the hands spread
## through the brake so the long axe can come back under control.
const TIMES := [75, 155, 110, 150, 100, 310]
const IDLE_TICKS := 156
const SPACING := 0.64
const LOWER := 0.455
const HIP := [[0, -13], [7, -21], [17, -34], [27, -16], [36, 7],
		[46, 22], [53, 24], [65, 14], [80, -8], [91, -13]]
const CHEST := [
	[0, Vector3(-8, -20, -3)], [8, Vector3(-7, -29, -7)],
	[20, Vector3(-3, -50, -9)], [26, Vector3(-2, -46, -5)],
	[33, Vector3(-6, -23, 3)], [40, Vector3(-18, 19, 6)],
	[48, Vector3(-27, 46, -5)], [54, Vector3(-27, 48, -9)],
	[62, Vector3(-23, 36, -7)], [74, Vector3(-13, 6, 0)],
	[86, Vector3(-8, -17, -2)], [91, Vector3(-8, -20, -3)],
]
# Hip displacement and grip midpoint relative to the torso.
const SHIFT := [
	[0, Vector3(0, -0.02, -0.015)], [12, Vector3(0.048, -0.055, 0.016)],
	[21, Vector3(0.063, -0.074, 0.033)], [31, Vector3(0.01, -0.043, -0.078)],
	[41, Vector3(-0.06, -0.073, -0.225)], [49, Vector3(-0.096, -0.112, -0.25)],
	[57, Vector3(-0.092, -0.118, -0.215)], [72, Vector3(-0.05, -0.065, -0.08)],
	[88, Vector3(-0.002, -0.021, -0.015)], [91, Vector3(0, -0.02, -0.015)],
]
const PALMS := [
	[0, Vector3(0.035, 0.286, -0.384)], [9, Vector3(0.105, 0.31, -0.358)],
	[22, Vector3(0.268, 0.45, -0.245)], [28, Vector3(0.29, 0.515, -0.299)],
	[35, Vector3(0.18, 0.478, -0.428)], [41, Vector3(-0.014, 0.37, -0.488)],
	[47, Vector3(-0.206, 0.184, -0.45)], [54, Vector3(-0.294, 0.135, -0.434)],
	[61, Vector3(-0.28, 0.14, -0.356)], [72, Vector3(-0.15, 0.2, -0.325)],
	[83, Vector3(0.009, 0.276, -0.381)], [91, Vector3(0.035, 0.286, -0.384)],
]
const ELEVATION := [
	[0, 72], [9, 79], [22, 111], [26, 113], [31, 98], [36, 66],
	[41, 28], [46, -2], [51, -14], [56, -16], [64, -7], [74, 30], [84, 66], [91, 72],
]
const BANK := [[0, 56], [12, 49], [24, 39], [35, 48], [53, 48], [70, 61], [83, 60], [91, 56]]


func cut(model, pose: float, idle_tick: int) -> Vector3:
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var hips: Node3D = human.get_node("Hips")
	# Preserve the current breathing pose on input and ease it out as
	# the weight shifts. The feet stay planted throughout.
	var phase := TAU * idle_tick / IDLE_TICKS
	var idle := 1.0 - smoothstep(0.0, 0.17, pose)
	var breath := sin(phase) * idle
	var sway := (sin(phase) + 0.25 * sin(2.0 * phase)) * idle
	var offset: Vector3 = _sample(SHIFT, pose)
	offset += Vector3(0.019 * sway, 0.011 * breath, -0.009 * sway)
	var angles: Vector3 = _sample(CHEST, pose)
	angles += Vector3(1.7 * breath, -2.0 * sway, 0.7 * breath)
	var chest := Basis.from_euler(angles * (PI / 180.0))
	hips.rotation.y = deg_to_rad(_sample(HIP, pose) - 1.5 * sway)
	model.torso.basis = hips.basis.inverse() * chest
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), 0.83)
	human.position = Vector3(offset.x, 0, offset.z) * human.scale

	var angle := deg_to_rad(_sample(ELEVATION, pose) + 1.25 * sway)
	var bank := deg_to_rad(_sample(BANK, pose) + 0.9 * breath)
	var normal := Vector3.RIGHT.rotated(Vector3.FORWARD, bank)
	var shaft := Vector3.FORWARD * cos(angle) + Vector3.UP.rotated(Vector3.FORWARD, bank) * sin(angle)
	var grip := Basis(shaft.cross(normal), shaft, normal)
	var palms: Vector3 = _sample(PALMS, pose) + Vector3(0.009 * sway, 0.009 * breath, -0.006 * breath)
	human.main_target = Transform3D(grip, centre + palms / human.scale)
	human.spacing = SPACING
	human.grip_slide = LOWER - SPACING
	human.fixed_grip_roll = Vector2(7, 12) * (PI / 180.0)
	return Vector3(-offset.y, 0, 0)
