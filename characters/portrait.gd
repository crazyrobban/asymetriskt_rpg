extends Control

const Model := preload("res://player/class_model.gd")

var model: Model
@onready var camera: Camera3D = $View/Stage/Camera


func _ready() -> void:
	$Left.pressed.connect(func(): model.rotate_y(-PI / 6))
	$Right.pressed.connect(func(): model.rotate_y(PI / 6))
	$View.gui_input.connect(_rotate)


func display(nickname: String, role: String, draft: Dictionary) -> Model:
	if model:
		model.free()
	model = Model.new(role, draft)
	$View/Stage.add_child(model)
	$Title.text = "%s   ·   %s" % [nickname, role]
	frame(false, model.appearance.height)
	return model


func _rotate(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		model.rotate_y(-event.relative.x * 0.012)


func frame(face: bool, height_cm: int) -> void:
	var center: float = 1.665 * height_cm / 180.0 if face else 1.02
	camera.position = Vector3(0, center + (0.03 if face else 0.29), -0.84 * height_cm / 180.0 if face else -4.65)
	camera.look_at(Vector3(0, center, 0))
