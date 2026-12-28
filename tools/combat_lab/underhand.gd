extends "res://tools/combat_lab/braced_slash.gd"
## Follow the low end-grip cut with the opposite edge. All poses are sampled
## from the same join, including when stepping or switching styles mid-swing.
enum Stride { PREVIOUS, TWO_STEP, GROUNDED, WEIGHTED }
const JOIN := 0.55
const REAR_PLANT := 0.19
const TIMES := [160, 195, 180, 185, 225, 790]
const TWO_STEP_TIMES := [175, 240, 155, 150, 225, 790]
const ADVANCE := 0.40
const LONG_ADVANCE := 0.88
const SECOND_STEP := 0.18
const FRONT_PLANT := 0.345
# Give a missed opener another 100 ms to brake and 100 ms to load.
# Leave the acceleration, contact window and high finish intact.
const MISS_TIMES := [TIMES[0] + 100, TIMES[1] + 100, TIMES[2], TIMES[3], TIMES[4], TIMES[5]]
const PHASES := ["Rear step", "Hip drive", "Lift", "Underhand", "High finish", "Recovery"]
# The shaft tips up slightly as the legs compress, then trails the hands
# as the hips begin to rise. The uppercut catches up through contact.
const LIFT := [
	[0, -17.5], [10, -15.6], [19, -13.6], [24, -14.4], [28, -15.3],
	[32, -13], [36, -4], [40, 15], [45, 47], [49, 77],
	[54, 100], [59, 110], [63, 112], [69, 106], [74, 100],
]


# Share the low catch with the rising cut. Keep the rear toes down and
# transfer weight back before the front foot comes home.
func recover(model, light, idle_tick: int, t: float, missed: bool) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var idle: Vector3 = light.cut(model, 0.0, idle_tick)
	var pelvis := hips.quaternion
	var chest: Quaternion = pelvis * model.torso.quaternion
	var head: Quaternion = model.head.quaternion
	var shift: Vector3 = human.position
	var grip: Transform3D = human.main_target
	var roll: Vector2 = human.fixed_grip_roll

	var brake := minf(1.0, t / (0.32 if missed else 0.26))
	var step := rise(model, 0.08 * brake, missed)
	var lead := smoothstep(0.14 if missed else 0.06, 0.80, t)
	var gather := smoothstep(0.22 if missed else 0.12, 0.65, t)
	var settle := smoothstep(0.39, 1.0, t)
	var body: Quaternion = hips.quaternion * model.torso.quaternion
	var low := Quaternion.from_euler(Vector3(-20, 35, -6) * (PI / 180.0))
	hips.quaternion = hips.quaternion.slerp(pelvis, lead)
	var turn := body.slerp(low, gather).slerp(chest, settle)
	model.torso.quaternion = hips.quaternion.inverse() * turn
	model.head.quaternion = Quaternion.IDENTITY.slerp(turn.inverse(), lerpf(0.54, 0.83, gather)).slerp(head, settle)
	human.position = human.position.lerp(shift, lead)
	var plant := smoothstep(0.50, 0.85, t)
	step = Vector3(lerpf(step.x, idle.x, lead), 0.052 * sin(PI * plant), step.z * (1.0 - plant))

	# Draw the butt in along the belt. The upper hand slides for leverage
	# while the edge stays outboard, then the shaft comes across the front.
	var low_shaft := Vector3(-0.15, 0.015, -1.0).normalized()
	var normal := Vector3(-0.78, -0.63, 0).cross(low_shaft).normalized()
	var low_grip := Basis(low_shaft.cross(normal), low_shaft, normal)
	var target: Transform3D = human.main_target
	target.origin = target.origin.lerp(centre + Vector3(-0.31, 0.14, -0.335) / human.scale, gather)
	target.origin = target.origin.lerp(grip.origin, smoothstep(0.36, 0.94, t))
	target.basis = target.basis.slerp(low_grip, gather).slerp(grip.basis, settle)
	# Leave room between the lower fist and the ribs while the elbow folds.
	var tuck := smoothstep(0.10, 0.39, t) * (1.0 - smoothstep(0.40, 0.82, t))
	target.origin.z -= 0.09 * tuck / human.scale.z
	human.main_target = target
	var slide := smoothstep(0.16, 0.72, t)
	human.spacing = lerpf(human.spacing, light.SPACING, slide)
	human.grip_slide = lerpf(END_GRIP_OFFSET, light.LOWER, settle) - human.spacing
	human.fixed_grip_roll = human.fixed_grip_roll.lerp(roll, smoothstep(0.25, 0.96, t))
	human.fixed_grip_roll.x += deg_to_rad(20) * tuck
	return step


func rise(model, pose: float, missed_heavy := false, stride := Stride.PREVIOUS) -> Vector3:
	var long_step := stride in [Stride.GROUNDED, Stride.WEIGHTED]
	var two_step := stride != Stride.PREVIOUS
	if pose >= 0.79:
		return apply(model, pose, 0.0, true)
	var step := apply(model, JOIN, 0.0, true)
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var base: Vector3 = human.position / human.scale
	base.y = -step.x
	# Load both legs as the right foot comes in. Shift onto the new base
	# before pushing up through the knees and opening the hips.
	var sink := smoothstep(0.0, SECOND_STEP if two_step else REAR_PLANT, pose)
	var drive := smoothstep(REAR_PLANT, 0.47, pose)
	var compression := sink * (1.0 - smoothstep(REAR_PLANT, 0.305, pose))
	var unwind := 0.19 * smoothstep(0.02, 0.25, pose) + 0.15 * smoothstep(0.18, 0.41, pose)
	unwind += 0.66 * smoothstep(0.34, 0.535, pose)
	if two_step:
		# Load the right leg while the left steps, then extend through the plant.
		var push := SECOND_STEP if long_step else 0.21
		compression = sink * (1.0 - smoothstep(push, 0.335, pose))
		drive = smoothstep(push, 0.445, pose)
		unwind += 0.075 * smoothstep(0.18, 0.35, pose) * (1.0 - smoothstep(0.36, 0.50, pose))
	if long_step:
		# Extend from the planted right leg as soon as the left foot leaves.
		unwind += 0.055 * smoothstep(SECOND_STEP, 0.28, pose) * (1.0 - smoothstep(0.30, 0.42, pose))
	var turn := lerpf(hips.rotation.y, deg_to_rad(-38), unwind)
	var stance := base + Vector3(0.115 if long_step else 0.065, 0, -0.045) * sink
	var offset := stance.lerp(Vector3(0.025, -0.035, -0.42), drive)
	var depth := 0.137 if long_step else (0.111 if two_step else 0.082)
	offset.y -= depth * compression
	offset.z += 0.045 * smoothstep(0.56, 0.68, pose)

	# Steepen the entire brace while the axe is low. Keep the opposite
	# edge in that plane until it clears the target.
	var steep := sink * (1.0 - smoothstep(0.505, 0.56, pose))
	var tilt := Basis(Vector3.BACK, deg_to_rad(7.0) * steep)
	var normal := tilt * NORMAL
	var travel: Vector3 = (offset - base) * human.scale
	offset -= normal * travel.dot(normal) * smoothstep(0.24, 0.34, pose) / human.scale

	var blade_time := pose
	if two_step:
		blade_time -= 0.012 * smoothstep(0.195, 0.30, pose) * (1.0 - smoothstep(0.313, 0.417, pose))
	var angle := deg_to_rad(_sample(LIFT, blade_time))
	var rotation := tilt * Basis(NORMAL, angle - RAKE)
	var chest := rotation * Basis.from_euler(CONTACT)
	var lead := smoothstep(0.045, 0.29, pose) * (1.0 - smoothstep(0.31, 0.445, pose))
	chest = Basis(Vector3.UP, (-0.34 if two_step else -0.22) * lead) * chest
	var shaft := Vector3.FORWARD * cos(angle) + tilt * UP_PLANE * sin(angle)
	var grip := Basis(shaft.cross(normal), shaft, normal)
	var anchor := rotation * Vector3(-0.045, 0.43, -0.50)
	var pull := smoothstep(0.045, 0.20, pose) * (1.0 - smoothstep(0.205, 0.34, pose))
	anchor += Vector3(-0.105, 0.015, 0.055) * pull
	# Let the elbows absorb the first part of the leg drive so the blade trails.
	anchor.y += (depth - 0.002) * compression
	# The top hand moves up the haft to brake the long lever, then slides back.
	var spacing := CUT_GRIP + 0.14 * smoothstep(0.0, 0.22, pose) - 0.09 * smoothstep(0.225, 0.37, pose)
	if missed_heavy and pose < 0.32:
		# Carry the whole brace past the low point. The hips brake before
		# the head reverses, then the legs drive into the original cut.
		var t := minf(pose / 0.085, 1.0)
		var carry := t + t * t * (1.0 - t)
		var brake := carry * (1.0 - smoothstep(0.06, 0.23, pose))
		var lag := carry * (1.0 - smoothstep(0.095, 0.32, pose))
		turn += 0.16 * brake
		offset.y -= 0.045 * brake
		var twist := Basis(Vector3.UP, 0.18 * lag)
		chest = twist * chest
		grip = twist * grip
		shaft = grip.y
		anchor = twist * anchor + Vector3(0.030, 0.028, 0.095) * lag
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
