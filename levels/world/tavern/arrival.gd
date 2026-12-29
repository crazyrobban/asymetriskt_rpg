extends CanvasLayer
## On Compatibility, first use of a material with a new lighting setup can
## block rendering. Draw the actual room from both sides of the threshold
## before releasing control. The player's camera never moves or loses focus.

const Style := preload("res://interface/style.gd")
const HART := preload("res://assets/tavern/hart.svg")
const ROOM := preload("res://assets/tavern/arrival.webp")
# Local eye, yaw in degrees, vertical field of view, sunlight, far plane.
# A wide side view catches the distinct outfits at both corner tables.
const VIEWS := [
	[Vector3(0.74, 1.82, 12.7), 0, 63, true, 640],
	[Vector3(0.30, 1.87, 8.35), 0, 87, true, 22],
	[Vector3(0, 1.87, 2.1), 0, 103, true, 22],
	[Vector3(0, 1.87, 2.1), 0, 103, false, 22],
	[Vector3(0, 1.87, 5.3), 0, 74, false, 22],
	[Vector3(-1.5, 1.55, -2.1), 208, 94, false, 640],
	[Vector3(-5.1, 1.4, 1.5), 270, 93, false, 640],
	[Vector3(4.4, 1.85, 0.1), 90, 104, false, 640],
	[Vector3(0, 1.85, 3.8), 180, 82, true, 22],
	[Vector3(0, 1.85, 7.8), 180, 86, true, 640],
]

var _card := Control.new()
var _preview := SubViewport.new()
var _eye := Camera3D.new()
var _road: Node3D
var _sun: DirectionalLight3D
var _step := 0
var _lit := false
var _open := false


func _ready() -> void:
	name = "Arrival"
	layer = 40
	_road = get_parent()
	_sun = _road.get_node("Sun")
	_road.player.set_controls_enabled(false)
	add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.draw.connect(_draw_card)
	# Show the sign before synchronous terrain generation. A normal queued
	# redraw would leave the previous menu on screen until the first 3D frame.
	_draw_card()
	var viewport := get_viewport()
	var previous := viewport.disable_3d
	viewport.disable_3d = true
	RenderingServer.force_draw()
	viewport.disable_3d = previous


func prepare_room() -> void:
	_preview.size = Vector2i(320, 180)
	_preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_preview)
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_eye.transform = _road.tavern.global_transform * Transform3D(Basis.IDENTITY, VIEWS[0][0])
	_eye.far = VIEWS[0][4]
	_preview.add_child(_eye)
	RenderingServer.frame_pre_draw.connect(_prepare)
	RenderingServer.frame_post_draw.connect(_restore)


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _prepare() -> void:
	if not can_process():
		return
	var view: Array = VIEWS[_step]
	var inn: Node3D = _road.tavern
	_lit = _sun.visible
	_open = inn.room.visible
	inn.room.show()
	_sun.visible = view[3]
	_eye.global_transform = inn.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(view[1])), view[0])
	_eye.fov = view[2]
	_eye.far = view[4]


func _restore() -> void:
	if not can_process():
		return
	_road.tavern.room.visible = _open
	_sun.visible = _lit
	_step += 1
	_card.queue_redraw()
	if _step == VIEWS.size():
		RenderingServer.frame_pre_draw.disconnect(_prepare)
		RenderingServer.frame_post_draw.disconnect(_restore)
		_preview.queue_free()
		_road.arriving = false
		_road.player.set_controls_enabled(true)
		set_process_input(false)
		_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fade := create_tween()
		fade.tween_property(_card, "modulate:a", 0.0, 0.22)
		fade.tween_callback(queue_free)


func _draw_card() -> void:
	var item := _card.get_canvas_item()
	var size := _card.size
	var frame := ROOM.get_size() * maxf(size.x / ROOM.get_width(), size.y / ROOM.get_height())
	ROOM.draw_rect(item, Rect2((size - frame) * 0.5, frame), false, Color("b4b1b1"))
	RenderingServer.canvas_item_add_rect(item, Rect2(0, 0, size.x, 138), Color("0d0e11ce"))
	RenderingServer.canvas_item_add_rect(item, Rect2(0, size.y - 100, size.x, 100), Color("0d0e11e6"))
	var middle := size.x * 0.5
	HART.draw_rect(item, Rect2(middle - 29, 11, 58, 58), false)
	_text(116, "The Amber Hart", 46, Style.PAPER)
	for side in [-1, 1]:
		var from := Vector2(middle + 54 * side, 44)
		RenderingServer.canvas_item_add_line(item, from, from + Vector2(125 * side, 0), Style.BRASS)
	var point := Vector2(middle - 225, size.y - 37)
	RenderingServer.canvas_item_add_rect(item, Rect2(point, Vector2(450, 3)), Color("65523e"))
	RenderingServer.canvas_item_add_rect(item, Rect2(point, Vector2(450.0 * _step / VIEWS.size(), 3)), Style.GOLD)
	var label := "Lighting the hearth…" if _step < 4 else "Preparing the taproom…"
	if _step == 0:
		label = "Travelling to Highhaven…"
	elif _step == VIEWS.size():
		label = "Welcome to Highhaven"
	_text(size.y - 57, label, 18, Style.PAPER, ThemeDB.fallback_font)


func _text(y: float, words: String, pixels: int, color: Color, font: Font = Style.TITLE) -> void:
	font.draw_string(_card.get_canvas_item(), Vector2(0, y), words,
			HORIZONTAL_ALIGNMENT_CENTER, _card.size.x, pixels, color)
