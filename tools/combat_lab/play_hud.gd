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


func _ready() -> void:
	var header := _card(Vector2(24, 22), 303)
	_text(header, "COMBAT LAB     /     GREAT AXE", 14, GOLD)
	status = _text(header, "Combat idle", 24, Color.WHITE)
	range_text = _text(header, "", 15, MUTED)
	keys = _card(Vector2(990, 22), 266).get_parent()
	var list := keys.get_child(0)
	_text(list, "CONTROLS                         H   Hide", 14, GOLD)
	for row in ["WASD    Move     ·     Tab    Lock", "Mouse wheel    Zoom",
			"LMB    Light      RMB    Heavy", "W + LMB    Overhead", "S + LMB    Shaft bash",
			"D + Q    Backhand", "WASD + Space    Parry", "T    Target       R    Reset",
			"F2    Animation preview", "Esc    Release mouse"]:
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
