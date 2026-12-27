extends RefCounted
## Lab-only rehearsal. Both grips follow the same shoulder-driven hand path.
const LIBRARY := preload("res://tools/combat_lab/body_study.glb")
# Pose percent and angles in degrees. The second angle is relative to chest
# pitch. Roll the edge into the cut as the shoulder turns, then lift clear
# on the outside of the lead leg. These keys only rotate the handle.
const HAFT := [
	[0, Vector3(0, 76, 35)], [5, Vector3(22, 111, 58)],
	[10, Vector3(42, 170, 52)], [14, Vector3(27, 204, 21)],
	[18, Vector3(12, 214, 6)], [22, Vector3(9, 209, 4)],
	[26, Vector3(10, 178, 7)], [30, Vector3(6, 148, 14)],
	[34, Vector3(-5, 113, 19)], [37, Vector3(-12, 86, 22)],
	[39, Vector3(-17, 69, 23)], [41, Vector3(-17, 56, 23)],
	[43, Vector3(-18, 46, 22)], [45, Vector3(-12, 38, 19)],
	[47, Vector3(3, 23, 12)], [49, Vector3(23, 7, 6)],
	[51, Vector3(40, -2, 5)], [55, Vector3(42, 2, 6)],
	[62, Vector3(44, 44, -7)], [67, Vector3(39, 63, -5)], [73, Vector3(36, 82, -13)],
	[83, Vector3(4, 86, 15)], [92, Vector3(0, 76, 35)],
]
var clip := LIBRARY.get_animation(&"Scene")
var shift := clip.find_track(^"Pelvis", Animation.TYPE_POSITION_3D)
var turn := clip.find_track(^"Pelvis", Animation.TYPE_ROTATION_3D)
var chest := clip.find_track(^"Chest", Animation.TYPE_ROTATION_3D)
var brace := clip.find_track(^"Brace", Animation.TYPE_ROTATION_3D)
var foot := clip.find_track(^"LeadFoot", Animation.TYPE_POSITION_3D)


func apply(model, pose: float, pull: float, armed: bool) -> Vector3:
	# Continue opening the hip while the shared slow-pull clock creeps.
	var time := pose + 0.045 * smoothstep(0.0, 1.0, pull) * (1.0 - smoothstep(0.18, 0.32, pose))
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var offset := clip.position_track_interpolate(shift, time)
	human.position = Vector3(offset.x, 0, offset.z) * human.scale
	hips.quaternion = clip.rotation_track_interpolate(turn, time)
	var shoulders := Basis(clip.rotation_track_interpolate(chest, time))
	# The weight of the axe carries the right shoulder past the target.
	# Keep the original short step, hip drive and unarmed rehearsal.
	var finish := 0.0
	if armed:
		finish = smoothstep(0.409, 0.507, time) * (1.0 - smoothstep(0.54, 0.77, time))
		var angles := shoulders.get_euler()
		angles.x += deg_to_rad(19.0) * finish
		angles.y += deg_to_rad(62.0) * finish
		shoulders = Basis.from_euler(angles)
	model.torso.basis = hips.basis.inverse() * shoulders
	# Keep the gaze forward as the right shoulder comes around.
	model.head.quaternion = Quaternion.IDENTITY.slerp(shoulders.get_rotation_quaternion().inverse(), 0.84 - 0.19 * finish)

	# The chest carries the two-hand brace. Fold the elbows as the blade
	# passes the thigh so the handle comes back beside the lead leg.
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var left := rig.get_bone_rest(rig.find_bone("LeftArm")).origin
	var right := rig.get_bone_rest(rig.find_bone("RightArm")).origin
	var anchor := centre + shoulders * ((left + right) * 0.5)
	var arms := shoulders * Basis(clip.rotation_track_interpolate(brace, time))
	arms *= Basis(Vector3.RIGHT, deg_to_rad(26.0) * finish)
	var palms := anchor - arms.z * (0.502 - 0.158 * finish)
	var grip := Basis(-arms.y, arms.x, arms.z) * Basis(Vector3.FORWARD, -0.64)
	if armed:
		grip = _haft(time, shoulders)
		# Leave room for the lower fist by the face and keep the upper elbow bent.
		var tuck := smoothstep(0.31, 0.374, time) * (1.0 - smoothstep(0.418, 0.47, time))
		palms -= grip.y * (0.036 * tuck)
		palms.z -= 0.018 * tuck
	human.main_target = Transform3D(grip, palms)
	human.spacing = 0.26 if armed else 0.107
	human.grip_slide = 0.028 - 0.19 * finish * (1.0 - smoothstep(0.54, 0.63, time)) if armed else 0.0
	var lead := clip.position_track_interpolate(foot, time)
	return Vector3(-offset.y, lead.y, lead.z)


static func sample_angles(keys: Array, time: float) -> Vector3:
	var frame := clampf(time * 100.0, keys[0][0], keys.back()[0])
	var i := 0
	while i < keys.size() - 2 and frame > keys[i + 1][0]:
		i += 1
	var t := inverse_lerp(keys[i][0], keys[i + 1][0], frame)
	var start: Vector3 = keys[i][1]
	var before: Array = keys[maxi(0, i - 1)]
	var after: Array = keys[mini(keys.size() - 1, i + 2)]
	var at: float = keys[i][0]
	return start.cubic_interpolate_in_time(keys[i + 1][1], before[1], after[1], t,
			keys[i + 1][0] - at, before[0] - at, after[0] - at) * (PI / 180.0)


func _haft(time: float, shoulders: Basis) -> Basis:
	var angles := sample_angles(HAFT, time)
	return shaft_basis(angles.x, shoulders.get_euler().x + angles.y, angles.z)


static func shaft_basis(yaw: float, elevation: float, bank: float) -> Basis:
	var plane := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, bank)
	var shaft := -plane.z * cos(elevation) + plane.y * sin(elevation)
	var edge := -plane.z * sin(elevation) - plane.y * cos(elevation)
	return Basis(edge, shaft, edge.cross(shaft))
