extends "res://tools/combat_lab_beta/chrome.gd"

signal changed
signal expand(cancellation: bool, mode: int)
const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const A := Preview.Action
const Tune := Preview.Tuning
var preview: Preview
var scroll := ScrollContainer.new()
var rows := Control.new()
var folded := {"Cancellation": true, "Movement": true}
var y := 0
var title: Label


func _ready() -> void:
	title = label(self, Rect2(14, 4, 275, 40), "", 19)
	put(self, scroll, Rect2(0, 46, 300, 333))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	rows.custom_minimum_size.x = 280


func _section(caption: String) -> bool:
	var closed: bool = folded.get(caption, false)
	var detailed := caption == "Cancellation" or (caption == "Animation" and preview.profile >= 0)
	if detailed:
		var cancel := caption == "Cancellation"
		var open := button(rows, Rect2(139, y, 62, 30), "Expand", expand.emit.bind(cancel, 1))
		var full := button(rows, Rect2(204, y, 78, 30), "Full screen", expand.emit.bind(cancel, 2))
		for item in [open, full]:
			item.add_theme_font_size_override("font_size", 12)
			tint(item, true)
	var header := button(rows, Rect2(10, y, 126 if detailed else 270, 30), (" +   " if closed else " −   ") + caption,
		func():
			folded[caption] = not closed
			rebuild())
	if detailed:
		header.add_theme_font_size_override("font_size", 13)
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


func _setting(key: String, caption: String, unit := "ms") -> void:
	var v := preview.tuning.values
	var bounds: Vector2 = Tune.BOUNDS[key]
	var hints := {"hold": "Increase the time spent pulling back during the heavy windup.",
		"miss": "Add time to the heavy return to guard only when the swing misses."}
	if key == "kick_window":
		bounds.y = v.parry_success
	if key == "parry_success":
		bounds.x = v.kick_window
	_field(caption, v[key], bounds, unit, func(value):
		v[key] = value if unit in ["ms", "m"] else roundi(value)
		if key in ["parry_success", "kick_window"]:
			rebuild.call_deferred(), int(Tune.BASE[key]) if hints.has(key) else -1, hints.get(key, ""))


func _limits(hit: bool) -> void:
	var p := preview.profile
	var pair: Vector2
	if hit:
		pair = preview.cuts.get(preview.selected, Vector2(0, 100))
	else:
		var tune := preview.tuning
		var clock := Tune.Timing.new(tune.profiles[p])
		pair = tune.windows.get(p, Vector2(tune.bounds(p, clock)) / tune.end_tick(p, clock)) * 100
	for edge in 2:
		var limits := Vector2(0, floorf(pair.y - 1)) if edge == 0 else Vector2(ceilf(pair.x + 1), 100)
		_field("Open" if edge == 0 else "Close", pair[edge], limits, "%", func(value):
			var result := pair
			result[edge] = value
			if hit:
				preview.cuts[preview.selected] = result
			else:
				preview.tuning.windows[p] = result / 100
			rebuild.call_deferred())


func _variant(key: String, choices: Array, times: Callable) -> void:
	var tune := preview.tuning
	options(rows, Rect2(14, y, 264, 31), choices, tune.values[key], func(i):
		tune.profiles[preview.profile] = times.call(i)
		tune.values[key] = i
		rebuild()
		changed.emit())
	y += 36


func rebuild(reset_scroll := false) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if reset_scroll:
		scroll.scroll_vertical = 0
	y = 0
	var a := preview.selected
	var p := preview.profile
	var tune := preview.tuning
	title.text = "Underhand" if a == A.DRAW else Preview.NAMES[a]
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
			match a:
				A.HEAVY:
					_variant("heavy_style", ["Original diagonal", "Explosive diagonal", "Extended follow-through"], tune.heavy_times_for)
				A.LIGHT:
					_variant("cut_style", ["Original light", "Weighted light", "Explosive light"], tune.light_times_for)
				A.DRAW:
					_variant("rise_style", ["Original underhand", "Two-step", "Grounded long step", "Weighted long step"], tune.rise_times_for)
			var names := preview.phase_names()
			var times: Array = tune.profiles[p]
			for i in 6:
				_field(names[i], times[i], Vector2(40, 1000), "ms", func(n): times[i] = roundi(n),
					preview.phase_defaults()[i], "Set 40–1000 ms. More time slows this phase. Full screen shows its effect.")
			if a == A.HEAVY:
				_setting("hold", "Pull hold")
				_setting("miss", "Extra on miss")
		if _section("Hit window  /  blade arc"):
			_limits(true)
		if p != 2 and _section("Combo window"):
			if a == A.LIGHT:
				options(rows, Rect2(14, y, 264, 31), ["After hit or miss", "Early input"], int(tune.values.early),
					func(i):
						tune.values.early = i
						rebuild()
						changed.emit())
				y += 36
			if a == A.LIGHT and not tune.values.early:
				_setting("hit_ms", "After hit")
				_setting("miss_ms", "After miss")
			else:
				label(rows, Rect2(17, y, 260, 24), "Percent of time before handoff", 13, DIM)
				y += 26
				_limits(false)
	if a in [A.PARRY, A.KICK] and _section("Parry  /  60 Hz"):
		_setting("parry_start", "Startup", "f")
		_setting("parry_active", "Active", "f")
		_setting("parry_success", "Success recovery", "f")
		_setting("parry_fail", "Miss recovery", "f")
		_setting("kick_window", "Counter window", "f")
	if a == A.DODGE and _section("Dodge  /  60 Hz"):
		_setting("dodge_start", "Startup", "f")
		_setting("dodge_active", "Invulnerable", "f")
		_setting("dodge_land", "Landing", "f")
		_setting("dodge_distance", "Distance", "m")
	if a == A.BASH and _section("Animation"):
		options(rows, Rect2(14, y, 264, 31), ["Hop back", "Stepping bash"], tune.values.bash_style,
			func(i):
				tune.values.bash_style = i
				changed.emit())
		y += 38
	if a in Preview.SOURCES or a == A.KICK:
		if _section("Recovery"):
			_setting("buffer_ms", "Buffer · shared")
			var move := {A.HEAVY: A.RETURN, A.DRAW: A.RISE}.get(a, a) as int
			_setting(Preview.MOVE_KEYS[move], "Move early")
	if a in [A.LIGHT, A.HEAVY] and _section("Movement"):
		_setting("step", "Step · light & heavy", "m")
	if _section("Preview setup"):
		_setting("range", "Dummy distance", "m")
		_setting("height", "Dummy height", "%")
		_setting("width", "Dummy width", "%")
	rows.custom_minimum_size.y = y + 8
