extends CanvasLayer
## Keep the centre clear for reading the fighter and target.
const GOLD := Color("f5c382")
const MINT := Color("78e1c2")
const MUTED := Color("b4c7d7")
var status: Label
var range_text: Label
var phase: Label
var request: Label
var feedback: Label
var keys: PanelContainer
var bar: ProgressBar
var cue: PanelContainer
var key_hint: Label
var cue_text: Label
var cue_bar: ProgressBar
var _key_box: StyleBoxFlat
var _fill: StyleBoxFlat
var guide_enabled := true
var indicators := PanelContainer.new()
var grip_label: Label
var move_label: Label
var state_label: Label
var move_title: Label
const BLUE := Color("9bceff")
const RED := Color("ffac93")


func _ready() -> void:
	var header := _card(Vector2(24, 22), 303)
	_text(header, "COMBAT LAB     /     GREAT AXE", 14, GOLD)
	status = _text(header, "Combat idle", 24, Color.WHITE)
	range_text = _text(header, "", 15, MUTED)
	keys = _card(Vector2(990, 22), 266).get_parent()
	var list := keys.get_child(0)
	_text(list, "CONTROLS                         H   Hide", 14, GOLD)
	for row in ["WASD    Move     ·     Tab    Lock", "Mouse wheel    Zoom",
			"LMB    Light      RMB    Heavy", "A / D + click    Left / right side", "W + LMB / RMB    Overhead", "S + LMB / RMB    Shaft bash",
			"Q    Underhand", "WASD + E    Parry", "E after parry    Kick", "WASD + Space    Dodge", "T    Target       R    Reset",
			"F2    Animation preview", "C    Timing guide", "Esc    Release mouse"]:
		_text(list, row, 15, MUTED)
	var lower := _card(Vector2(747, 600), 509)
	var line := HBoxContainer.new()
	lower.add_child(line)
	phase = _text(line, "", 16, Color.WHITE)
	phase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feedback = _text(line, "", 16, GOLD)
	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 6
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.add_theme_stylebox_override("background", _box(Color("394c60"), 0))
	bar.add_theme_stylebox_override("fill", _box(MINT, 0))
	lower.add_child(bar)
	request = _text(lower, "", 15, MINT)
	_make_cue()
	_make_indicators()


func _make_indicators() -> void:
	add_child(indicators)
	indicators.hide()
	indicators.add_theme_stylebox_override("panel", _box(Color("091623ed"), 9))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	indicators.add_child(row)
	_text(row, "GRIP", 12, MUTED)
	grip_label = _text(row, "", 15, MINT)
	grip_label.custom_minimum_size.x = 98
	move_title = _text(row, "ATTACK", 12, MUTED)
	move_label = _text(row, "", 15, Color.WHITE)
	move_label.custom_minimum_size.x = 141
	_text(row, "STATE", 12, MUTED)
	state_label = _text(row, "", 15, GOLD)
	state_label.custom_minimum_size.x = 106


func show_input(grip: String, title: String, move: String, state: String) -> void:
	indicators.visible = guide_enabled
	if not guide_enabled:
		return
	grip_label.text = grip
	move_title.text = title
	move_label.text = move
	state_label.text = state
	state_label.add_theme_color_override("font_color", GOLD if state == "Committed" else MINT)
	indicators.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var x := (screen.x - indicators.size.x) * 0.5 if screen.x < 1100 else 24.0
	indicators.position = Vector2(x, screen.y - indicators.size.y - 12)


func _make_cue() -> void:
	var column := _card(Vector2.ZERO, 276)
	cue = column.get_parent()
	cue.add_theme_stylebox_override("panel", _box(Color("091623f5"), 10))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	key_hint = _text(row, "", 17, Color("0d1b25"))
	_key_box = _box(MINT, 5)
	_key_box.set_corner_radius_all(4)
	key_hint.add_theme_stylebox_override("normal", _key_box)
	cue_text = _text(row, "", 17, Color.WHITE)
	cue_bar = ProgressBar.new()
	cue_bar.min_value = 0.0
	cue_bar.max_value = 1.0
	cue_bar.step = 0.001
	cue_bar.show_percentage = false
	cue_bar.custom_minimum_size.y = 5
	_fill = _box(MINT, 0)
	cue_bar.add_theme_stylebox_override("background", _box(Color("394c60"), 0))
	cue_bar.add_theme_stylebox_override("fill", _fill)
	column.add_child(cue_bar)


func guide(point: Vector2, key: String, description: String, ink: Color, remaining := -1.0) -> void:
	cue.visible = guide_enabled
	key_hint.text = key
	cue_text.text = description
	_key_box.bg_color = ink
	_fill.bg_color = ink
	cue_bar.visible = remaining >= 0.0
	cue_bar.value = remaining
	cue.reset_size()
	var screen := get_viewport().get_visible_rect().size
	cue.position = Vector2(clampf(point.x - cue.size.x * 0.5, 16, screen.x - cue.size.x - 16),
			clampf(point.y - 78, 20, screen.y - 130))


func _card(at: Vector2, width: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.custom_minimum_size.x = width
	panel.add_theme_stylebox_override("panel", _box(Color("0b1623ed"), 16))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	return column


func _box(ink: Color, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = ink
	box.set_corner_radius_all(8)
	box.set_content_margin_all(padding)
	return box


func _text(parent: Control, message: String, size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = message
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label
