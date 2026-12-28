extends Control

const Model := preload("res://player/class_model.gd")

@export var allow_zoom := false
var model: Model
var _face_page := false
var _hair_page := false
var _zoom := 0
@onready var walk: Button = $Actions/Walk
@onready var camera: Camera3D = $View/Stage/Camera
@onready var _base: MeshInstance3D = $View/Stage/Base
@onready var _pedestal: ShaderMaterial = $View/Stage/Base.material_override


func _ready() -> void:
	$Actions/Left.pressed.connect(func(): model.rotate_y(-PI / 6))
	$Actions/Right.pressed.connect(func(): model.rotate_y(PI / 6))
	$View.gui_input.connect(_preview_input)
	if allow_zoom:
		$Actions/Rotate.text = "Drag to rotate  ·  Scroll to zoom"
		$Actions/Rotate.add_theme_font_size_override("font_size", 16)
		walk.show()
		walk.toggled.connect(func(active): walk.text = "Stand still" if active else "Preview walk")


func display(nickname: String, role: String, draft: Dictionary) -> Model:
	if model:
		model.free()
	walk.button_pressed = false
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
	# Keep the landing foot and both contact shadows on the turntable.
	var width := 1.0 + model.gait * lerpf(0.43, 0.65, (model.appearance.height - 160) / 45.0)
	_base.scale = Vector3(width, 1, width)
	for side in ["Left", "Right"]:
		var foot := rig.global_transform * rig.get_bone_global_pose(rig.find_bone(side + "Foot"))
		var toes := rig.global_transform * rig.get_bone_global_pose(rig.find_bone(side + "Toes"))
		var heel := _base.to_local(foot * Vector3(0, -0.092, 0.025))
		var toe := _base.to_local(toes * Vector3(0, -0.020, -0.020))
		_pedestal.set_shader_parameter(side.to_lower() + "_sole", Vector4(heel.x, heel.z, toe.x, toe.z))
		_pedestal.set_shader_parameter(side.to_lower() + "_lift", Vector2(heel.y, toe.y) - Vector2.ONE * 0.04)


func _preview_input(event: InputEvent) -> void:
	if not model:
		return
	if allow_zoom and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			_zoom = clampi(_zoom + step, 0, 4)
			frame(_face_page, model.appearance.height, _hair_page)
			accept_event()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		model.rotate_y(-event.relative.x * $View.scale.x * 0.012)


func frame(face: bool, height_cm: int, hair := false) -> void:
	# Switching between body and facial controls reframes the model. Leave
	# the chosen zoom alone while dragging sliders or changing hair styles.
	if face != _face_page or hair != _hair_page:
		_face_page = face
		_hair_page = hair
		_zoom = 2 if hair else (3 if face else 0)
	if _zoom == 0:
		var aim := 1.02
		if allow_zoom:
			# Leave room for the pedestal and the tallest hairstyles.
			camera.fov = 30.0
			aim = clampf(height_cm / 200.0 - 0.061, 0.805, 0.912)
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
			center = 1.51
			distance = 1.9
			camera.fov = 22.0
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
