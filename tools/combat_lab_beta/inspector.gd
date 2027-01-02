extends "res://tools/combat_lab_beta/chrome.gd"

signal changed
signal expand(section: String, mode: int)
const Settings := preload("res://tools/combat_lab_beta/action_settings.gd")
const Rows := preload("res://tools/combat_lab_beta/setting_rows.gd")
const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const A := Preview.Action
const Tune := Preview.Tuning
var preview: Preview
var scroll := ScrollContainer.new()
var rows := Control.new()
var folded := {"Cancellation": true, "Movement": true}
var groups := {}
var y := 0
var title: Label


func _ready() -> void:
	title = label(self, Rect2(14, 4, 275, 40), "", 19)
	put(self, scroll, Rect2(0, 46, 300, 333))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	rows.custom_minimum_size.x = 280


func _section(caption: String) -> bool:
	var closed: bool = folded.get(caption, caption not in ["Animation", "Dodge", "Parry", "Bash style"])
	var open := button(rows, Rect2(139, y, 62, 30), "Expand", expand.emit.bind(caption, 1))
	var full := button(rows, Rect2(204, y, 78, 30), "Full screen", expand.emit.bind(caption, 2))
	for item in [open, full]:
		item.add_theme_font_size_override("font_size", 12)
		tint(item, true)
	var header := button(rows, Rect2(10, y, 126, 30), (" +  " if closed else " −  ") + caption,
		func():
			folded[caption] = not closed
			rebuild())
	header.add_theme_font_size_override("font_size", 12)
	header.clip_text = true
	header.size.x = 126
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	y += 34
	return not closed


func _field(caption: String, value: float, limits: Vector2, unit: String, edit: Callable,
		stock := -1, help := "") -> void:
	var title := label(rows, Rect2(13, y, 97 if stock >= 0 else 158, 30), caption, 13 if stock >= 0 else 14)
	title.tooltip_text = help
	title.mouse_filter = MOUSE_FILTER_STOP
	var field := SpinBox.new()
	field.min_value = limits.x
	field.max_value = limits.y
	field.step = 0.05 if unit == "m" else 1.0
	field.value = value
	field.suffix = unit
	field.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	field.get_line_edit().add_theme_font_size_override("font_size", 14)
	field.get_line_edit().add_theme_stylebox_override("normal", style(Color("0a141f"), 4, 5))
	field.get_line_edit().add_theme_color_override("font_color", MINT)
	field.get_line_edit().select_all_on_focus = true
	if stock >= 0:
		put(rows, field, Rect2(109, y, 84, 30))
		field.get_line_edit().add_theme_font_size_override("font_size", 12)
		field.get_line_edit().tooltip_text = help
		var reset := reset_button(rows, Rect2(194, y, 89, 30), field, stock)
		reset.add_theme_font_size_override("font_size", 11)
	else:
		put(rows, field, Rect2(173, y, 107, 30))
	field.value_changed.connect(func(number):
		edit.call(number)
		changed.emit())
	y += 34


func rebuild(reset_scroll := false) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if reset_scroll:
		scroll.scroll_vertical = 0
	y = 0
	groups.clear()
	var a := preview.selected
	var p := preview.profile
	var tune := preview.tuning
	title.text = preview.edit_title if preview.edit_title else Preview.action_title(a)
	title.tooltip_text = preview.edit_scope
	if a in Preview.SOURCES:
		if _section("Cancellation"):
			var source: String = Preview.SOURCES[a]
			for target in preview.cancel_targets():
				var allowed := Tune.Rules.key(source, target, "allow")
				var check := CheckBox.new()
				check.text = Preview.cancel_title(target)
				check.disabled = not preview.cancel_available(target)
				if check.disabled:
					check.text += "  ·  Off in rules"
				check.button_pressed = not check.disabled and bool(tune.values[allowed])
				put(rows, check, Rect2(13, y, 257, 30))
				y += 32
				check.toggled.connect(func(on):
					tune.values[allowed] = int(on)
					rebuild()
					changed.emit())
				if not check.button_pressed:
					continue
				for part in ["prep", "wind"]:
					var key := Tune.Rules.key(source, target, part)
					_field("Preparation" if part == "prep" else "Windup",
						tune.values[key], Vector2(0, 100), "%", func(n): tune.values[key] = roundi(n),
						preview.cancel_defaults[key], "Increase this to give yourself more time to switch to %s. At 0%%, you can’t switch during this phase." % check.text)
	if p >= 0:
		if _section("Animation"):
			var names := preview.phase_names()
			var times: Array = tune.profiles[p]
			for i in 6:
				_field(names[i], times[i], Vector2(40, 1000), "ms", func(n): times[i] = roundi(n),
					preview.phase_defaults()[i], "Set 40–1000 ms. More time slows this phase. Full screen shows its effect.")
			if a == A.HEAVY:
				_field(Settings.info("hold")[0], tune.values.hold, Tune.BOUNDS.hold, "ms",
					func(n): Settings.write(preview, "hold", n), Tune.BASE.hold, Settings.info("hold")[2])
	for section in Settings.sections(preview):
		if section in ["Animation", "Cancellation"] or not _section(section):
			continue
		var group := Rows.new()
		groups[section] = group
		put(rows, group, Rect2(10, y, 271, 0))
		group.populate(preview, section, true)
		group.changed.connect(changed.emit)
		group.rebuild_requested.connect(func(): rebuild.call_deferred())
		y += int(group.size.y) + 6
	rows.custom_minimum_size.y = y + 8


func refresh() -> void:
	for group in groups.values():
		group.refresh()
