extends "res://tools/combat_lab_beta/chrome.gd"
## Expanded and full-size controls edit the same draft as the compact inspector.
signal changed
signal save_requested
signal cancel_requested
signal resize_requested(mode: int)
signal seek_requested(frame: int)

const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const Track := preload("res://tools/combat_lab_beta/timeline.gd")
const Rules := Preview.Tuning.Rules
const HELP := ["Set up the stance before pulling back.", "Draw the weapon back to build momentum.",
	"Start driving the blade toward the target.", "Carry the blade through the target.",
	"Let the swing continue past contact.", "Settle back into guard."]


var preview: Preview
var baseline: Dictionary
var full := false
var cancellation := false
var fields := []
var chart: Control
var summary: Label
var status: Label
var save_button: Button
var cancel_button: Button
var enabled := {}
var layouts := []


func build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	fields.clear()
	enabled.clear()
	var w := size.x
	var h := size.y
	surface(Rect2(0, 0, w, h))
	var title: String = "Underhand" if preview.selected == Preview.Action.DRAW else Preview.NAMES[preview.selected]
	var top := 14 if full else 6
	var left := 32 if full else 14
	label(self, Rect2(left, top, w - 547, 34), title, 19 if full else 16)
	var x := w - 529
	var animation := button(self, Rect2(x, top, 98, 34), "Animation", _switch.bind(false))
	animation.disabled = preview.profile < 0
	tint(animation, not cancellation)
	tint(button(self, Rect2(x + 103, top, 112, 34), "Cancellation", _switch.bind(true)), cancellation)
	layouts.clear()
	for i in 3:
		var item := button(self, Rect2(x + 230 + i * 96, top, 92, 34),
			["Compact", "Expanded", "Full screen"][i], resize_requested.emit.bind(i))
		item.add_theme_font_size_override("font_size", 13)
		tint(item, i == (2 if full else 1))
		layouts.append(item)
	if full:
		surface(Rect2(0, 61, w, 1), RAISED)
		label(self, Rect2(left, 73, 430, 37), "Interrupt this attack" if cancellation else "Animation phases", 24)
		chart = Control.new()
		put(self, chart, Rect2(left, 121, w - 2 * left, 199 if cancellation else 137))
		chart.draw.connect(_draw_chart)
		chart.gui_input.connect(_chart_input)
		chart.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		chart.tooltip_text = "Click to inspect that frame, then choose Expanded to see the pose."
	else:
		chart = null
	summary = label(self, Rect2(470 if full else left, 77 if full else 43,
		w - 502 if full else w - 28, 29), "", 15 if full else 13, MINT)
	if full:
		summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if cancellation:
		_cancels()
	else:
		_animation()
	surface(Rect2(0, h - 54, w, 54), Color("0d1823"))
	button(self, Rect2(left, h - 44, 142, 34), "Reset section", _reset_section)
	status = label(self, Rect2(left + 157, h - 44, w - left - 425, 34), "", 14, GOLD)
	cancel_button = button(self, Rect2(w - 258, h - 44, 95, 34), "Cancel", cancel_requested.emit)
	save_button = button(self, Rect2(w - 155, h - 44, 138, 34), "Save changes", save_requested.emit)
	tint(save_button, true)
	refresh()


func _switch(to_cancel: bool) -> void:
	cancellation = to_cancel
	var previous := status.text
	build()
	status.text = previous


func _animation() -> void:
	var y := 297 if full else 97
	var left := 32 if full else 14
	var times: Array = preview.tuning.profiles[preview.profile]
	label(self, Rect2(left, y - 25, 155, 22), "PHASE", 12, DIM)
	label(self, Rect2(size.x - 299, y - 25, 115, 22), "SET TIME", 12, DIM)
	label(self, Rect2(size.x - 165, y - 25, 155, 22), "IN PREVIEW", 12, DIM)
	for i in 6:
		var name_text: String = preview.phase_names()[i]
		var hint: String = HELP[i]
		if preview.profile == 3:
			hint = ["Step back after the draw.", "Drive through the hips.", "Lift the axe into the rising cut.",
				"Swing upward through the target.", "Finish with the axe held high.", HELP[5]][i]
		elif preview.profile == 2 and i in [0, 2]:
			hint = "Carry the axe into position." if i == 0 else "Plant the foot before the chop."
		surface(Rect2(left, y + 3, 5, 28), Color(Track.PHASE_COLORS[i]).lightened(0.25))
		var title := label(self, Rect2(left + 13, y, 147, 34), name_text)
		title.tooltip_text = hint
		title.mouse_filter = MOUSE_FILTER_STOP
		if full:
			label(self, Rect2(198, y, 340, 34), hint, 14, DIM)
		_row(y, i, times[i], 40, 1000, "ms", MINT, func(n): times[i] = n)
		y += 52 if full else 39
	label(self, Rect2(left, y + 2, size.x - 2 * left, 27),
		"Preview time includes holds and reactions, rounded to 60 Hz." if not full else
		"Set time controls the animation. Preview time includes holds and reactions, measured in frames at 60 Hz.", 13, DIM)


func _cancels() -> void:
	var left := 32 if full else 14
	var y := 379 if full else 104
	var source: String = Preview.SOURCES[preview.selected]
	var v := preview.tuning.values
	var first := 263 if full else 160
	var width := (size.x - first - left) / 2.0
	label(self, Rect2(left, y - 28, first - left, 24), "SWITCH TO", 13, DIM)
	for i in 2:
		label(self, Rect2(first + i * width, y - 28, width, 24),
			"PREPARATION" if i == 0 else "WINDUP", 13, DIM)
	if full:
		label(self, Rect2(left, 318, 1210, 27),
			"Preparation is the initial setup. Windup follows it. Each percentage starts at the beginning of that phase.", 15, DIM)
	for target in preview.cancel_targets():
		var color := Color(Track.COLORS[Preview.cancel_track(target)])
		var key := Rules.key(source, target, "allow")
		var check := CheckBox.new()
		check.text = Preview.cancel_title(target)
		check.disabled = not preview.cancel_available(target)
		check.button_pressed = not check.disabled and bool(v[key])
		check.add_theme_color_override("font_color", color)
		check.add_theme_color_override("font_pressed_color", color)
		check.add_theme_font_size_override("font_size", 15)
		put(self, check, Rect2(left, y, first - left - 5, 34))
		enabled[target] = check
		check.toggled.connect(func(on):
			v[key] = int(on)
			changed.emit()
			refresh())
		if check.disabled:
			label(self, Rect2(first, y, width * 2, 34), "Disabled by the current combat rules", 14, DIM)
		else:
			for i in 2:
				var part := "prep" if i == 0 else "wind"
				var id := Rules.key(source, target, part)
				_row(y, id, v[id], 0, 100, "%", color, func(n): v[id] = n)
				var row: Dictionary = fields.back()
				row.target = target
				row.part = part
				var x := first + i * width
				var number_width := 86
				var time_width := 145 if full else 66
				row.slider.position.x = x
				row.slider.size.x = width - number_width - time_width - 38
				row.field.position.x = x + row.slider.size.x + 12
				row.field.size.x = number_width
				row.measured.position.x = row.field.position.x + number_width + 7
				row.measured.size.x = time_width
		y += 48 if full else 44
	var tip := "Preparation sets up the attack. Windup draws the weapon back."
	if preview.selected == Preview.Action.HEAVY:
		tip = "The pull hold slows the windup. Percentages follow the motion, so time may stretch."
	elif preview.selected == Preview.Action.BASH:
		tip = "Preparation sets up the shove. Windup covers the drive to the plant."
	elif preview.selected == Preview.Action.DRAW:
		tip = "Preparation includes the draw. Windup covers the hip drive."
	label(self, Rect2(left, y, size.x - 2 * left, 23), tip, 13, DIM)
	label(self, Rect2(left, y + 22, size.x - 2 * left, 23),
		"0% closes that phase. 100% allows every eligible frame. Each frame lasts about 17 ms.", 13, DIM)


func _row(y: int, id, value: int, low: int, high: int, unit: String, color: Color, edit: Callable) -> void:
	var x := 553 if full else 171
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.value = value
	slider.add_theme_stylebox_override("slider", style(Color("304356"), 3, 3))
	slider.add_theme_stylebox_override("grabber_area", style(color.darkened(0.15), 3, 3))
	slider.add_theme_stylebox_override("grabber_area_highlight", style(color, 3, 3))
	put(self, slider, Rect2(x, y + 3, size.x - x - 325, 29))
	var field := SpinBox.new()
	field.min_value = low
	field.max_value = high
	field.value = value
	field.suffix = unit
	field.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	field.get_line_edit().select_all_on_focus = true
	field.get_line_edit().add_theme_font_size_override("font_size", 14)
	field.get_line_edit().add_theme_stylebox_override("normal", style(Color("091520")))
	put(self, field, Rect2(size.x - 300, y, 108, 34))
	field.share(slider)
	var measured := label(self, Rect2(size.x - 165, y, 160, 34), "", 14, color)
	fields.append({"id": id, "field": field, "slider": slider, "measured": measured})
	field.value_changed.connect(func(number):
		edit.call(roundi(number))
		changed.emit())


func refresh() -> void:
	if not visible or not preview.length or not summary:
		return
	var t := preview.tuning
	for i in fields.size():
		var row: Dictionary = fields[i]
		var count := 0
		var saved: int
		if cancellation:
			var target: String = row.target
			var on: bool = enabled[target].button_pressed
			row.slider.editable = on
			row.field.editable = on
			var track: Array = preview.tracks[Preview.cancel_track(target)]
			for tick in track.size():
				if track[tick] and preview.cancel_parts[tick] == row.part:
					count += 1
			saved = baseline.settings[row.id]
			row.field.set_value_no_signal(t.values[row.id])
		else:
			count = preview.phases.count(preview.phase_names()[i])
			saved = baseline.profiles[preview.profile][i]
			row.field.set_value_no_signal(t.profiles[preview.profile][i])
		row.field.get_line_edit().add_theme_color_override("font_color", GOLD if saved != row.field.value else INK)
		row.measured.text = "%d ms" % roundi(count / 0.06)
		if full or not cancellation:
			row.measured.text += "  ·  %d f" % count
	if cancellation:
		var totals := PackedStringArray()
		for target in enabled:
			if not enabled[target].disabled:
				var ticks: int = preview.tracks[Preview.cancel_track(target)].count(true)
				totals.append("%s  %d ms" % [Preview.cancel_title(target), roundi(ticks / 0.06)])
		summary.text = "    ·    ".join(totals)
	else:
		summary.text = "Preview    %d ms   ·   %d frames" % [roundi(preview.length / 0.06), preview.length]
	if chart:
		chart.queue_redraw()


func _reset_section() -> void:
	var tune := preview.tuning
	if cancellation:
		var defaults := Rules.preset(Rules.Mode.BALANCED)
		for target in preview.cancel_targets():
			for field in ["prep", "wind", "allow"]:
				var id := Rules.key(Preview.SOURCES[preview.selected], target, field)
				tune.values[id] = defaults[id]
	else:
		var p := preview.profile
		tune.profiles[p] = Preview.Tuning.DEFAULTS[p].duplicate()
	build()
	changed.emit()


func _chart_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		seek_requested.emit(roundi((event.position.x - 157) * preview.length / (chart.size.x - 175)))


func _draw_chart() -> void:
	var n := preview.length
	if not n:
		return
	var font := get_theme_default_font()
	var scale_x := (chart.size.x - 175) / n
	chart.draw_rect(Rect2(Vector2.ZERO, chart.size), Color("0b1621"))
	var names := preview.cancel_actions.keys() if cancellation else ["Hit", "Input buffer"]
	var last := 0
	for tick in range(1, n + 1):
		if tick < n and preview.phases[tick] == preview.phases[last]:
			continue
		var x := 157 + last * scale_x
		var width := scale_x * (tick - last)
		var title := preview.phases[last]
		var index := preview.phase_names().find(title)
		chart.draw_rect(Rect2(x, 12, width - 1, 48), Color(Track.PHASE_COLORS[maxi(0, index)]))
		if width > 40:
			var short := title
			if font.get_string_size(title, 0, -1, 14).x > width - 10:
				short = {"Acceleration": "Drive", "Follow-through": "Follow", "Preparation": "Prep"}.get(title, title.left(3))
			chart.draw_string(font, Vector2(x, 32), short, HORIZONTAL_ALIGNMENT_CENTER, width, 14)
			if width > 57:
				chart.draw_string(font, Vector2(x, 51), "%d ms" % roundi((tick - last) / 0.06),
					HORIZONTAL_ALIGNMENT_CENTER, width, 13, INK)
		chart.draw_line(Vector2(x, 60), Vector2(x, chart.size.y - 7), RAISED)
		last = tick
	chart.draw_string(font, Vector2(14, 40), "Animation", 0, -1, 14)
	for row in names.size():
		var y := 70 + row * 25
		var color := Color(Track.COLORS[names[row]])
		chart.draw_string(font, Vector2(14, y + 13), names[row], 0, -1, 14, color)
		var samples: Array = preview.tracks[names[row]]
		for tick in n:
			if samples[tick]:
				chart.draw_rect(Rect2(157 + tick * scale_x, y, scale_x + 0.2, 15), color)
	var pointer := 157 + preview.cursor * scale_x
	chart.draw_line(Vector2(pointer, 6), Vector2(pointer, chart.size.y - 7), Color.WHITE, 2)
