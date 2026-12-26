extends Node3D
## Visual replica only. Each machine has a single controllable Player and camera.

const ClassModel := preload("res://player/class_model.gd")

var model: ClassModel
var _target: Vector3
var _heading := 0.0
var _speed := 0.0


func _init(character: Dictionary, spawn: Vector3) -> void:
	position = spawn
	_target = spawn
	model = ClassModel.new(character.base_class)
	add_child(model)
	var tag := Label3D.new()
	tag.text = character.name
	tag.position.y = 2.42 if character.base_class == "Mage" else 2.12
	tag.font_size = 34
	tag.modulate = Color("f7edda")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)


func update_target(destination: Vector3, heading: float, speed: float) -> void:
	_target = destination
	_heading = heading
	_speed = speed


func _physics_process(delta: float) -> void:
	var blend := 1.0 - exp(-18.0 * delta)
	if position.distance_squared_to(_target) > 16.0:
		position = _target
	else:
		position = position.lerp(_target, blend)
	rotation.y = lerp_angle(rotation.y, _heading, blend)
	model.animate_stride(_speed, delta)
