extends CanvasLayer
## One screen throughout construction, first draws and the party rendezvous.
## Reuse the lobby portraits, including their original seat order, if someone leaves.

signal advanced(percent: int)
signal leave

const Style := preload("res://interface/style.gd")
const HART := preload("res://assets/tavern/hart.svg")
const ROOM := preload("res://assets/tavern/arrival.webp")
const ROAD := preload("res://assets/menu/citadel.png")
const CAMP := preload("res://assets/menu/camp.png")

var percent := 0
var _panel := Control.new()
var _title := ""
var _art: Texture2D
var _members := {}
var _progress := {}
var _faces := {}
var _local := 0
var _practice := false
var _stage := ""
var _level: Node
var _paused := false
var _disabled := false
var _menu_mode: ProcessMode
var _inventory_mode: ProcessMode
var _released := false


func _ready() -> void:
	name = "Arrival"
	layer = 40
	process_mode = PROCESS_MODE_ALWAYS
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.draw.connect(_draw_screen)
	_paused = get_tree().paused
	_disabled = get_viewport().disable_3d
	get_tree().paused = true
	get_viewport().disable_3d = true


func destination(town: String, inn: bool, practice := false) -> void:
	_practice = practice
	_title = "Combat Practice" if practice else "The Amber Hart" if inn else town.capitalize()
	_art = CAMP if practice else ROOM if inn else ROAD
	refresh()


func party(lobby: Node) -> void:
	_local = multiplayer.get_unique_id()
	_members = lobby.session.players
	_progress = lobby.session.progress
	for id in _members:
		_faces[id] = lobby.seat(id).face
	lobby.session.progress_changed.connect(refresh)
	advanced.connect(lobby.session.report_progress)
	leave.connect(lobby.session.close)


func hold(level: Node) -> void:
	_level = level
	_level.player.set_controls_enabled(false)
	# The spring arm has not had a physics tick yet. Render the character
	# and the ground from behind them, not from inside their shoulder.
	var arm: SpringArm3D = _level.player.shoulder
	arm.get_node("Camera3D").position.z = arm.spring_length
	_level.player.reset_physics_interpolation()
	_inventory_mode = _level.inventory.process_mode
	_menu_mode = _level.escape_menu.process_mode
	_level.inventory.process_mode = PROCESS_MODE_DISABLED
	_level.escape_menu.process_mode = PROCESS_MODE_DISABLED


func advance(value: int) -> void:
	if _released or value <= percent:
		return
	percent = value
	if percent == 100 and _local:
		# A fast PC waiting on a slow one only needs the 2D screen.
		get_viewport().disable_3d = true
	refresh()
	advanced.emit(value)


func refresh() -> void:
	if _released:
		return
	if percent == 100:
		_stage = "Waiting for the party…" if _local else "Ready"
	elif percent >= 96 or (_practice and percent >= 75):
		_stage = "Preparing the first view…"
	elif percent >= 88:
		_stage = "Lighting the tavern…"
	elif percent >= 75:
		_stage = "Preparing the streets…"
	elif percent >= 66:
		_stage = "Preparing lighting…"
	elif _practice or percent >= 60:
		_stage = "Gathering the party…" if _local else "Preparing your character…"
	elif percent >= 38:
		_stage = "Building settlements…"
	elif percent >= 12:
		_stage = "Shaping the landscape…"
	else:
		_stage = "Loading the road…"
	_panel.queue_redraw()


func show_world() -> void:
	get_viewport().disable_3d = _disabled


func next_frame() -> void:
	# Starting from an ENet callback may precede process_frame in the
	# same tick. Always display the bar before work on the next step.
	if DisplayServer.get_name() != "headless" and RenderingServer.is_render_loop_enabled():
		await RenderingServer.frame_post_draw
	await get_tree().process_frame


func release(play: bool) -> void:
	if _released:
		return
	_restore()
	set_process_input(false)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if play and is_instance_valid(_level):
		_members = _members.duplicate()
		_progress = _progress.duplicate()
		_stage = "Ready"
		_panel.queue_redraw()
		_level.player.set_controls_enabled(true)
		# The final bar is still visible during the short dissolve.
		var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.tween_property(_panel, "modulate:a", 0.0, 0.22)
		fade.tween_callback(queue_free)
	else:
		hide()
		queue_free()


func _restore() -> void:
	_released = true
	if is_instance_valid(_level):
		_level.inventory.process_mode = _inventory_mode
		_level.escape_menu.process_mode = _menu_mode
	show_world()
	get_tree().paused = _paused


func _exit_tree() -> void:
	if not _released:
		_restore()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if _local and event.is_action_pressed("ui_cancel"):
		leave.emit()


func _draw_screen() -> void:
	if not _art:
		return
	var size := _panel.size
	var s := minf(size.x / 1280.0, size.y / 720.0)
	var frame := _art.get_size() * maxf(size.x / _art.get_width(), size.y / _art.get_height())
	_panel.draw_texture_rect(_art, Rect2((size - frame) * 0.5, frame), false, Color("c6c3c4"))
	_panel.draw_set_transform((size - Vector2(1280, 720) * s) * 0.5, 0, Vector2.ONE * s)
	if _local:
		_draw_party()
	else:
		_draw_solo()


func _draw_party() -> void:
	var y := 360.0 - (290 + _members.size() * 83) * 0.5
	var mid := 335.0
	var panel := Rect2(56, y, 558, 290 + _members.size() * 83)
	var ready := _progress.values().count(100)
	var count := "%d / %d ready" % [ready, _members.size()]
	Style.panel(_panel, panel, Style.BRASS, Color("07121ef5"))
	_emblem(mid, y + 38)
	_center(_title, mid, y + 99, 40, Style.PAPER, Style.TITLE)
	Style.rule(_panel, 87, y + 136, 496)
	Style.text(_panel, "Party", 89, y + 162, 200, 21, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(_panel, count, 368, y + 162, 212, 18, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	var row := y + 222
	for id: int in _members:
		_draw_seat(id, row)
		row += 83
	Style.rule(_panel, 87, row - 34, 496)
	Style.text(_panel, _stage, 89, row + 12, 309, 17)
	Style.key(_panel, "Esc", 429, row + 12, 41)
	Style.text(_panel, "Leave party", 481, row + 12, 104, 16, Style.DIM)
	_panel.accessibility_name = "%s. %s. %s" % [_title, count, _stage]


func _draw_seat(id: int, y: float) -> void:
	var hero: Dictionary = _members[id]
	var amount: int = _progress.get(id, 0)
	var done := amount == 100
	var accent := Color("78dcb1") if done else Style.GOLD
	var status := "Ready" if done else "%d%%" % amount
	var tag: String = hero.base_class
	if id == 1:
		tag += "  ·  Host"
	if id == _local:
		tag += "  ·  You"
	_panel.draw_rect(Rect2(87, y - 34, 496, 72), Color("163144") if id == _local else Color("0d2030"))
	_faces[id].paint(_panel, Vector2(126, y + 2), 26)
	if id == 1:
		Style.mark(_panel, Style.Mark.CROWN, Vector2(145, y + 19), 20)
	Style.nameplate(_panel, hero.name, 168, y - 12, 202, 20)
	Style.text(_panel, tag, 376, y - 12, 192, 15, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.bar(_panel, Rect2(169, y + 12, 326, 7), amount * 0.01, accent)
	Style.text(_panel, status, 500, y + 14, 68, 17, accent, HORIZONTAL_ALIGNMENT_RIGHT)


func _emblem(x: float, y: float) -> void:
	var mark := HART if _art == ROOM else Style.SIGIL
	_panel.draw_texture_rect(mark, Rect2(x - 26, y - 26, 52, 52), false)
	for side in [-1, 1]:
		Style.rule(_panel, x + side * 99 - 55, y, 110)


func _draw_solo() -> void:
	_panel.draw_rect(Rect2(0, 0, 1280, 138), Color("0d0e11ce"))
	_panel.draw_rect(Rect2(0, 620, 1280, 100), Color("0d0e11e6"))
	_emblem(640, 42)
	_center(_title, 640, 99, 44, Style.PAPER, Style.TITLE)
	_center(_stage, 640, 657, 18, Style.PAPER)
	Style.bar(_panel, Rect2(415, 684, 450, 5), percent * 0.01, Style.GOLD)


func _center(value: String, x: float, y: float, pixels: int, color: Color, font: Font = null) -> void:
	Style.text(_panel, value, x - 250, y, 500, pixels, color, HORIZONTAL_ALIGNMENT_CENTER, font)
