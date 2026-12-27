extends "res://player/greataxe_overhead.gd"
## Lab-only hip-led pull around the lowest Blender backswing key.
const LOW_POSE := 0.17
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


func swing_time_ms(elapsed: float) -> float:
	var t := elapsed - start_ms
	holding = t >= 0.0 and t < duration_ms
	pull = clampf(t / duration_ms, 0.0, 1.0)
	# Keep the blade creeping through the low key. Integrate a short
	# linear speed ramp on either side, retaining the original strike time.
	var creep := minf(4.0, duration_ms * 0.04)
	var span := duration_ms + creep
	var ramp := minf(18.0, span * 0.25)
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
	if not duration_ms or pose >= 0.35:
		return step
	var strength := smoothstep(0.0, 150.0, duration_ms)
	var drive := smoothstep(0.0, 0.85, pull) * strength
	var turn := smoothstep(0.2, 1.0, pull) * strength
	var lift := smoothstep(0.38, 1.0, pull) * strength
	var human = model.human
	# Wind the pelvis back, then push off the rear leg before the chest opens.
	var hips: Node3D = human.get_node("Hips")
	var yaw := -0.26 * strength * smoothstep(0.04, LOW_POSE, pose) + 0.38 * drive
	hips.rotation.y = yaw * (1.0 - smoothstep(0.21, 0.35, pose))
	var shift := Vector3(-0.055, 0.066, -0.09) * drive * (1.0 - smoothstep(0.175, 0.31, pose))
	human.position += Vector3(shift.x, 0.0, shift.z) * human.scale
	step.x -= shift.y
	var chest_lead := turn * (1.0 - smoothstep(0.19, 0.34, pose))
	# Continue unwinding through the last few degrees of the authored windup.
	var opening := lerpf(0.21, 0.31, smoothstep(0.16, 0.225, pose))
	model.torso.rotation += Vector3(0.18, opening, 0.035) * chest_lead
	model.head.rotation -= Vector3(0.13, opening * 0.72, 0.0) * chest_lead
	model.torso.basis = hips.basis.inverse() * model.torso.basis
	# Lever the haft around the heavy end while the hands come up.
	var lever := lift * (1.0 - smoothstep(0.175, 0.27, pose))
	var grip: Transform3D = human.main_target
	grip.origin -= shift
	grip.origin += Vector3(-0.035, 0.144, 0.05) * lever
	grip.basis = Basis.from_euler(Vector3(0.107, 0.025, 0.0) * lever) * grip.basis
	human.main_target = grip
	return step
