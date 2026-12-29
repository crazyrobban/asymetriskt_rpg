extends "res://tools/combat_lab_beta/chrome.gd"
## Expanded and full-size controls edit the same draft as the compact inspector.
signal changed
signal save_requested
signal cancel_requested
signal resize_requested(mode: int)
signal seek_requested(frame: int)

const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const Settings := preload("res://tools/combat_lab_beta/action_settings.gd")
const Rows := preload("res://tools/combat_lab_beta/setting_rows.gd")
const Track := preload("res://tools/combat_lab_beta/timeline.gd")
const Rules := Preview.Tuning.Rules
const HELP := ["Set up the stance before pulling back.", "Draw the weapon back to build momentum.",
	"Start driving the blade toward the target.", "Carry the blade through the target.",
	"Let the swing continue past contact.", "Settle back into guard."]


var preview: Preview
var baseline: Dictionary
var full := false
var section := "Animation"
var cancellation: bool:
	get: return section == "Cancellation"
var group: Rows
var focus_key := ""
var section_picker: OptionButton
var live_value: Label
var fields := []
var chart: Control
var summary: Label
var status: Label
var save_button: Button
var cancel_button: Button
var enabled := {}
var layouts := []
var selected_field := 0
var guide_labels := []
var guide_title: Label
var quick_help: Label


func build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	group = null
	live_value = null
	fields.clear()
	guide_labels.clear()
	quick_help = null
	enabled.clear()
	var w := size.x
	var h := size.y
	surface(Rect2(0, 0, w, h))
	var title: String = preview.edit_title if preview.edit_title else Preview.action_title(preview.selected)
	if full and preview.edit_scope: title += "   /   " + preview.edit_scope
	var top := 14 if full else 6
	var left := 32 if full else 14
	label(self, Rect2(left, top, w - 547, 34), title, 19 if full else 16)
	var x := w - 529
	var sections := Settings.sections(preview)
	section_picker = options(self, Rect2(x, top, 210, 34), sections, sections.find(section),
		func(index): _switch(sections[index]))
	tint(section_picker, true)
	section_picker.tooltip_text = "Choose another section without losing your edits."
	layouts.clear()
	for i in 3:
		var item := button(self, Rect2(x + 230 + i * 96, top, 92, 34),
			["Compact", "Expanded", "Full screen"][i], resize_requested.emit.bind(i))
		item.add_theme_font_size_override("font_size", 13)
		tint(item, i == (2 if full else 1))
		layouts.append(item)
	if full:
		surface(Rect2(0, 61, w, 1), RAISED)
		label(self, Rect2(left, 73, 430, 37), {"Cancellation": "Interrupt this attack", "Animation": "Animation phases"}.get(section, section), 24)
		chart = Control.new()
		put(self, chart, Rect2(left, 110, w - 2 * left, 167 if cancellation else 112))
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
	if full:
		_guide_panel()
	if cancellation:
		_cancels()
	elif section == "Animation":
		_animation()
	else:
		_settings()
	surface(Rect2(0, h - 54, w, 54), Color("0d1823"))
	button(self, Rect2(left, h - 44, 142, 34), "Reset section", _reset_section).tooltip_text = "Restore all controls in this section. Use a row’s Reset button to change only that value."
	status = label(self, Rect2(left + 157, h - 44, w - left - 425, 34), "", 14, GOLD)
	cancel_button = button(self, Rect2(w - 258, h - 44, 95, 34), "Cancel", cancel_requested.emit)
	save_button = button(self, Rect2(w - 155, h - 44, 138, 34), "Save changes", save_requested.emit)
	tint(save_button, true)
	refresh()


func _switch(next: String) -> void:
	get_viewport().gui_release_focus()
	selected_field = 0
	focus_key = ""
	section = next
	var previous := status.text
	build()
	status.text = previous


func _settings() -> void:
	var left := 32 if full else 14
	var tip_text: String = Settings.TIPS[section]
	if section == "Combo window" and preview.profile == 0 and not preview.tuning.values.early:
		tip_text = "The green bar starts when the axe hits or misses. Choose Early input to press before you know the result."
	var tip := label(self, Rect2(left, 226 if full else 70, size.x - 2 * left, 42), tip_text, 15 if full else 13, DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	group = Rows.new()
	group.baseline = baseline
	put(self, group, Rect2(left, 274 if full else 114, size.x - 2 * left, 0))
	group.populate(preview, section, false, full)
	group.changed.connect(changed.emit)
	group.focused.connect(_show_setting)
	group.rebuild_requested.connect(func(): _switch.call_deferred(section))
	if not group.controls.has(focus_key):
		focus_key = group.controls.keys()[0]
	if not full:
		quick_help = label(self, Rect2(left, 318, size.x - 2 * left, 55), "", 13, DIM)
		quick_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if group.controls.size() <= 3:
		var y := 433 if full else 247
		surface(Rect2(left, y, size.x - 2 * left, 63), Color("0b1621"))
		live_value = label(self, Rect2(left + 15, y, size.x - 2 * left - 30, 63), "", 16 if full else 14, MINT)
		live_value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _show_setting(key: String) -> void:
	if not group or not group.controls.has(key):
		return
	focus_key = key
	var entry := Settings.info(key)
	var detail: String = entry[1]
	var stock := Settings.formatted(key, Settings.value(preview, key, true))
	var example := Settings.example(preview, key)
	if key in Settings.CHOICES:
		detail = "Open the list and choose a value. Reset restores %s." % stock
	else:
		var bounds := Settings.limits(preview, key)
		var unit := Settings.unit(key)
		var range_text := "%.2f–%.2f m" % [bounds.x, bounds.y] if unit == "m" else "%d–%d %s" % [int(bounds.x), int(bounds.y), unit]
		detail = "Drag the slider or type a value from %s. Reset restores %s." % [range_text, stock]
		if unit == "f":
			detail = detail.replace(" f.", " frames.")
	if full:
		guide_title.text = "%s    ·    Default %s" % [entry[0], stock]
		guide_labels[0].text = detail
		guide_labels[1].text = entry[2]
		guide_labels[2].text = example
	else:
		quick_help.text = entry[0] + "   ·   " + example
	if live_value:
		var trials := {
			"Hit window": "Try moving the start past the white contact dot. Does the swing still hit?",
			"Combo window": "Try a narrower window. Watch how much less time you have to press the next attack.",
			"Recovery": "Set the input buffer to 0 ms, then 200 ms. Watch the blue bar grow at the end of the move.",
			"Movement": "Place the dummy just out of reach, then add a small step. Watch for the white contact dot.",
			"Swing style": "Choose Expanded and slow playback to 0.5×. Compare the same swing with a different style.",
			"Bash style": "Choose Expanded and compare where the character lands after a hit with each style."
		}
		live_value.text = "Try this    ·    " + trials.get(section, "")


func _animation() -> void:
	var y := 253 if full else 97
	var heavy := preview.selected == Preview.Action.HEAVY
	var left := 32 if full else 14
	var times: Array = preview.tuning.profiles[preview.profile]
	label(self, Rect2(left, y - 25, 155, 22), "PHASE", 12, DIM)
	label(self, Rect2(size.x - 362, y - 25, 100, 22), "SET TIME", 12, DIM)
	label(self, Rect2(size.x - 253, y - 25, 115, 22), "IN PREVIEW", 12, DIM)
	label(self, Rect2(size.x - 128, y - 25, 110, 22), "DEFAULT", 12, DIM)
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
		fields.back().hint = hint
		y += (37 if full else 34) if heavy else (43 if full else 38)
	if heavy:
		var bounds: Vector2 = Preview.Tuning.BOUNDS.hold
		label(self, Rect2(left + 13, y, 147, 34), "Pull hold", 14, GOLD)
		if full:
			label(self, Rect2(198, y, 340, 34), "Pause while pulling the axe back.", 14, DIM)
		_row(y, "hold", preview.tuning.values.hold, bounds.x, bounds.y, "ms", GOLD,
			func(n): Settings.write(preview, "hold", n))
		y += 34
	if not full:
		quick_help = label(self, Rect2(left, y + 4, size.x - 2 * left, 43), "", 13, DIM)
		quick_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _cancels() -> void:
	var left := 32 if full else 14
	var y := 308 if full else 98
	var source: String = Preview.SOURCES[preview.selected]
	var v := preview.tuning.values
	var first := 216 if full else 153
	var width := (size.x - first - left) / 2.0
	label(self, Rect2(left, y - 28, first - left, 24), "SWITCH TO", 13, DIM)
	for i in 2:
		label(self, Rect2(first + i * width, y - 28, width, 24),
			"PREPARATION" if i == 0 else "WINDUP", 13, DIM)
	if full:
		for i in 2:
			label(self, Rect2(first + (i + 1) * width - 122, y - 28, 110, 24), "DEFAULT", 12, DIM)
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
				var time_width := 120 if full else 0
				row.slider.position.x = x
				row.slider.size.x = width - number_width - time_width - (155 if full else 38)
				row.field.position.x = x + row.slider.size.x + 12
				row.field.size.x = number_width
				if full:
					row.measured.position.x = row.field.position.x + number_width + 7
					row.measured.size.x = time_width
					row.reset.position = Vector2(x + width - 126, y)
				else:
					row.measured.position = Vector2(x + 115, y + 31)
					row.measured.size = Vector2(width - 120, 23)
					row.reset.position = Vector2(x, y + 30)
					for state in ["normal", "hover", "pressed"]:
						var color_key := RAISED if state == "normal" else ACTIVE
						row.reset.add_theme_stylebox_override(state, style(color_key, 4, 2))
					row.reset.size.y = 23
		y += 41 if full else 55
	if not full:
		quick_help = label(self, Rect2(left, y + 2, size.x - 2 * left, 48), "", 13, DIM)
		quick_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _row(y: int, id, value: int, low: int, high: int, unit: String, color: Color, edit: Callable) -> void:
	var x := 553 if full else 171
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.value = value
	slider.add_theme_stylebox_override("slider", style(Color("304356"), 3, 3))
	slider.add_theme_stylebox_override("grabber_area", style(color.darkened(0.15), 3, 3))
	slider.add_theme_stylebox_override("grabber_area_highlight", style(color, 3, 3))
	put(self, slider, Rect2(x, y + 3, size.x - x - 385, 29))
	var field := SpinBox.new()
	field.min_value = low
	field.max_value = high
	field.value = value
	field.suffix = unit
	field.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	field.get_line_edit().select_all_on_focus = true
	field.get_line_edit().add_theme_font_size_override("font_size", 14)
	field.get_line_edit().add_theme_stylebox_override("normal", style(Color("091520")))
	put(self, field, Rect2(size.x - 365, y, 99, 34))
	field.share(slider)
	var measured := label(self, Rect2(size.x - 255, y, 122, 34), "", 13, color)
	var stock: int
	if cancellation:
		stock = preview.cancel_defaults[id]
	elif id is String:
		stock = Preview.Tuning.BASE[id]
	else:
		stock = preview.phase_defaults()[id]
	var reset := reset_button(self, Rect2(size.x - 132, y, 106, 31), field, stock)
	var index := fields.size()
	fields.append({"id": id, "field": field, "slider": slider, "measured": measured,
		"default": stock, "reset": reset, "count": 0})
	for control in [slider, field, field.get_line_edit(), reset]:
		control.mouse_entered.connect(_explain.bind(index))
		control.focus_entered.connect(_explain.bind(index))
	field.value_changed.connect(func(number):
		selected_field = index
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
			row.reset.disabled = not on
			var track: Array = preview.tracks[Preview.cancel_track(target)]
			for tick in track.size():
				if track[tick] and preview.cancel_parts[tick] == row.part:
					count += 1
			saved = baseline.settings[row.id]
			row.field.set_value_no_signal(t.values[row.id])
		elif row.id is String:
			saved = baseline.settings[row.id]
			row.field.set_value_no_signal(t.values[row.id])
			count = Preview.Tuning.frames(t.values[row.id])
		else:
			count = preview.phases.count(preview.phase_names()[i])
			saved = baseline.profiles[preview.profile][i]
			row.field.set_value_no_signal(t.profiles[preview.profile][i])
		row.field.get_line_edit().add_theme_color_override("font_color", GOLD if saved != row.field.value else INK)
		row.count = count
		row.measured.text = "%d ms" % roundi(count / 0.06)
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
	if group:
		group.refresh()
		_show_setting(focus_key)
	if not fields.is_empty():
		_explain(clampi(selected_field, 0, fields.size() - 1))
	if chart:
		chart.queue_redraw()


func _reset_section() -> void:
	var tune := preview.tuning
	if group:
		Settings.reset(preview, section)
		focus_key = ""
	elif cancellation:
		var defaults := preview.cancel_defaults
		for target in preview.cancel_targets():
			for field in ["prep", "wind", "allow"]:
				var id := Rules.key(Preview.SOURCES[preview.selected], target, field)
				tune.values[id] = defaults[id]
	else:
		var p := preview.profile
		tune.profiles[p] = preview.phase_defaults().duplicate()
		if preview.selected == Preview.Action.HEAVY:
			Settings.write(preview, "hold", Preview.Tuning.BASE.hold)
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
	var names := preview.cancel_actions.keys() if cancellation else Settings.tracks(preview, section)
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
		var y := 64 + row * 20
		var color := Color(Track.COLORS[names[row]])
		chart.draw_string(font, Vector2(14, y + 13), names[row], 0, -1, 14, color)
		var samples: Array = preview.tracks[names[row]]
		for tick in n:
			if samples[tick]:
				chart.draw_rect(Rect2(157 + tick * scale_x, y, scale_x + 0.2, 15), color)
	if preview.contact >= 0 and names.has("Hit"):
		chart.draw_circle(Vector2(157 + preview.contact * scale_x, 71 + names.find("Hit") * 20), 4, Color.WHITE)
	var pointer := 157 + preview.cursor * scale_x
	chart.draw_line(Vector2(pointer, 6), Vector2(pointer, chart.size.y - 7), Color.WHITE, 2)


func _guide_panel() -> void:
	surface(Rect2(24, 519, 1232, 137), Color("182b3a"))
	guide_title = label(self, Rect2(40, 522, 1140, 29), "", 16, MINT)
	for i in 3:
		var x := 40 + i * 405
		label(self, Rect2(x, 553, 382, 18), ["HOW TO ADJUST", "WHAT CHANGES", "IN THIS PREVIEW"][i], 12, DIM)
		var text := label(self, Rect2(x, 575, 385, 79), "", 14)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		guide_labels.append(text)


func _explain(index: int) -> void:
	if index >= fields.size():
		return
	selected_field = index
	var row: Dictionary = fields[index]
	var number := roundi(row.field.value)
	var ms := roundi(row.count / 0.06)
	var title: String
	var instruction: String
	var effect: String
	var example: String
	if cancellation:
		var target := Preview.cancel_title(row.target)
		var setup: bool = row.part == "prep"
		var phase := "preparation" if setup else "windup"
		title = "%s during %s" % [target, phase]
		var motion := "getting into position" if setup else "pulling the weapon back"
		if preview.selected == Preview.Action.BASH:
			motion = "setting up the shove" if setup else "driving into the plant"
		elif preview.selected == Preview.Action.DRAW:
			motion = "drawing the axe and stepping back" if setup else "driving through the hips"
		var action_text: String = {
			"parry": "start a parry", "dodge": "dodge", "light": "switch to a light attack",
			"bash": "switch to a shaft bash", "heavy": "switch to a heavy attack"
		}[row.target]
		instruction = "Drag or type 0–100%% to set how much time you have to %s while %s." % [action_text, motion]
		effect = "Increase this value so you can react later and still %s. Lower it and you’ll need to decide sooner." % action_text
		if row.target == "parry":
			effect = "Increase this value so you can react later and still parry. You can still press parry as early as before."
		if not enabled[row.target].button_pressed:
			example = "%s is off. Check its box to use these percentages for both phases." % target
		elif not row.count:
			example = "At %d%%, you can’t %s during %s. Try 100%% to allow it whenever the combat rules permit." % [number, action_text, phase]
		else:
			example = "At %d%%, you have %d ms (%d frames) during %s to %s." % [number, ms, row.count, phase, action_text]
			if not setup and row.target == "parry" and preview.tuning.values.parry_delay > 0:
				example += " A late parry takes longer to become active."
	elif row.id is String:
		title = Settings.info("hold")[0]
		instruction = "Drag or type 0–400 ms to add a pause during the pull back."
		effect = Settings.info("hold")[2]
		example = Settings.example(preview, "hold")
	else:
		title = preview.phase_names()[index]
		instruction = "Drag or type 40–1000 ms to set how long this movement takes. " + row.hint
		effect = [
			"Less time starts the attack sooner. More time makes the opening movement easier to read.",
			"A longer windup gives the opponent more warning. Shorten it to bring the swing forward.",
			"Less time brings the blade up to speed faster. More time softens the transition into the strike.",
			"Less time makes the blade pass through the strike faster. Watch the hit bar to see when contact is possible.",
			"More time lets the swing travel past the target more slowly. Less time brings the return forward.",
			"A longer recovery keeps you committed for longer. A shorter one lets you act again sooner."
		][index]
		example = "You set %d ms. This phase takes %d ms (%d frames) in the preview. Weapon speed, handling, pauses and reactions can change this time." % [number, ms, row.count]
	if full:
		guide_title.text = title + "    ·    Default " + str(row.default) + " " + row.field.suffix
		for i in 3:
			guide_labels[i].text = [instruction, effect, example][i]
	else:
		if not cancellation and row.id is int:
			example = "Set %d ms   ·   Preview %d ms (%d frames)" % [number, ms, row.count]
		quick_help.text = title + "   ·   " + example
	row.slider.tooltip_text = instruction + "\n" + effect
