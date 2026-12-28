extends "res://tools/combat_lab/loaded_swing.gd"
## Playtest-only entries to clips which normally follow another cut.
const Grounded := preload("res://tools/combat_lab/grounded_overhead.gd")
var grounded: Grounded
const Transfer := preload("res://tools/combat_lab/attack_transfer.gd")
var transfer: Transfer
const RecoveryTransfer := preload("res://tools/combat_lab/recovery_transfer.gd")
var regrip: RecoveryTransfer
var miss_carry := 0.0
var extend_arm := false
var draw_entry := false
var direct := false
var gather := 0.0
var _last_rise_pose := 0.0
var walk_tick := 0
var walk_joints: Array[Quaternion] = []
var _walk_shift: Vector3
var _walk_grip: Vector3
const Blend := preload("res://tools/combat_lab/action_blend.gd")
var entry_blend: Blend
var evade_open: Transfer
var evade_return: RecoveryTransfer
var evade_step := Vector3.ZERO
var exchange_draw: Blend


func leave_stride(model, changing: bool) -> void:
	var human = model.human
	var reflect := Basis.FLIP_X if changing else Basis.IDENTITY
	_walk_shift = reflect * human.position
	_walk_grip = human.main_target.origin
	walk_joints.clear()
	walk_tick = 0
	for joint in [human.get_node("Hips"), model.torso, model.head]:
		# Reflect a rotation on both sides to keep a proper joint basis.
		walk_joints.append((reflect * joint.basis * reflect).get_rotation_quaternion())


func _blend_stride(model) -> void:
	var weight := smoothstep(0, 10, walk_tick)
	var human = model.human
	var joints := [human.get_node("Hips"), model.torso, model.head]
	for i in joints.size():
		joints[i].quaternion = walk_joints[i].slerp(joints[i].quaternion, weight)
	human.position = _walk_shift.lerp(human.position, weight)
	if weight >= 1.0:
		walk_joints.clear()


func apply(model, pose: float) -> Vector3:
	var step := _sample_action(model, pose)
	if entry_blend:
		step = entry_blend.apply(model, step)
	if evade_open:
		if exchange_draw:
			step = exchange_draw.apply(model, step)
		step = evade_open.prepare(model, step)
	elif evade_return:
		step = evade_return.prepare(model, step, recovery)
	evade_step = step
	return step


func _sample_action(model, pose: float) -> Vector3:
	if regrip:
		return regrip.prepare(model, light.cut(model, 0.0, idle_tick), recovery)
	if grounded:
		return grounded.pose(model, light.cut(model, 0.0, idle_tick))
	if style == Style.AXE:
		var step := super.apply(model, pose)
		var weight := smoothstep(0.0, 0.125, pose) * (1.0 - smoothstep(0.72, 0.915, pose))
		return light.blend_rise(model, step, 0.0, weight)
	if direct and light_rise and not finish_frame:
		return _rise_from_light(model, pose if rising else 0.0, true)
	var movement := super.apply(model, pose)
	if not walk_joints.is_empty() and transfer:
		# The handoff reflects the guard centre and separates the palms.
		model.human.main_target.origin = _walk_grip.lerp(model.human.main_target.origin, smoothstep(0, 10, walk_tick))
	if transfer:
		if light.refined:
			# Retain the partial draw before separating the two palms.
			if not exchange_draw:
				exchange_draw = Blend.new(model, 8)
			else:
				exchange_draw.sample(model)
		movement = transfer.prepare(model, movement)
	if not walk_joints.is_empty():
		_blend_stride(model)
	if transfer:
		return movement
	if extend_arm and not finish_frame:
		_open_elbow(model, pose)
	if style == Style.GUARD_HEAVY and rising and gather > 0.0:
		# The normal rise keeps its longer brake on a miss. Only gather
		# for takeoff after the player asks for a jump and the rise hits.
		var shift := Bound.Leap.GATHER * gather
		movement.x += 0.14 * gather
		model.human.position.z += shift
		model.human.main_target.origin.z -= shift / model.human.scale.z
	if two_step:
		var human = model.human
		# At close range the feet advance less, but the hips must stay
		# over the planted stance even when there is no space to step.
		var weighted := rise_style == Underhand.Stride.WEIGHTED
		var recenter := 0.75 * (Underhand.ADVANCE if weighted else minf(stride_length, Underhand.ADVANCE))
		if finish_frame:
			# A late jump input may only have started the gather at the crest.
			# Finish loading over the first few frames without moving the axe.
			var blend := 1.0 - smoothstep(0, 7, finish_frame)
			var remaining := Bound.Leap.GATHER * (1.0 - gather) * blend
			human.position.z -= remaining
			human.main_target.origin.z += remaining / human.scale.z
			movement.x -= 0.14 * maxf(0.0, 0.70 - gather) * blend
			var flight := smoothstep(Bound.TAKEOFF, Bound.Leap.LAND - 4, finish_frame)
			movement.z *= flight
			human.position.z += recenter * (1.0 - flight)
		elif rising:
			# Keep the left sole planted while the right closes the stance.
			# Step the left forward as the hips start lifting the axe.
			var roll := smoothstep(0.365, 0.53, pose) * (1.0 - smoothstep(0.55, 0.72, pose))
			human.fixed_grip_roll.x -= deg_to_rad(24) * roll
			var front := smoothstep(Underhand.SECOND_STEP, Underhand.FRONT_PLANT, pose)
			front_lift = (0.047 if long_step else 0.083) * sin(PI * front) * smoothstep(0, 0.20, stride_length)
			movement.y = front_lift
			movement.z = movement.z * (1.0 - front) + (travelled - stride_length * front) / human.scale.z
			# The old in-place rise already drove the hips well forward.
			# Recenter over the advancing stance, then settle in the new guard.
			human.position.z += recenter * stride_progress * (1.0 - smoothstep(0.585, 0.78, pose))
			if long_step:
				var draw := smoothstep(0.08, 0.325, pose) * (1.0 - smoothstep(0.39, 0.54, pose))
				human.position.z += weight_delay * draw
		if weighted and finish_frame < 10:
			if not finish_frame:
				_last_rise_pose = pose
			# Carry the last visible pose through the gather even on a late jump.
			var blend := 1.0 - smoothstep(0, 10, finish_frame)
			movement.x += _transfer_weight(model, _last_rise_pose, blend)
			if finish_frame:
				_finish_drop = movement.x
	if draw_entry and not finish_frame and rise_frame < 8:
		# Blend into the same low two-step lift from guard or a light miss.
		var blend := smoothstep(-LIGHT_LOAD, 8, rise_frame)
		movement = light.blend_rise(model, movement, 0.0 if direct else draw_source, blend)
	if miss_carry > 0.0:
		# Fade the extra travel into the original draw if the player chains.
		var weight := 1.0 - smoothstep(-LIGHT_LOAD, 0, rise_frame) if draw_entry else 1.0
		_carry_miss(model, miss_carry * weight)
	return movement


func _carry_miss(model, amount: float) -> void:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	hips.rotation.y += 0.07 * amount
	model.torso.rotation.y += 0.05 * amount
	var grip: Transform3D = human.main_target
	var dip := 0.042 * minf(1.0, amount / 0.30) + 0.012 * amount
	var turn := Basis(Vector3.UP, 0.175 * amount) * Basis(Vector3.RIGHT, -dip)
	grip.basis = turn * grip.basis
	grip.origin += Vector3(-0.037, -0.018, 0.038) * amount / human.scale
	human.main_target = grip


# The top hand travels up the haft only once the braced cut has passed
# through contact. Keep the lower fist and the cutting edge on their paths.
func _open_elbow(model, pose: float) -> void:
	var human = model.human
	var weight := smoothstep(0.45, Underhand.JOIN, pose)
	if recovery > 0.0:
		weight = 1.0 - smoothstep(0.04, 0.54, recovery)
	elif rising:
		weight = 1.0 - smoothstep(0.0, 0.205, pose)
	var slide := 0.333 * weight
	if light.refined:
		# Bring the shoulder around behind the fist instead of buying all
		# the extension by sliding the upper palm towards the blade.
		var hips: Node3D = human.get_node("Hips")
		var chest: Node3D = model.torso
		var turn := Basis(Vector3.UP, 0.38 * weight)
		chest.basis = hips.basis.inverse() * turn * hips.basis * chest.basis
		chest.basis = Basis(Vector3.BACK, -0.07 * weight) * chest.basis
		slide = 0.24 * weight
	human.main_target.origin += human.main_target.basis.y * (0.5 * slide) / human.scale
	human.spacing += slide
	human.grip_slide -= slide


func _transfer_weight(model, pose: float, blend: float) -> float:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var chest: Basis = hips.basis * model.torso.basis
	# Cross onto the right foot as it lands. The knee starts opening while
	# the left foot skims forward, before the edge begins its fast lift.
	var load := smoothstep(0.055, 0.22, pose) * (1.0 - smoothstep(0.235, 0.41, pose)) * blend
	var push := smoothstep(0.205, 0.378, pose) * (1.0 - smoothstep(0.432, 0.53, pose)) * blend
	# The front knee catches the body after the axe reaches its high point.
	var carry := smoothstep(0.425, 0.575, pose) * (1.0 - smoothstep(0.575, 0.745, pose)) * blend
	human.position.x += 0.19 * load - 0.095 * carry
	human.position.z -= 0.055 * load + 0.12 * carry
	if light.refined:
		# Start the lift under the moving hips and taper back to the
		# original cut before contact. Keep both foot paths intact.
		var lift := smoothstep(0.282, 0.354, pose) * (1.0 - smoothstep(0.32, 0.405, pose)) * blend
		human.main_target.origin += Vector3(-0.036, 0.016, 0.0) * lift / human.scale
		var axis: Vector3 = human.main_target.basis.z
		human.main_target.basis = Basis(axis, 0.024 * lift) * human.main_target.basis
	# The elbows absorb the initial rise so the blade still trails the hips.
	human.main_target.origin.y -= 0.025 * push * (1.0 - smoothstep(0.29, 0.39, pose)) / human.scale.y
	hips.rotation.y -= 0.155 * load + 0.17 * carry
	chest = Basis(Vector3.RIGHT, 0.10 * push - 0.19 * carry) * chest
	chest = Basis(Vector3.BACK, -0.12 * load + 0.08 * carry) * chest
	model.torso.basis = hips.basis.inverse() * chest
	return 0.03 * load - 0.060 * push + 0.067 * carry
