extends "res://tools/combat_lab/parry_pose.gd"
## The parry input is the step direction. A covers attacks from the right.
const Blend := preload("res://tools/combat_lab/action_blend.gd")
var entry_blend: Blend
var direction := Vector2.RIGHT
var previous_right := false
# Negative keeps the fixed weapon-side sweep for the dummy and comparisons.
var right_angle := -1.0
var _right_mid := Vector3.ZERO
var _steepness := 0.0
var weapon_side: bool:
	get: return direction == Vector2.LEFT and not previous_right


# Sample once when the drill is staged. Perpendicular in the frontal plane,
# with the butt pressed forward in depth to keep the axe head off the ground.
func aim_right(before: Vector3, point: Vector3, after: Vector3) -> void:
	var velocity := after - before
	right_angle = clampf(atan2(-velocity.y, -velocity.x), 0.0, deg_to_rad(52))
	_steepness = smoothstep(0.12, 0.9, right_angle)
	var shaft := _right_shaft(0.0)
	# Meet the cut between the fists, within the reach of a braced guard.
	_right_mid = point + shaft * clampf((point.y - 1.14) / -shaft.y, -0.20, 0.22)
	_right_mid = _right_mid.clamp(Vector3(0.115, 1.05, -0.46), Vector3(0.26, 1.24, -0.375))


func _right_shaft(follow: float) -> Vector3:
	var tilt := right_angle - 0.16 * _steepness * follow
	var depth := lerpf(0.70, 0.46, _steepness) + 0.105 * follow
	return Vector3(sin(tilt), -cos(tilt), 0.0) * sqrt(1.0 - depth * depth) + Vector3.BACK * depth


func apply(model, pose: float) -> Vector3:
	var step := _sample_action(model, pose)
	return entry_blend.apply(model, step) if entry_blend else step


func _sample_action(model, pose: float) -> Vector3:
	if direction == Vector2.RIGHT:
		return super.apply(model, pose)
	light.low_guard = true
	var step := light.cut(model, 0.0, clock)
	if weapon_side:
		return _weapon_side(model, step)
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


# A + RMB, incoming on our weapon side. Plant the left foot before
# driving the left hip and shoulder through the extended butt of the axe.
func _weapon_side(model, step: Vector3) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var adaptive := right_angle >= 0.0
	var steep := _steepness if adaptive else 0.0
	var lateral := 1.0 - steep if adaptive else 0.0
	var plant := smoothstep(0, 10, age)
	var release := smoothstep(28, 58, age)
	var gather := smoothstep(35, 55, age)
	var drive := smoothstep(8, 21, age)
	var turn := smoothstep(10 - 2 * lateral, 25, age)
	var sweep := smoothstep(11, 27, age)
	var hit := smoothstep(0, 3, recoil) * (1.0 - smoothstep(3, 10, recoil))
	var support := plant * (1.0 - release)
	var brace := smoothstep(0, 13, age) * (1.0 - release)
	_stride = Vector2(-0.18 * (plant - gather), 0.058 * (sin(PI * plant) + sin(PI * gather)))
	_pivot = smoothstep(10, 23, age) * (1.0 - smoothstep(27, 38, age))
	var load := support * (1.0 - drive)
	step.x += 0.115 * load + 0.046 * support + 0.025 * hit
	human.position += Vector3(-0.165 + 0.12 * drive, 0, 0.025 - 0.068 * drive) * support
	# Catch a descending cut through the knees. Across the body, transfer
	# more weight from the planted foot and open the chest into the sweep.
	step.x += steep * (0.043 * load + 0.032 * support + 0.026 * hit)
	human.position.x += lateral * (-0.035 + 0.115 * drive) * support
	var chest: Basis = hips.basis * model.torso.basis
	hips.rotation.y = lerpf(hips.rotation.y, 0.16 - (0.97 + 0.19 * lateral) * drive, support)
	var rotation := Vector3(-0.25 + 0.12 * turn - 0.075 * hit, 0.095 - 1.28 * turn, 0.13 - 0.30 * turn)
	rotation.y -= 0.235 * lateral * turn
	rotation.x -= steep * (0.10 * (1.0 - turn) + 0.06 * hit)
	rotation.z += 0.105 * steep * (1.0 - turn)
	chest = chest.slerp(Basis.from_euler(rotation), brace)
	model.torso.basis = hips.basis.inverse() * chest
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), 0.84)

	# Right fist low and outside. The left hand drives the butt forward,
	# keeping the span between both fists across the incoming strike.
	var mid: Vector3
	var shaft: Vector3
	if adaptive:
		var follow := smoothstep(17, 28, age)
		var travel := sweep - smoothstep(11, 27, 17)
		shaft = _right_shaft(follow)
		mid = _right_mid + Vector3(0.29 + 0.065 * lateral, 0.06 - 0.10 * steep, -0.055) * travel
		mid += Vector3(-0.02, -0.012 - 0.034 * steep, 0.035) * hit
	else:
		mid = Vector3(0.045, 1.09, -0.39).lerp(Vector3(0.38, 1.155, -0.455), sweep)
		mid += Vector3(-0.016, -0.02, 0.03) * hit
		shaft = Vector3(0.61 - 0.26 * sweep, -0.75, 0.35 + 0.35 * sweep).normalized()
	var drop := Footwork.stance_for(human.equipment).z + step.x
	var local: Vector3 = (mid - human.position) / human.scale + Vector3.UP * drop
	var grip := Grip.frame(local, shaft, shaft.cross(Vector3.FORWARD))
	human.main_target = human.main_target.interpolate_with(grip, brace)
	return kick.coil(model, step) if kick.frame >= 0 else step
