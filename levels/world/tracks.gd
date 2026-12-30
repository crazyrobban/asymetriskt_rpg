extends MultiMeshInstance3D
## Short-lived impressions on the two outdoor height fields. Reuse the
## contact already found for the footstep sound, including the slope.

const CAPACITY := 24
const LIFETIME := 4.5
var _material := ShaderMaterial.new()
var _time := 0.0
var _last := 0.0
var _next := 0


func _ready() -> void:
	var stamp := PlaneMesh.new()
	stamp.size = Vector2(0.19, 0.34)
	stamp.subdivide_width = 0
	stamp.subdivide_depth = 0
	_material.shader = preload("res://levels/world/tracks.gdshader")
	_material.set_shader_parameter("lifetime", LIFETIME)
	stamp.material = _material
	multimesh = MultiMesh.new()
	multimesh.mesh = stamp
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.instance_count = CAPACITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = preload("res://levels/world/river_reflection.gd").DETAIL_MASK
	clear()


func clear() -> void:
	set_process(false)
	multimesh.visible_instance_count = 0
	_time = 0.0
	_material.set_shader_parameter("now", _time)
	_next = 0


func plant(point: Vector3, normal: Vector3, forward: Vector3, surface: StringName, shoe: int) -> void:
	var snow := smoothstep(25.0, 32.0, point.y)
	if normal.y < 0.8 or (surface != &"dirt" and not (snow > 0.5 and surface == &"stone")):
		return
	var right := forward.cross(normal).normalized()
	var back := right.cross(normal)
	var side := 1.0 if shoe == 1 else -1.0
	var basis := Basis(right, normal, back).rotated(normal, -side * 0.073)
	var center := point + normal * 0.008 - back * 0.052
	multimesh.set_instance_transform(_next, Transform3D(basis, center))
	multimesh.set_instance_custom_data(_next, Color(_time, snow, side, 0))
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next + 1)
	_next = (_next + 1) % CAPACITY
	_last = _time
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	if _time >= _last + LIFETIME:
		clear()
	else:
		_material.set_shader_parameter("now", _time)
