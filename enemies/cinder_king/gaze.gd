extends SkeletonModifier3D
## His eyes can follow a flanking opponent even after the blade commits.
## Only the head and its children move. Neither fist nor the weapon trace
## inherits the reaction to a hit.

var focus := Vector3.INF
var _eyes: ShaderMaterial
var _lids: Array[int] = []
var _closed: Array[Vector3] = []
var _squeeze := Vector2.ZERO
var _fixation := Vector2.ZERO
var _head: int
var _front: Vector3
var _angles := Vector2.ZERO
var _kick := Vector3.ZERO
var _age := 1.0


func _init(rig: Skeleton3D) -> void:
	_head = rig.find_bone("Head")
	_front = rig.get_bone_global_rest(_head).basis.inverse() * Vector3.FORWARD


func bind_face(material: ShaderMaterial) -> void:
	# The dormant pose is the exact travel limit of each eyelid. Reuse it
	# for a hit squint so future changes to the sculpt need no offsets here.
	_eyes = material
	_eyes.set_shader_parameter(&"fixation", Vector2.ZERO)
	var rig := get_skeleton()
	for i in 3:
		for lid: String in ["Upper", "Lower"]:
			for side: String in ["L", "R"]:
				var index := rig.find_bone("Lid%d%s.%s" % [i, lid, side])
				_lids.append(index)
				_closed.append(rig.get_bone_pose_position(index))


func flinch(direction: Vector3, exposed: bool) -> void:
	_age = 0.0
	var force := 1.0 if exposed else 0.57
	_squeeze = (Vector2.ONE * 0.58 + Vector2(direction.x, -direction.x) * 0.30) * force
	_kick = Vector3(0.13 + 0.11 * direction.y, -0.22 * direction.x, -0.17 * direction.x) * force


func _process_modification_with_delta(delta: float) -> void:
	if not focus.is_finite() and _angles.is_zero_approx() and _fixation.is_zero_approx() and _age >= 0.39:
		return
	var rig := get_skeleton()
	var head := rig.get_bone_global_pose(_head)
	var desired := Vector2.ZERO
	var sight := Vector2.ZERO
	if focus.is_finite():
		var aim := (rig.to_local(focus) - head.origin).normalized()
		var look := head.basis * _front
		sight.x = asin(clampf(aim.y, -1.0, 1.0)) - asin(clampf(look.y, -1.0, 1.0))
		sight.y = angle_difference(atan2(-look.x, -look.z), atan2(-aim.x, -aim.z))
		# Lose sight over the shoulder instead of snapping through 180 degrees.
		var attention := smoothstep(-0.88, -0.36, aim.dot(look))
		desired = sight.clamp(Vector2(-0.29, -0.54), Vector2(0.17, 0.54)) * attention
		sight = sight.clamp(Vector2(-0.66, -1.1), Vector2(0.58, 1.1)) * attention
	_angles = _angles.lerp(desired, 1.0 - exp(-10.0 * delta))
	_age = minf(0.39, _age + delta)
	var recoil := _kick * (sin(17.0 * _age) * (1.0 - smoothstep(0.065, 0.39, _age)))
	var tilt := Vector3(_angles.x, _angles.y, 0.0) + recoil
	head.basis = Basis(Vector3.UP, tilt.y) * head.basis * Basis.from_euler(Vector3(tilt.x, 0.0, tilt.z))
	rig.set_bone_global_pose(_head, head)
	_track_eyes(sight - _angles * 0.71, delta)
	if _age < 0.19:
		var blink := smoothstep(0.0, 0.04, _age) * (1.0 - smoothstep(0.06, 0.19, _age))
		for i in _lids.size():
			var pose := rig.get_bone_pose_position(_lids[i])
			rig.set_bone_pose_position(_lids[i], pose.lerp(_closed[i], _squeeze[i % 2] * blink))


func _track_eyes(error: Vector2, delta: float) -> void:
	# The eyes acquire the target before the neck finishes turning. UVs run
	# downwards, and positive yaw turns the head towards negative X.
	var offset := Vector2(-error.y * 0.94, -error.x * 0.60) if focus.is_finite() else Vector2.ZERO
	offset = offset.clamp(Vector2(-0.56, -0.19), Vector2(0.56, 0.24))
	_fixation = _fixation.lerp(offset, 1.0 - exp(-27.0 * delta))
	if _fixation.is_zero_approx():
		_fixation = Vector2.ZERO
	_eyes.set_shader_parameter(&"fixation", _fixation)
