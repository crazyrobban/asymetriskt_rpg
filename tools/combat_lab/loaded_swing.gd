extends "res://player/greataxe_overhead.gd"
## Lab-only hip drive and footwork for the offset Blender clip.
const Footwork := preload("res://player/footwork.gd")
# At this pose the axe is gathered low on the left, before the solo recovery.
const LOW_LEFT := 0.58
const LOW_POSE := 0.17
enum Style { COMPACT, EXTENDED, ROTATIONAL }
var style := Style.EXTENDED
var start_ms := 0.0
var duration_ms := 0
var pull := 0.0
var holding := false


func configure(timing, extra_ms: int) -> void:
	duration_ms = extra_ms
	pull = 0.0
	holding = false
	if not duration_ms:
		return
	# Invert the actual timing curve so edits to any slider keep the blade low.
	var low := 0.0
	var high := 1.0
	for i in 20:
		var mid := (low + high) * 0.5
		if timing.pose_at(mid) < LOW_POSE:
			low = mid
		else:
			high = mid
	start_ms = high * timing.total_ms
	# The hips lead the low point, so frame zero must start before the pull.
	pull = -start_ms / duration_ms


func swing_time_ms(elapsed: float) -> float:
	var t := elapsed - start_ms
	holding = t >= 0.0 and t < duration_ms
	pull = t / duration_ms
	# Keep the blade creeping through the low key. Integrate a short
	# linear speed ramp on either side, retaining the original strike time.
	var creep := minf(8.0, duration_ms * 0.06)
	var span := duration_ms + creep
	var ramp := minf(49.0, span * 0.34)
	var x := t + creep * 0.5
	var slowed := _ramp(x, ramp) - _ramp(x - span, ramp)
	return elapsed - slowed * duration_ms / span


func _ramp(x: float, width: float) -> float:
	if x <= -width:
		return 0.0
	if x >= width:
		return x
	return (x + width) ** 2 / (4.0 * width)


func apply(model, pose: float) -> Vector3:
	var step := super.apply(model, pose)
	if duration_ms and pose < 0.35:
		step = _backswing(model, pose, step)
	# Start opening the pelvis before the axe crests. Preserve the authored
	# chest orientation as the hips turn underneath it.
	var drive := smoothstep(0.30, 0.48, pose) * (1.0 - smoothstep(LOW_LEFT, 0.77, pose))
	if drive > 0.0:
		var hips: Node3D = model.human.get_node("Hips")
		var chest_pose: Basis = hips.basis * model.torso.basis
		hips.rotation.y += 0.39 * drive
		model.torso.basis = hips.basis.inverse() * chest_pose
	# Recover leverage while still low. The upper hand slides up the haft
	# without swapping hands or needing to come back to guard first.
	var gather := smoothstep(0.48, LOW_LEFT, pose) * (1.0 - smoothstep(0.62, 0.76, pose))
	model.human.spacing += 0.085 * gather
	model.human.grip_slide -= 0.085 * gather
	if style != Style.EXTENDED and pose > 0.335:
		_compact_cut(model, pose)
	if style == Style.ROTATIONAL and pose > 0.274:
		_diagonal_cut(model, pose)
	return step


func _compact_cut(model, pose: float) -> void:
	# Diverge at the crest, then rejoin the shared return to guard.
	var widen := smoothstep(0.335, 0.396, pose) * (1.0 - smoothstep(0.535, 0.705, pose))
	var drive := smoothstep(0.355, 0.47, pose) * (1.0 - smoothstep(LOW_LEFT, 0.73, pose))
	var human = model.human
	human.spacing = lerpf(human.spacing, 0.425, widen)
	human.grip_slide = lerpf(human.grip_slide, -0.07, widen)
	# Pass the butt beside the ribs as the blade crosses to the left.
	var cross_body := smoothstep(0.375, 0.445, pose) * (1.0 - smoothstep(0.61, 0.725, pose))
	var grip: Transform3D = human.main_target
	grip.origin += Vector3(0.048, -0.014, 0.138) * drive
	# Keep room for the lower hand as the torso folds over the front leg.
	grip.origin += Vector3(0.018, 0.0, -0.015) * smoothstep(0.48, LOW_LEFT, pose) * drive
	grip.basis = Basis(Vector3.UP, 0.083 * cross_body) * grip.basis
	human.main_target = grip
	model.torso.rotation += Vector3(-0.075, 0.038, -0.025) * drive
	model.head.rotation -= Vector3(-0.05, 0.026, 0.0) * drive


func _diagonal_cut(model, pose: float) -> void:
	# Open the hips at the crest and carry the shoulder through the same cut.
	var pivot := smoothstep(0.315, 0.425, pose) * (1.0 - smoothstep(LOW_LEFT, 0.76, pose))
	var turn := smoothstep(0.36, 0.448, pose) * (1.0 - smoothstep(LOW_LEFT, 0.75, pose))
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	# Let the planted hip lead the shoulders through the exit.
	var follow := smoothstep(0.39, 0.495, pose) * (1.0 - smoothstep(LOW_LEFT, 0.72, pose))
	hips.rotation.y += 0.32 * pivot
	model.torso.rotation.y += 0.13 * follow
	model.head.rotation.y -= 0.10 * pivot + 0.49 * follow
	model.torso.rotation += Vector3(0.65, 0.095, 0.10) * turn
	model.head.rotation -= Vector3(0.47, 0.22, 0.065) * turn

	# Keep the original lift until the axe crests beside the head.
	var bank := smoothstep(0.274, 0.351, pose) * (1.0 - smoothstep(0.38, 0.48, pose))
	var grip: Transform3D = human.main_target
	grip.basis = Basis(Vector3.FORWARD, 0.43 * bank) * grip.basis
	human.main_target = grip
	if pose < 0.335 or pose >= 0.907:
		return

	# Swing the haft and its cutting edge in the same inclined plane.
	var blend := smoothstep(0.335, 0.38, pose) * (1.0 - smoothstep(0.762, 0.907, pose))
	var arc := smoothstep(0.268, 0.484, pose)
	var angle := lerpf(2.705, -0.924, arc)
	var plane := Basis(Vector3.UP, -0.312) * Basis(Vector3.FORWARD, 0.30)
	var high := plane.y
	var shaft := -plane.z * cos(angle) + high * sin(angle)
	var edge := -plane.z * sin(angle) - high * cos(angle)
	var hands := Vector3(0.42, 1.77, -0.35)
	hands += Vector3(-0.516, -0.18, -0.243) * smoothstep(0.339, 0.404, pose)
	hands += Vector3(-0.35, -0.083, 0.303) * smoothstep(0.395, 0.478, pose)
	# The axe has a fixed length. Shorter characters raise their grip and
	# choke up on the haft slightly to clear the floor at full extension.
	var low := smoothstep(0.422, 0.477, pose)
	hands.y += maxf(0.0, 1.0 / human.scale.y - 0.947) * 1.49 * low
	var slash := Transform3D(Basis(edge, shaft, edge.cross(shaft)), hands)

	# Lift clear on the left before returning to guard.
	var recover := smoothstep(LOW_LEFT, 0.808, pose)
	var clear := smoothstep(LOW_LEFT, 0.659, pose) * (1.0 - smoothstep(0.668, 0.793, pose))
	var upright := Transform3D(Basis(Vector3.RIGHT, 2.14) * slash.basis,
			Vector3(-0.07, 1.20, -0.56))
	slash = slash.interpolate_with(upright, recover)
	slash.origin.z -= 0.252 * clear
	# Bring the head up outside the target before turning back into guard.
	var lift := smoothstep(LOW_LEFT, 0.69, pose) * (1.0 - smoothstep(0.73, 0.806, pose))
	slash.origin.x -= 0.022 * lift
	slash.basis = Basis(Vector3.UP, 0.258 * lift - 0.18 * clear) * slash.basis
	human.main_target = grip.interpolate_with(slash, blend)
	var draw := smoothstep(0.37, 0.399, pose) * (1.0 - smoothstep(0.418, 0.474, pose))
	var spacing := 0.405 - 0.036 * draw - 0.054 * recover - 0.078 * lift
	human.spacing = lerpf(human.spacing, spacing, blend)
	var slide := -0.058 + 0.113 * draw + 0.06 * recover + 0.095 * clear + 0.102 * lift
	slide -= maxf(0.0, 1.0 - human.scale.y) * 0.81 * low * (1.0 - recover)
	human.grip_slide = lerpf(human.grip_slide, slide, blend)


func _backswing(model, pose: float, step: Vector3) -> Vector3:
	var strength := smoothstep(0.0, 150.0, duration_ms)
	var drive := smoothstep(-0.10, 0.94, pull) * strength
	var turn := smoothstep(0.16, 1.02, pull) * strength
	var lift := smoothstep(0.23, 1.04, pull) * strength
	var human = model.human
	# Wind the pelvis back, then push off the rear leg before the chest opens.
	var hips: Node3D = human.get_node("Hips")
	var yaw := -0.36 * strength * smoothstep(0.04, LOW_POSE, pose) + 0.56 * drive
	hips.rotation.y = yaw * (1.0 - smoothstep(0.21, 0.35, pose))
	var shift := Vector3(-0.045, 0.092, -0.108) * drive * (1.0 - smoothstep(0.175, 0.31, pose))
	human.position += Vector3(shift.x, 0.0, shift.z) * human.scale
	step.x -= shift.y
	var chest_lead := turn * (1.0 - smoothstep(0.19, 0.34, pose))
	# Continue unwinding through the last few degrees of the authored windup.
	var opening := lerpf(0.34, 0.45, smoothstep(0.16, 0.225, pose))
	model.torso.rotation += Vector3(0.25, opening, 0.065) * chest_lead
	model.head.rotation -= Vector3(0.18, opening * 0.72, 0.0) * chest_lead
	model.torso.basis = hips.basis.inverse() * model.torso.basis
	# Lever the haft around the heavy end while the hands come up.
	var lever := lift * (1.0 - smoothstep(0.175, 0.27, pose))
	var grip: Transform3D = human.main_target
	grip.origin -= shift
	grip.origin += Vector3(-0.14, 0.186, 0.122) * lever
	# Roll the haft through the wrists as the load transfers between hands.
	var roll := 0.74 * lift + 0.26 * smoothstep(0.33, 0.57, lift)
	var angle := Vector3(0.064, 0.012, 0.0).lerp(Vector3(0.102, 0.069, 0.0), roll)
	grip.basis = Basis.from_euler(angle * lever) * grip.basis
	human.main_target = grip
	return step


func roll_rear_foot(rig: Skeleton3D, pose: float) -> void:
	# The stance solver planted both soles. Pivot the rear ankle around the
	# ball of the foot without moving the toes or stretching the shin.
	var roll := smoothstep(0.335, 0.47, pose) * (1.0 - smoothstep(LOW_LEFT, 0.72, pose))
	if roll <= 0.0:
		return
	var toes := rig.find_bone("RightToes")
	var foot := rig.get_bone_parent(toes)
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var hips := rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis
	var ankle := rig.get_bone_global_pose(foot)
	var ball := rig.get_bone_rest(toes).origin
	var pitch := (0.39 if style == Style.ROTATIONAL else 0.31) * roll
	var raised := ankle.basis * Basis(Vector3.RIGHT, -pitch)
	var target := ankle * ball - raised * ball - rig.get_bone_global_pose(thigh).origin
	var leg := Footwork.solve(target, ankle.basis.get_euler().y, rig.get_bone_rest(shin).origin.length(),
			rig.get_bone_rest(foot).origin.length())
	rig.set_bone_pose_rotation(thigh, hips.get_rotation_quaternion().inverse() * leg[0])
	rig.set_bone_pose_rotation(shin, leg[1])
	rig.set_bone_pose_rotation(foot, (leg[0] * leg[1]).inverse() * raised.get_rotation_quaternion())
	rig.set_bone_pose_rotation(toes, Quaternion(Vector3.RIGHT, pitch))
