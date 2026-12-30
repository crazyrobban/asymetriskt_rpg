extends CPUParticles3D
## Sample the articulated fingers close to their burning tips, then let
## embers and smoke drift away from both wings in world space.

# Along the local Y axis of each spur, just short of the end of the bone.
const LIP := [0.99, 1.13, 1.02, 0.81, 0.60]
var _rig: Skeleton3D
var _bones: Array[int] = []
var _points := PackedVector3Array()
var _tick := 0.0
var _soot := CPUParticles3D.new()


func _init(rig: Skeleton3D) -> void:
	_rig = rig
	for side in ["L", "R"]:
		for j in LIP.size():
			_bones.append(rig.find_bone("Spur%d.%s" % [j, side]))
	_points.resize(_bones.size() * 3)
	name = "Cinders"
	emitting = false
	local_coords = false
	emission_shape = EMISSION_SHAPE_POINTS
	amount = 146
	lifetime = 1.15
	initial_velocity_min = 0.64
	initial_velocity_max = 2.45
	direction = Vector3.UP
	spread = 47.0
	gravity = Vector3(0.33, 1.2, 0.08)
	particle_flag_align_y = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale_amount_min = 0.48
	scale_amount_max = 1.47
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.12))
	fade.add_point(Vector2(0.23, 1.0))
	fade.add_point(Vector2(1.0, 0))
	scale_amount_curve = fade
	mesh = preload("res://enemies/cinder_king/eruption.gd").fleck(0.011, 0.055, Color(2.42, 0.49, 0.014))
	var ash := ShaderMaterial.new()
	ash.shader = preload("res://enemies/cinder_king/soot.gdshader")
	ash.set_shader_parameter(&"clouds", preload("res://levels/world/weathering.tres"))
	ash.render_priority = -2
	var puff := QuadMesh.new()
	puff.material = ash
	_soot.mesh = puff
	_soot.name = "Smoke"
	_soot.emitting = false
	_soot.local_coords = false
	_soot.emission_shape = EMISSION_SHAPE_POINTS
	_soot.amount = 65
	_soot.lifetime = 1.55
	_soot.direction = Vector3.UP
	_soot.spread = 32.0
	_soot.gravity = Vector3(0.57, 1.53, 0.21)
	_soot.initial_velocity_min = 0.82
	_soot.initial_velocity_max = 2.14
	_soot.scale_amount_min = 1.3
	_soot.scale_amount_max = 2.46
	_soot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_soot)


func _process(delta: float) -> void:
	if not emitting:
		_soot.emitting = false
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0 / 30.0
	var frame := global_transform.affine_inverse() * _rig.global_transform
	for i in _bones.size():
		var bone := frame * _rig.get_bone_global_pose(_bones[i])
		var length: float = LIP[i % LIP.size()]
		_points[i * 3] = bone * (Vector3.UP * length)
		_points[i * 3 + 1] = bone * (Vector3.UP * (length - 0.082))
		_points[i * 3 + 2] = bone.origin
	emission_points = _points
	_soot.emission_points = _points
	_soot.emitting = true
