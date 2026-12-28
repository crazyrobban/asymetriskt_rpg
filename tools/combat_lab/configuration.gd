extends Panel
## The workbench owns the shared tuning resource. This page only edits it.
const Tune := preload("res://tools/combat_lab/tuning.gd")
const ACTIONS := ["Parry", "Dodge", "Light cut", "Heavy diagonal", "Underhand", "Backhand study", "Overhead", "Shaft bash", "Front kick", "Input buffer", "Cancellations"]
const KEYS := ["Direction + E", "Direction + Space", "Left click", "Right click", "Q  /  After a missed light", "Playback only", "W + click", "S + click", "Parry → E", "All attacks", "Great axe   /   Playtest"]
const PREVIEWS := [6, 13, 1, 2, 4, 9, 3, 5, 12, 2, 2]
const PROFILES := [-1, -1, 0, 1, 3, 4, 2, -1, -1, -1, -1]
const MOVEMENT := ["", "", "move_light", "move_heavy", "move_rise", "move_rise", "move_overhead", "move_bash", "move_kick", ""]
const CHAINS := ["", "", "Heavy on hit   /   Underhand on miss", "Heavy → Underhand", "Underhand → Overhead", "Backhand → Overhead"]
const GROUPS := {0: "DEFENCE", 2: "ATTACKS", 9: "SHARED"}
const MINT := Color("71e4c4")
const GOLD := Color("f4c27a")
const MUTED := Color("a6baca")
const INK := Color("e6eff5")
const BLUE := Color("8fc0fa")
const TRACK := Color("354d60")
const PANEL := Color("152332")
var host
var tune: Tune
var action := 0
var tab := 0
var changed := false
var dialog := FileDialog.new()
var message: Label
var _navigation := []
var _content := Control.new()
var _body := Control.new()
var _chart := Control.new()
var _fields := {}
var _file_mode := false
var _tabs := []
const OPENERS := {2: "light", 3: "heavy", 4: "rise", 6: "overhead", 7: "bash"}
var _windup_attack := 3


func setup(workbench) -> void:
	host = workbench
	tune = host.tuning
	add_theme_stylebox_override("panel", host.box(Color("0b151f"), 0))
	host.place(host.canvas, self, Rect2(0, 62, 1280, 658))
	_panel(self, Rect2(0, 0, 230, 658), Color("101b27"))
	var y := 12
	for i in ACTIONS.size():
		if i == 5 and not host.comparisons:
			continue
		if GROUPS.has(i):
			host.text_at(self, Rect2(21, y, 190, 27), GROUPS[i], 12, GOLD)
			y += 33
		var b: Button = host.button_at(self, Rect2(12, y, 206, 39), "  " + ACTIONS[i], select_action.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_navigation.append(b)
		b.set_meta("action", i)
		y += 42
	host.text_at(self, Rect2(21, 579, 193, 26), "F2    Switch modes", 14, MUTED)
	host.text_at(self, Rect2(21, 605, 193, 26), "Esc   Return to session", 14, MUTED)
	host.place(self, _content, Rect2(254, 0, 1002, 568))
	host.place(_content, _body, Rect2(0, 0, 642, 566))
	host.place(_content, _chart, Rect2(660, 0, 342, 566))
	_panel(self, Rect2(245, 574, 1019, 69), PANEL)
	host.text_at(self, Rect2(265, 581, 180, 22), "COMBAT PROFILE", 12, GOLD)
	message = host.text_at(self, Rect2(265, 604, 665, 27), "", 14, MUTED)
	host.button_at(self, Rect2(955, 589, 136, 38), "Import JSON", _browse.bind(false))
	var export_btn: Button = host.button_at(self, Rect2(1102, 589, 141, 38), "Export JSON", _browse.bind(true))
	host.tint(export_btn, true)
	add_child(dialog)
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json ; Great axe profile"])
	dialog.file_selected.connect(_file_selected)
	hide()


func _panel(parent, rect: Rect2, color := PANEL) -> void:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", host.box(color, 8))
	host.place(parent, panel, rect)


func _clear(node: Control) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func open() -> void:
	changed = false
	message.text = "Save to the selected preset above or export the current settings to share."
	show()
	_build()


func select_action(index: int) -> void:
	action = index
	tab = 0
	_build()


func select_tab(index: int) -> void:
	tab = index
	_build()


func _build() -> void:
	_clear(_body)
	_fields.clear()
	for i in _navigation.size():
		host.tint(_navigation[i], _navigation[i].get_meta("action") == action)
	host.text_at(_body, Rect2(0, 17, 332, 40), ACTIONS[action], 26)
	var binding: Label = host.text_at(_body, Rect2(330, 23, 307, 30), KEYS[action], 15, MUTED)
	binding.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tabs = ["Recovery"]
	if action == 0:
		_tabs = ["Timing", "Follow-up", "Recovery"]
	elif action == 1:
		_tabs = ["Timing", "Recovery"]
	elif action in [2, 3, 4, 5]:
		_tabs = ["Follow-up", "Recovery"]
	elif action == 9:
		_tabs = ["Queue"]
	elif action == 10:
		_tabs = ["Rules", "Cooldown"]
	if action == 10 or OPENERS.has(action):
		_tabs.append("Windup")
	for i in _tabs.size():
		var button = host.button_at(_body, Rect2(i * 144, 73, 136, 37), _tabs[i], select_tab.bind(i))
		host.tint(button, tab == i)
	host.button_at(_body, Rect2(508, 73, 134, 37), "Reset this tab", _reset_tab)
	_panel(_body, Rect2(0, 127, 642, 430))
	var topic: String = _tabs[tab]
	if topic == "Windup":
		_windup_fields()
	elif action == 0:
		match topic:
			"Timing":
				_field("parry_start", "Preparation", 0)
				_field("parry_active", "Active parry window", 1)
				_note("Press direction + E before contact. The incoming strike must land during the mint window. The guide adjusts to these timings.")
			"Follow-up":
				_field("kick_window", "Counter after a successful parry", 0)
				_field("stagger", "Opponent stagger", 1)
				_note("Tap E to kick, or click for a light or heavy in the refined moveset. The counter window starts on contact and cannot exceed successful recovery. Stagger delays the next practice blow.")
			"Recovery":
				_field("parry_success", "After a successful parry", 0)
				_field("parry_fail", "After a failed parry", 1)
				_note("Recovery starts when the active window closes. Shortening successful recovery also caps the kick window.")
	elif action == 1:
		if tab == 0:
			_field("dodge_start", "Push off", 0)
			_field("dodge_active", "Evasion window", 1)
			_field("dodge_distance", "Travel distance", 2, 0.05, " m")
			_note("Only the middle phase evades a blow. Collision with the opponent or the arena boundary can limit travel.")
		else:
			_field("dodge_land", "Landing recovery", 0)
			_note("After evasion ends, the fighter lands and settles into guard. Changing landing time also changes total dodge duration.")
	elif action == 9:
		_field("buffer_ms", "Accept input before ready", 0, 25, " ms")
		_note("Queue one fresh attack, parry or dodge near the end of attack recovery. The last valid press wins. Set to 0 ms to disable. Combo windows are separate.")
	elif action == 10:
		if tab == 0:
			_rules()
		else:
			_field("dodge_cooldown", "After landing", 0)
			_field("cancel_penalty", "Extra after cancelling", 1)
			_note("Only another dodge has to wait. Attacking and parrying are available as soon as the fighter lands. Previous moveset has no cooldown.")
	elif topic == "Follow-up":
		_chain()
	else:
		_recovery()
	_refresh_chart()


func _pick_windup(index: int) -> void:
	_windup_attack = OPENERS.keys()[index]
	_build()


func _windup_fields() -> void:
	if action == 10:
		var names := []
		for id in OPENERS:
			names.append(ACTIONS[id])
		var picker = host.options(_body, Rect2(24, 149, 594, 38), names, _pick_windup)
		picker.select(OPENERS.keys().find(_windup_attack))
	else:
		_windup_attack = action
		host.text_at(_body, Rect2(24, 149, 594, 38), "DEFENSIVE CANCELS   /   FROM IDLE", 13, GOLD)
	var name_key: String = OPENERS[_windup_attack]
	_field("parry_%s_pct" % name_key, "Parry   ·   Direction + E", 1, 1, "%")
	_field("dodge_%s_pct" % name_key, "Dodge   ·   Direction + Space", 2, 1, "%")
	host.text_at(_body, Rect2(24, 396, 598, 30), "0% ends at preparation. 100% covers the full windup.", 15, INK)
	var phase: String = {4: "Underhand uses hip drive.", 7: "Bash uses drive until plant or contact."}.get(_windup_attack, "Light and bash replacements still end at preparation.")
	host.text_at(_body, Rect2(24, 429, 598, 30), phase, 15, INK)
	_note("Later parries take longer to get the shaft into position. During a grip change you can only dodge. The windup clock keeps running.")


func _windup_chart() -> void:
	var v := tune.values
	for i in 2:
		var kind := "parry" if i == 0 else "dodge"
		var pct: int = v["%s_%s_pct" % [kind, OPENERS[_windup_attack]]]
		var enabled: bool = v.refined and v["cancel_" + kind]
		var y := 76 + i * 75
		_detail(kind.capitalize(), "%d%%" % pct if enabled else "Disabled", y)
		_panel(_chart, Rect2(22, y + 32, 298, 13), TRACK)
		if pct > 0 and enabled:
			_panel(_chart, Rect2(22, y + 32, 2.98 * pct, 13), MINT)
		if i == 0:
			var extra := roundi(host.Lab.REDIRECT_TICKS * pct * 0.01) if enabled else 0
			_detail("Parry delay", "Up to " + _ms(extra), 230)


func _rules() -> void:
	var mode = host.options(_body, Rect2(24, 149, 594, 38),
			["Previous moveset   /   No cancels", "Refined moveset   /   Live transitions"], _version)
	mode.select(tune.values.refined)
	host.text_at(_body, Rect2(24, 221, 590, 25), "ALLOW DURING PREPARATION", 13, GOLD)
	var names := ["Parry    ·    Direction + E", "Light    ·    LMB", "Bash    ·    S + click", "Dodge    ·    Direction + Space"]
	for i in names.size():
		var key: String = Tune.CANCEL_KEYS[i]
		var rect := Rect2(22 + (i % 2) * 295, 261 + floori(i / 2.0) * 55, 298, 40)
		var option: CheckBox = host.check(_body, rect, names[i], bool(tune.values[key]))
		option.disabled = not tune.values.refined
		option.toggled.connect(_allow.bind(key))
	var auto: CheckBox = host.check(_body, Rect2(22, 370, 595, 38), "Hold A / D to select the recovery grip", bool(tune.values.auto_return))
	auto.disabled = not tune.values.refined
	auto.toggled.connect(_allow.bind("auto_return"))
	host.text_at(_body, Rect2(24, 425, 600, 32), "One cancel per opener. During a grip change, only dodge is available.", 15, INK)
	_note("The moveset applies to the next opener in both modes. Keep the same timing and distance for comparisons. Reset with R for a fresh attempt.")


func _allow(enabled: bool, key: String) -> void:
	tune.values[key] = int(enabled)
	_changed()


func _version(index: int) -> void:
	tune.values.refined = index
	_changed()
	_build()


func _chain() -> void:
	if action == 2:
		var mode = host.options(_body, Rect2(24, 144, 594, 36), ["React to hit or miss", "Queue early"], _queue_mode)
		mode.select(int(tune.values.early))
		if tune.values.early == 0:
			_field("hit_ms", "Hit → Light or heavy" if tune.values.refined else "Hit → Heavy", 1, 50, " ms")
			_field("miss_ms", "Miss → Underhand", 2, 50, " ms")
			_note("Right-click after contact for a heavy, or after a miss for a rising backhand. Each window starts when the outcome is known.")
			return
	var offset := 1 if action == 2 else 0
	_field("open", "Accept input from", offset, 1, "%")
	_field("close", "Accept input until", offset + 1, 1, "%")
	_note("Right-click in the window. The percentages cover the time to the transition. " + ("The overhead requires a hit." if action in [4, 5] else "The next attack waits for the current strike to finish."))


func _queue_mode(index: int) -> void:
	tune.values.early = index
	_changed()
	_build()


func _recovery() -> void:
	var row := 0
	if PROFILES[action] >= 0:
		_field("duration", "Return to guard", row, 5, " ms")
		row += 1
	_field(MOVEMENT[action], "Allow movement before ready", row, 25, " ms")
	row += 1
	match action:
		2:
			_field("recoil_ms", "Grip change after hit", row, 25, " ms")
			_field("miss_switch_ms", "Grip change after miss", row + 1, 25, " ms")
		3:
			_field("miss", "Extra time on miss", row, 10, " ms")
			_field("low_ms", "Low grip change", row + 1, 25, " ms")
		4, 5:
			_field("high_ms", "High grip change", row, 25, " ms")
			_field("high_miss", "Extra on missed grip change", row + 1, 25, " ms")
		6:
			_field("overhead_switch_ms", "Overhead grip change", row, 25, " ms")
	match action:
		2:
			_toggle("recoil_finish", "Switch grip on hit", 24)
			_toggle("miss_finish", "Switch grip on miss", 326)
		3: _toggle("low_finish", "Switch grip after heavy", 24)
		4: _toggle("high_finish", "Switch grip after underhand", 24)
		6: _toggle("overhead_finish", "Switch grip after overhead", 24)
	if action in [7, 8]:
		_note("The steps set the full recovery length. This slider opens movement earlier during the final part of the animation.")
	else:
		_note("Movement counts back from ready. Grip changes use their own duration and keep the feet committed." + (" This also affects the rising follow-up after a missed light." if action == 4 else ""))


func _toggle(key: String, title: String, x: int) -> void:
	var field: CheckBox = host.check(_body, Rect2(x, 444, 290, 32), title + " in Playtest", bool(tune.values[key]))
	field.toggled.connect(func(on):
		tune.values[key] = int(on)
		_changed())


func _reset_tab() -> void:
	var p: int = PROFILES[action]
	for key in _fields:
		if key == "duration":
			tune.profiles[p][5] = Tune.DEFAULTS[p][5]
		elif key in ["open", "close"]:
			tune.windows.erase(p)
		else:
			tune.values[key] = Tune.BASE[key]
	if action == 10 and tab == 0:
		for key in Tune.RULES:
			tune.values[key] = Tune.BASE[key]
	if action == 2 and tab == 0:
		tune.values.early = 0
		tune.values.hit_ms = Tune.BASE.hit_ms
		tune.values.miss_ms = Tune.BASE.miss_ms
		tune.windows.erase(0)
	if _tabs[tab] == "Recovery":
		for key in {2: ["recoil_finish", "miss_finish"], 3: ["low_finish"], 4: ["high_finish"], 6: ["overhead_finish"]}.get(action, []):
			tune.values[key] = 0
	tune.values.kick_window = mini(tune.values.kick_window, tune.values.parry_success)
	_changed()
	_build()


func _note(message_text: String) -> void:
	var label: Label = host.text_at(_body, Rect2(24, 481, 594, 71), message_text, 14, MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _field(key: String, title: String, row: int, step := 1.0, unit := " frames") -> void:
	var limits: Vector2
	var value: float
	if key == "duration":
		limits = Vector2(40, 1000)
		value = tune.profiles[PROFILES[action]][5]
	elif key in ["open", "close"]:
		limits = Vector2(0, 99) if key == "open" else Vector2(1, 100)
		var fractions := _fractions()
		value = roundf(100 * (fractions.x if key == "open" else fractions.y))
	else:
		limits = Tune.BOUNDS[key]
		value = tune.values[key]
	if key == "kick_window":
		limits.y = tune.values.parry_success
	var y := 146 + 80 * row
	host.text_at(_body, Rect2(24, y, 311, 26), title, 16)
	var label: Label = host.text_at(_body, Rect2(336, y, 282, 26), "", 15, MINT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider: HSlider = host.slider(_body, Rect2(24, y + 31, 594, 25), limits.x, limits.y, step)
	slider.value = value
	_fields[key] = [slider, label, unit]
	_label(key)
	slider.value_changed.connect(_adjust.bind(key))


func _label(key: String) -> void:
	var f: Array = _fields[key]
	var value: float = f[0].value
	if f[2] == " frames":
		f[1].text = "%d frames   ·   %d ms" % [value, roundi(value * 1000 / 60)]
	else:
		f[1].text = ("%.2f" % value if f[2] == " m" else "%d" % value) + f[2]


func _fractions() -> Vector2:
	var index: int = PROFILES[action]
	if tune.windows.has(index):
		return tune.windows[index]
	var timing := Tune.Timing.new(tune.profiles[index])
	var end := tune.end_tick(index, timing)
	return Vector2(tune.bounds(index, timing)) / end


func _adjust(value: float, key: String) -> void:
	if key == "duration":
		tune.profiles[PROFILES[action]][5] = roundi(value)
	elif key in ["open", "close"]:
		var x: float = _fields.open[0].value
		var y: float = _fields.close[0].value
		if key == "open":
			x = minf(x, y - 1)
		else:
			y = maxf(y, x + 1)
		_fields[key][0].set_value_no_signal(x if key == "open" else y)
		tune.windows[PROFILES[action]] = Vector2(x, y) / 100
	else:
		tune.values[key] = value if key == "dodge_distance" else roundi(value)
		if key == "parry_success":
			tune.values.kick_window = mini(tune.values.kick_window, int(value))
	_label(key)
	_changed()
	_refresh_chart()


func _changed() -> void:
	changed = true
	message.text = "Unsaved changes   ·   Active on the next action. Save or export to keep them."

func _refresh_chart() -> void:
	_clear(_chart)
	_panel(_chart, Rect2(0, 20, 342, 316))
	host.text_at(_chart, Rect2(22, 38, 290, 23), "TIMING   /   60 FPS", 13, GOLD)
	var v := tune.values
	var p: int = PROFILES[action]
	var windup: bool = _tabs[tab] == "Windup"
	if windup:
		_windup_chart()
	elif action == 0:
		if tab == 1:
			_bar("Counter available", 75, 0, v.kick_window, 0, 90)
			_bar("Opponent stagger", 179, 0, v.stagger, 0, 90)
		else:
			_bar("Successful parry", 75, v.parry_start, v.parry_active, v.parry_success)
			_bar("Failed parry", 179, v.parry_start, v.parry_active, v.parry_fail)
	elif action == 1:
		_bar("Dodge", 75, v.dodge_start, v.dodge_active, v.dodge_land)
		_detail("Travel", "%.2f m" % v.dodge_distance, 196)
		_detail("Evading", _ms(v.dodge_start) + " – " + _ms(v.dodge_start + v.dodge_active), 239)
	elif action == 9:
		_bar("Buffer", 75, 21 - Tune.frames(v.buffer_ms), Tune.frames(v.buffer_ms), 0)
		_detail("Maximum", "350 ms", 194)
	elif action == 10:
		var wait: int = v.dodge_cooldown if v.refined else 0
		var extra: int = v.cancel_penalty if v.refined else 0
		_detail("After dodge", _ms(wait), 80)
		_detail("After cancel", _ms(wait + extra), 137)
		_detail("Moveset", "Refined" if v.refined else "Previous", 194)
	elif _tabs[tab] == "Follow-up":
		if action == 2 and v.early == 0:
			_bar("After hit", 75, 0, Tune.frames(v.hit_ms), 0, 36)
			_bar("After miss", 179, 0, Tune.frames(v.miss_ms), 0, 36)
		else:
			var timing := Tune.Timing.new(tune.profiles[p])
			var bounds := tune.bounds(p, timing)
			_bar("Input window", 75, bounds.x, bounds.y - bounds.x, tune.end_tick(p, timing) - bounds.y)
			_detail("Opens", _ms(bounds.x), 196)
			_detail("Closes", _ms(bounds.y), 239)
	else:
		var duration := Tune.frames(tune.profiles[p][5]) if p >= 0 else (30 if action == 8 else 26)
		var lead := mini(duration, Tune.frames(v[MOVEMENT[action]]))
		_bar("Movement", 75, duration - lead, lead, 0)
		var buffer := mini(duration, Tune.frames(v.buffer_ms))
		_bar("Input buffer", 179, duration - buffer, buffer, 0)
	var legend := "Mint shows the active window"
	if windup:
		legend = "Mint shows the usable part of windup"
	elif action == 10:
		legend = "Cooldown starts on landing"
	elif action == 0 and tab == 1:
		legend = "Both start on contact"
	elif action in [0, 1]:
		legend = "Gold   Start    Mint   Active    Blue   Recover"
	elif _tabs[tab] == "Recovery":
		legend = "Regular recovery   ·   Ends at ready"
	host.text_at(_chart, Rect2(22, 287, 310, 29), legend, 13, MUTED)
	_panel(_chart, Rect2(0, 351, 342, 206))
	host.text_at(_chart, Rect2(22, 366, 294, 25), "TEST IN THE LAB", 13, GOLD)
	var hint := "Press F3 to tune during a fight. Press Esc to return to the same moment."
	if windup:
		hint = "Try both inputs at half speed. Watch the guide change from two options to one. Enable them under Rules."
	elif action == 0:
		hint = "Use the Parry drill in Playtest. Follow the direction cue and press E. Tap E again to kick after a catch."
	elif action == 1:
		hint = "Use the Parry drill and press a direction + Space just before the incoming blow."
	elif action in [2, 3, 4, 5]:
		hint = CHAINS[action] + ". Use the mint cue to queue a follow-up."
	elif action == 10:
		hint = "In Playtest, right-click then left-click before windup. Try A + RMB then Space while the hands switch."
	var label: Label = host.text_at(_chart, Rect2(22, 394, 298, 88), hint, 14, INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var target: int = PREVIEWS[_windup_attack if windup else action]
	if action == 0 and tab == 1:
		target = 12
	var title: String = "Preview " + host.MOVES[target].to_lower()
	var chain: bool = action in [2, 3, 4] and tab == 0 and not host.comparisons
	if chain:
		title = "Preview follow-up"
	var width := 298
	if action in [0, 1, 8]:
		title = "Preview"
		width = 129
		host.button_at(_chart, Rect2(163, 496, 157, 41), "Start drill", host.start_drill)
	var button = host.button_at(_chart, Rect2(22, 496, width, 41), title, host.preview_action.bind(target, chain))
	host.tint(button, true)


func _ms(frames: int) -> String:
	return "%d ms" % roundi(frames * 1000.0 / 60)


func _bar(title: String, y: int, start: int, active: int, tail: int, scale_ticks := 0) -> void:
	var total := maxi(1, maxi(scale_ticks, start + active + tail))
	_detail(title, _ms(active), y)
	var x := 22.0
	for part in [[start, GOLD], [active, MINT], [tail, BLUE], [total - start - active - tail, TRACK]]:
		if part[0] > 0:
			var width: float = 298.0 * part[0] / total
			_panel(_chart, Rect2(x, y + 36, maxf(1, width - 2), 14), part[1])
			x += width
	host.text_at(_chart, Rect2(22, y + 54, 90, 22), "0 ms", 12, MUTED)
	var end: Label = host.text_at(_chart, Rect2(195, y + 54, 125, 22), _ms(total), 12, MUTED)
	end.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _detail(title: String, value: String, y: int) -> void:
	host.text_at(_chart, Rect2(22, y, 165, 26), title, 14)
	var label: Label = host.text_at(_chart, Rect2(168, y, 152, 26), value, 14, MINT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _browse(writing: bool) -> void:
	_file_mode = writing
	dialog.title = "Export combat profile" if writing else "Import combat profile"
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if writing else FileDialog.FILE_MODE_OPEN_FILE
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.current_file = "Great axe - " + host.slot.get_item_text(host.slot.selected) + ".json" if writing else ""
	dialog.popup_centered_ratio(0.78)


func _file_selected(path: String) -> void:
	if _file_mode:
		if path.get_extension().to_lower() != "json":
			message.text = "Choose a .json filename."
		elif tune.export_profile(path):
			message.text = "Exported   ·   " + path.get_file()
		else:
			message.text = "Export failed. Choose a writable folder."
	elif tune.import_profile(path):
		host.preset(3)
	else:
		message.text = "Invalid great axe profile. Your settings are unchanged."
