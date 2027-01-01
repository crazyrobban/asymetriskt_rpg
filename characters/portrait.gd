extends Control

const Model := preload("res://player/class_model.gd")

@export var allow_zoom := false
var model: Model
var _face_page := false
var _hair_page := false
var _zoom := 0
var _full_fov := 30.0
var _moving := false
var _inspecting := false
var _aim := 0.0
var _detail := Vector2.ZERO
var _border := ShaderMaterial.new()
@onready var walk: Button = $Actions/Walk
@onready var camera: Camera3D = $View/Stage/Camera
@onready var _base: MeshInstance3D = $View/Stage/Base
@onready var _pedestal: ShaderMaterial = $View/Stage/Base.material_override


func _ready() -> void:
	$Actions/Left.pressed.connect(func(): model.rotate_y(-PI / 6))
	$Actions/Right.pressed.connect(func(): model.rotate_y(PI / 6))
	$View.gui_input.connect(_preview_input)
	_border.shader = preload("res://characters/gear_detail.gdshader")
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
	_detail = Vector2.ZERO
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
			var wide := _inspecting and _full_fov > 34.0
			var inspect_gear := _inspecting and not _moving
			var anchor := _on_rig(event.position) if inspect_gear else Vector2.ZERO
			_zoom = clampi(_zoom + step, 0, 5 if wide else 4)
			frame(_face_page, model.appearance.height, _hair_page)
			if inspect_gear and _zoom > int(wide):
				_pan(anchor - _on_rig(event.position))
			accept_event()
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			model.rotate_y(-event.relative.x * $View.scale.x * 0.012)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT and _detail != Vector2.ZERO:
			_pan(_on_rig(event.position - event.relative) - _on_rig(event.position))
			accept_event()


# The turntable's vertical centre plane is fixed as the model rotates.
# Keep the hovered seam, cuff or boot under the pointer through each zoom.
func _on_rig(point: Vector2) -> Vector2:
	var eye := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	var hit := eye - ray * (eye.z / ray.z)
	return Vector2(hit.x, hit.y)


func _pan(delta: Vector2) -> void:
	var center := _on_rig($View.size * 0.5)
	var scale_m: float = model.appearance.height / 180.0
	var radius := -camera.position.z * tan(deg_to_rad(camera.fov) * 0.5)
	var width := maxf(0.18 * scale_m, 0.49 * scale_m - radius * 0.76)
	_detail = (center + delta).clamp(Vector2(-width, radius * 0.72),
			Vector2(width, 1.86 * scale_m - radius * 0.66))
	var offset := _detail - center
	camera.position += Vector3(offset.x, offset.y, 0)
	$View.material = _border
	$Actions/Rotate.text = "Drag to rotate  ·  Right-drag to pan"
	queue_redraw()


func inspect(full_fov: float, moving := false, low_arc := false) -> void:
	# Leave the chosen zoom alone while replacing gear. Give the first frame
	# of a move its full arc, then allow closer inspection even when paused.
	if moving != _moving:
		_zoom = 0
	elif _zoom > 0:
		_zoom = maxi(0, _zoom + int(full_fov > 34.0) - int(_full_fov > 34.0))
	_moving = moving
	_inspecting = true
	_full_fov = full_fov
	# Lift the aim as the view opens out so the plinth stays near the floor.
	# A combat roll needs the space below the feet for a long weapon.
	_aim = 1.02 if moving else clampf(model.appearance.height / 200.0 - 0.061, 0.805, 0.912)
	if not low_arc:
		_aim += clampf((_full_fov - (38.0 if moving else 31.0)) * 0.022, 0.0, 0.45)
	allow_zoom = true
	$Actions/Rotate.add_theme_font_size_override("font_size", 16)
	frame(false, model.appearance.height)


func frame(face: bool, height_cm: int, hair := false) -> void:
	# Switching between body and facial controls reframes the model. Leave
	# the chosen zoom alone while dragging sliders or changing hair styles.
	if face != _face_page or hair != _hair_page:
		_face_page = face
		_hair_page = hair
		_zoom = 2 if hair else (3 if face else 0)
	# Long weapons need an intermediate full-body stop before the torso zoom.
	if _inspecting:
		queue_redraw()
	var wide := _inspecting and _full_fov > 34.0
	var step := _zoom - 1 if wide else _zoom
	if step <= 0:
		_detail = Vector2.ZERO
		$View.material = null
		if _inspecting:
			$Actions/Rotate.text = "Drag to rotate  ·  Scroll to zoom"
		var aim := 1.02
		# Fixed portraits can set their own lens before displaying a character.
		if allow_zoom:
			camera.fov = _full_fov if _zoom == 0 else clampf(height_cm * 0.152, 26.0, 32.0)
		if _inspecting and _zoom == 0:
			aim = _aim
		elif allow_zoom:
			# Leave room for the pedestal and the tallest hairstyles.
			aim = clampf(height_cm / 200.0 - 0.061, 0.805, 0.912)
		camera.position = Vector3(0, aim + 0.29, -4.65)
		camera.look_at(Vector3(0, aim, 0))
		return
	# Camera distance and height in metres for the 180 cm rig.
	var center := 1.645
	var distance := 1.11
	var pitch := 0.02
	camera.fov = 20.0
	match step:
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
			# Leave room for the lifted crown and the back of a bun during a turn.
			if model.appearance.gender == "Female" and model.appearance.hair in ["Ponytail", "Bob", "Bun"]:
				center += 0.008
				distance += 0.054
			if model.appearance.beard == "FullBeard":
				center -= 0.014
				distance += 0.10
		4:
			center = 1.665
			distance = 0.88
			camera.fov = 17.0
	camera.position = Vector3(0, center + pitch, -distance) * height_cm / 180.0
	camera.look_at(Vector3.UP * center * height_cm / 180.0)
	if _detail != Vector2.ZERO:
		_pan(_detail - _on_rig($View.size * 0.5))


func _draw() -> void:
	if not _inspecting or _detail != Vector2.ZERO:
		return
	# Project a soft contact shadow onto the painted stone under the turntable.
	var floor_center := Vector3.DOWN * 0.08
	var point := camera.unproject_position(floor_center)
	var center: Vector2 = $View.position + point * $View.scale
	if center.y > 623:
		return
	var edge := camera.unproject_position(floor_center + Vector3.RIGHT * 0.49)
	var radius: float = point.distance_to(edge) * $View.scale.x
	draw_set_transform(center, 0, Vector2(1, 0.28))
	for i in 20:
		draw_circle(Vector2.ZERO, radius * (1.7 - 0.046 * i), Color(0.01, 0.025, 0.043, 0.052))
