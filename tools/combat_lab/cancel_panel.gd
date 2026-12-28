extends Panel
## Compact inspector shared by paused Playback and live Playtest.
const Rules := preload("res://tools/combat_lab/cancel_rules.gd")
const SECTIONS := ["Rules", "Windows", "Timers"]
var host
var section := 0
var source := 1
var target := 0
var _preset: OptionButton
var _fields := {}
var _summary: Label


func setup(workbench) -> void:
	host = workbench
	add_theme_stylebox_override("panel", host.box(host.BG, 0))
	rebuild()


func rebuild() -> void:
	_fields.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_label(0, "COMBAT RULE PRESET")
	_preset = host.options(self, Rect2(0, 23, 246, 34), Rules.NAMES + ["Custom"], apply_preset)
	_preset.set_item_disabled(Rules.NAMES.size(), true)
	for i in 3:
		var b = host.button_at(self, Rect2([0, 72, 168][i], 67, [68, 92, 78][i], 31),
				SECTIONS[i], _open.bind(i))
		b.add_theme_font_size_override("font_size", 13)
		host.tint(b, section == i)
	match section:
		0: _rules()
		1: _windows()
		2: _timers()
	_summary = host.text_at(self, Rect2(0, 433, 246, 61), "", 13, host.MUTED)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sync()


func select_attack(index: int) -> void:
	if Rules.SOURCES.size() > index and index >= 0:
		_from(index)
	else:
		rebuild()


func _open(index: int) -> void:
	section = index
	rebuild()


func apply_preset(index: int) -> void:
	if index >= Rules.NAMES.size():
		return
	host.tuning.apply_rules(index)
	rebuild()
	_refresh()


func _label(y: int, title: String) -> void:
	host.text_at(self, Rect2(0, y, 246, 21), title, 12, host.GOLD)


func _toggle(key: String, title: String, y: int, x := 0, width := 246) -> void:
	var box = host.check(self, Rect2(x - 4, y, width, 29), title, bool(host.tuning.values[key]))
	box.toggled.connect(func(on):
		host.tuning.values[key] = int(on)
		_sync()
		_refresh())
	_fields[key] = box


func _slider(key: String, title: String, y: int, low: int, high: int, unit: String) -> void:
	host.text_at(self, Rect2(0, y, 174, 24), title, 13)
	var value: Label = host.text_at(self, Rect2(170, y, 76, 24), "", 13, host.MINT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var control: HSlider = host.slider(self, Rect2(0, y + 23, 246, 23), low, high, 1)
	control.value = host.tuning.values[key]
	var update := func(n):
		value.text = "%d ms" % roundi(n / 0.06) if unit == "ms" else str(int(n)) + unit
	update.call(control.value)
	control.value_changed.connect(func(n):
		host.tuning.values[key] = roundi(n)
		update.call(n)
		_sync()
		_refresh())
	_fields[key] = control


func _rules() -> void:
	_toggle("cancels", "Enable cancellations", 108)
	_label(146, "REPLACE AN ATTACK WITH")
	_toggle("cancel_parry", "Parry", 171, 0, 115)
	_toggle("cancel_dodge", "Dodge", 171, 128, 116)
	_toggle("cancel_attacks", "Another attack", 203)
	_toggle("cancel_light", "Light", 234, 0, 78)
	_toggle("cancel_bash", "Bash", 234, 79, 78)
	_toggle("cancel_heavy", "Heavy", 234, 159, 87)
	_label(279, "EXCEPTIONS")
	_toggle("cancel_grip", "Dodge during grip change", 305)
	_toggle("cancel_recovery", "Cancel during recovery", 339)
	_toggle("cancel_multiple", "Allow repeated cancels", 373)


func _windows() -> void:
	_label(109, "FROM")
	var from = host.options(self, Rect2(0, 133, 246, 31), Rules.LABELS, _from)
	from.select(source)
	_label(171, "CANCEL INTO")
	var to = host.options(self, Rect2(0, 195, 246, 31), Rules.TITLES, _to)
	if Rules.SOURCES[source] in Rules.TARGETS:
		to.set_item_disabled(Rules.TARGETS.find(Rules.SOURCES[source]), true)
	to.select(target)
	_toggle(_key("allow"), "Enable this transition", 232)
	_slider(_key("prep"), "Preparation window", 269, 0, 100, "%")
	_slider(_key("wind"), "Windup window", 324, 0, 100, "%")
	_slider(_key("blend"), "Transition blend", 379, 0, 24, "ms")


func _from(index: int) -> void:
	source = index
	if Rules.SOURCES[source] == Rules.TARGETS[target]:
		target = 0
	rebuild()


func _to(index: int) -> void:
	target = index
	rebuild()


func _key(field: String) -> String:
	return Rules.key(Rules.SOURCES[source], Rules.TARGETS[target], field)


func _timers() -> void:
	_slider("dodge_cooldown", "After dodge", 111, 0, 90, "ms")
	_slider("cancel_penalty", "Extra on cancel dodge", 174, 0, 60, "ms")
	_slider("parry_delay", "Max. parry delay", 237, 0, 30, "ms")
	_slider("recovery_pct", "Recovery elapsed", 300, 0, 100, "%")
	_slider("cancel_cap", "Consecutive cancel cap", 363, 2, 5, "")


func _sync() -> void:
	var v: Dictionary = host.tuning.values
	var mode: int = host.tuning.rule_mode()
	_preset.select(mode if mode >= 0 else Rules.NAMES.size())
	if section == 0:
		for key in _fields:
			_fields[key].disabled = key != "cancels" and not v.cancels
		for key in ["cancel_light", "cancel_bash", "cancel_heavy"]:
			_fields[key].disabled = not v.cancels or not v.cancel_attacks
		_fields.cancel_grip.disabled = not v.cancels or not v.cancel_dodge
		_summary.text = "Set each attack pair in Windows. Use Timers for cooldowns and repeat limits."
	elif section == 1:
		_summary.text = "Each window starts at its phase onset. Blends finish by contact. Dodge travel starts immediately."
		if not Rules.enabled(v, Rules.SOURCES[source], Rules.TARGETS[target]):
			_summary.text = "Inactive. Enable this transition and its replacement under Rules."
	else:
		_summary.text = "Parry delay scales with windup. Recovery and repeat limits require their switches under Rules."
		_fields.recovery_pct.editable = bool(v.cancel_recovery)
		_fields.cancel_cap.editable = bool(v.cancel_multiple)
	if not v.cancels:
		_summary.text = "Cancels off. Normal combos and the recovery buffer still work."
	if not v.refined:
		_summary.text = "Previous moveset. Enable Refined in F3 → Cancellations → Rules."


func _refresh() -> void:
	if host.testing:
		host.live._view()
	host._refresh()
