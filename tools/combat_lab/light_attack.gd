extends "res://tools/combat_lab/braced_slash.gd"
## Lab-only guard and compact right-handed cut. Keep the hands spread
## through the brake so the long axe can come back under control.
const TIMES := [75, 155, 110, 150, 100, 310]
const IDLE_TICKS := 156
const SPACING := 0.64
const LOWER := 0.455
const HIP := [[0, -13], [7, -23], [17, -38], [27, -14], [36, 11],
		[46, 26], [53, 27], [65, 15], [80, -8], [91, -13]]
const CHEST := [
	[0, Vector3(-8, -20, -3)], [8, Vector3(-7, -32, -7)],
	[20, Vector3(-2, -59, -10)], [26, Vector3(-1, -54, -6)],
	[33, Vector3(-6, -26, 3)], [40, Vector3(-20, 20, 6)],
	[48, Vector3(-30, 50, -5)], [54, Vector3(-30, 52, -9)],
	[62, Vector3(-25, 39, -7)], [74, Vector3(-13, 6, 0)],
	[86, Vector3(-8, -17, -2)], [91, Vector3(-8, -20, -3)],
]
# Hip displacement and grip midpoint relative to the torso.
const SHIFT := [
	[0, Vector3(0, -0.02, -0.015)], [12, Vector3(0.057, -0.066, 0.032)],
	[20, Vector3(0.078, -0.092, 0.057)], [31, Vector3(0.007, -0.045, -0.094)],
	[41, Vector3(-0.074, -0.091, -0.255)], [49, Vector3(-0.108, -0.138, -0.282)],
	[57, Vector3(-0.101, -0.139, -0.245)], [72, Vector3(-0.053, -0.074, -0.09)],
	[88, Vector3(-0.002, -0.021, -0.015)], [91, Vector3(0, -0.02, -0.015)],
]
# Fold the upper arm in, carry the hands around the right shoulder, then
# draw the butt across the belt as the upper hand swings the head through.
const PALMS := [
	[0, Vector3(0.035, 0.286, -0.384)], [9, Vector3(0.12, 0.286, -0.326)],
	[21, Vector3(0.264, 0.36, -0.164)], [27, Vector3(0.326, 0.427, -0.189)],
	[33, Vector3(0.333, 0.481, -0.318)], [37, Vector3(0.199, 0.472, -0.432)],
	[41, Vector3(-0.007, 0.361, -0.488)], [46, Vector3(-0.246, 0.203, -0.44)],
	[53, Vector3(-0.344, 0.167, -0.362)], [61, Vector3(-0.31, 0.164, -0.321)],
	[72, Vector3(-0.15, 0.2, -0.325)], [83, Vector3(0.009, 0.276, -0.381)],
	[91, Vector3(0.035, 0.286, -0.384)],
]
const ELEVATION := [
	[0, 72], [9, 81], [22, 120.5], [26, 126.5], [31, 105], [36, 70],
	[41, 29], [46, -4], [51, -19], [56, -23], [64, -13], [74, 30], [84, 66], [91, 72],
]
const BANK := [[0, 56], [12, 50], [24, 43], [35, 51], [45, 50], [57, 55], [70, 61], [83, 60], [91, 56]]

var contact_pose := -1.0
var resistance := 0.0


# At zero resistance the original cut still carries through.
# Sample the shaft and body independently, then return directly to guard
# so the arrested edge never has to catch up with the missed swing.
func _motion(keys: Array, pose: float, body := false):
	if contact_pose < 0.0 or resistance <= 0.0:
		return _sample(keys, pose)
	var travel := maxf(0.0, pose - contact_pose)
	# Pose units along the cut. Allow the torso to turn about ten times
	# farther along the curve than the haft at full resistance.
	var limit := 0.044 if body else 0.0035
	var decay := 0.044 if body else 0.014
	var stopped := contact_pose + limit * (1.0 - exp(-travel / decay))
	var recover := smoothstep(maxf(0.50, contact_pose + 0.045), 0.91, pose)
	var braked = lerp(_sample(keys, stopped), _sample(keys, 0.0), recover)
	var carry := pow(1.0 - resistance, 2.5)
	return lerp(braked, _sample(keys, pose), carry)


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
	var offset: Vector3 = _motion(SHIFT, pose, true)
	offset += Vector3(0.019 * sway, 0.011 * breath, -0.009 * sway)
	var angles: Vector3 = _motion(CHEST, pose, true)
	angles += Vector3(1.7 * breath, -2.0 * sway, 0.7 * breath)
	var chest := Basis.from_euler(angles * (PI / 180.0))
	hips.rotation.y = deg_to_rad(_motion(HIP, pose, true) - 1.5 * sway)
	model.torso.basis = hips.basis.inverse() * chest
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), 0.83)
	human.position = Vector3(offset.x, 0, offset.z) * human.scale

	var angle := deg_to_rad(_motion(ELEVATION, pose) + 1.25 * sway)
	var bank := deg_to_rad(_motion(BANK, pose) + 0.9 * breath)
	var normal := Vector3.RIGHT.rotated(Vector3.FORWARD, bank)
	var shaft := Vector3.FORWARD * cos(angle) + Vector3.UP.rotated(Vector3.FORWARD, bank) * sin(angle)
	var grip := Basis(shaft.cross(normal), shaft, normal)
	var palms: Vector3 = _motion(PALMS, pose) + Vector3(0.009 * sway, 0.009 * breath, -0.006 * breath)
	if contact_pose >= 0.0 and resistance > 0.0:
		# Counter the pelvis travel in the hand targets. The same two-hand
		# IK solver now folds the elbows while the torso continues forward.
		palms += _motion(SHIFT, pose) - offset
	human.main_target = Transform3D(grip, centre + palms / human.scale)
	human.spacing = SPACING
	human.grip_slide = LOWER - SPACING
	human.fixed_grip_roll = Vector2(7, 12) * (PI / 180.0)
	return Vector3(-offset.y, 0, 0)
