extends "res://tools/combat_lab_beta/chrome.gd"
## Shared, session-only overrides. Changing a control never writes Config.
const Stage := preload("res://tools/combat_lab_beta/training_stage.gd")
const Trial := Stage.Trial
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
const SECTIONS := ["Speed", "Damage", "Weight", "Effects", "Debug", "Stats"]
var rig: Stage
var v: Dictionary
var tab := 0
var tabs := []
var controls := {}
var content: Chrome
var readout: Label
var summary: Label
var apply_button: Button
var section_keys := []
var restore: Button
var opponent: String:
	get: return "Group" if rig.encounter else "Knight" if rig.duelling else ("NPC" if rig.study else "Dummy")


func _ready() -> void:
	v = rig.opts
	surface(Rect2(0, 0, 314, 548))
	label(self, Rect2(14, 6, 166, 35), "TEST SETTINGS", 13, DIM)
	restore = button(self, Rect2(189, 8, 111, 28), "Reset group", _restore)
	restore.add_theme_font_size_override("font_size", 12)
	for i in SECTIONS.size():
		var b := button(self, Rect2(12 + i % 3 * 98, 44 + i / 3 * 35, 94, 31), SECTIONS[i], select.bind(i))
		tabs.append(b)
	select(0)


func select(index: int) -> void:
	get_viewport().gui_release_focus()
	tab = index
	restore.text = "Reset round" if tab == 5 else "Reset group"
	for i in tabs.size():
		tint(tabs[i], i == tab)
	if content:
		content.hide()
		content.queue_free()
	content = Chrome.new()
	put(self, content, Rect2(0, 120, 314, 425))
	controls.clear()
	section_keys.clear()
	readout = null
	summary = null
	match tab:
		0:
			_slider("speed", "Global speed", 0, 5, 200, 5)
			_slider("player_move", "Your movement", 55, 0, 200, 5)
			_slider("player_attack", "Your attacks", 110, 10, 200, 5)
			_slider("dummy_move", opponent + " movement", 165, 0, 200, 5)
			_slider("dummy_attack", opponent + " attacks", 220, 10, 200, 5)
			if rig.duelling:
				_info(282, "Global speed changes the entire match. Movement changes footwork. Attack speed also changes guard timing.", 100)
			elif rig.study or rig.encounter:
				_info(282, "Global speed includes timed effects. NPC movement changes chase speed or the pace of a daily routine. The NPC attacks slider adjusts windup and recovery.", 100)
			else:
				_info(282, "Global speed changes the entire simulation, including effects. Dummy movement controls closing the gap and returning home.", 100)
			readout = label(content, Rect2(15, 382, 286, 30), "", 13, MINT)
		1:
			_slider("dealt", "You deal", 0, 0, 300, 5)
			_slider("dummy_taken", opponent + " receives", 51, 0, 300, 5)
			_slider("dummy_dealt", opponent + " deals", 102, 0, 300, 5)
			_slider("taken", "You receive", 153, 0, 300, 5)
			_slider("armor", opponent + " armour reduction", 204, 0, 90, 5)
			_check("ignore_armor", "Ignore " + opponent.to_lower() + " armour", 260)
			_check("criticals", "Every fifth hit deals 1.5×", 294)
			readout = _info(335, "", 84, MINT)
		2:
			_slider("weight", "Carried weight", 0, 0, 200, 1, "kg")
			_slider("capacity", "Carrying capacity", 58, 1, 200, 1, "kg")
			content.surface(Rect2(12, 125, 290, 143), RAISED)
			readout = _info(134, "", 132, INK)
			_info(286, "More weight slows walking, shortens dodges and raises stamina costs. The penalty stops growing at capacity. Swing speed stays the same.", 130)
		3: _effects()
		4:
			_check("invulnerable", "Ignore damage to player", 0)
			_check("endless", "Unlimited player health", 36)
			_check("unlimited", "Unlimited player stamina", 72)
			_check("effects", "Enable status effects", 108)
			if not rig.study and not rig.encounter: _check("cue", "Show parry direction", 144)
			_check("grid", "Show distance rings", 180)
			if rig.duelling:
				_info(220, "Use Tab to lock onto the knight.", 29)
			elif rig.encounter:
				_info(220, "Effects apply to each living enemy.", 29)
			elif rig.study:
				_info(220, "Range rings are in NPC setup.", 29)
			else:
				_check("volumes", "Show dummy reach", 216)
			_check("numbers", "Show damage numbers", 252)
			_info(300, "Unlimited health still records damage. Ignore damage makes incoming hits count as zero. Each floor ring marks one metre.", 110)
		5:
			readout = _info(0, "", 310, INK)
			_info(314, "Damage includes status effects. Stamina spent includes costs even with unlimited stamina. Reset the arena to start a new round.", 104)
	update_values()


func _info(y: float, words: String, h: float, color := DIM) -> Label:
	var item := label(content, Rect2(16, y, 282, h), words, 14, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return item


func _check(key: String, title: String, y: float) -> void:
	var box := CheckBox.new()
	box.text = title
	box.button_pressed = v[key]
	box.add_theme_font_size_override("font_size", 14)
	put(content, box, Rect2(12, y, 294, 32))
	box.toggled.connect(func(on):
		v[key] = on
		if key == "effects" and not on: rig.trial.active.clear()
		update_values())
	controls[key] = box
	section_keys.append(key)


func _slider(key: String, title: String, y: float, low: float, high: float, step: float, unit := "%") -> void:
	var compact := tab == 3
	var h := 34 if compact else 47
	var caption := label(content, Rect2(15, y, 183, 28 if not compact else h), title, 13)
	caption.tooltip_text = title
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.value = v[key]
	bar.add_theme_stylebox_override("slider", style(Color("304356"), 3, 3))
	bar.add_theme_stylebox_override("grabber_area", style(MINT.darkened(0.12), 3, 3))
	bar.add_theme_stylebox_override("grabber_area_highlight", style(MINT, 3, 3))
	put(content, bar, Rect2(111, y + 3, 89, 28) if compact else Rect2(16, y + 24, 178, 21))
	var field := SpinBox.new()
	field.suffix = unit
	field.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	field.get_line_edit().select_all_on_focus = true
	field.get_line_edit().add_theme_font_size_override("font_size", 13)
	field.get_line_edit().add_theme_color_override("font_color", MINT)
	field.get_line_edit().add_theme_stylebox_override("normal", style(Color("0a1620"), 4, 4))
	put(content, field, Rect2(208, y + (1 if compact else 7), 92, 31))
	bar.share(field)
	bar.value_changed.connect(func(n):
		v[key] = n
		update_values())
	controls[key] = field
	section_keys.append(key)


func _restore() -> void:
	if tab == 5:
		rig.restart()
	else:
		for key in section_keys:
			v[key] = Trial.BASE[key]
		if tab == 3:
			for key in ["power", "duration", "interval", "tick_damage", "stacks"]:
				v[key] = Trial.BASE[key]
			rig.trial.active.clear()
	select(tab)


func _effects() -> void:
	section_keys.append_array(["target", "effect"])
	controls.target = options(content, Rect2(12, 0, 111, 33), ["Player", opponent], v.target, func(i):
		v.target = i
		update_values())
	controls.effect = options(content, Rect2(129, 0, 172, 33), Trial.EFFECTS, v.effect, func(i):
		v.effect = i
		select(3))
	_slider("duration", "Duration", 42, 0.5, 60, 0.5, "s")
	if v.effect != 5:
		_slider("power", "Magnitude", 79, 0, 300, 5)
	if v.effect in [0, 1, 2, 7, 8]:
		_slider("interval", "Tick interval", 116, 0.1, 10, 0.1, "s")
		_slider("tick_damage", "Base / tick", 153, 1, 100, 1, "pts")
		_slider("stacks", "Stacks", 190, 1, 10, 1, "×")
	else:
		_info(129, "100% slow stops movement or attacks completely. Weakness reduces direct damage. Stun stops all actions.", 100)
	content.surface(Rect2(12, 231, 290, 80), RAISED)
	readout = _info(238, "", 72, INK)
	apply_button = button(content, Rect2(12, 318, 140, 34), "Apply effect", rig.trial.apply)
	tint(apply_button, true)
	button(content, Rect2(158, 318, 144, 34), "Remove effect", func(): rig.trial.active.erase(v.target * 10 + v.effect))
	summary = _info(361, "", 61, MINT)


func update_values() -> void:
	if not readout: return
	var t := rig.trial
	match tab:
		0:
			readout.text = "Movement    You %d%%   ·   %s %d%%" % [t.movement(0) * 100, opponent, t.movement(1) * 100]
		1:
			var reduction: float = 1 if v.ignore_armor else 1 - v.armor / 100.0
			readout.text = "Direct damage before critical hits\nYou deal %.2f×   ·   %s deals %.2f×" % [
				v.dealt * v.dummy_taken * reduction * t.factor(0, 6) / 10000.0,
				opponent, v.taken * v.dummy_dealt * t.factor(1, 6) / 10000.0]
		2:
			var f := t.load_ratio()
			readout.text = "Load    %d%% of capacity\nWalk speed     %d%%\nDodge distance     %d%%\nStamina cost     %d%%\nAttack speed     100%%" % [
				v.weight * 100 / float(v.capacity), 100 - 50 * f, 100 - 30 * f, 100 + 25 * f]
		3:
			var e := t.calculate()
			if v.effect in [0, 1, 2, 7, 8]:
				readout.text = "%d ticks  ×  %s points\n%s total    ·    %s / second\nFirst tick after %s s" % [
					e.ticks, String.num(e.amount, 2), String.num(e.total, 2), String.num(e.dps, 2), String.num(v.interval, 1)]
			else:
				readout.text = "Stunned for %s seconds" % v.duration if v.effect == 5 else "%s\n%d%% reduction for %s seconds" % [
					Trial.EFFECTS[v.effect], mini(v.power, 100), v.duration]
			apply_button.disabled = not v.effects or t.finished or (v.target == 1 and v.effect == 8)
			var key: int = v.target * 10 + v.effect
			summary.text = "Apply again to restart the timer." if t.active.has(key) else "Apply while paused, then start to see the effect."
			if t.active.has(key): summary.text = "%s   ·   %.1f s left" % [Trial.EFFECTS[v.effect], t.active[key].remaining / 60000.0]
			if v.effect == 8 and v.target == 1: summary.text = "Select Player to drain stamina."
			if v.effect == 8 and v.target == 0 and v.unlimited: summary.text = "Turn off unlimited stamina in Debug to see your stamina drop."
			if v.effect == 7 and (v.dummy_endless if v.target else v.endless): summary.text = "Turn off unlimited health for this target to see healing."
			if rig.study and rig.study.resident and v.target == 1:
				apply_button.disabled = true
				summary.text = "This NPC has no combat effects. Select Player instead."
			if not v.effects: summary.text = "Enable status effects under Debug."
		5:
			readout.text = "ROUND    ·    %.1f seconds\n\nDamage dealt     %.1f\nDamage received     %.1f\nDamage per second     %.1f\nStamina spent     %.1f\n\nAttacks started     %d\nSuccessful hits     %d\nParries     %d\nDodges     %d\nCancellations     %d" % [
				t.elapsed / 60.0, t.damage[0], t.damage[1], t.damage[0] * 60 / maxf(1, t.elapsed), t.spent, t.attempts, t.hits[0], t.parries, t.dodges, t.cancels]
