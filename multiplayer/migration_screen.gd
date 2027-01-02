extends CanvasLayer
## The world and its menus stop together. Only the network session and this
## screen need to keep processing while a new host gathers the party.

signal leave

const Style := preload("res://interface/style.gd")
const Backdrop := preload("res://menu/escape_backdrop.gdshader")
const Migration := preload("res://multiplayer/host_migration.gd")
const TITLE := "Host migration in progress"

var heading := Label.new()
var detail := Label.new()
var _canvas := Control.new()
var _leave := Button.new()
var _limit := Label.new()
var _until := 0
var _time := 0.0
var _level: Node
var _focus: Control
var _was_paused := false
var _inventory_mode: ProcessMode
var _escape_mode: ProcessMode
var _host := ""
var _local := false


func _ready() -> void:
	name = "HostMigration"
	layer = 99
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	var veil := ColorRect.new()
	veil.material = ShaderMaterial.new()
	veil.material.shader = Backdrop
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.add_child(_canvas)
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("/root/Preferences").fit_window(_canvas)
	_canvas.draw.connect(_draw_panel)
	_canvas.resized.connect(_layout)
	_label(heading, 32, Style.PAPER)
	heading.text = TITLE
	heading.add_theme_font_override("font", Style.TITLE)
	_label(detail, 19, Style.GOLD)
	_label(_limit, 16, Style.DIM)
	_canvas.add_child(_leave)
	_leave.text = "Leave party"
	_leave.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_leave.add_theme_font_override("font", Style.TITLE)
	_leave.add_theme_color_override("font_color", Style.DIM)
	_leave.add_theme_color_override("font_hover_color", Style.PAPER)
	_leave.add_theme_stylebox_override("normal", Style.box(Style.INK, Color("8c7959")))
	_leave.add_theme_stylebox_override("hover", Style.box(Color("203041"), Style.GOLD))
	_leave.pressed.connect(leave.emit)
	_layout()


func _label(label: Label, pixels: int, color: Color) -> void:
	_canvas.add_child(label)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _layout() -> void:
	var center := _canvas.size * 0.5
	_canvas.pivot_offset = center
	var width := minf(700, _canvas.size.x - 56)
	heading.add_theme_font_size_override("font_size", Style.fit(Style.TITLE, TITLE, width, 34))
	heading.size = Vector2(width, 54)
	heading.position = center + Vector2(-width * 0.5, -24)
	detail.size = Vector2(width, 36)
	detail.position = center + Vector2(-width * 0.5, 37)
	_leave.size = Vector2(188, 43)
	_limit.size = Vector2(width, 31)
	_limit.position = center + Vector2(-width * 0.5, 135)
	_leave.position = center + Vector2(-94, 179)
	_canvas.queue_redraw()


func open(level: Node, character: String, local: bool) -> void:
	_level = level
	_host = character
	_local = local
	_time = 0.0
	_until = Time.get_ticks_msec() + (Migration.GATHER_MS if local else Migration.TIMEOUT_MS)
	_focus = get_viewport().gui_get_focus_owner()
	if _focus:
		_focus.release_focus()
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	# These two normally run even during a solo pause.
	_inventory_mode = level.inventory.process_mode
	_escape_mode = level.escape_menu.process_mode
	level.inventory.process_mode = PROCESS_MODE_DISABLED
	level.escape_menu.process_mode = PROCESS_MODE_DISABLED
	_was_paused = get_tree().paused
	get_tree().paused = true
	level.player.dodge.clear_taps()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	update_count(0, 0)
	_limit.hide()
	_leave.hide()
	show()
	_layout()


func update_count(connected: int, expected: int) -> void:
	if not _local and connected > 0:
		detail.text = "Joining %s  ·  %d of %d connected" % [_host, connected, expected]
	elif not _local:
		detail.text = "Reconnecting to %s" % _host
	elif expected <= 1:
		detail.text = "You are taking over the journey"
	elif connected == expected:
		detail.text = "Party reunited  ·  You are the new host"
	else:
		detail.text = "You are taking over  ·  %d of %d connected" % [connected, expected]
	detail.add_theme_font_size_override("font_size", Style.fit(detail.get_theme_default_font(),
			detail.text, minf(680, _canvas.size.x - 64), 19))


func release() -> void:
	if not visible:
		return
	hide()
	_leave.release_focus()
	get_tree().paused = _was_paused
	if is_instance_valid(_level):
		_level.inventory.process_mode = _inventory_mode
		_level.escape_menu.process_mode = _escape_mode
		_level.player._update_mouse_mode()
	if is_instance_valid(_focus) and _focus.is_visible_in_tree():
		_focus.grab_focus()
	_focus = null
	_level = null


func _exit_tree() -> void:
	if visible:
		get_tree().paused = _was_paused


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_released("attack") and _level.player.focusing:
		_level.player.cancel_spell()
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _leave.visible:
			_leave.grab_focus()


func _process(delta: float) -> void:
	if not visible:
		return
	# The player may have recaptured the pointer when the window regained focus.
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_time += delta
	_leave.visible = _time > 2.4
	_limit.visible = _leave.visible
	if _limit.visible:
		var remaining := ceili((_until - Time.get_ticks_msec()) / 1000.0)
		if remaining <= 0:
			_limit.text = "Finishing the handoff…"
		elif _local:
			_limit.text = "Waiting up to %d s for the rest of the party" % remaining
		else:
			_limit.text = "Connection timeout in %d s" % remaining
	_canvas.queue_redraw()


func _draw_panel() -> void:
	var center := _canvas.size * 0.5
	var half := minf(351, center.x - 17)
	for edge in [-1, 1]:
		var y := center.y + (122 if edge == 1 else -148)
		Style.rule(_canvas, center.x - half, y, half * 2, Style.BRASS)
		var pin := Vector2(center.x + edge*(half - 12), y)
		Style.diamond(_canvas, pin, 4)
	var crest := center + Vector2.UP * 83
	_canvas.draw_arc(crest, 38, 0, TAU, 96, Color(Style.BRASS, 0.65), 1.2, true)
	_canvas.draw_arc(crest, 44, -PI * 0.5 + _time * 2.1, -0.15 + _time * 2.1, 44, Style.GOLD, 2.0, true)
	Style.mark(_canvas, Style.Mark.CROWN, crest, 45, Style.GOLD)
	for i in range(-2, 3):
		var pulse := (1.0 + cos(4.5 * _time - i * 0.89)) * 0.5
		Style.diamond(_canvas, center + Vector2(i * 19, 94), 2.2 + 2.2 * pulse, Color(Style.GOLD, 0.3 + 0.7 * pulse))
