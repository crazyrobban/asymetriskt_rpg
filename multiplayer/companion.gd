extends Node3D
## Visual replica only. Each machine has a single controllable Player and camera.

var _model: Node3D
var _target: Vector3
var _heading := 0.0
var _speed := 0.0


func _init(nickname: String, spawn: Vector3) -> void:
	position = spawn
	_target = spawn
	_model = preload("res://player/knight.glb").instantiate()
	_model.set_script(preload("res://player/knight.gd"))
	add_child(_model)
	var tag := Label3D.new()
	tag.text = nickname
	tag.position.y = 2.12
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
	_model.animate_stride(_speed, delta)
