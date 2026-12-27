extends "res://player/greataxe_overhead.gd"
## Lab-only time extension at the lowest Blender backswing key.
const LOW_POSE := 0.17
var start_ms := 0.0
var duration_ms := 0
var strain := 0.0
var holding := false


func configure(timing, extra_ms: int) -> void:
	duration_ms = extra_ms
	strain = 0.0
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
	var u := t / duration_ms
	strain = smoothstep(0.0, 0.72, u) * (1.0 - smoothstep(0.72, 1.15, u))
	# Round both transitions into the hold. The original clock resumes
	# at full rate without speeding up the strike to make up lost time.
	var ramp := minf(14.0, duration_ms * 0.25)
	if t < -ramp:
		return elapsed
	if t < ramp:
		return elapsed - (t + ramp) ** 2 / (4.0 * ramp)
	if t <= duration_ms - ramp:
		return start_ms
	if t < duration_ms + ramp:
		return start_ms + (t - duration_ms + ramp) ** 2 / (4.0 * ramp)
	return elapsed - duration_ms


func apply(model, pose: float) -> Vector3:
	var step := super.apply(model, pose)
	# Compress into the rear leg, open the chest and keep watching the target.
	step.x += 0.006 * strain
	model.torso.rotation += Vector3(0.020, -0.026, -0.010) * strain
	model.head.rotation.y += 0.025 * strain
	return step
