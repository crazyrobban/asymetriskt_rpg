extends SkeletonModifier3D
## His eyes can follow a flanking opponent even after the blade commits.
## Only the head and its children move. Neither fist nor the weapon trace
## inherits the reaction to a hit.

var focus := Vector3.INF
var _head: int
var _front: Vector3
var _angles := Vector2.ZERO
var _kick := Vector3.ZERO
var _age := 1.0


func _init(rig: Skeleton3D) -> void:
	_head = rig.find_bone("Head")
	_front = rig.get_bone_global_rest(_head).basis.inverse() * Vector3.FORWARD


func flinch(direction: Vector3, exposed: bool) -> void:
	_age = 0.0
	var force := 1.0 if exposed else 0.57
	_kick = Vector3(0.13 + 0.11 * direction.y, -0.22 * direction.x, -0.17 * direction.x) * force


func _process_modification_with_delta(delta: float) -> void:
	if not focus.is_finite() and _angles.is_zero_approx() and _age >= 0.39:
		return
	var rig := get_skeleton()
	var head := rig.get_bone_global_pose(_head)
	var desired := Vector2.ZERO
	if focus.is_finite():
		var aim := (rig.to_local(focus) - head.origin).normalized()
		var look := head.basis * _front
		desired.x = clampf(asin(clampf(aim.y, -1.0, 1.0)) - asin(clampf(look.y, -1.0, 1.0)), -0.29, 0.17)
		desired.y = clampf(angle_difference(atan2(-look.x, -look.z), atan2(-aim.x, -aim.z)), -0.54, 0.54)
		# Lose sight over the shoulder instead of snapping through 180 degrees.
		desired *= smoothstep(-0.88, -0.36, aim.dot(look))
	_angles = _angles.lerp(desired, 1.0 - exp(-10.0 * delta))
	_age = minf(0.39, _age + delta)
	var recoil := _kick * (sin(17.0 * _age) * (1.0 - smoothstep(0.065, 0.39, _age)))
	var tilt := Vector3(_angles.x, _angles.y, 0.0) + recoil
	head.basis = Basis(Vector3.UP, tilt.y) * head.basis * Basis.from_euler(Vector3(tilt.x, 0.0, tilt.z))
	rig.set_bone_global_pose(_head, head)
