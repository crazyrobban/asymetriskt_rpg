extends Node3D
## Feet at local zero. The quad includes extra room for the rising flames.

var _material := ShaderMaterial.new()
var _light := OmniLight3D.new()


func _ready() -> void:
	var surface := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.1, 3.65)
	surface.position.y = 1.525
	surface.mesh = quad
	_material.shader = preload("res://spells/aperture.gdshader")
	surface.material_override = _material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_light.position.y = 0.94
	_light.light_color = Color("ac52ff")
	_light.light_energy = 2.4
	_light.omni_range = 2.65
	_light.shadow_enabled = false
	add_child(_light)


func phase_shift(seconds: float) -> void:
	_material.set_shader_parameter("phase", seconds)


func place(point: Vector3, yaw: float, preview: bool) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), point)
	_material.set_shader_parameter("preview", preview)
	_light.visible = not preview
