extends RefCounted
## Lab-only two-handed slash. Only the pelvis and footwork come from the rehearsal.
const Study := preload("res://tools/combat_lab/body_study.gd")
const SLANT := deg_to_rad(39.0)
const UP_PLANE := Vector3(sin(SLANT), cos(SLANT), 0)
const NORMAL := Vector3(cos(SLANT), -sin(SLANT), 0)
# The orientation of the chest and handle at a common point in the cut.
const CONTACT := Vector3(-23, 51, -2) * (PI / 180.0)
const RAKE := deg_to_rad(40.0)
# One unwrapped angle controls the entire axe. No interpolation between
# weapon transforms, no independent edge roll or aim towards the dummy.
const ARC := [
	[0, 68], [5, 101], [10, 161], [15, 211], [18, 231], [22, 226],
	[26, 186], [31, 147], [37, 109], [40, 85], [43, 53], [46, 12],
	[49, -16], [51, -23], [55, -16], [62, 13], [73, 55], [84, 76], [92, 68],
]
# Absolute chest angles and hand centre relative to the shoulders during
# loading and recovery. Both release control before the front foot plants.
const WINDUP := [
	[0, Vector3(-9, -12, 0)], [9, Vector3(-19, -46, -15)],
	[18, Vector3(-17, -84, -46)], [22, Vector3(-9, -82, -39)],
	[27, Vector3(9, -73, 1)], [34, Vector3(25, -19, 17)],
	[37, Vector3(25, 4, 22)], [54, Vector3(-27, 105, -43)],
	[64, Vector3(-17, 63, -16)], [76, Vector3(-10, 12, 0)],
	[85, Vector3(-9, -16, 0)], [92, Vector3(-9, -12, 0)],
]
const REACH := [
	[0, Vector3(0.06, -0.18, -0.40)], [9, Vector3(0.06, -0.075, -0.285)],
	[18, Vector3(0.147, 0.038, -0.25)], [22, Vector3(0.16, 0.026, -0.25)],
	[28, Vector3(0.20, 0.005, -0.27)], [34, Vector3(0.30, 0.078, -0.185)],
	[37, Vector3(0.32, 0.092, -0.15)], [54, Vector3(0.245, 0.052, -0.245)],
	[63, Vector3(0.155, -0.067, -0.345)], [73, Vector3(0.075, -0.155, -0.355)],
	[84, Vector3(0.07, -0.165, -0.36)], [92, Vector3(0.06, -0.18, -0.40)],
]

var clip := Study.LIBRARY.get_animation(&"Scene")
var shift := clip.find_track(^"Pelvis", Animation.TYPE_POSITION_3D)
var turn := clip.find_track(^"Pelvis", Animation.TYPE_ROTATION_3D)
var foot := clip.find_track(^"LeadFoot", Animation.TYPE_POSITION_3D)


func apply(model, pose: float, pull: float) -> Vector3:
	var time := pose + 0.045 * smoothstep(0.0, 1.0, pull) * (1.0 - smoothstep(0.18, 0.32, pose))
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	hips.quaternion = clip.rotation_track_interpolate(turn, time)

	var angle := deg_to_rad(_sample(ARC, time))
	var brace := smoothstep(0.34, 0.37, time) * (1.0 - smoothstep(0.515, 0.61, time))
	var rotation := Basis(NORMAL, angle - RAKE)
	var cut := rotation * Basis.from_euler(CONTACT)
	var chest := Basis.from_euler(_sample(WINDUP, time) * (PI / 180.0)).slerp(cut, brace)
	model.torso.basis = hips.basis.inverse() * chest
	var look := 0.84 - 0.3 * smoothstep(0.43, 0.51, time) * (1.0 - smoothstep(0.54, 0.73, time))
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), look)

	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var left := rig.get_bone_rest(rig.find_bone("LeftArm")).origin
	var right := rig.get_bone_rest(rig.find_bone("RightArm")).origin
	var palms: Vector3 = chest * ((left + right) * 0.5 + _sample(REACH, time))
	# Keep the brace in the cutting plane as the hips sink onto the lead leg.
	var offset := clip.position_track_interpolate(shift, time)
	offset.y -= 0.112 * smoothstep(0.06, 0.18, time) * (1.0 - smoothstep(0.20, 0.32, time))
	var travel: Vector3 = (offset - clip.position_track_interpolate(shift, 0.43)) * human.scale
	offset -= NORMAL * travel.dot(NORMAL) * brace / human.scale
	human.position = Vector3(offset.x, 0, offset.z) * human.scale
	var locked := rotation * Vector3(-0.045, 0.43, -0.50)
	palms = palms.lerp(locked / human.scale, brace)
	var shaft := Vector3.FORWARD * cos(angle) + UP_PLANE * sin(angle)
	human.main_target = Transform3D(Basis(shaft.cross(NORMAL), shaft, NORMAL), centre + palms)
	human.fixed_grip_roll = Vector2(-35, 39) * (PI / 180.0)
	human.spacing = 0.30
	human.grip_slide = -0.43
	var lead := clip.position_track_interpolate(foot, time)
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
