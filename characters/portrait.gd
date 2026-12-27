extends Control

const Model := preload("res://player/class_model.gd")

@export var allow_zoom := false
var model: Model
var _face_page := false
var _zoom := 0
@onready var camera: Camera3D = $View/Stage/Camera
@onready var _pedestal: ShaderMaterial = $View/Stage/Base.material_override


func _ready() -> void:
	$Left.pressed.connect(func(): model.rotate_y(-PI / 6))
	$Right.pressed.connect(func(): model.rotate_y(PI / 6))
	$View.gui_input.connect(_preview_input)
	if allow_zoom:
		$Rotate.text = "Drag to rotate  ·  Scroll to zoom"
		$Rotate.add_theme_font_size_override("font_size", 16)


func display(nickname: String, role: String, draft: Dictionary) -> Model:
	if model:
		model.free()
	_zoom = 0
	model = Model.new(role, draft)
	$View/Stage.add_child(model)
	$Title.text = "%s   ·   %s" % [nickname, role]
	frame(false, model.appearance.height)
	return model


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(model) or _zoom > 0:
		return
	var rig := model.human.skeleton
	for side in ["Left", "Right"]:
		var foot := rig.global_transform * rig.get_bone_global_pose(rig.find_bone(side + "Foot"))
		var heel := foot * Vector3(0, -0.092, 0.025)
		var toe := foot * Vector3(0, -0.092, -0.155)
		_pedestal.set_shader_parameter(side.to_lower() + "_sole", Vector4(heel.x, heel.z, toe.x, toe.z))


func _preview_input(event: InputEvent) -> void:
	if not model:
		return
	if allow_zoom and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			_zoom = clampi(_zoom + step, 0, 4)
			frame(_face_page, model.appearance.height)
			accept_event()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		model.rotate_y(-event.relative.x * $View.scale.x * 0.012)


func frame(face: bool, height_cm: int) -> void:
	# Switching between body and facial controls reframes the model. Leave
	# the chosen zoom alone while dragging sliders or changing hair styles.
	if face != _face_page:
		_face_page = face
		_zoom = 3 if face else 0
	if _zoom == 0:
		var aim := 1.02
		if allow_zoom:
			# Leave room for the pedestal and the tallest hairstyles.
			camera.fov = 30.0
			aim = clampf(height_cm / 200.0 - 0.061, 0.805, 0.972)
		camera.position = Vector3(0, aim + 0.29, -4.65)
		camera.look_at(Vector3(0, aim, 0))
		return
	# Camera distance and height in metres for the 180 cm rig.
	var center := 1.645
	var distance := 1.11
	var pitch := 0.02
	camera.fov = 20.0
	match _zoom:
		1:
			center = 1.29
			distance = 2.55
			pitch = 0.09
			camera.fov = 30.0
		2:
			center = 1.48
			distance = 1.9
			camera.fov = 25.0
		3:
			if model.appearance.hair in ["Bun", "Sweep"]:
				center += 0.023
				distance += 0.085
			if model.appearance.beard == "FullBeard":
				center -= 0.014
				distance += 0.10
		4:
			center = 1.665
			distance = 0.88
			camera.fov = 17.0
	camera.position = Vector3(0, center + pitch, -distance) * height_cm / 180.0
	camera.look_at(Vector3.UP * center * height_cm / 180.0)
