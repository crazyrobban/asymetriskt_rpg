extends "res://tools/combat_lab_beta/chrome.gd"
## Playtest owns an isolated live scene. Hidden pages never advance the arena.
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
const Stage := preload("res://tools/combat_lab_beta/training_stage.gd")
const StageScene := preload("res://tools/combat_lab_beta/training_stage.tscn")
const Trial := Stage.Trial
const Settings := preload("res://tools/combat_lab_beta/test_settings.gd")
const EncounterSetup := preload("res://tools/combat_lab_beta/encounter_setup.gd")
signal inspect_npc(id: String)
const FighterSetup := preload("res://tools/combat_lab_beta/fighter_setup.gd")
var fighters := FighterSetup.new()
var player_toggle: Button
var editing_player := false
var camera_choices := [0, 1, 1, 1]
var captured := false
var saved_health := true
var match_health := [false, false]
const Browser := preload("res://tools/combat_lab_beta/npc_browser.gd")
const Monitor := preload("res://tools/combat_lab_beta/behaviour_monitor.gd")
var browser := Browser.new()
var monitor := Monitor.new()
var show_monitor := true
var refresh_npc := true
var monitor_toggle: Button
var dummy_health := true
var help_rows := []
const A := Stage.Action
var rig: Stage
var v: Dictionary
var source := {}
var running := false
var page := 0
var full := false
var left_open := true
var right_open := true
var tabs := []
var holder := SubViewportContainer.new()
var settings := Settings.new()
var tags := []
var groups := EncounterSetup.new()
var setup_panel: Chrome
var controls := {}
var toolbar: Chrome
var header: Chrome
var left_toggle: Button
var right_toggle: Button
var play: Button
var trigger: Button
var state_label: Label
var cue: Label
var health := []
var hp_bars := []
var energy: ColorRect
var energy_text: Label
var effects: Label
var round_info: Label
var info: Label
var shortcuts: Label
var numbers := []
var cam_menu: OptionButton
var speed_menu: OptionButton
var focus_play: Button
var exit_button: Button
var guide: Panel
var help_button: Button
const RATES := [10, 25, 50, 75, 100, 150, 200]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	surface(Rect2(0, 54, 1280, 666), Color("080f17"))
	header = Chrome.new()
	put(self, header, Rect2(0, 0, 1280, 104))
	header.mouse_filter = MOUSE_FILTER_IGNORE
	var top := label(header, Rect2(699, 0, 396, 54), "PLAYTEST    /    Draft preview   ·   Temporary settings", 14, DIM)
	top.name = "DraftTitle"
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.surface(Rect2(0, 56, 1280, 48), Color("142332"))
	# Keep existing page ids while placing Sparring beside Training dummy.
	for i in 4:
		var x: int = [12, 286, 412, 171][i]
		var w: int = [153, 120, 110, 109][i]
		tabs.append(button(header, Rect2(x, 63, w, 34),
			["Training dummy", "NPC testing", "Encounter", "Sparring"][i], select.bind(i)))
	state_label = label(header, Rect2(532, 56, 211, 48), "", 13, MINT)
	left_toggle = button(header, Rect2(869, 63, 128, 34), "Dummy setup", _collapse.bind(true))
	right_toggle = button(header, Rect2(1136, 63, 132, 34), "Test settings", _collapse.bind(false))
	monitor_toggle = button(header, Rect2(1004, 63, 125, 34), "Behaviour", _panel.bind(true))
	player_toggle = button(header, Rect2(750, 63, 112, 34), "Player", _player)
	holder.stretch = true
	put(self, holder, Rect2(258, 106, 706, 548))
	holder.gui_input.connect(_mouse)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	holder.add_child(view)
	rig = StageScene.instantiate()
	view.add_child(rig)
	v = rig.opts
	fighters.rig = rig
	put(self, fighters, Rect2(0, 106, 256, 548))
	rig.fighter_setup = fighters.values
	fighters.changed.connect(func():
		_reset()
		settings.select(settings.tab))
	settings.rig = rig
	put(self, settings, Rect2(966, 106, 314, 548))
	put(self, browser, Rect2(0, 106, 256, 548))
	put(self, monitor, Rect2(966, 106, 314, 548))
	browser.chosen.connect(_load_npc)
	browser.detection_changed.connect(func():
		if rig.study.dead: return
		rig.study.note("Sneaking enabled" if browser.setup.sneak else "Sneaking disabled")
		rig.study._sync_player()
		rig.study._observe()
		rig.update_view())
	browser.reset_subject.connect(_reset_subject)
	browser.inspect_config.connect(inspect_npc.emit)
	_hud()
	_dummy()
	_toolbar()
	put(self, groups, Rect2(0, 106, 256, 548))
	groups.changed.connect(_reset)
	for i in Stage.Encounter.MAX_COUNT:
		var tag := button(holder, Rect2(0, 0, 43, 26), "#%d" % (i + 1), _inspect.bind(i))
		tag.add_theme_font_size_override("font_size", 12)
		tag.hide()
		tags.append(tag)
	groups.hide()
	help_button = button(header, Rect2(1111, 10, 157, 34), "Controls   H", _help)
	_build_guide()
	get_window().focus_exited.connect(pause)


func _build_guide() -> void:
	guide = surface(Rect2(0, 0, 1280, 720), Color("040912bb"))
	var card := Chrome.new()
	put(guide, card, Rect2(329, 95, 622, 530))
	card.surface(Rect2(0, 0, 622, 530))
	label(card, Rect2(24, 14, 380, 36), "Playtest   /   Controls", 19, MINT)
	button(card, Rect2(466, 15, 132, 34), "Close   Esc", _help)
	var rows := [
		["W A S D", "Move while facing your opponent."],
		["Left click", "Light attack. Hold W for overhead or S for bash."],
		["F   /   Q", "Heavy attack   /   Underhand"],
		["A, D or W + right click", "Parry from the left, right or above. Follow the cue."],
		["Right click after parrying", "Kick before the counter window closes."],
		["Direction + Space", "Dodge in the direction you are holding."],
		["T", "Make the dummy attack once. Try 0.5× to practise."],
		["P   /   Right arrow", "Start or pause   /   Advance one simulation tick"],
		["R", "Restart the round with your current test settings."],
		["B   /   Esc", "Change camera   /   Pause and release the mouse"],
		["Tab   /   Middle click", "Gameplay camera   ·   Lock on / release target"],
	]
	for i in rows.size():
		var y := 62 + i * 36
		if i % 2 == 0: card.surface(Rect2(16, y, 590, 36), RAISED)
		label(card, Rect2(25, y, 196, 36), rows[i][0], 14, GOLD)
		help_rows.append(label(card, Rect2(222, y, 383, 36), rows[i][1], 14))
	label(card, Rect2(24, 470, 576, 42), "Click inside the arena to attack. Opening this guide pauses the round.\nShift  Sprint    ·    V  Walk    ·    C  Sneak    ·    Double-tap A or D to dodge.", 14, DIM)
	guide.hide()


func _help() -> void:
	get_viewport().gui_release_focus()
	pause()
	help_rows[0].text = "Move relative to the camera. Tab locks on." if rig.camera_mode == 1 else "Move while facing your opponent."
	help_rows[3].text = "Time right click with a direction as the swing lands." if page else "Parry from the left, right or above. Follow the cue."
	help_rows[6].text = "Alert an idle enemy or trigger a stationary attack." if page else "Make the dummy attack once. Try 0.5× to practise."
	if rig.encounter: help_rows[6].text = "Cycle enemies. Middle click releases a gameplay lock."
	if rig.study and rig.study.resident: help_rows[6].text = "Move close to the NPC or back away to test reactions."
	if rig.duelling:
		help_rows[3].text = "Match the guard cue. S covers a rising cut."
		help_rows[6].text = "Lock onto the knight or release the target."
	if rig.sword:
		help_rows[1].text = "Sweeping cut. Hold W for an overhead."
		help_rows[2].text = "Overhead   /   Sweeping cut"
	else:
		help_rows[1].text = "Light attack. Hold W for overhead or S for bash."
		help_rows[2].text = "Heavy attack   /   Underhand"
	guide.visible = not guide.visible


func enter(draft: Dictionary) -> void:
	show()
	if source != draft:
		refresh_npc = true
		if source.is_empty() or fighters.values.player_stamina == source.balance.capacity:
			fighters.values.player_stamina = draft.balance.capacity
		source = draft.duplicate(true)
		rig.restore(source)
		if page in [0, 2, 3]: rig.restart()
	select(page)


func leave() -> void:
	pause()
	full = false
	hide()


func pause() -> void:
	running = false
	_capture(false)


func _capture(on: bool) -> void:
	if captured == on: return
	captured = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	if not on: rig.body.dodge.clear_taps()


func _exit_tree() -> void:
	if captured: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _camera(index: int) -> void:
	camera_choices[page] = index
	cam_menu.select(index)
	rig.set_camera(index)
	_capture(running and index == 1)
	shortcuts.text = "Mouse  Look    ·    Tab  Lock    ·    Esc  Pause\nShift  Sprint    ·    V  Walk    ·    C  Sneak    ·    H  Help" if index == 1 else "Middle drag to orbit    ·    Scroll to zoom\nP   Pause    ·    B   Camera    ·    H   Controls"


func _player() -> void:
	if editing_player and left_open:
		left_open = false
	else:
		left_open = true
		editing_player = true
		fighters.show_setup(true)
	_layout()


func select(index: int) -> void:
	get_viewport().gui_release_focus()
	pause()
	guide.hide()
	if index != page:
		editing_player = false
		if index in [2, 3]: show_monitor = true
	if rig.encounter and index != 2:
		v.dummy_endless = dummy_health
		rig.set_encounter({})
		settings.select(settings.tab)
	if rig.duelling and index != 3:
		match_health = [v.endless, v.dummy_endless]
		v.endless = saved_health
		v.dummy_endless = dummy_health
		rig.leave_match()
		rig.restore(source)
		rig.restart()
		settings.select(settings.tab)
	page = index
	full = false
	for i in tabs.size():
		tint(tabs[i], i == page)
	monitor.group_mode(page == 2)
	if page == 2:
		if not rig.encounter:
			if not rig.study: dummy_health = v.dummy_endless
			rig.set_encounter(groups.setup)
			settings.select(settings.tab)
	elif page == 3:
		if not rig.duelling:
			saved_health = v.endless
			if not rig.study: dummy_health = v.dummy_endless
			rig.set_match(fighters.values)
			v.endless = match_health[0]
			v.dummy_endless = match_health[1]
			settings.select(settings.tab)
		fighters.show_setup(editing_player)
	elif page == 1:
		if not rig.study: dummy_health = v.dummy_endless
		browser.edits = source.npcs
		if refresh_npc or not rig.study:
			browser.refresh(true)
			refresh_npc = false
	elif rig.study:
		v.dummy_endless = dummy_health
		rig.set_study({})
		settings.select(settings.tab)
	_camera(camera_choices[page])
	_layout()


func _load_npc() -> void:
	pause()
	var typing := browser.search.has_focus()
	var caret := browser.search.caret_column
	rig.set_study(browser.setup)
	settings.select(settings.tab)
	_layout()
	if typing:
		browser.search.grab_focus()
		browser.search.caret_column = caret


func _reset_subject() -> void:
	pause()
	rig.study.restart(false)
	rig.update_view()
	_refresh()


func _panel(behaviour: bool) -> void:
	if behaviour == show_monitor: right_open = not right_open
	else: right_open = true
	show_monitor = behaviour
	_layout()


func _collapse(left: bool) -> void:
	if page != 0 and not left:
		_panel(false)
		return
	if left and editing_player:
		editing_player = false
		left_open = true
		if page == 3: fighters.show_setup(false)
	elif left: left_open = not left_open
	else: right_open = not right_open
	_layout()


func _layout() -> void:
	header.visible = not full
	left_toggle.text = ["Dummy setup", "NPC setup", "Groups", "Opponent"][page]
	monitor_toggle.visible = page != 0
	tint(left_toggle, left_open and not editing_player)
	tint(player_toggle, left_open and editing_player)
	tint(right_toggle, right_open and (page == 0 or not show_monitor))
	tint(monitor_toggle, right_open and show_monitor)
	fighters.visible = left_open and not full and (editing_player or page == 3)
	setup_panel.visible = left_open and not full and page == 0 and not editing_player
	groups.visible = left_open and not full and page == 2 and not editing_player
	browser.visible = left_open and not full and page == 1 and not editing_player
	monitor.visible = right_open and not full and page != 0 and show_monitor
	settings.visible = right_open and not full and (page == 0 or (page != 0 and not show_monitor))
	toolbar.visible = not full
	var x := 258 if left_open and not full else 0
	var right := 964 if settings.visible or monitor.visible else 1280
	var w := right - x
	var h := 720 if full else 548
	holder.position = Vector2(x, 0 if full else 106)
	holder.size = Vector2(w, h)
	health[1].position.x = w - 184
	cue.position = Vector2(12, h - 49)
	cue.size.x = w - 24
	effects.position = Vector2(12, h - 81)
	effects.size.x = w - 24
	round_info.position = Vector2(w / 2 - 132, 13)
	exit_button.position = Vector2(w - 177, 64)
	exit_button.visible = full
	focus_play.position = Vector2(w - 307, 64)
	focus_play.visible = full
	rig.update_view()
	_refresh()


func _meter(x: float, title: String, color: Color) -> void:
	var box := label(holder, Rect2(x, 12, 172, 37), title, 13, INK)
	box.add_theme_stylebox_override("normal", style(Color("0b1825ec")))
	box.mouse_filter = MOUSE_FILTER_IGNORE
	health.append(box)
	var bar := ColorRect.new()
	bar.color = color
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	put(box, bar, Rect2(6, 32, 160, 4))
	hp_bars.append(bar)


func _hud() -> void:
	_meter(12, "Player", MINT)
	_meter(520, "Dummy", GOLD)
	energy_text = label(holder, Rect2(12, 52, 172, 31), "", 12, INK)
	energy_text.add_theme_stylebox_override("normal", style(Color("0b1825ec")))
	energy = ColorRect.new()
	energy.color = Color("89bfff")
	energy.mouse_filter = MOUSE_FILTER_IGNORE
	put(energy_text, energy, Rect2(6, 26, 160, 3))
	round_info = label(holder, Rect2(210, 14, 264, 31), "", 13, INK)
	cue = label(holder, Rect2(0, 0, 600, 36), "", 15, GOLD)
	effects = label(holder, Rect2(0, 0, 600, 28), "", 13, MINT)
	for item in [cue, round_info, effects]:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.add_theme_stylebox_override("normal", style(Color("0b1825da")))
	for item in [energy_text, cue, round_info, effects]:
		item.mouse_filter = MOUSE_FILTER_IGNORE
	for i in 2:
		var num := label(holder, Rect2(0, 0, 96, 36), "", 21, GOLD)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.mouse_filter = MOUSE_FILTER_IGNORE
		numbers.append(num)
	exit_button = button(holder, Rect2(0, 0, 165, 34), "Esc   Exit full screen", _fullscreen)
	focus_play = button(holder, Rect2(0, 0, 122, 34), "Start", _play)


func _dropdown(key: String, title: String, values: Array, top: int) -> void:
	label(setup_panel, Rect2(14, top, 210, 22), title, 12, DIM)
	controls[key] = options(setup_panel, Rect2(12, top + 23, 232, 33), values, v[key], _choice.bind(key))


func _choice(index: int, key: String) -> void:
	v[key] = index
	if key == "weapon":
		v.move = 0
	if key in ["move", "weapon", "side"]:
		v.gap = Stage.Knight.mark({"knight_weapon": v.weapon, "knight_attack": v.move, "knight_side": v.side, "grip": rig.tuning.values.grip}).x
	_dummy()
	_reset()


func _spin(key: String, title: String, top: int, low: float, high: float, unit: String) -> void:
	label(setup_panel, Rect2(14, top, 126, 34), title, 14)
	var field := SpinBox.new()
	field.min_value = low
	field.max_value = high
	field.step = 0.05
	field.value = v[key]
	field.suffix = unit
	field.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	field.get_line_edit().select_all_on_focus = true
	field.get_line_edit().add_theme_font_size_override("font_size", 14)
	field.get_line_edit().add_theme_color_override("font_color", MINT)
	field.get_line_edit().add_theme_stylebox_override("normal", style(Color("091520"), 4, 4))
	put(setup_panel, field, Rect2(138, top, 105, 34))
	field.value_changed.connect(func(value):
		v[key] = value
		if key == "gap":
			_reset()
		else:
			rig.waiting = roundi(value * 60))
	controls[key] = field


func _dummy() -> void:
	if setup_panel:
		setup_panel.hide()
		setup_panel.queue_free()
	controls.clear()
	setup_panel = Chrome.new()
	put(self, setup_panel, Rect2(0, 106, 256, 548))
	setup_panel.surface(Rect2(0, 0, 256, 548))
	label(setup_panel, Rect2(14, 4, 184, 35), "DUMMY SETUP", 13, DIM)
	button(setup_panel, Rect2(170, 7, 74, 28), "Reset", _defaults).add_theme_font_size_override("font_size", 12)
	_dropdown("behavior", "BEHAVIOUR", Trial.BEHAVIORS, 44)
	_dropdown("weapon", "WEAPON", ["Great axe", "Great sword"], 109)
	_dropdown("move", "ACTION", Trial.ATTACKS[v.weapon], 174)
	_dropdown("side", "ATTACK DIRECTION", ["From your right", "From your left"], 239)
	if v.move == 1 and v.behavior != 2:
		controls.side.set_item_text(v.side, "From above")
		controls.side.disabled = true
	_spin("gap", "Starting gap", 308, 1, 6, "m")
	_spin("delay", "Repeat delay", 349, 0, 10, "s")
	controls.delay.editable = v.behavior in [1, 2]
	var keys := ["face", "follow", "return_home", "dummy_endless"]
	var titles := ["Face player", "Close the gap", "Return to starting point", "Unlimited dummy health"]
	for i in keys.size():
		var box := CheckBox.new()
		box.add_theme_font_size_override("font_size", 14)
		box.text = titles[i]
		var key: String = keys[i]
		box.button_pressed = v[key]
		box.toggled.connect(_toggle_option.bind(key))
		put(setup_panel, box, Rect2(10, 393 + i * 36, 235, 32))
		controls[key] = box
	setup_panel.visible = page == 0 and left_open and not full


func _toggle_option(on: bool, key: String) -> void:
	v[key] = on
	if on and key in ["follow", "return_home"]:
		var other := "return_home" if key == "follow" else "follow"
		v[other] = false
		controls[other].set_pressed_no_signal(false)


func _defaults() -> void:
	for key in controls:
		v[key] = Trial.BASE[key]
	_dummy()
	_reset()


func _toolbar() -> void:
	toolbar = Chrome.new()
	put(self, toolbar, Rect2(0, 656, 1280, 64))
	toolbar.surface(Rect2(0, 0, 1280, 64))
	play = button(toolbar, Rect2(12, 13, 118, 38), "Start", _play)
	tint(play, true)
	button(toolbar, Rect2(137, 13, 107, 38), "Reset   R", _reset)
	trigger = button(toolbar, Rect2(251, 13, 153, 38), "Trigger dummy   T", _trigger)
	button(toolbar, Rect2(411, 13, 89, 38), "Step   →", _step)
	speed_menu = options(toolbar, Rect2(507, 13, 94, 38), ["0.1×", "0.25×", "0.5×", "0.75×", "1×", "1.5×", "2×", "Custom"], 4, _speed)
	speed_menu.set_item_disabled(7, true)
	cam_menu = options(toolbar, Rect2(608, 13, 148, 38), ["Orbit camera", "Gameplay", "Top down"], 0, _camera)
	shortcuts = label(toolbar, Rect2(768, 6, 358, 52), "Middle drag to orbit    ·    Scroll to zoom\nP   Pause    ·    H   Controls", 12, DIM)
	button(toolbar, Rect2(1127, 13, 141, 38), "Full screen", _fullscreen)


func _speed(index: int) -> void:
	if index >= RATES.size(): return
	v.speed = RATES[index]
	settings.select(settings.tab)


func _play() -> void:
	get_viewport().gui_release_focus()
	if rig.trial.finished:
		rig.restart()
	running = not running
	_capture(running and rig.camera_mode == 1)
	_refresh()


func _reset() -> void:
	pause()
	rig.restart()
	_refresh()


func _trigger() -> void:
	get_viewport().gui_release_focus()
	if rig.encounter:
		rig.encounter.cycle()
		_refresh()
		return
	if rig.duelling:
		if rig.body.target_lock.target: rig.body.target_lock.clear()
		else: rig.body.target_lock.cycle()
		return
	if rig.study:
		if trigger.disabled: return
		rig.study.trigger()
		running = true
		return
	if rig.trial.finished or rig.attacking: return
	if v.behavior == 0:
		v.behavior = 3
		controls.behavior.select(3)
	rig.command = true
	running = true


func _step() -> void:
	pause()
	rig.tick_world()
	rig.update_view()
	_refresh()


func _fullscreen() -> void:
	get_viewport().gui_release_focus()
	full = not full
	_layout()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not captured: return
	if event is InputEventMouseMotion:
		if not rig.body.target_lock.target: rig.body.look(event.screen_relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_MIDDLE: rig.body.target_lock.clear()
			else: _mouse(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.physical_keycode == KEY_TAB:
			rig.body.target_lock.cycle()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("move_left"): rig.body.tap_direction(-1)
		elif event.is_action_pressed("move_right"): rig.body.tap_direction(1)


func _mouse(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		rig.orbit -= event.relative.x * 0.008
		rig.tilt = clampf(rig.tilt + event.relative.y * 0.006, -0.02, 1.15)
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().gui_release_focus()
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: rig.zoom = maxf(2.6, rig.zoom - 0.35)
			MOUSE_BUTTON_WHEEL_DOWN: rig.zoom = minf(10, rig.zoom + 0.35)
			MOUSE_BUTTON_LEFT: _act(rig.left_click_action(rig._axis()))
			MOUSE_BUTTON_RIGHT:
				if rig.can_kick():
					_act(A.KICK)
				elif not rig._axis().is_zero_approx():
					_act(A.PARRY)
				else:
					rig.trial.say("Hold A, D or W and right click to parry")


func _act(move: int) -> void:
	if rig.trial.finished: return
	running = true
	rig.request(move, rig._axis())


func key_press(key: Key) -> void:
	if guide.visible:
		if key in [KEY_H, KEY_ESCAPE]: _help()
		return
	match key:
		KEY_H: _help()
		KEY_ESCAPE:
			pause()
			if full: _fullscreen()
		KEY_P: _play()
		KEY_RIGHT: _step()
		KEY_T: _trigger()
		KEY_U:
			if rig.lab_profile:
				rig.lab_profile.use_item(rig)
				_refresh()
		KEY_R: _reset()
		KEY_Q: _act(A.DRAW)
		KEY_F: _act(A.HEAVY)
		KEY_SPACE:
			if not rig._axis().is_zero_approx(): _act(A.DODGE)
		KEY_B: _camera((rig.camera_mode + 1) % 3)


func _physics_process(delta: float) -> void:
	if not is_visible_in_tree() or not rig: return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		pause()
	_capture(running and rig.camera_mode == 1)
	if rig.study: v.dummy_endless = browser.setup.endless
	if running:
		rig.simulate(delta)
		if rig.trial.finished: pause()
	else:
		rig.update_view()
	_refresh()


func _refresh() -> void:
	if not play: return
	var t := rig.trial
	play.text = "Restart" if t.finished else ("Pause   P" if running else "Start   P")
	focus_play.text = play.text
	var speed := RATES.find(int(v.speed))
	speed_menu.select(speed if speed != -1 else 7)
	var state := "RUNNING" if running else ("PAUSED" if t.elapsed else "READY")
	if t.finished: state = "ROUND OVER"
	state_label.text = "%s     /     %.2f×     /     %.1f s" % [state, v.speed / 100.0, t.elapsed / 60.0]
	var study := rig.study
	_refresh_tags()
	if rig.encounter:
		if monitor.visible: monitor.refresh_encounter(rig.encounter)
		trigger.text = "Next target   T"
		trigger.disabled = t.finished
	elif rig.duelling:
		if monitor.visible: monitor.refresh_knight(rig.duel)
		trigger.text = "Unlock   T" if rig.body.target_lock.target else "Lock on   T"
		trigger.disabled = rig.camera_mode != 1 or t.finished
	elif study:
		if study.enemy and browser.controls_by_key.has("sneak"):
			browser.controls_by_key.sneak.set_pressed_no_signal(browser.setup.sneak)
		if monitor.visible: monitor.refresh(study)
		trigger.text = "Trigger attack   T" if browser.setup.fixed else "Alert NPC   T"
		trigger.disabled = t.finished
		if study.resident:
			trigger.text = "Back away   T" if study.nearby() else "Approach   T"
			trigger.disabled = t.finished or rig.action != A.IDLE
		elif not t.finished:
			if browser.setup.fixed:
				trigger.disabled = browser.setup.attack == 2 or study.enemy.state in [study.State.SWING, study.State.RECOVER]
			else: trigger.disabled = study.enemy.state != study.State.IDLE
	else:
		trigger.text = "Trigger dummy   T"
		trigger.disabled = rig.attacking or t.finished
	for i in 2:
		var unlimited: bool = v.dummy_endless if i else v.endless
		var who: String = settings.opponent if i else "Player"
		health[i].text = who + ("    ∞ HP" if unlimited else "    %d / %d HP" % [ceili(t.hp[i]), t.hp_cap[i]])
		hp_bars[i].visible = not (i == 1 and study and study.resident)
		if not hp_bars[i].visible: health[i].text = study.title
		hp_bars[i].size.x = 160.0 * t.hp[i] / t.hp_cap[i]
		var num: Label = numbers[i]
		num.visible = v.numbers and t.flash[i] > 0
		if num.visible:
			var pos: Vector3 = rig.target.position if i else rig.actor.position
			if rig.encounter and i: pos = rig.encounter.last_point
			num.position = holder.get_child(0).get_camera_3d().unproject_position(pos + Vector3.UP * (2.05 + (38 - t.flash[i]) * 0.01)) - Vector2(48, 0)
			num.text = "−" + String.num(t.last_amount[i], 1)
	energy.size.x = 160.0 * t.stamina / t.maximum
	energy_text.text = "Stamina    " + ("Unlimited" if v.unlimited else "%d / %d" % [t.stamina, t.maximum])
	var title: String = Stage.action_title(rig.action) if rig.action in Stage.SOURCES else rig.NAMES[rig.action]
	if rig.sword and rig.action == A.LIGHT: title = "Sweeping cut"
	round_info.text = "%.2f m     ·     %s" % [rig.actor.position.distance_to(rig.target.position), title]
	cue.text = rig.cue_text() if running or t.finished else "Click to attack    ·    F  Heavy    ·    Q  Underhand    ·    WASD  Move"
	if rig.duelling or rig.sword or rig.encounter:
		if not running and not t.finished:
			cue.text = "P  Resume   ·   →  Step   ·   H  Controls" if t.elapsed else "P  Start   ·   B  Camera   ·   H  Controls   ·   Esc  Pause"
	elif study:
		if not running and not t.finished:
			cue.text = "P  Start   ·   WASD  Move   ·   Tab  Lock   ·   H  Controls" if not t.elapsed else "Paused   ·   P  Resume   ·   →  Step   ·   R  Reset"

	var names := PackedStringArray()
	for e in t.active.values():
		names.append((settings.opponent if e.side else "You") + "   " + Trial.EFFECTS[e.kind] + " %.1fs" % (e.remaining / 60000.0))
	effects.visible = not names.is_empty()
	effects.text = "     ·     ".join(names)
	if fighters.visible and editing_player:
		for key in ["endless", "unlimited"]:
			fighters.fields[key].set_pressed_no_signal(v[key])
	settings.update_values()



func _inspect(index: int) -> void:
	if not rig.encounter: return
	right_open = true
	show_monitor = true
	_layout()
	monitor.inspect.select(index + 1)
	monitor.refresh_encounter(rig.encounter)


func _refresh_tags() -> void:
	var group := rig.encounter
	var camera: Camera3D = holder.get_child(0).get_camera_3d()
	var occupied: Array[Rect2] = []
	for i in tags.size():
		var tag: Button = tags[i]
		if not group or i >= group.members.size() or group.members[i].dead:
			tag.hide()
			continue
		var npc := group.members[i]
		var point := npc.enemy.position + Vector3.UP * 2.12
		if not camera.is_position_in_frustum(point):
			tag.hide()
			continue
		var pos := camera.unproject_position(point) - Vector2(21, 32)
		var rect := Rect2(pos, tag.size)
		# Stack labels when enemies crowd together, leaving HUD controls clear.
		for attempt in occupied.size():
			var clear := true
			for other in occupied:
				if rect.intersects(other):
					rect.position.y = other.position.y - tag.size.y - 2
					clear = false
			if clear: break
		var top := 86 if pos.x < 185 or (full and pos.x > holder.size.x - 350) else 48
		if rect.position.y < top or rect.end.y > holder.size.y - 49 or pos.x < 0 or rect.end.x > holder.size.x:
			tag.hide()
			continue
		occupied.append(rect)
		tag.position = rect.position
		tag.mouse_filter = MOUSE_FILTER_IGNORE if captured else MOUSE_FILTER_STOP
		var active := group.focus == npc
		if not tag.has_meta("active") or tag.get_meta("active") != active:
			tag.set_meta("active", active)
			tint(tag, active)
		tag.show()
