extends MultiMeshInstance3D
## A giant leaves briefly scorched claw prints. Two live instances darken
## the ground under his feet. The remaining instances stay where he stepped.

const Model := preload("res://enemies/cinder_king/model.gd")
const Sound := preload("res://enemies/cinder_king/sound.gd")
const CAPACITY := 9
var _material := ShaderMaterial.new()
var _time := 0.0
var _next := 2
var opacity := 1.0

@onready var model: Model = $"../Model"
@onready var actor: Node3D = get_parent()
@onready var sound: Sound = $"../Sound"
@onready var settings := get_node("/root/Preferences")


func _ready() -> void:
	global_transform = Transform3D.IDENTITY
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.82, 2.52)
	_material.shader = preload("res://enemies/cinder_king/footfalls.gdshader")
	_material.set_shader_parameter(&"grain", preload("res://levels/world/weathering.tres"))
	_material.render_priority = -3
	plane.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = CAPACITY
	clear()
	# Nonzero transforms let the renderer prepare these two quads during
	# loading, before the first live frame after the pause.
	_place_shadows()


func clear() -> void:
	if multimesh:
		multimesh.visible_instance_count = 2
		_next = 2


func _sole(index: int) -> Transform3D:
	var joint := model.ankle(index)
	var forward := joint.basis.y
	forward.y = 0.0
	var center := joint * (Vector3.UP * 0.092)
	center.y = actor.global_position.y + 0.016
	return Transform3D(Basis.looking_at(forward), center)


func plant(index: int, landing := false) -> void:
	var pose := _sole(index)
	if not landing or index == 0:
		sound.play(Sound.TREAD, pose.origin, -1.5 if landing else -5.0, 0.58 if landing else 0.74)
	if multimesh:
		multimesh.set_instance_transform(_next, pose)
		multimesh.set_instance_custom_data(_next, Color(_time, 1, 0, 0))
		multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next + 1)
		_next = 2 if _next + 1 == CAPACITY else _next + 1


func _process(delta: float) -> void:
	_time += delta
	_material.set_shader_parameter(&"now", _time)
	_place_shadows()


func _place_shadows() -> void:
	for i in 2:
		var frame := _sole(i)
		var ankle := model.ankle(i).origin
		var gap := ankle.y - frame.origin.y
		var strength := opacity * (1.0 - smoothstep(0.39, 0.93, gap)) if settings.values.shadows else 0.0
		multimesh.set_instance_transform(i, frame)
		multimesh.set_instance_custom_data(i, Color(-1.0, strength, 0, 0))
