extends "res://tools/combat_lab/body_study.gd"
## Short-range slash. Once braced, the chest carries both hands and the axe
## as a single unit. No target position enters the pose calculation.
# Pose percentage, then chest pitch, yaw and roll in degrees.
const TURN := [
	[30, Vector3(12, -62, 6)], [34, Vector3(11, -46, 11)],
	[37, Vector3(11, -25, 16)], [40, Vector3(6, 2, 15)],
	[43, Vector3(-7, 37, 0)], [46, Vector3(-19, 78, -24)],
	[51, Vector3(-24, 136, -52)], [55, Vector3(-21, 131, -46)],
	[62, Vector3(-22, 80, -26)], [73, Vector3(-14, 31, -8)],
]


func apply(model, pose: float, pull: float, armed: bool) -> Vector3:
	var step := super.apply(model, pose, pull, armed)
	var brace_weight := smoothstep(0.263, 0.367, pose) * (1.0 - smoothstep(0.54, 0.72, pose))
	if brace_weight <= 0.0:
		return step
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var original: Basis = hips.basis * model.torso.basis
	var shoulders := original.slerp(Basis.from_euler(sample_angles(TURN, pose)), brace_weight)
	model.torso.basis = hips.basis.inverse() * shoulders
	var look := 0.84 - 0.30 * smoothstep(0.43, 0.51, pose)
	model.head.quaternion = model.head.quaternion.slerp(
			Quaternion.IDENTITY.slerp(shoulders.get_rotation_quaternion().inverse(), look), brace_weight)

	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var left := rig.get_bone_rest(rig.find_bone("LeftArm")).origin
	var right := rig.get_bone_rest(rig.find_bone("RightArm")).origin
	var palms := (left + right) * 0.5 + Vector3(0.105, 0.05, -0.37)
	# Fixed in chest space from the plant to the low finish. The hands
	# move up the haft during preparation, before the cut starts.
	var grip := shaft_basis(deg_to_rad(-68.0), deg_to_rad(44.0), deg_to_rad(23.0))
	var locked := Transform3D(shoulders * grip, centre + shoulders * palms)
	human.main_target = human.main_target.interpolate_with(locked, brace_weight)
	human.spacing = lerpf(human.spacing, 0.34, brace_weight)
	human.grip_slide = lerpf(human.grip_slide, -0.29, brace_weight)
	return step
