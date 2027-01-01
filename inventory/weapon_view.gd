extends Control
## A close-up of the actual equipped mesh. Only draw a frame when the item,
## finish or view changes. The journal's portrait stays independent.

const Style := preload("res://interface/style.gd")
const Finish := preload("res://player/weapon_finish.gd")
const Gear := preload("res://inventory/gear.gd")
const START := 0.24
const CAPTION := 25

var stage := SubViewport.new()
var camera := Camera3D.new()
var art: Node3D
var _turn := START
var _zoom := 1.0
var _focus := Vector2.ZERO
var _glow := GradientTexture2D.new()


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_DRAG
	mouse_force_pass_scroll_events = false
	focus_mode = FOCUS_ALL
	_glow.gradient = Gradient.new()
	_glow.gradient.colors = PackedColorArray([Color("324956"), Color("081622")])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 1.1)
	_glow.width = 512
	_glow.height = 128
	stage.size = Vector2i(size.x, size.y - CAPTION) * 2
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("d8e6ff")
	camera.environment.ambient_light_energy = 0.64
	camera.position.z = 3.0
	stage.add_child(camera)
	_light(-34, -26, Color("ffe5ce"), 1.18)
	_light(28, 38, Color("cbe4ff"), 0.67)
	_light(24, -128, Color("c1d9ff"), 1.48)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _light(tilt: float, yaw: float, color: Color, power: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.light_color = color
	lamp.light_energy = power
	lamp.rotation_degrees = Vector3(tilt, yaw, 0)
	stage.add_child(lamp)


func display(item: String, grade: int) -> void:
	if not art or art.name != item:
		if art:
			art.free()
		var model := "dagger" if item == "SecondDagger" else item.to_snake_case()
		art = load("res://assets/weapons/%s.glb" % model).instantiate()
		art.name = item
		stage.add_child(art)
		_turn = START
		_zoom = 1.0
		_focus = Vector2.ZERO
	accessibility_name = Gear.item_name(item, grade) + ". Drag or use arrow keys to turn. Scroll to zoom."
	Finish.apply(art, grade)
	_frame()


func _frame() -> void:
	var box: AABB = art.get_child(0).get_aabb()
	var aspect := float(stage.size.x) / stage.size.y
	var shield := Gear.SHIELD_STATS.has(String(art.name))
	if shield:
		art.basis = Basis(Vector3.UP, PI + _turn)
	else:
		art.basis = Basis(Vector3.BACK, -PI / 2.0) * Basis(Vector3.UP, _turn)
	art.position = -(art.basis * box.get_center())
	var height := maxf(box.size.y / aspect, maxf(box.size.x, box.size.z)) * 1.10
	if shield:
		height = box.size.y * 1.10
	camera.size = height / _zoom
	camera.position.x = _focus.x * height * aspect
	camera.position.y = -_focus.y * height
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn -= event.relative.x * 0.016
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var next := clampf(_zoom * (1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, 3.0)
			var cursor: Vector2 = event.position / (size - Vector2(0, CAPTION)) - Vector2.ONE * 0.5
			_focus += cursor * (1.0 / _zoom - 1.0 / next)
			var limit := Vector2.ONE * (0.5 - 0.5 / next)
			_focus = _focus.clamp(-limit, limit)
			_zoom = next
		elif event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
			_turn = START
			_zoom = 1.0
			_focus = Vector2.ZERO
		else:
			return
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		_turn += 0.20 if event.is_action("ui_left") else -0.20
	else:
		return
	accept_event()
	_frame()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size - Vector2(0, CAPTION))
	draw_texture_rect(_glow, rect, false)
	draw_texture_rect(stage.get_texture(), rect, false)
	draw_rect(rect, Style.AQUA if has_focus() else Color("50616a"), false, 1)
	Style.text(self, "Drag to turn    ·    Scroll to zoom    ·    Double-click to reset", 0, size.y - 10,
			size.x, 14, Style.DIM, HORIZONTAL_ALIGNMENT_CENTER)
