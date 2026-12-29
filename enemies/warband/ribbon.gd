extends MeshInstance3D
## Short world-space strips used by the axe swing and the tail of a bolt.
## The whole strip shares one unlit, vertex-colored surface.

static var _material: StandardMaterial3D

var _edges: Array[Vector3] = []
var _tint: Color
var _time_left := 0.0


func _init(color: Color) -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ImmediateMesh.new()
	_tint = color
	material_override = shared_material()


static func shared_material() -> StandardMaterial3D:
	if not _material:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_material.vertex_color_use_as_albedo = true
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material


func _ready() -> void:
	set_physics_process(false)


func trace(inside: Vector3, outside: Vector3) -> void:
	_edges.append(inside)
	_edges.append(outside)
	if _edges.size() > 14:
		_edges.pop_front()
		_edges.pop_front()
	_redraw(1.0)


func fade() -> void:
	_time_left = 0.13
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
	else:
		_redraw(_time_left / 0.13)


func _redraw(opacity: float) -> void:
	if _edges.size() < 4:
		return
	var surface := mesh as ImmediateMesh
	surface.clear_surfaces()
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _edges.size():
		var fade_in := float(i >> 1) / (_edges.size() / 2.0 - 1.0)
		var alpha := _tint.a * fade_in * opacity * (0.18 if i % 2 == 0 else 1.0)
		surface.surface_set_color(Color(_tint, alpha))
		surface.surface_add_vertex(_edges[i])
	surface.surface_end()
