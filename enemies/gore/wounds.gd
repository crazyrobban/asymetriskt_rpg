extends Node
## Six recent cuts or splashes per mesh. Store each mark in the struck part's frame,
## including the animated bones of the imp's single skinned mesh.

const LIMIT := 6
const SPLASH := preload("res://enemies/gore/splatter.gdshader")
var _material := ShaderMaterial.new()
var _marks: Array[Dictionary] = []
var _target: MeshInstance3D


static func _overlay(target: MeshInstance3D, shader: Shader):
	var cuts = target.get_node_or_null("Wounds")
	if not cuts:
		cuts = new()
		cuts.name = "Wounds"
		cuts._material.shader = shader
		target.add_child(cuts)
	return cuts


static func mark(target: MeshInstance3D, bone: int, point: Vector3, normal: Vector3, direction: Vector3) -> void:
	var cuts = _overlay(target, preload("res://enemies/gore/wound.gdshader"))
	cuts._add(bone, point, normal, direction)


static func splash(target: MeshInstance3D, bone: int, point: Vector3, normal: Vector3) -> void:
	var stains = _overlay(target, SPLASH)
	stains._add(bone, point, normal, Vector3.DOWN)


# The inventory portrait uses a separate pose and viewport. Share bone-local
# coordinates with it, but let each skeleton project its own material.
static func preview(source: Skeleton3D, portrait: Skeleton3D) -> void:
	for mesh in source.get_children():
		if not mesh is MeshInstance3D or not mesh.visible or not mesh.has_node("Wounds"):
			continue
		var copy = _overlay(portrait.get_node(NodePath(mesh.name)), SPLASH)
		copy._marks = mesh.get_node("Wounds")._marks
		copy._process(0.0)


func _ready() -> void:
	_target = get_parent()
	_target.material_overlay = _material
	get_node("/root/Preferences").applied.connect(_settings)


func _settings() -> void:
	if not get_node("/root/Preferences").values.gore:
		_target.material_overlay = null
		queue_free()


func _frame(bone: int) -> Transform3D:
	if bone < 0:
		return _target.global_transform
	var rig: Skeleton3D = _target.get_parent()
	return rig.global_transform * rig.get_bone_global_pose(bone)


func _add(bone: int, point: Vector3, normal: Vector3, direction: Vector3) -> void:
	var frame := _frame(bone).affine_inverse()
	var tangent := direction.slide(normal)
	if tangent.length_squared() < 0.001:
		tangent = normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT)
	if _marks.size() == LIMIT:
		_marks.pop_front()
	_marks.append({"bone": bone, "center": frame * point, "normal": frame.basis * normal,
			"direction": frame.basis * tangent.normalized()})
	_process(0.0)


func settle() -> void:
	_process(0.0)
	set_process(false)


func _process(_delta: float) -> void:
	var centers := PackedVector3Array()
	var directions := PackedVector3Array()
	var normals := PackedVector3Array()
	centers.resize(LIMIT)
	directions.resize(LIMIT)
	normals.resize(LIMIT)
	for i in _marks.size():
		var entry := _marks[i]
		var frame := _frame(entry.bone)
		centers[i] = frame * entry.center
		directions[i] = (frame.basis * entry.direction).normalized()
		normals[i] = (frame.basis * entry.normal).normalized()
	_material.set_shader_parameter("count", _marks.size())
	_material.set_shader_parameter("centers", centers)
	_material.set_shader_parameter("directions", directions)
	_material.set_shader_parameter("normals", normals)
