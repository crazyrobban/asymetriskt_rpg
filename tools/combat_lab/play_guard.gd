extends "res://tools/combat_lab/parry_pose.gd"
## The D input uses the authored counter-sweep. Other directions adapt
## its grip targets until dedicated directional parries are available.
var direction := Vector2.RIGHT


func apply(model, pose: float) -> Vector3:
	if direction == Vector2.RIGHT:
		return super.apply(model, pose)
	light.low_guard = true
	var step := light.cut(model, 0.0, clock)
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var brace := smoothstep(0, 14, age) * (1.0 - smoothstep(29, 60, age))
	var sweep := smoothstep(8, 26, age)
	var mid := Vector3(0.19 + 0.22 * sweep, 1.16 + 0.12 * sweep, -0.54)
	var tilt := 0.12 + 0.32 * sweep
	var turn := -0.6 * sweep
	if direction.y != 0:
		var high := direction == Vector2.UP
		mid = Vector3(0.08 - 0.16 * sweep, 1.72 if high else 0.77, -0.53)
		mid.y += (0.16 if high else 0.22) * sweep
		tilt = 1.28 + 0.33 * sweep
		turn = 0.38 * sweep
		human.position.z += direction.y * 0.10 * brace
	else:
		human.position.x -= 0.10 * brace
	step.x += 0.09 * brace * (1.0 - 0.6 * sweep)
	hips.rotation.y += turn * brace
	model.torso.rotation.y += 0.45 * turn * brace
	model.head.rotation.y -= turn * brace
	step = _fit(human, step, mid, tilt, brace)
	return kick.coil(model, step) if kick.frame >= 0 else step
