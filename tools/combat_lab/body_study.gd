extends RefCounted
## Lab-only rehearsal. The hands follow the chest, without a weapon trajectory.
const LIBRARY := preload("res://tools/combat_lab/body_study.glb")
var clip := LIBRARY.get_animation(&"Scene")
var shift := clip.find_track(^"Pelvis", Animation.TYPE_POSITION_3D)
var turn := clip.find_track(^"Pelvis", Animation.TYPE_ROTATION_3D)
var chest := clip.find_track(^"Chest", Animation.TYPE_ROTATION_3D)
var brace := clip.find_track(^"Brace", Animation.TYPE_ROTATION_3D)
var foot := clip.find_track(^"LeadFoot", Animation.TYPE_POSITION_3D)


func apply(model, pose: float, pull: float) -> Vector3:
	# Continue opening the hip while the shared slow-pull clock creeps.
	var time := pose + 0.045 * smoothstep(0.0, 1.0, pull) * (1.0 - smoothstep(0.18, 0.32, pose))
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var offset := clip.position_track_interpolate(shift, time)
	human.position = Vector3(offset.x, 0, offset.z) * human.scale
	hips.quaternion = clip.rotation_track_interpolate(turn, time)
	var shoulders := Basis(clip.rotation_track_interpolate(chest, time))
	model.torso.basis = hips.basis.inverse() * shoulders
	# Keep the gaze forward as the right shoulder comes around.
	model.head.quaternion = Quaternion.IDENTITY.slerp(shoulders.get_rotation_quaternion().inverse(), 0.84)

	# Construct the two-hand brace in chest space. The midpoint moves on a
	# fixed radius about the shoulders, so the torso carries the arms with it.
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var left := rig.get_bone_rest(rig.find_bone("LeftArm")).origin
	var right := rig.get_bone_rest(rig.find_bone("RightArm")).origin
	var anchor := centre + shoulders * ((left + right) * 0.5)
	var arms := shoulders * Basis(clip.rotation_track_interpolate(brace, time))
	var palms := anchor - arms.z * 0.502
	human.main_target = Transform3D(Basis(-arms.y, arms.x, arms.z) * Basis(Vector3.FORWARD, -0.64), palms)
	human.spacing = 0.107
	human.grip_slide = 0.0
	var lead := clip.position_track_interpolate(foot, time)
	return Vector3(-offset.y, lead.y, lead.z)
