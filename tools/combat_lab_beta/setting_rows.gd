extends "res://tools/combat_lab_beta/chrome.gd"

signal changed
signal focused(key: String)
signal rebuild_requested

const Settings := preload("res://tools/combat_lab_beta/action_settings.gd")
const Preview := preload("res://tools/combat_lab_beta/preview.gd")
var rig: Preview
var section: String
var controls := {}
var compact := false
var full := false
var syncing := false
var baseline := {}


func populate(stage: Preview, category: String, small: bool, large := false, custom_keys := []) -> void:
	rig = stage
	section = category
	compact = small
	full = large
	var y := 0
	var keys := Settings.keys(rig, section) if custom_keys.is_empty() else custom_keys
	for key in keys:
		var info := Settings.info(key)
		var choice: bool = key in Settings.CHOICES
		var title := label(self, Rect2(3, y, 97 if compact else 151, 34), info[0], 12 if compact else 14)
		title.mouse_filter = MOUSE_FILTER_STOP
		title.tooltip_text = info[1] + "\n" + info[2]
		title.mouse_entered.connect(focused.emit.bind(key))
		if full:
			var note := label(self, Rect2(150, y - 3, 312, 44), info[1], 13, DIM)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var stock := Settings.value(rig, key, true)
		var text := Settings.formatted(key, stock)
		var reset_width := 88 if compact else (233 if choice else 125)
		var right := size.x - reset_width
		var reset := button(self, Rect2(right, y + 1, reset_width, 31), "Reset " + text, _reset.bind(key))
		reset.add_theme_font_size_override("font_size", 11 if compact else 13)
		reset.size.x = (size.x - 3) if compact and choice else reset_width
		reset.tooltip_text = "Restore only this setting to " + text + "."
		reset.mouse_entered.connect(focused.emit.bind(key))
		var x := 480 if full else (100 if compact else 155)
		var entry := {"reset": reset, "title": title, "stock": stock}
		controls[key] = entry
		if choice:
			var current := Settings.choice_index(key, Settings.value(rig, key))
			if compact:
				reset.position = Vector2(3, y + 34)
				reset.size.x = size.x - 3
				right = size.x
			var selector := options(self, Rect2(x, y, right - x - 5, 33), Settings.CHOICES[key], current,
				_choose.bind(key))
			selector.mouse_entered.connect(focused.emit.bind(key))
			selector.tooltip_text = title.tooltip_text
			selector.add_theme_font_size_override("font_size", 11 if compact else 14)
			selector.size.x = right - x - 5
			entry.selector = selector
		else:
			var field := SpinBox.new()
			field.step = Settings.increment(key)
			field.suffix = Settings.unit(key)
			field.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var line := field.get_line_edit()
			line.add_theme_font_size_override("font_size", 12 if compact else 14)
			line.add_theme_stylebox_override("normal", style(Color("091520"), 4, 4))
			line.select_all_on_focus = true
			line.tooltip_text = title.tooltip_text
			var width := 82 if compact else 107
			put(self, field, Rect2(right - width - 5, y, width, 33))
			entry.field = field
			for control in [line, field]:
				control.mouse_entered.connect(focused.emit.bind(key))
				control.focus_entered.connect(focused.emit.bind(key))
			if not compact:
				var slider := HSlider.new()
				slider.add_theme_stylebox_override("slider", style(Color("304356"), 3, 3))
				slider.add_theme_stylebox_override("grabber_area", style(MINT.darkened(0.15), 3, 3))
				slider.add_theme_stylebox_override("grabber_area_highlight", style(MINT, 3, 3))
				put(self, slider, Rect2(x, y + 3, field.position.x - x - 12, 29))
				field.share(slider)
				slider.tooltip_text = title.tooltip_text
				slider.mouse_entered.connect(focused.emit.bind(key))
				slider.focus_entered.connect(focused.emit.bind(key))
				entry.slider = slider
			field.value_changed.connect(_edit.bind(key))
		y += (68 if choice else 35) if compact else (46 if full else 40)
	size.y = y
	refresh()


func refresh() -> void:
	syncing = true
	for key in controls:
		var row: Dictionary = controls[key]
		var n := Settings.value(rig, key)
		if row.has("selector"):
			row.selector.select(Settings.choice_index(key, n))
			continue
		var bounds := Settings.limits(rig, key)
		row.field.min_value = bounds.x
		row.field.max_value = bounds.y
		row.field.value = n
		var stock := Settings.value(rig, key, true)
		row.stock = stock
		var text := Settings.formatted(key, stock)
		row.reset.text = "Reset " + text
		row.reset.disabled = stock < bounds.x or stock > bounds.y
		row.reset.tooltip_text = "Restore only this setting to " + text + "."
		if row.reset.disabled:
			row.reset.tooltip_text = "Reset the other end first so the window stays open." if Settings.is_edge(key) else "Increase success recovery before resetting the counter time."
		var changed_value := not baseline.is_empty() and not Settings.is_edge(key) and not is_equal_approx(n, baseline.settings[key])
		row.field.get_line_edit().add_theme_color_override("font_color", GOLD if changed_value else MINT)
	syncing = false


func _edit(n: float, key: String) -> void:
	if syncing:
		return
	Settings.write(rig, key, n)
	refresh()
	focused.emit(key)
	changed.emit()
	if key == "early":
		rebuild_requested.emit()


func _choose(index: int, key: String) -> void:
	_edit(Settings.SPEEDS[index] if key == "speed" else float(index), key)


func _reset(key: String) -> void:
	get_viewport().gui_release_focus()
	_edit(Settings.value(rig, key, true), key)
