extends Control

signal closed

const Choice := preload("res://menu/settings/choice.gd")
const GOLD := Color("efc480")
const IVORY := Color("fff1d5")
const LINE := Color("947643")
const COUNTDOWN_MS := 10000

@onready var prefs := get_node("/root/Preferences")
var draft: Dictionary
var choices: Array[String] = []
var form: Panel
var dialog: Panel
var countdown: Label
var warning: Label
var deadline := 0
var previous_size: Vector2i
var previous_mode: Window.Mode


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draft = prefs.values.duplicate()
	var sizes: Array = prefs.resolutions()
	if draft.resolution not in sizes:
		draft.resolution = sizes.back()
	form = _panel("Form", Rect2(48, 28, 630, 664))
	_title(form, "Settings", 16, 36)
	_section("Graphics", 81)
	_choice("display", "Display mode", 119, prefs.MODES.keys())
	_choice("resolution", "Resolution", 167, sizes)
	_choice("grass", "Grass effect", 215, [false, true], true)
	_choice("shadows", "Shadows", 263, [false, true])
	_choice("high_quality", "Shadow quality", 311, [false, true])
	_choice("gore", "Gore", 359, [false, true])
	_section("Audio", 411)
	_volume("sfx", "Sound effects", 449)
	_volume("music", "Music", 497)
	warning = _label(form, "", Rect2(32, 542, 566, 36), 16, GOLD)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(form, "Cancel", Rect2(38, 588, 260, 48), _cancel)
	_button(form, "Apply", Rect2(332, 588, 260, 48), _apply, true)
	_refresh()
	form.get_node("display").grab_focus()
	set_process(false)


func _choice(key: String, caption: String, y: int, options: Array, planned := false) -> void:
	_label(form, caption, Rect2(38, y, 250, 40), 20)
	if planned:
		_label(form, "Planned", Rect2(202, y, 90, 40), 13, GOLD)
	var field := Choice.new()
	field.name = key
	_place(form, field, Rect2(286, y, 306, 40))
	_style(field, false)
	choices.append(key)
	field.stepped.connect(func(direction):
		draft[key] = options[posmod(options.find(draft[key]) + direction, options.size())]
		_refresh()
	)


func _refresh() -> void:
	for key in choices:
		var field: Button = form.get_node(key)
		var value = draft[key]
		match key:
			"resolution": field.text = "%d × %d" % [value.x, value.y]
			"display": field.text = value
			"high_quality": field.text = "High" if value else "Low"
			_: field.text = "On" if value else "Off"
	form.get_node("high_quality").disabled = not draft.shadows


func _volume(key: String, caption: String, y: int) -> void:
	_label(form, caption, Rect2(38, y, 240, 40), 20)
	var percent := _label(form, "%d%%" % draft[key], Rect2(518, y, 74, 40), 20, GOLD)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.name = key
	slider.value = draft[key]
	slider.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	slider.modulate = GOLD
	_place(form, slider, Rect2(288, y, 226, 40))
	slider.value_changed.connect(func(value):
		draft[key] = int(value)
		percent.text = "%d%%" % value
	)


func _apply() -> void:
	if draft.display == prefs.values.display and draft.resolution == prefs.values.resolution:
		_save()
		return
	previous_size = get_window().size
	previous_mode = get_window().mode
	form.hide()
	dialog = _panel("Confirm", Rect2(330, 220, 620, 280))
	_title(dialog, "Keep display settings?", 22, 28)
	var summary := "%s    ·    %d × %d" % [draft.display, draft.resolution.x, draft.resolution.y]
	_label(dialog, summary, Rect2(0, 85, 620, 34), 21, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown = _label(dialog, "", Rect2(0, 127, 620, 36), 18)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var revert := _button(dialog, "Revert", Rect2(40, 196, 252, 50), _revert)
	_button(dialog, "Keep", Rect2(328, 196, 252, 50), _save, true)
	revert.grab_focus()
	prefs.set_display(draft.display, draft.resolution)
	deadline = Time.get_ticks_msec() + COUNTDOWN_MS
	set_process(true)
	_process(0)


func _process(_delta: float) -> void:
	var remaining := deadline - Time.get_ticks_msec()
	if remaining <= 0:
		_revert()
	else:
		var seconds := ceili(remaining / 1000.0)
		countdown.text = "Reverting in %d second%s" % [seconds, "" if seconds == 1 else "s"]
		dialog.queue_redraw()


func _revert() -> void:
	set_process(false)
	deadline = 0
	dialog.hide()
	queue_redraw()
	dialog.queue_free()
	draft.display = prefs.values.display
	draft.resolution = prefs.values.resolution
	var size_before: Vector2i = previous_size if draft.display == "Windowed" else draft.resolution
	prefs.set_display(draft.display, size_before)
	# A player may have maximized the window using the title bar.
	if draft.display == "Windowed" and previous_mode == Window.MODE_MAXIMIZED:
		get_window().mode = previous_mode
	form.show()
	_refresh()
	form.get_node("display").grab_focus()


func _save() -> void:
	if deadline and Time.get_ticks_msec() >= deadline:
		_revert()
		return
	if prefs.save_settings(draft) != OK:
		if deadline:
			_revert()
		warning.text = "Could not save settings. Check write access."
		return
	deadline = 0
	set_process(false)
	closed.emit()


func _cancel() -> void:
	if deadline:
		_revert()
	else:
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.025, 0.045, 0.55 if deadline else 0.14))


func _panel(id: String, bounds: Rect2) -> Panel:
	var panel := Panel.new()
	panel.name = id
	panel.add_theme_stylebox_override("panel", _box(Color("09141bf5"), LINE))
	_place(self, panel, bounds)
	panel.draw.connect(func():
		var inner := Rect2(Vector2.ZERO, panel.size).grow(-6)
		panel.draw_rect(inner, Color(LINE, 0.45), false, 1)
		for point in [inner.position, inner.end, Vector2(inner.end.x, 6), Vector2(6, inner.end.y)]:
			_diamond(panel, point)
		if panel == dialog and deadline:
			var ratio := clampf((deadline - Time.get_ticks_msec()) / float(COUNTDOWN_MS), 0.0, 1.0)
			panel.draw_rect(Rect2(40, 175, 540, 2), Color(LINE, 0.4))
			panel.draw_rect(Rect2(40, 175, 540 * ratio, 2), GOLD)
	)
	queue_redraw()
	return panel


func _title(panel: Panel, caption: String, y: int, font_size: int) -> void:
	var heading := _label(panel, caption, Rect2(0, y, panel.size.x, 56), font_size)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if panel == form:
		var sigil := TextureRect.new()
		sigil.texture = preload("res://assets/menu/sigil.svg")
		sigil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_place(form, sigil, Rect2(193, y + 6, 40, 44))
		heading.position.x += 24


func _section(caption: String, y: int) -> void:
	var title := _label(form, caption, Rect2(38, y, 554, 30), 17, GOLD)
	title.draw.connect(func():
		var start := title.get_theme_font("font").get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18
		title.draw_line(Vector2(start, 15), Vector2(554, 15), LINE)
		_diamond(title, Vector2(554, 15))
	)


func _diamond(target: Control, point: Vector2) -> void:
	target.draw_colored_polygon([point + Vector2.UP * 4, point + Vector2.RIGHT * 4,
			point + Vector2.DOWN * 4, point + Vector2.LEFT * 4], GOLD)


func _place(parent: Control, child: Control, bounds: Rect2) -> void:
	parent.add_child(child)
	child.position = bounds.position
	child.size = bounds.size


func _label(parent: Control, caption: String, bounds: Rect2, font_size: int, color := IVORY) -> Label:
	var label := Label.new()
	label.text = caption
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_place(parent, label, bounds)
	return label


func _button(parent: Control, caption: String, bounds: Rect2, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.name = caption
	button.text = caption
	button.pressed.connect(action)
	_style(button, primary)
	_place(parent, button, bounds)
	return button


func _style(button: Button, primary: bool) -> void:
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", GOLD if primary else IVORY)
	button.add_theme_stylebox_override("normal", _box(Color("392d1e") if primary else Color("14222b"),
			LINE if primary else Color("41423d")))
	button.add_theme_stylebox_override("disabled", _box(Color("10191f"), Color("292f30")))
	button.add_theme_stylebox_override("focus", _box(Color(GOLD, 0.06), GOLD))
	for state in ["hover", "pressed"]:
		button.add_theme_stylebox_override(state, _box(Color("413422"), GOLD))


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	return box
