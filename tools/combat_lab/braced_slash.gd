extends RefCounted
## Lab-only two-handed slash. Only the pelvis and footwork come from the rehearsal.
const Study := preload("res://tools/combat_lab/body_study.gd")
const SLANT := deg_to_rad(39.0)
const UP_PLANE := Vector3(sin(SLANT), cos(SLANT), 0)
const NORMAL := Vector3(cos(SLANT), -sin(SLANT), 0)
# The orientation of the chest and handle at a common point in the cut.
const CONTACT := Vector3(-23, 51, -2) * (PI / 180.0)
const RAKE := deg_to_rad(40.0)
# The previous braced cut was keyed at this distance along the haft.
const HANDLE_ANCHOR := 0.28
const WIDE_GRIP := 0.50
const CUT_GRIP := 0.41
# One continuous angle for the axe within its plane. Turn the whole plane
# around the right hip during the draw, then keep it fixed through the cut.
const ARC := [
	[0, 182], [5, 186], [10, 195], [15, 222], [18, 231], [22, 226],
	[26, 186], [31, 147], [37, 109], [40, 85], [43, 53], [46, 12],
	[49, -16], [51, -23], [55, -16], [62, 13], [73, 95], [84, 165], [92, 182],
]
# Move both grips down together. The extra half metre of blade travel
# needs a shallower rear load and a longer braking arc above the ground.
const END_GRIP_OFFSET := 0.50
const END_GRIP_ARC := [
	[0, 182], [5, 186], [10, 194], [15, 207], [18, 213], [22, 210],
	[26, 184], [31, 147], [37, 109], [40, 85], [43, 53], [46, 17],
	[49, -4], [52, -13], [55, -17.5], [58, -15], [63, 13],
	[73, 95], [84, 165], [92, 182],
]
# Absolute chest angles and handle anchor relative to the shoulders during
# loading and recovery. Both release control before the front foot plants.
const WINDUP := [
	[0, Vector3(-12, -18, -6)], [9, Vector3(-18, -59, -18)],
	[18, Vector3(-17, -92, -44)], [22, Vector3(-9, -87, -38)],
	[27, Vector3(9, -73, 1)], [34, Vector3(25, -19, 17)],
	[37, Vector3(25, 4, 22)], [54, Vector3(-27, 105, -43)],
	[64, Vector3(-17, 63, -16)], [76, Vector3(-10, 12, 0)],
	[85, Vector3(-9, -16, 0)], [92, Vector3(-12, -18, -6)],
]
const REACH := [
	[0, Vector3(0.045, -0.145, -0.32)], [9, Vector3(0.07, -0.07, -0.30)],
	[18, Vector3(0.147, 0.038, -0.25)], [22, Vector3(0.16, 0.026, -0.25)],
	[28, Vector3(0.255, -0.045, -0.255)], [34, Vector3(0.315, 0.07, -0.19)],
	[37, Vector3(0.32, 0.092, -0.15)], [54, Vector3(0.27, 0.095, -0.23)],
	[63, Vector3(0.19, 0.045, -0.34)], [73, Vector3(0.01, -0.06, -0.345)],
	[84, Vector3(-0.015, -0.14, -0.295)], [92, Vector3(0.045, -0.145, -0.32)],
]

# The guard and linked light both use this solver. Other studies keep the
# original leg, shoulder and shaft timing.
var explosive_heavy := false
var clip := Study.LIBRARY.get_animation(&"Scene")
var shift := clip.find_track(^"Pelvis", Animation.TYPE_POSITION_3D)
var turn := clip.find_track(^"Pelvis", Animation.TYPE_ROTATION_3D)
var foot := clip.find_track(^"LeadFoot", Animation.TYPE_POSITION_3D)


func apply(model, pose: float, pull: float, end_grip: bool) -> Vector3:
	var time := pose + 0.045 * smoothstep(0.0, 1.0, pull) * (1.0 - smoothstep(0.18, 0.32, pose))
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var leg_time := time
	var axe_time := time
	var load := 0.0
	if explosive_heavy:
		# Sink into the rear leg, push through the ball of the foot and
		# plant the lead foot before the shoulders bring the edge through.
		load = smoothstep(0.06, 0.175, time) * (1.0 - smoothstep(0.20, 0.29, time))
		var drive := smoothstep(0.265, 0.335, time) * (1.0 - smoothstep(0.36, 0.435, time))
		var unwind := smoothstep(0.17, 0.213, time) * (1.0 - smoothstep(0.22, 0.265, time))
		leg_time += 0.008 * unwind + 0.019 * drive
		# Let the head trail the hands, then catch up along the same arc.
		# Rejoin the original path before contact and the low left finish.
		axe_time -= 0.012 * smoothstep(0.18, 0.262, time) * (1.0 - smoothstep(0.278, 0.388, time))
	hips.quaternion = clip.rotation_track_interpolate(turn, leg_time)

	var angle := deg_to_rad(_sample(END_GRIP_ARC if end_grip else ARC, axe_time))
	var release := smoothstep(0.55, 0.63, time) if end_grip else smoothstep(0.515, 0.61, time)
	var brace := smoothstep(0.284, 0.375, time) if explosive_heavy else smoothstep(0.34, 0.365, time)
	brace *= 1.0 - release
	var rotation := Basis(NORMAL, angle - RAKE)
	var cut := rotation * Basis.from_euler(CONTACT)
	var chest := Basis.from_euler(_sample(WINDUP, time) * (PI / 180.0)).slerp(cut, brace)
	model.torso.basis = hips.basis.inverse() * chest
	var look := 0.84 - 0.3 * smoothstep(0.43, 0.51, time) * (1.0 - smoothstep(0.54, 0.73, time))
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), look)

	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var left := rig.get_bone_rest(rig.find_bone("LeftArm")).origin
	var right := rig.get_bone_rest(rig.find_bone("RightArm")).origin
	var anchor: Vector3 = chest * ((left + right) * 0.5 + _sample(REACH, time))
	# Keep the brace in the cutting plane as the hips sink onto the lead leg.
	var offset := clip.position_track_interpolate(shift, leg_time)
	if explosive_heavy:
		offset.y -= 0.038 * load
		# Brake above the front knee without pulling the planted rear toes
		# forward. Settle back onto the shared underhand entry by pose 0.55.
		offset.z += 0.012 * smoothstep(0.457, 0.50, time) * (1.0 - smoothstep(0.51, 0.55, time))
	offset.y -= 0.112 * smoothstep(0.06, 0.18, time) * (1.0 - smoothstep(0.20, 0.32, time))
	var travel: Vector3 = (offset - clip.position_track_interpolate(shift, 0.43)) * human.scale
	offset -= NORMAL * travel.dot(NORMAL) * brace / human.scale
	human.position = Vector3(offset.x, 0, offset.z) * human.scale
	var locked := rotation * Vector3(-0.045, 0.43, -0.50)
	anchor = anchor.lerp(locked / human.scale, brace)

	var shaft := Vector3.FORWARD * cos(angle) + UP_PLANE * sin(angle)
	var draw := 1.0 - smoothstep(0.0, 0.19, time) + smoothstep(0.71, 0.92, time)
	var grip := Basis(Vector3.UP, deg_to_rad(110) * draw) * Basis(shaft.cross(NORMAL), shaft, NORMAL)
	# Anchor the lower hand at the handle origin. The solver targets the
	# midpoint, so advance it by half the spacing to move only the top hand.
	var slide := smoothstep(0.282, 0.365, time) * (1.0 - smoothstep(0.56, 0.83, time))
	human.spacing = lerpf(WIDE_GRIP, CUT_GRIP, slide)
	human.grip_slide = (END_GRIP_OFFSET if end_grip else 0.0) - human.spacing
	var palms: Vector3 = anchor + grip.y * (human.spacing * 0.5 - HANDLE_ANCHOR) / human.scale
	human.main_target = Transform3D(grip, centre + palms)
	human.fixed_grip_roll = Vector2(-36, -4) * (PI / 180.0)
	var lead := clip.position_track_interpolate(foot, leg_time)
	return Vector3(-offset.y, lead.y, lead.z)


static func _sample(keys: Array, time: float):
	var frame := clampf(time * 100.0, keys[0][0], keys.back()[0])
	var i := 0
	while i < keys.size() - 2 and frame > keys[i + 1][0]:
		i += 1
	var at: float = keys[i][0]
	var t := inverse_lerp(at, keys[i + 1][0], frame)
	var before: Array = keys[maxi(0, i - 1)]
	var after: Array = keys[mini(keys.size() - 1, i + 2)]
	if keys[i][1] is Vector3:
		return keys[i][1].cubic_interpolate_in_time(keys[i + 1][1], before[1], after[1], t,
				keys[i + 1][0] - at, before[0] - at, after[0] - at)
	return cubic_interpolate_in_time(keys[i][1], keys[i + 1][1], before[1], after[1], t,
			keys[i + 1][0] - at, before[0] - at, after[0] - at)
