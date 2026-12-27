extends "res://tools/combat_lab/braced_slash.gd"
## Follow the low end-grip cut with the opposite edge. All poses are sampled
## from the same join, including when stepping or switching styles mid-swing.
const JOIN := 0.55
const TIMES := [160, 195, 180, 185, 225, 790]
const PHASES := ["Rear step", "Hip drive", "Lift", "Underhand", "High finish", "Recovery"]
# Pose percent and angle in the original cutting plane. The hips start to
# unwind well before the heavy head reverses, then the blade overtakes them.
const LIFT := [
	[0, -17.5], [8, -16.8], [16, -16.0], [23, -14.5], [29, -11.0],
	[33, -5], [37, 6], [41, 24], [45, 50], [49, 77],
	[54, 100], [59, 110], [63, 112], [69, 106], [74, 100],
]


func rise(model, pose: float) -> Vector3:
	if pose >= 0.79:
		return apply(model, pose, 0.0, true)
	var step := apply(model, JOIN, 0.0, true)
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var base: Vector3 = human.position / human.scale
	base.y = -step.x
	# Take up the weight on the step, then turn through the strike.
	var unwind := 0.17 * smoothstep(0.015, 0.25, pose) + 0.12 * smoothstep(0.15, 0.39, pose)
	unwind += 0.71 * smoothstep(0.32, 0.535, pose)
	var drive := smoothstep(0.155, 0.52, pose)
	var settle := smoothstep(0.56, 0.68, pose)
	var turn := lerpf(hips.rotation.y, deg_to_rad(-38), unwind)
	var offset := base.lerp(Vector3(0.025, -0.035, -0.42), drive)
	offset.y -= 0.026 * sin(PI * smoothstep(0.0, 0.30, pose))
	offset.z += 0.045 * settle
	# Keep the edge in its plane as the hips drive up and forward.
	var travel: Vector3 = (offset - base) * human.scale
	offset -= NORMAL * travel.dot(NORMAL) * smoothstep(0.22, 0.33, pose) / human.scale

	var angle := deg_to_rad(_sample(LIFT, pose))
	var rotation := Basis(NORMAL, angle - RAKE)
	var chest := rotation * Basis.from_euler(CONTACT)
	var pull := smoothstep(0.045, 0.20, pose) * (1.0 - smoothstep(0.205, 0.34, pose))
	chest = Basis(Vector3.UP, -0.155 * pull) * chest
	var shaft := Vector3.FORWARD * cos(angle) + UP_PLANE * sin(angle)
	var grip := Basis(shaft.cross(NORMAL), shaft, NORMAL)
	var anchor := rotation * Vector3(-0.045, 0.43, -0.50)
	anchor += Vector3(-0.035, 0.015, 0.085) * pull
	# The top hand moves up the haft to brake the long lever, then slides back.
	var spacing := CUT_GRIP + 0.14 * smoothstep(0.0, 0.22, pose) - 0.09 * smoothstep(0.225, 0.37, pose)
	var palms: Vector3 = (anchor + shaft * (spacing * 0.5 - HANDLE_ANCHOR)) / human.scale
	var look := lerpf(0.54, 0.84, smoothstep(0.24, 0.48, pose))

	# Ease back into the existing high-to-guard path after the rising cut.
	if pose > 0.585:
		var blend := smoothstep(0.585, 0.79, pose)
		var recovery := maxf(0.72, pose)
		var guard := apply(model, recovery, 0.0, true)
		turn = lerpf(turn, hips.rotation.y, blend)
		chest = chest.slerp(hips.basis * model.torso.basis, blend * blend)
		offset = offset.lerp(human.position / human.scale - Vector3.UP * guard.x, blend)
		var target: Transform3D = human.main_target
		grip = grip.slerp(target.basis, blend * (2.0 - blend))
		palms = palms.lerp(target.origin - centre, blend)
		palms += Vector3(-0.11, 0.125, -0.065) * sin(PI * blend)
		spacing = lerpf(spacing, human.spacing, blend)
		step.y = guard.y * blend
		step.z = lerpf(step.z, guard.z, blend)

	human.position = Vector3(offset.x, 0, offset.z) * human.scale
	hips.rotation.y = turn
	model.torso.basis = hips.basis.inverse() * chest
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), look)
	human.spacing = spacing
	human.grip_slide = END_GRIP_OFFSET - spacing
	human.main_target = Transform3D(grip, centre + palms)
	return Vector3(-offset.y, step.y, step.z)
