extends Panel
## The workbench owns the shared tuning resource. This page only edits it.
const Tune := preload("res://tools/combat_lab/tuning.gd")
const ACTIONS := ["Parry", "Dodge", "Light cut", "Heavy diagonal", "Underhand", "Backhand study", "Overhead", "Shaft bash", "Front kick", "Input buffer", "Cancellations", "Health & damage", "Knight behaviour", "Attack mix", "Knight defence"]
const KEYS := ["Direction + RMB", "Direction + Space", "Left click", "F", "Q  /  After a missed light", "Playback only", "W + left click", "S + left click", "E after parry", "All attacks", "Great axe   /   Playtest", "Active sparring", "Great axe", "Great axe", "Active sparring"]
const PREVIEWS := [6, 13, 1, 2, 4, 9, 3, 5, 12, 2, 2]
const PROFILES := [-1, -1, 0, 1, 3, 4, 2, -1, -1, -1, -1, -1, -1, -1, -1]
const MOVEMENT := ["", "", "move_light", "move_heavy", "move_rise", "move_rise", "move_overhead", "move_bash", "move_kick", ""]
const CHAINS := ["", "", "Heavy on hit   /   Underhand on miss", "Heavy → Underhand", "Underhand → Overhead", "Backhand → Overhead"]
const SECTIONS := ["Actions", "Combat rules", "Opponent"]
const FIRST := [0, 9, 12]
var _sections := []
var _section_label: Label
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
	host.text_at(self, Rect2(21, 10, 190, 24), "WORKSPACE", 12, GOLD)
	for i in SECTIONS.size():
		var section: Button = host.button_at(self, Rect2(12, 41 + i * 41, 206, 36),
				"  " + SECTIONS[i], select_action.bind(FIRST[i]))
		section.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_sections.append(section)
	_section_label = host.text_at(self, Rect2(21, 170, 190, 26), "", 12, GOLD)
	for i in ACTIONS.size():
		if i == 5 and not host.comparisons:
			continue
		var b: Button = host.button_at(self, Rect2(12, 201, 206, 36), "  " + ACTIONS[i], select_action.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_navigation.append(b)
		b.set_meta("action", i)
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
	var section := 2 if action >= 12 else (1 if action >= 9 else 0)
	_section_label.text = ["MOVESET", "SHARED RULES", "ACTIVE SPARRING"][section]
	for i in _sections.size():
		host.tint(_sections[i], i == section)
	var y := 201
	for button in _navigation:
		var id: int = button.get_meta("action")
		button.visible = id >= FIRST[section] and (section == 2 or id < FIRST[section + 1])
		if button.visible:
			button.position.y = y
			y += 41
			host.tint(button, id == action)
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
		_tabs = ["Rules", "Timers"]
	elif action == 11:
		_tabs = ["Damage", "Rounds"]
	elif action == 12:
		_tabs = ["Movement", "Tempo"]
	elif action == 13:
		_tabs = ["Attacks"]
	elif action == 14:
		_tabs = ["Responses", "Perception"]
	if action == 10 or OPENERS.has(action):
		_tabs.append("Windup")
	if action == 10:
		_tabs.append("Transitions")
	var width := 125 if _tabs.size() == 4 else 144
	for i in _tabs.size():
		var button = host.button_at(_body, Rect2(i * width, 73, width - 8, 37), _tabs[i], select_tab.bind(i))
		host.tint(button, tab == i)
	host.button_at(_body, Rect2(508, 73, 134, 37), "Reset this tab", _reset_tab)
	_panel(_body, Rect2(0, 127, 642, 430))
	var topic: String = _tabs[tab]
	if action >= 11:
		_sparring_fields()
	elif topic == "Transitions":
		_matrix()
	elif topic == "Windup":
		_windup_fields()
	elif action == 0:
		match topic:
			"Timing":
				_field("parry_start", "Preparation", 0)
				_field("parry_active", "Active parry window", 1)
				_note("Press direction + RMB before contact. The incoming strike must land during the mint window. The guide adjusts to these timings.")
			"Follow-up":
				_field("kick_window", "Counter after a successful parry", 0)
				_field("stagger", "Opponent stagger", 1)
				_note("Tap E alone to kick. The refined moveset also allows a light (LMB) or heavy (F). The counter window starts on contact and cannot exceed successful recovery. Stagger delays the next practice blow.")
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
			_field("parry_delay", "Maximum parry delay", 2)
			_field("recovery_pct", "Recovery elapsed before cancel", 3, 1, "%")
			_field("cancel_cap", "Consecutive cancel cap", 4, 1, " moves")
			_note("Delay scales with windup. Enable recovery and repeats under Rules.")
	elif topic == "Follow-up":
		_chain()
	else:
		_recovery()
	_refresh_chart()


func _sparring_fields() -> void:
	match _tabs[tab]:
		"Responses":
			_field("bot_parry", "Parry preference", 0, 5, "%")
			_field("bot_redirect", "Cancel if permitted", 1, 5, "%")
			_round_option("bot_defend", "Enable knight defence", 321)
			_round_option("bot_debug", "Show knight decisions in the arena", 375)
			_note("0% always attempts a dodge. 100% always attempts a directional parry. The knight follows your cancellation rules and dodge cooldown. Disable defence to practise trades.")
		"Perception":
			_field("bot_read_min", "Fastest reaction", 0, 25, " ms")
			_field("bot_read_max", "Slowest reaction", 1, 25, " ms")
			_field("bot_notice", "Recognise an attack", 2, 5, "%")
			_field("bot_accuracy", "Read direction correctly", 3, 5, "%")
			_field("bot_error", "Timing variation", 4, 5, " ms")
			_note("The clock starts when the axe visibly loads. A read can be late or wrong. A feint can draw the defence early. Use R to replay the same random sequence.")
		"Damage":
			_field("player_hp", "Your starting health", 0, 5, " HP")
			_field("bot_hp", "Knight starting health", 1, 5, " HP")
			_field("player_power", "Your damage", 2, 5, "%")
			_field("bot_power", "Knight damage", 3, 5, "%")
			_note("Basic hits never interrupt either fighter. Damage changes apply on contact. Starting health applies on reset.")
		"Rounds":
			_field("hitstop", "Attacker hitstop", 0, 5, " ms")
			_field("stagger", "Stagger after a parry", 1)
			_round_option("endless", "Unlimited health   ·   track damage taken", 321)
			_round_option("auto_reset", "Restart two seconds after a knockout", 377)
			_note("Hitstop briefly holds the attacker on impact. A successful parry staggers the attacker. Press R to restart at any time.")
		"Movement":
			_field("bot_range", "Preferred distance", 0, 5, " cm")
			_field("bot_speed", "Movement speed", 1, 5, "%")
			_field("bot_retreat", "Step back after attacking", 2, 5, "%")
			_field("bot_seed", "Random seed", 3, 1, "")
			_note("Higher distances can put the knight out of reach. Reset with R to repeat the random choices from this seed. Your movement and contact still affect the fight.")
		"Tempo":
			_field("bot_pressure", "Aggression", 0, 5, "%")
			_field("bot_reaction", "Attack delay in range", 1, 25, " ms")
			_field("bot_min", "Minimum pause", 2, 25, " ms")
			_field("bot_max", "Maximum pause", 3, 25, " ms")
			_note("Pause starts after recovery. Once in range and ready, the knight rolls aggression every 250 ms. At 0% the knight follows without attacking.")
		"Attacks":
			_field("bot_light", "Light cut", 0, 1, " weight")
			_field("bot_heavy", "Heavy diagonal", 1, 1, " weight")
			_field("bot_overhead", "Grounded overhead", 2, 1, " weight")
			_field("bot_chain", "Attempt a follow-up", 3, 5, "%")
			_field("bot_right", "Cuts from your right", 4, 5, "%")
			_note("Weights are relative. Set two to zero to isolate one opener. Direction applies to light and heavy cuts. The knight can queue one follow-up during a chain window.")


func _round_option(key: String, title: String, y: int) -> void:
	var box: CheckBox = host.check(_body, Rect2(21, y, 600, 42), title, bool(tune.values[key]))
	_fields[key] = [box]
	box.toggled.connect(func(on):
		tune.values[key] = int(on)
		_changed()
		_refresh_chart())


func _sparring_chart() -> void:
	var v := tune.values
	_panel(_chart, Rect2(0, 20, 342, 316))
	host.text_at(_chart, Rect2(22, 38, 300, 23), "ACTIVE SPARRING   /   GREAT AXE", 13, GOLD)
	if action == 11:
		_detail("Health", "Unlimited" if v.endless else "%d vs %d" % [v.player_hp, v.bot_hp], 79)
		_detail("Light damage", "%d vs %d" % [roundi(0.12 * v.player_power), roundi(0.12 * v.bot_power)], 122)
		_detail("Heavy damage", "%d vs %d" % [roundi(0.28 * v.player_power), roundi(0.28 * v.bot_power)], 165)
		_detail("Overhead damage", "%d vs %d" % [roundi(0.32 * v.player_power), roundi(0.32 * v.bot_power)], 208)
		_detail("Basic hit interrupt", "Off", 262)
	elif action == 14:
		_detail("Defence", "Enabled" if v.bot_defend else "Off", 74)
		_detail("Reaction", "%d – %d ms" % [v.bot_read_min, v.bot_read_max], 114)
		_detail("Parry / dodge", "%d%% / %d%%" % [v.bot_parry, 100 - v.bot_parry], 154)
		_detail("Direction accuracy", "%d%%" % v.bot_accuracy, 194)
		_detail("Cancel if legal", "%d%%" % v.bot_redirect, 234)
		_detail("Decision guide", "On" if v.bot_debug else "Off", 274)
	else:
		var total := float(v.bot_light + v.bot_heavy + v.bot_overhead)
		var bar_x := 22.0
		for i in 3:
			var ratio: float = [v.bot_light, v.bot_heavy, v.bot_overhead][i] / total
			var w := ratio * 298
			_panel(_chart, Rect2(bar_x, 82, w, 10), [MINT, GOLD, BLUE][i])
			bar_x += w
			_detail(["Light cut", "Heavy diagonal", "Overhead"][i], "%.1f%%" % (ratio * 100), 108 + i * 38)
		_detail("Follow-up", "%d%%" % v.bot_chain, 222)
		_detail("Between attacks", "%d – %d ms" % [v.bot_min, v.bot_max], 265)
	_panel(_chart, Rect2(0, 351, 342, 206))
	host.text_at(_chart, Rect2(22, 369, 298, 26), "PRACTICE ROUND", 13, GOLD)
	var hint: Label = host.text_at(_chart, Rect2(22, 400, 298, 78),
			"Start a fresh round or press Esc to return. Use C for parry cues and T to cycle targets.", 15, MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var start: Button = host.button_at(_chart, Rect2(22, 491, 298, 43), "Start sparring", host.start_sparring)
	host.tint(start, true)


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
	_field("parry_%s_pct" % name_key, "Parry   ·   Direction + RMB", 1, 1, "%")
	_field("dodge_%s_pct" % name_key, "Dodge   ·   Direction + Space", 2, 1, "%")
	host.text_at(_body, Rect2(24, 396, 598, 30), "0% ends at preparation. 100% covers the full windup.", 15, INK)
	var phase: String = {4: "Underhand uses hip drive.", 7: "Bash uses drive until plant or contact."}.get(_windup_attack, "Edit attack replacements under Cancellations → Transitions.")
	host.text_at(_body, Rect2(24, 429, 598, 30), phase, 15, INK)
	_note("Use Timers to tune the extra delay for late parries. The windup clock keeps running during a grip change.")


func _windup_chart() -> void:
	var v := tune.values
	for i in 2:
		var kind := "parry" if i == 0 else "dodge"
		var pct: int = v["%s_%s_pct" % [kind, OPENERS[_windup_attack]]]
		var enabled: bool = v.refined and Tune.Rules.enabled(v, OPENERS[_windup_attack], kind)
		var y := 76 + i * 75
		_detail(kind.capitalize(), "%d%%" % pct if enabled else "Disabled", y)
		_panel(_chart, Rect2(22, y + 32, 298, 13), TRACK)
		if pct > 0 and enabled:
			_panel(_chart, Rect2(22, y + 32, 2.98 * pct, 13), MINT)
		if i == 0:
			var extra := roundi(v.parry_delay * pct * 0.01) if enabled else 0
			_detail("Parry delay", "Up to " + _ms(extra), 230)


func _rules() -> void:
	var mode = host.options(_body, Rect2(20, 146, 285, 36),
			["Previous moveset", "Refined moveset"], _version)
	mode.select(tune.values.refined)
	var choices := Tune.Rules.NAMES + ["Custom"]
	var preset = host.options(_body, Rect2(319, 146, 302, 36), choices, _preset)
	var index := tune.rule_mode()
	preset.select(index if index >= 0 else choices.size() - 1)
	preset.set_item_disabled(choices.size() - 1, true)
	var labels := {
		"cancels": "Enable cancellations", "auto_return": "A / D selects recovery grip",
		"cancel_attacks": "Another attack", "cancel_grip": "Dodge during grip change",
		"cancel_light": "Light cut", "cancel_recovery": "Cancel during recovery",
		"cancel_heavy": "Heavy", "cancel_multiple": "Allow repeated cancels",
		"cancel_bash": "Shaft bash", "cancel_dodge": "Dodge",
		"cancel_parry": "Parry"}
	var i := 0
	for key in labels:
		var rect := Rect2(20 + (i % 2) * 302, 202 + floori(i / 2.0) * 43, 298, 36)
		var option: CheckBox = host.check(_body, rect, labels[key], bool(tune.values[key]))
		option.disabled = not tune.values.refined or (not tune.values.cancels and key not in ["cancels", "auto_return"])
		if key in ["cancel_light", "cancel_heavy", "cancel_bash"] and not tune.values.cancel_attacks:
			option.disabled = true
		if key == "cancel_grip" and not tune.values.cancel_dodge:
			option.disabled = true
		option.toggled.connect(_allow.bind(key))
		i += 1
	_note("Choose a combat preset above. Use Transitions for attack pairs and Timers for cooldowns and repeat limits. Save to a slot before trying another preset.")


func _preset(index: int) -> void:
	tune.apply_rules(index)
	_changed()
	_build()


func _matrix() -> void:
	var names := []
	for id in OPENERS:
		names.append(ACTIONS[id])
	var picker = host.options(_body, Rect2(22, 145, 598, 36), names, _pick_windup)
	picker.select(OPENERS.keys().find(_windup_attack))
	var source: String = OPENERS[_windup_attack]
	var titles := ["CANCEL INTO", "PREPARATION", "WINDUP", "BLEND"]
	for i in 4:
		host.text_at(_body, Rect2(22 + i * 152, 195, 141, 24), titles[i], 12, GOLD)
	var y := 228
	for i in Tune.Rules.TARGETS.size():
		var target: String = Tune.Rules.TARGETS[i]
		if target == source:
			continue
		var field := Tune.Rules.key(source, target, "allow")
		var box: CheckBox = host.check(_body, Rect2(18, y + 4, 149, 34), Tune.Rules.TITLES[i], bool(tune.values[field]))
		box.toggled.connect(_allow.bind(field))
		var enabled := Tune.Rules.enabled(tune.values, source, target) and bool(tune.values.refined)
		for j in 3:
			var key := Tune.Rules.key(source, target, ["prep", "wind", "blend"][j])
			var x := 174 + 152 * j
			var label = host.text_at(_body, Rect2(x, y, 132, 22), "", 14, MINT if enabled else MUTED)
			var slider = host.slider(_body, Rect2(x, y + 22, 131, 22), 0, 24 if j == 2 else 100, 1)
			slider.value = tune.values[key]
			_fields[key] = [slider, label, " frames" if j == 2 else "%"]
			_label(key)
			slider.value_changed.connect(_adjust.bind(key))
		y += 62
	_note("Mint values indicate enabled transitions. Each percentage starts at the beginning of that phase. A blend is capped at contact. Dodge travel starts immediately.")


func _allow(enabled: bool, key: String) -> void:
	tune.values[key] = int(enabled)
	_changed()
	_build()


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
			_note("Press F after contact for a heavy, or after a miss for a rising backhand. Each window starts when the outcome is known.")
			return
	var offset := 1 if action == 2 else 0
	_field("open", "Accept input from", offset, 1, "%")
	_field("close", "Accept input until", offset + 1, 1, "%")
	_note("Press F in the window. The percentages cover the time to the transition. " + ("The overhead requires a hit." if action in [4, 5] else "The next attack waits for the current strike to finish."))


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
	var defaults := Tune.Rules.preset(Tune.Rules.Mode.BALANCED)
	if action == 10 and tab == 3:
		var source: String = OPENERS[_windup_attack]
		for target in Tune.Rules.TARGETS:
			if source != target:
				tune.values[Tune.Rules.key(source, target, "allow")] = 1
	for key in _fields:
		if defaults.has(key):
			tune.values[key] = defaults[key]
		elif key == "duration":
			tune.profiles[p][5] = Tune.DEFAULTS[p][5]
		elif key in ["open", "close"]:
			tune.windows.erase(p)
		else:
			tune.values[key] = Tune.BASE[key]
	if action == 10 and tab == 0:
		tune.apply_rules(Tune.Rules.Mode.BALANCED)
		tune.values.refined = 1
		tune.values.auto_return = 1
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
		if Tune.Rules.LIMITS.has(key):
			limits = Vector2(2 if key == "cancel_cap" else 0, Tune.Rules.LIMITS[key])
		else:
			limits = Tune.BOUNDS[key]
		value = tune.values[key]
	if key == "kick_window":
		limits.y = tune.values.parry_success
	var y := 143 + (66 if (action == 10 and tab == 1) or action >= 13 else 80) * row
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
		var format := "%d f   ·   %d ms" if key.begins_with("blend_") else "%d frames   ·   %d ms"
		f[1].text = format % [value, roundi(value * 1000 / 60)]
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
	if key in ["bot_light", "bot_heavy", "bot_overhead"]:
		var v := tune.values
		if v.bot_light + v.bot_heavy + v.bot_overhead - v[key] + value == 0:
			value = 1
			_fields[key][0].set_value_no_signal(value)
	if key in ["bot_min", "bot_max", "bot_read_min", "bot_read_max"]:
		var minimum := key.ends_with("_min")
		var other := key.replace("_min", "_max") if minimum else key.replace("_max", "_min")
		if (minimum and value > tune.values[other]) or (not minimum and value < tune.values[other]):
			tune.values[other] = roundi(value)
			_fields[other][0].set_value_no_signal(value)
			_label(other)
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
	if action >= 11:
		_sparring_chart()
		return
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
		var extra: int = v.cancel_penalty if v.refined and v.cancels and v.cancel_dodge else 0
		_detail("After dodge", _ms(wait), 80)
		_detail("After cancel", _ms(wait + extra), 137)
		_detail("Cancel cap", str(Tune.Rules.cap(v)) if v.refined and v.cancels else "Off", 194)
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
		hint = "Use the Parry drill in Playtest. Hold the indicated direction and right-click. After a catch, tap E alone to kick."
	elif action == 1:
		hint = "Use the Parry drill and press a direction + Space just before the incoming blow."
	elif action in [2, 3, 4, 5]:
		hint = CHAINS[action] + ". Use the mint cue to queue a follow-up."
	elif action == 10:
		hint = "Try a heavy, then a light. Compare Balanced with Committed. Open Cancels beside Recovery to see the timing bands."
	var label: Label = host.text_at(_chart, Rect2(22, 394, 298, 88), hint, 14, INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var target: int = PREVIEWS[_windup_attack if windup or _tabs[tab] == "Transitions" else action]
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
