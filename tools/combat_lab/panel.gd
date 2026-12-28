extends CanvasLayer

signal restart
signal toggle
signal step
signal swing
signal heavy
signal swap_grip
signal shaft_bash

const Bash := preload("res://tools/combat_lab/shaft_bash.gd")
const Light := preload("res://tools/combat_lab/light_attack.gd")
const Style := preload("res://tools/combat_lab/loaded_swing.gd").Style
const Underhand := preload("res://tools/combat_lab/underhand.gd")
const Bound := preload("res://tools/combat_lab/bound.gd")
const Timing := preload("res://player/attack_timing.gd")
const Blade := preload("res://player/one_handed_blade.gd")
# The offset version adds a slow pull to the shared six-phase profile.
const DEFAULT_HOLD := 200
const LAB_OVERHEAD := [180, 400, 195, 215, 145, 465]
const LAB_END_GRIP := [180, 400, 195, 215, 210, 620]
const GOLD := Color("efbd79")
const MINT := Color("73e4c9")
const MUTED := Color("abbcc7")
const MOVES := ["A   Left", "D   Right", "W   Overhead", "S   Stab"]

var save_path := "user://greataxe_lab.cfg"
var move := Blade.Move.OVERHEAD
var distance: HSlider
var speed: HSlider
var travel: HSlider
var enemy_height: HSlider
var enemy_width: HSlider
var resistance: HSlider
var _target_panel: Control
var kick: HSlider
var hitstop: HSlider
var stagger: HSlider
var trace: CheckBox
var front: CheckBox
var loop: CheckBox
var offset_swing: CheckBox
var bottom_hold: HSlider
var style := Style.GUARD_HEAVY
var light_button: Button
var low_guard: CheckBox
var grip_button: Button
var bash_button: Button
var power: CheckBox
var push_off: CheckBox
var _bashing := false
var chain: CheckBox
var miss_chain: CheckBox
var rise_chain: CheckBox
var heavy_rise: CheckBox
var _range_button: Button
var _rise_times := Underhand.TIMES
var deep_draw: CheckBox
var steep_cut: CheckBox
var _chain_ms := 0
var _heavy_phases: Array = []
var _finish_ms := 0
var _join_ms := 0
var _impact: VBoxContainer
var _study: VBoxContainer
var _angles: Label
var _step_height: Label
var _styles: Array[Button] = []
var _timings: Array[HSlider] = []
var _buttons: Array[Button] = []
var _presets := {}
var _play: Button
var _phase: Label
var _contact: Label
var _time: Label
var _bar: ProgressBar
var _message: Label
var _loading := false


func _ready() -> void:
	var side := _panel(Rect2(18, 18, 334, 684))
	side.add_theme_constant_override("separation", 1)
	var header := _row(side)
	_label(header, "COMBAT LAB", 14, GOLD)
	var parry := _button(header, "Y   Parry lab", open_parry)
	parry.custom_minimum_size.y = 20
	parry.add_theme_font_size_override("font_size", 13)
	var title := _row(side)
	_label(title, "Greataxe", 29)
	offset_swing = _check(title, "Offset swing")
	offset_swing.toggled.connect(_toggle_offset.unbind(1))
	var styles := GridContainer.new()
	styles.columns = 4
	side.add_child(styles)
	styles.add_theme_constant_override("h_separation", 4)
	var group := ButtonGroup.new()
	for index in Style.values():
		if index == Style.GUARD_HEAVY:
			var opener := _button(header, "E   Heavy", heavy.emit)
			opener.custom_minimum_size.y = 20
			opener.add_theme_font_size_override("font_size", 13)
			opener.tooltip_text = "Heavy from guard. Compare with 7 Grip."
			opener.toggle_mode = true
			opener.button_group = group
			_styles.append(opener)
			continue
		var title_text: String = ["1 Close", "2 Long", "3 Turn", "4 Body", "5 Finish", "6 Slash", "7 Grip", "8 Combo", "9 Triple", "0 Leap", "J Drive", "L Light"][index]
		var button := _button(styles, title_text, select_style.bind(index))
		button.add_theme_font_size_override("font_size", 13)
		button.custom_minimum_size.y = 24
		button.tooltip_text = ["Compact", "Extended", "Rotational", "Body only", "Overhead finisher", "Braced diagonal slash", "Lower hand 8 cm from the butt", "End grip into underhand", "Slash, underhand and jumping overhead", "Triple with a higher jump and deeper overhead", "High jump with the downswing timed to landing", "Combat idle and controlled light attack"][index]
		button.toggle_mode = true
		button.button_group = group
		_styles.append(button)
	_styles[style].button_pressed = true
	_heading(side, "ATTACK TIMING    ·    ms")
	for i in Timing.PHASES.size():
		var slider := _slider(side, Timing.PHASES[i], 40, 800, 5, LAB_END_GRIP[i])
		_timings.append(slider)
		slider.value_changed.connect(_timing_changed.unbind(1))
	bottom_hold = _slider(side, "Slow pull", 0, 400, 10, DEFAULT_HOLD)
	bottom_hold.value_changed.connect(_timing_changed.unbind(1))
	bottom_hold.get_parent().hide()
	var attacks := _row(side)
	light_button = _button(attacks, "F   Light", swing.emit)
	attacks.add_theme_constant_override("separation", 2)
	chain = _check(attacks, "H Hit → heavy")
	miss_chain = _check(attacks, "M Miss → heavy")
	for option in [chain, miss_chain]:
		option.add_theme_font_size_override("font_size", 13)
	miss_chain.tooltip_text = "After the light misses, gather the axe low and draw into 7 Grip."
	chain.tooltip_text = "After a light hit, slide into 7 Grip."
	chain.toggled.connect(restart.emit.unbind(1))
	light_button.custom_minimum_size.y = 25
	light_button.tooltip_text = "Switch Loop off to stay in combat idle between attacks"
	_heading(side, "STAGING    ·    m")
	distance = _slider(side, "Target range", 0.8, 2.8, 0.05, 2.0)
	travel = _slider(side, "Forward step", 0, 0.6, 0.01, 0)
	distance.value_changed.connect(restart.emit.unbind(1))
	travel.value_changed.connect(restart.emit.unbind(1))
	_impact = VBoxContainer.new()
	_impact.add_theme_constant_override("separation", 1)
	side.add_child(_impact)
	_heading(_impact, "IMPACT PREVIEW")
	hitstop = _slider(_impact, "Hitstop  /  ms", 0, 200, 5, 15)
	kick = _slider(_impact, "Camera  /  cm", 0, 10, 0.5, 3)
	stagger = _slider(_impact, "Stagger  /  m", 0, 0.6, 0.01, 0.22)
	_study = VBoxContainer.new()
	side.add_child(_study)
	_heading(_study, "BODY ONLY    ·    NO CONTACT")
	_angles = _label(_study, "", 15, MINT)
	_step_height = _label(_study, "", 15)
	_label(_study, "5 Finish    6 Slash    7 Grip", 14, MUTED)
	var playback := _row(side)
	_heading(playback, "PLAYBACK")
	low_guard = _check(playback, "I  Low guard")
	low_guard.add_theme_font_size_override("font_size", 14)
	low_guard.button_pressed = true
	low_guard.tooltip_text = "Compare a lower ready stance. Turn Loop off to stay in guard."
	low_guard.toggled.connect(restart.emit.unbind(1))
	grip_button = _button(playback, "G  Swap grip", swap_grip.emit)
	grip_button.add_theme_font_size_override("font_size", 13)
	grip_button.custom_minimum_size.y = 25
	grip_button.tooltip_text = "Change the leading hand while in guard"
	speed = _slider(side, "Speed", 0.1, 2.0, 0.05, 1.0, "×")
	var options := _row(side)
	loop = _check(options, "Loop")
	trace = _check(options, "Tip trail")
	front = _check(options, "V Front")
	front.button_pressed = false
	front.tooltip_text = "Front view without the target or hitstop"
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	var switcher := _row(side)
	_message = _label(switcher, "Local preview", 14, MUTED)
	var playtest := _button(switcher, "F2   Playtest", open_playtest)
	playtest.custom_minimum_size.y = 25
	playtest.add_theme_font_size_override("font_size", 14)
	var files := _row(side)
	_button(files, "Reset", reset)
	_button(files, "Load", load_timings)
	_button(files, "Save", save_timings)
	var top := _panel(Rect2(372, 18, 890, 70))
	var directions := _row(top)
	for i in MOVES.size():
		var button := _button(directions, MOVES[i], select_move.bind(i))
		button.toggle_mode = true
		_buttons.append(button)
	_buttons[move].button_pressed = true
	heavy_rise = _check(directions, "U  Underhand")
	heavy_rise.button_pressed = false
	heavy_rise.tooltip_text = "Off returns through low left guard. On follows the cut with the underhand."
	heavy_rise.toggled.connect(restart.emit.unbind(1))
	_range_button = _button(directions, "M   Try 2.60 m", switch_range)
	_range_button.tooltip_text = "Compare a hit at 2 m and a missed opener at 2.60 m with Forward step at zero."
	distance.value_changed.connect(_range_changed)
	rise_chain = _check(directions, "U  Miss → underhand")
	rise_chain.button_pressed = false
	rise_chain.tooltip_text = "A missed light leads to an underhand. Only a hit unlocks the jump."
	deep_draw = _check(directions, "B  Deep draw")
	deep_draw.tooltip_text = "Draw the backhand down and back. Turn off to compare the original windup."
	steep_cut = _check(directions, "T  Steep")
	deep_draw.hide()
	steep_cut.hide()
	steep_cut.tooltip_text = "Lead with the hips and lift the blade on a steeper path."
	for option in [rise_chain, deep_draw, steep_cut]:
		option.add_theme_font_size_override("font_size", 14)
	steep_cut.toggled.connect(restart.emit.unbind(1))
	deep_draw.toggled.connect(_toggle_draw)
	rise_chain.toggled.connect(_choose_miss.bind(miss_chain))
	miss_chain.toggled.connect(_choose_miss.bind(rise_chain))
	var target_settings := _panel(Rect2(372, 96, 890, 58))
	_target_panel = target_settings.get_parent()
	var sliders := _row(target_settings)
	_label(sliders, "TARGET", 13, GOLD)
	enemy_height = _slider(sliders, "Height", 60, 150, 5, 100, "%")
	enemy_width = _slider(sliders, "Width", 55, 160, 5, 100, "%")
	resistance = _slider(sliders, "Resistance", 0, 100, 5, 75, "%")
	resistance.tooltip_text = "0% allows the full swing. Higher resistance brakes the axe on contact."
	enemy_height.value_changed.connect(restart.emit.unbind(1))
	enemy_width.value_changed.connect(restart.emit.unbind(1))
	var bottom := _panel(Rect2(372, 577, 890, 125))
	var info := _row(bottom)
	_phase = _label(info, "", 18, MINT)
	_phase.custom_minimum_size.x = 180
	_contact = _label(info, "", 16, GOLD)
	_time = _label(info, "", 16, MUTED)
	_time.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6
	_bar.add_theme_stylebox_override("fill", _box(MINT))
	_bar.add_theme_stylebox_override("background", _box(Color("33434d")))
	bottom.add_child(_bar)
	_bar.draw.connect(_mark_phases)
	var controls := _row(bottom)
	_play = _button(controls, "Pause    Space", toggle.emit)
	_button(controls, "Restart    R", restart.emit)
	_button(controls, "Step    →", step.emit)
	bash_button = _button(controls, "Q  Shaft bash", shaft_bash.emit)
	bash_button.tooltip_text = "A short shove from guard. Try a target range of 1.1 m."
	power = _check(controls, "P  Power")
	power.tooltip_text = "Drive harder and hop back on contact. Off restores the original shove."
	push_off = _check(controls, "K  Push-off")
	push_off.tooltip_text = "Load the front leg and land rear foot first. Off restores the previous power hop."
	_label(controls, "RMB orbit   ·   Wheel zoom", 14, MUTED)
	_refresh_timings()


func switch_range() -> void:
	distance.value = 2.0 if distance.value > 2.3 else 2.6


func _range_changed(value: float) -> void:
	_range_button.text = "M   Try 2.00 m" if value > 2.3 else "M   Try 2.60 m"


func open_playtest() -> void:
	get_tree().change_scene_to_file("res://tools/combat_lab/play_stage.tscn")


func open_parry() -> void:
	get_tree().change_scene_to_file("res://tools/combat_lab/parry_lab.tscn")


func _toggle_draw(enabled: bool) -> void:
	steep_cut.visible = deep_draw.visible and enabled
	restart.emit()


func _choose_miss(enabled: bool, other: CheckBox) -> void:
	if enabled:
		other.set_pressed_no_signal(false)
	deep_draw.visible = rise_chain.button_pressed
	_toggle_draw(deep_draw.button_pressed)


func set_study(active: bool) -> void:
	_study.visible = active
	_impact.visible = not active
	distance.get_parent().visible = not active
	trace.visible = not active


func show_motion(hip: float, chest: float, foot_height: float) -> void:
	_angles.text = "Hips  %+.0f°       Chest  %+.0f°" % [rad_to_deg(hip), rad_to_deg(chest)]
	_step_height.text = "Front foot    %d cm up" % roundi(100 * foot_height) if foot_height > 0.005 else "Front foot    Planted"


func hold_ms() -> int:
	return int(bottom_hold.value) if style != Style.LIGHT and move == Blade.Move.OVERHEAD and offset_swing.button_pressed else 0


func select_style(index: Style) -> void:
	if not offset_swing.button_pressed or move != Blade.Move.OVERHEAD:
		return
	style = index
	_styles[style].button_pressed = true
	_refresh_timings()
	_bar.queue_redraw()


func _toggle_offset() -> void:
	var show_offset := offset_swing.button_pressed and move == Blade.Move.OVERHEAD
	_refresh_timings()
	_styles[0].get_parent().visible = show_offset
	_styles[Style.GUARD_HEAVY].visible = show_offset
	_bar.queue_redraw()
	restart.emit()


# Keep the longer follow-through independent of the other overhead studies.
func _profile() -> String:
	if move == Blade.Move.OVERHEAD and offset_swing.button_pressed and style == Style.LIGHT:
		return "LIGHT"
	if move == Blade.Move.OVERHEAD and offset_swing.button_pressed and style in [Style.GUARD_HEAVY, Style.END_GRIP, Style.COMBO, Style.TRIPLE, Style.LEAP, Style.DRIVE]:
		return "END_GRIP"
	return Blade.Move.keys()[move]


func _defaults() -> Dictionary:
	var profiles := {"END_GRIP": LAB_END_GRIP, "LIGHT": Light.TIMES}
	for i in MOVES.size():
		profiles[Blade.Move.keys()[i]] = LAB_OVERHEAD if i == Blade.Move.OVERHEAD else Timing.GREATAXE[i]
	return profiles


func times() -> Array:
	return _timings.map(func(slider): return int(slider.value))


func _timing_changed() -> void:
	if not _loading:
		_presets[_profile()] = times()
		_bar.queue_redraw()
		_message.text = "Unsaved timing changes"
		restart.emit()


func select_move(index: int) -> void:
	move = index
	offset_swing.disabled = move != Blade.Move.OVERHEAD
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)
	_toggle_offset()


func _refresh_timings() -> void:
	_loading = true
	var key := _profile()
	light_button.get_parent().visible = key == "LIGHT"
	low_guard.visible = key == "LIGHT" or (key == "END_GRIP" and style == Style.GUARD_HEAVY)
	grip_button.visible = key == "LIGHT"
	bash_button.visible = key == "LIGHT"
	power.visible = key == "LIGHT"
	push_off.visible = key == "LIGHT"
	_target_panel.visible = key == "LIGHT"
	heavy_rise.visible = key == "END_GRIP" and style == Style.GUARD_HEAVY
	_range_button.visible = heavy_rise.visible
	rise_chain.visible = key == "LIGHT"
	deep_draw.visible = rise_chain.visible and rise_chain.button_pressed
	steep_cut.visible = deep_draw.visible and deep_draw.button_pressed
	bottom_hold.get_parent().visible = move == Blade.Move.OVERHEAD and offset_swing.button_pressed and key != "LIGHT"
	var values: Array = _presets.get(key, _defaults()[key])
	for i in values.size():
		_timings[i].value = values[i]
	_loading = false


func reset() -> void:
	if move == Blade.Move.OVERHEAD and _profile() != "LIGHT":
		_loading = true
		bottom_hold.value = DEFAULT_HOLD
	_presets.erase(_profile())
	select_move(move)
	_message.text = "Current attack reset"


func save_timings() -> void:
	var config := ConfigFile.new()
	config.set_value("offset", "hold_ms", int(bottom_hold.value))
	var defaults := _defaults()
	for key in defaults:
		config.set_value("timings", key, _presets.get(key, defaults[key]))
	_message.text = "Saved timings locally" if config.save(save_path) == OK else "Could not save timings"


func load_timings() -> void:
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		_message.text = "No saved timings found"
		return
	var profiles := {}
	for key in _defaults():
		# Older files predate the end-grip and light profiles.
		var fallback: Array = _defaults()[key] if key in ["END_GRIP", "LIGHT"] else []
		var values = config.get_value("timings", key, fallback)
		if not values is Array or values.size() != _timings.size():
			_message.text = "Invalid timing file"
			return
		for ms in values:
			if not ms is int or ms < 40 or ms > 800 or ms % 5 != 0:
				_message.text = "Invalid timing value"
				return
		profiles[key] = values
	var hold = config.get_value("offset", "hold_ms", 0)
	if not hold is int or hold < 0 or hold > 400 or hold % 10 != 0:
		_message.text = "Invalid slow pull duration"
		return
	_loading = true
	bottom_hold.value = hold
	_presets = profiles
	select_move(move)
	_message.text = "Loaded timings"


func display(playing: bool, tick: int, phase: String, result: String, progress: float, total: int) -> void:
	_play.text = "Pause    Space" if playing else "Play    Space"
	_phase.text = phase
	_contact.text = result
	_time.text = "Frame %03d      %d / %d ms" % [tick, roundi(progress * total), total]
	_bar.value = progress


func show_chain(start_ms: int, phases: Array) -> void:
	_chain_ms = start_ms
	_heavy_phases = phases.duplicate()
	_heavy_phases[1] += DEFAULT_HOLD
	_bar.queue_redraw()


func show_combo(join_ms: int, finish_ms: int, rise_times := Underhand.TIMES) -> void:
	_rise_times = rise_times
	_chain_ms = 0
	_finish_ms = finish_ms
	_join_ms = join_ms
	var solo := style == Style.GUARD_HEAVY and not heavy_rise.button_pressed
	_timings.back().editable = not join_ms or solo
	_timings.back().tooltip_text = "The underhand replaces solo recovery" if join_ms and not solo else ""
	_bar.queue_redraw()


func show_bash(active: bool) -> void:
	_bashing = active
	_bar.queue_redraw()


func phase_durations() -> Array:
	var durations := times()
	durations[1] += hold_ms()
	if _bashing:
		durations = [Bash.DRIVE, Bash.EXTEND - Bash.DRIVE, Bash.RESET - Bash.EXTEND, Bash.TOTAL - Bash.RESET]
	elif _chain_ms:
		durations = [_chain_ms] + _heavy_phases
	elif _join_ms:
		if style == Style.LIGHT:
			durations = [_join_ms]
		else:
			durations.pop_back()
			durations[4] = _join_ms - durations[0] - durations[1] - durations[2] - durations[3]
		durations.append_array(_rise_times)
		if _finish_ms:
			durations.pop_back()
			durations[-1] += _finish_ms - durations.reduce(func(a, b): return a + b)
			durations.append_array(Bound.Leap.FINISH_TIMES if style in [Style.LEAP, Style.DRIVE, Style.LIGHT] else Bound.FINISH_TIMES)
	return durations


func _mark_phases() -> void:
	var durations := phase_durations()
	var total: int = durations.reduce(func(a, b): return a + b)
	var elapsed := 0
	for i in durations.size() - 1:
		elapsed += durations[i]
		var x := _bar.size.x * elapsed / total
		var ink := GOLD if elapsed in [_join_ms, _finish_ms, _chain_ms] else Color("101923")
		_bar.draw_line(Vector2(x, 0), Vector2(x, _bar.size.y), ink, 2.0)


func _box(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	return style


func _panel(rect: Rect2) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := _box(Color("101923f5"))
	style.set_content_margin_all(16)
	style.set_border_width_all(1)
	style.border_color = Color("384754")
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	return column


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row


func _label(parent: Control, title: String, size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _heading(parent: Control, title: String) -> void:
	var label := _label(parent, title, 13, GOLD)
	label.custom_minimum_size.y = 21
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 36
	button.add_theme_stylebox_override("normal", _box(Color("263745")))
	button.add_theme_stylebox_override("hover", _box(Color("385062")))
	button.add_theme_stylebox_override("pressed", _box(Color("266357")))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _check(parent: Control, title: String) -> CheckBox:
	var check := CheckBox.new()
	check.text = title
	check.button_pressed = true
	check.focus_mode = Control.FOCUS_NONE
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(check)
	return check


func _slider(parent: Control, title: String, low: float, high: float, increment: float,
		initial: float, suffix := "") -> HSlider:
	var row := _row(parent)
	row.custom_minimum_size.y = 25
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(row, title, 14).custom_minimum_size.x = 84 if parent is HBoxContainer else 116
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = increment
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var value := _label(row, "", 14, MINT)
	value.custom_minimum_size.x = 46
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var update := func(number):
		value.text = (str(int(number)) if increment >= 1 else str(snappedf(number, increment))) + suffix
	slider.value_changed.connect(update)
	slider.value = initial
	update.call(initial)
	return slider
