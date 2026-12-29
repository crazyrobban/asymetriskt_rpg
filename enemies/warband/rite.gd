extends MeshInstance3D
## One shared surface for the seal, two threads of light, staff flare and
## ascending sparks. Drive it from combat time so pause freezes the spell.

const SHADER := preload("res://enemies/warband/rite.gdshader")

static var _surface: ArrayMesh
var _material := ShaderMaterial.new()


func _init(raising: bool) -> void:
	name = "Raise" if raising else "Mend"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _surface:
		_surface = _make_surface()
	mesh = _surface
	_material.shader = SHADER
	_material.set_shader_parameter(&"raising", raising)
	material_override = _material
	custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 6, 24))


func charge(crystal: Vector3, destination: Vector3, amount: float) -> void:
	global_position = Vector3(destination.x, 0.024, destination.z)
	_material.set_shader_parameter(&"crystal", crystal - global_position)
	_material.set_shader_parameter(&"height", maxf(0.27, destination.y))
	_progress(amount)


func release() -> void:
	var pulse := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	pulse.tween_method(_progress, 1.0, 2.0, 1.0)
	pulse.tween_callback(queue_free)


func _progress(amount: float) -> void:
	_material.set_shader_parameter(&"progress", amount)


static func _make_surface() -> ArrayMesh:
	# UV2 identifies each component. The shader expands its quad in place.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(surface, 0, 0, 1)
	for i in 36:
		_strip(surface, 1, i / 36.0, 1)
	for i in 2:
		_strip(surface, 2, i, 36)
	_strip(surface, 3, 0, 1)
	return surface.commit()


static func _strip(surface: SurfaceTool, kind: int, index: float, steps: int) -> void:
	surface.set_uv2(Vector2(kind, index))
	for i in steps:
		for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			var uv := Vector2((i + corner.x) / steps, corner.y)
			surface.set_uv(uv)
			surface.add_vertex(Vector3(uv.x, uv.y, 0.0))
