extends "res://tools/combat_lab/bench_ui.gd"
## One clock drives the visible stage. Inactive stages retain their own frame,
## camera and world so changing tabs never advances a hidden fight.
const Lab := preload("res://tools/combat_lab/playtest.gd")
const A := Lab.Action
const Knight := Lab.Knight
const Clips := preload("res://tools/combat_lab/loaded_swing.gd")
const Playback := preload("res://tools/combat_lab/play_stage.tscn")
const Studies := preload("res://tools/combat_lab/preview_stage.tscn")
const Parry := preload("res://tools/combat_lab/parry_lab.tscn")
const OPENER := [A.IDLE, A.LIGHT, A.HEAVY, A.OVERHEAD, A.DRAW, A.BASH, A.PARRY,
		A.IDLE, A.LIGHT, A.LIGHT, A.HEAVY, A.DRAW, A.PARRY, A.DODGE, A.DRAW, A.HEAVY, A.LIGHT, A.HEAVY, A.DRAW, A.LIGHT, A.LIGHT, A.OVERHEAD]
const FIELDS := [1, 0, 1, 2, 3, 1, 1, 1, 0, 0, 3, 3, 1, 1, 3, 1, 0, 1, 3, 0, 0, 2]
const ACTION_PROFILE := {A.LIGHT: 0, A.HEAVY: 1, A.OVERHEAD: 2, A.FINISH: 2, A.RISE: 3}
const STEP := 1.0 / 60.0
@export var start_playing := false
const Configuration := preload("res://tools/combat_lab/configuration.gd")
var config := Configuration.new()
var _config_running := false
var demo
var live
var legacy
var pair
var active
var testing := false
var running := true
var selection := 2
var _preview
var _elapsed := 0
var _segment := 0
var _finished := 0
var _credit := 0.0
var _yaw := -1.02
var _pitch := 0.2
var _distance := 5.7
var _clean := false
var _demo_dirty := false
var _live_dirty := false
var _preview_running := true
var _saved_profile := 1
var _trail := ImmediateMesh.new()
var _path: Array[Vector3] = []
var _trail_node := MeshInstance3D.new()
var _replaying := false
var _tracked := -1
var _views := {}
var _captured := false


func _ready() -> void:
	build()
	demo = _stage(Playback, true)
	live = _stage(Playback, false)
	legacy = _stage(Studies)
	pair = _stage(Parry)
	legacy.hud.hide()
	pair.panel.hide()
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = MINT
	_trail_node.mesh = _trail
	_trail_node.material_override = ink
	demo.add_child(_trail_node)
	get_window().title = "Combat Lab  |  Great axe"
	get_window().focus_exited.connect(release)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	guide.toggled.connect(func(on):
		live.hud.guide_enabled = on
		live._view())
	trail.toggled.connect(func(on):
		_trail_node.visible = on
		legacy.hud.trace.button_pressed = on)
	solo_idle.toggled.connect(func(_on):
		_orbit()
		_refresh())
	hide_partner.toggled.connect(func(_on):
		_orbit()
		_refresh())
	for comparison in [previous_overhead, previous_recovery]:
		comparison.toggled.connect(func(_on):
			if running:
				restart()
			else:
				seek(_elapsed - _segment))
	config.setup(self)
	var fields := [low_live, high_live, recoil_live, miss_live, overhead_live]
	for i in fields.size():
		fields[i].toggled.connect(_grip_switch.bind(Tune.SWITCHES[i]))
	_trail_node.hide()
	_preview = demo
	choose(2)
	if start_playing:
		mode(true)


func _stage(scene: PackedScene, is_demo := false):
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	holder.add_child(view)
	var stage = scene.instantiate()
	if stage is Lab:
		stage.embedded = true
		stage.demonstration = is_demo
		stage.tuning = tuning
	view.add_child(stage)
	stage.set_physics_process(false)
	stage.set_process_input(false)
	stage.set_process_unhandled_input(false)
	_views[stage] = holder
	if stage is Lab:
		stage.hud.guide_enabled = not is_demo
		stage._view()
	holder.hide()
	return stage


func _show_stage(stage) -> void:
	active = stage
	var bash_preview: bool = stage == demo and selection == 5
	var fixed: bool = bash_preview or (stage == demo and selection in [0, 6, KICK_PREVIEW, DODGE_PREVIEW])
	bash_style.visible = bash_preview and comparisons
	bash_help.visible = bash_preview
	fixed_title.visible = fixed and not bash_style.visible
	if fixed_title.visible:
		fixed_title.text = MOVES[selection]
	var transfer: bool = stage == demo and selection in TRANSFER_PREVIEWS
	regular_timing.visible = not transfer
	transfer_timing.visible = transfer
	if transfer:
		fixed_title.text = MOVES[selection]
		var quick := selection == LIGHT_TRANSFER_PREVIEW
		for key in Tune.TRANSFER:
			knobs[key][0].get_parent().visible = selection == TRANSFER_PREVIEW
		for key in Tune.LIGHT_TRANSFER:
			knobs[key][0].get_parent().visible = quick
		transfer_hint.text = "More overlap starts the draw earlier in the hand change. Both hands settle before acceleration.\n\nChoose %s to edit the shared strike timings." % MOVES[4 if selection == HIGH_PREVIEW else FIELDS[selection] + 1]
		knobs.low_ms[0].get_parent().visible = selection == LOW_PREVIEW
		knobs.high_ms[0].get_parent().visible = selection == HIGH_PREVIEW
		knobs.high_miss[0].get_parent().visible = selection == HIGH_PREVIEW
		knobs.recoil_ms[0].get_parent().visible = selection == RECOIL_PREVIEW
		knobs.miss_switch_ms[0].get_parent().visible = selection == MISS_PREVIEW
		knobs.overhead_switch_ms[0].get_parent().visible = selection == OVERHEAD_PREVIEW
		if selection == OVERHEAD_PREVIEW:
			transfer_hint.text = "Draw the axe back, switch hands low and rise into guard.\n\nHits and misses use the same recovery."
		if selection == MISS_PREVIEW:
			transfer_hint.text = "Miss at 3.5 m. The axe stays low as the hands pass.\n\nIn Playtest, a queued underhand takes priority."
		if selection == RECOIL_PREVIEW:
			transfer_hint.text = "Hit at 2 m to switch hands on recoil. A miss keeps your grip.\n\nIn Playtest, a queued heavy takes priority."
		if selection == HIGH_PREVIEW:
			transfer_hint.text = "Trade hands as the blade drops. A miss carries farther.\n\nOn hit, a queued overhead takes priority."
		if selection == LOW_PREVIEW:
			transfer_hint.text = "The axe stays low as the hands trade places. A miss adds the usual extra recovery.\n\nIn Playtest, queuing the underhand still takes priority."
		fixed_title.show()
	picker.visible = not fixed and not transfer
	solo_idle.visible = stage == demo and selection == 0
	grip_picker.visible = stage is Lab
	tabs[3].disabled = not stage is Lab
	_sync_opponent()
	tabs[4].disabled = not stage is Lab
	tabs[5].disabled = not stage is Lab
	if tabs[3].disabled and (pages[3].visible or pages[4].visible or cancels.visible):
		show_tab(2)
	knobs.step[0].get_parent().visible = not fixed
	tabs[0].disabled = fixed
	tabs[1].disabled = fixed
	if fixed and not cancels.visible:
		show_tab(3 if tuning.values.knight else 2)
	for item in _views:
		_views[item].visible = item == active
		_views[item].get_child(0).render_target_update_mode = SubViewport.UPDATE_ALWAYS if item == active else SubViewport.UPDATE_DISABLED
	for i in 2:
		tint(modes[i], testing == (i == 1))
	loop.disabled = testing
	trail.disabled = testing or active == pair
	guide.disabled = not testing
	_credit = 0.0
	_path.clear()
	_trail.clear_surfaces()
	_tracked = -1


func _grip_switch(on: bool, key: String) -> void:
	tuning.values[key] = int(on)
	live.set(key, on)
	_refresh()


func _sync_switches() -> void:
	if cancels.visible:
		cancels.rebuild()
	var fields := [low_live, high_live, recoil_live, miss_live, overhead_live]
	for i in fields.size():
		var key: String = Tune.SWITCHES[i]
		var enabled := bool(tuning.values[key])
		fields[i].set_pressed_no_signal(enabled)
		live.set(key, enabled)


func configure() -> void:
	if config.visible:
		_close_config()
		return
	if _clean:
		clean_view()
	_config_running = running
	release()
	running = false
	config.open()
	grip_picker.disabled = true
	for button in modes:
		tint(button, false)
	tint(config_button, true)


func _close_config() -> void:
	config.hide()
	grip_picker.disabled = false
	tint(config_button, false)
	tint(modes[int(testing)], true)
	_sync_switches()
	_sync()
	if config.changed:
		if not live.can_buffer():
			live.buffered = A.IDLE
		live._view()
		if testing:
			_demo_dirty = true
		elif active == demo:
			seek(_elapsed - _segment)
	if testing and _config_running:
		capture()
	else:
		running = _config_running
	_refresh()


func start_sparring() -> void:
	if config.visible:
		_config_running = false
		_close_config()
	tuning.values.drill = Lab.Target.ACTIVE
	live.drill = Lab.Target.ACTIVE
	mode(true)
	_sync_opponent()
	restart()
	capture()


func start_drill() -> void:
	_config_running = false
	_close_config()
	tuning.values.drill = Lab.Target.SPAR
	tuning.values.range = Knight.mark(tuning.values).x if tuning.values.knight else 2.0
	live.drill = Lab.Target.SPAR
	_demo_dirty = true
	mode(true)
	_sync_opponent()
	_sync()
	live.reset()
	_refresh()


func preview_action(index: int, chain := false) -> void:
	_config_running = false
	_close_config()
	choose(index)
	if chain and not comparisons:
		if index in [1, 2]:
			follow.button_pressed = true
		elif index == 4:
			finish_chain.button_pressed = true


func _defend_at() -> int:
	var v := tuning.values
	var lead: int = (v.dodge_start + int(v.dodge_active / 2)) if selection == DODGE_PREVIEW else (v.parry_start + int(v.parry_active / 2))
	return Knight.CONTACT - lead


func _knight_length() -> int:
	var v := tuning.values
	var duration: int = v.parry_start + v.parry_active + maxi(v.parry_success, v.parry_fail)
	if selection == DODGE_PREVIEW:
		duration = v.dodge_start + v.dodge_active + v.dodge_land
	return maxi(Knight.TOTAL, _defend_at() + duration)


func mode(play: bool) -> void:
	if config.visible:
		if testing:
			_config_running = false
		_close_config()
	if testing == play:
		if play:
			capture()
		return
	testing = play
	if testing:
		_preview_running = running
		_saved_profile = profile
		if parry_side.visible:
			var first := _dummy_side()
			if first != live.first_threat and live.drill == Lab.Target.SPAR:
				_live_dirty = true
			live.first_threat = first
		_show_stage(live)
		_sync()
		if _live_dirty:
			live.reset()
			_live_dirty = false
		keys.text = "A / D + click    Left / right attack\nWASD move   ·   Tab lock   ·   Esc tune\nQ underhand   ·   E after parry kicks\nT target   ·   R reset   ·   C guide"
		capture()
	else:
		release()
		_show_stage(_preview)
		resume.hide()
		running = _preview_running
		if _demo_dirty:
			restart()
		_playback_help()
		notice.text = "Playback   ·   F2 playtest"
		inspect_profile(_saved_profile)
		_orbit()
		if selection >= MOVES.size():
			highlight(6 if active == pair else -1)
	_refresh()


func capture() -> void:
	if not testing:
		return
	_captured = true
	live._paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	resume.hide()
	running = true
	notice.text = "Esc to tune   ·   F2 playback"


func release() -> void:
	if not _captured:
		return
	if _clean:
		clean_view()
	_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	running = false
	resume.visible = testing
	notice.text = "Paused for tuning"


func choose(index: int) -> void:
	if testing:
		mode(false)
	var leaving_bash := selection == 5
	selection = index
	follow.set_pressed_no_signal(false)
	finish_chain.set_pressed_no_signal(false)
	studies.select(0)
	parries.select(0)
	_preview = legacy if index == 7 else demo
	_show_stage(_preview)
	inspect_profile(FIELDS[index])
	var previous_range: float = tuning.values.range
	if index in [0, 1, 2, 3, 4, 6, 8, 10, 11, TRANSFER_PREVIEW, LIGHT_TRANSFER_PREVIEW, LOW_PREVIEW, HIGH_PREVIEW, RECOIL_PREVIEW] and (previous_range == 1.15 or (leaving_bash and previous_range == 1.6)):
		tuning.values.range = 2.0
	if index == MISS_PREVIEW:
		tuning.values.range = 3.5
	elif index in [9, JUMP_PREVIEW]:
		tuning.values.range = 2.5
	elif index in [6, KICK_PREVIEW, DODGE_PREVIEW]:
		tuning.values.range = Knight.mark(tuning.values).x if tuning.values.knight else 2.0
	elif index == 5:
		tuning.values.range = 1.6 if tuning.values.bash_style == Tune.Bash.STEP else 1.15
	elif index in [8, 11, RECOIL_PREVIEW, OVERHEAD_PREVIEW] and (tuning.values.range > 2.4 or tuning.values.range < 1.4):
		tuning.values.range = 2.0
	_live_dirty = _live_dirty or previous_range != tuning.values.range
	if previous_range != tuning.values.range:
		notice.text = "Staged at %.2f m" % tuning.values.range
	if cancels.visible:
		cancels.select_attack([1, 2, 4, 3, 5].find(index))
	elif index in [0, 5, 6, 7, KICK_PREVIEW, DODGE_PREVIEW]:
		show_tab(3 if tuning.values.knight and active == demo else 2)
	elif index in [1, 2, 3, 4, 10, 11, JUMP_PREVIEW, TRANSFER_PREVIEW, LIGHT_TRANSFER_PREVIEW, LOW_PREVIEW, HIGH_PREVIEW, RECOIL_PREVIEW, MISS_PREVIEW, OVERHEAD_PREVIEW]:
		show_tab(0)
	_sync()
	_playback_help()
	highlight(index)
	running = true
	restart()


func highlight(index: int) -> void:
	for i in library.size():
		tint(library[i], i == index)


func select_study(index: int) -> void:
	if not index:
		return
	if testing:
		mode(false)
	studies.select(index)
	selection = 20 + index - 1
	parries.select(0)
	_preview = legacy
	_show_stage(legacy)
	legacy.hud.front.button_pressed = false
	if index in [12, 13, 14, 15, 16, 17, 18]:
		tuning.values.range = 2.5 if index < 16 else 1.15
		_live_dirty = true
	highlight(-1)
	inspect_profile(0 if index in range(12, 20) else (1 if index in range(7, 12) else 2))
	_playback_help()
	running = true
	restart()


func select_parry(index: int) -> void:
	if not index:
		return
	if testing:
		mode(false)
	parries.select(index)
	selection = 50 + index - 1
	studies.select(0)
	_preview = pair
	_show_stage(pair)
	highlight(6)
	pair.guard.style = index - 1
	pair.automatic = true
	pair.select(false)
	_playback_help()
	running = true
	restart()


func _playback_help() -> void:
	keys.text = "Drag to orbit   ·   Wheel to zoom\nSpace pause   ·   Right arrow step\nScrub across the phase bar\nF11 clean view    ·    − / + speed"
	if active == demo and selection == 0:
		keys.text = "Change grip at the top to compare.\nSpace pauses on the same pose.\nDrag to orbit   ·   Wheel to zoom\nF2 carries this stance into Playtest."
	elif _knight_preview():
		keys.text = "Opponent sets the incoming attack.\nDrag to orbit   ·   Wheel to zoom\nSpace pause   ·   Right arrow step"
	elif active == demo and selection == 6:
		keys.text = "Opponent for knight attacks.\nTarget for dummy direction.\nA + E from right   ·   D + E from left"
	elif active == demo and selection == KICK_PREVIEW:
		keys.text = "In Playtest, select Parry drill with T.\nParry with direction + E.\nPress E again when Front kick appears."
	elif active == demo and selection in TRANSFER_PREVIEWS:
		keys.text = "Choose the starting grip above.\nSpace pauses. Right arrow steps.\nCompare with %s." % MOVES[4 if selection == HIGH_PREVIEW else FIELDS[selection] + 1]
	elif active == demo and selection == JUMP_PREVIEW:
		keys.text = "Playback only. The jump follows an\nunderhand hit. Playtest always uses\nthe grounded overhead."
	elif active == pair:
		keys.text = "1 Axe    2 Sword    M Manual timing\nD + Space parry    Q Kick\nDrag to orbit   ·   Wheel to zoom"
	elif active == legacy:
		keys.text = "Drag to orbit   ·   Wheel to zoom\nSpace play / pause   ·   R restart\nV Front view    G Swap grip in light studies"


func _setup_study() -> void:
	var p = legacy.hud
	var variant := selection - 20
	var light := selection == 7 or variant in range(11, 19)
	var style := Clips.Style.LIGHT if light else clampi(variant, 0, 10)
	p.loop.button_pressed = false
	p.offset_swing.button_pressed = true
	p.select_move(Lab.MOVE)
	p.select_style(style)
	if variant >= 19:
		p.offset_swing.button_pressed = false
		p.select_move(variant - 19)
	p._presets["LIGHT"] = tuning.light_times_for(Clips.Light.Cut.ORIGINAL)
	p._presets["END_GRIP"] = tuning.heavy_times_for(Tune.Heavy.PREVIOUS)
	p._presets["OVERHEAD"] = tuning.profiles[2].duplicate()
	p._refresh_timings()
	p.bottom_hold.value = tuning.values.hold
	p.distance.value = tuning.values.range
	p.travel.value = tuning.values.step
	p.hitstop.value = tuning.values.hitstop
	p.enemy_height.value = tuning.values.height
	p.enemy_width.value = tuning.values.width
	p.resistance.value = tuning.values.resistance
	p.low_guard.button_pressed = variant != 18
	p.chain.button_pressed = false
	p.miss_chain.button_pressed = variant == 11
	p.rise_chain.button_pressed = variant in [12, 13, 14]
	p.deep_draw.button_pressed = variant in [13, 14]
	p.steep_cut.button_pressed = variant == 14
	p.power.button_pressed = variant != 15
	p.push_off.button_pressed = variant == 17
	legacy.restart()
	if selection == 7:
		legacy._swap_grip()
	elif variant in [15, 16, 17]:
		legacy._shaft_bash()
	elif light and variant != 18:
		legacy._swing_light()
	legacy.playing = true
	legacy.hud.speed.value = 1.0


func _knight_preview() -> bool:
	return active == demo and tuning.values.knight == 1 and selection in [6, KICK_PREVIEW, DODGE_PREVIEW]


func _sync_opponent() -> void:
	var v := tuning.values
	grip_picker.set_item_text(0, "Start right" if testing else "Right grip")
	grip_picker.set_item_text(1, "Start left" if testing else "Left grip")
	grip_picker.select(int(v.grip))
	var left: bool = v.grip == Tune.Grip.LEFT
	parry_title.text = "LEFT PARRY" if left else "RIGHT PARRY"
	if parry_side.item_count > 2:
		parry_side.set_item_text(2, "From left   ·   Previous" if left else "From right   ·   Previous")
	var duel: bool = testing and v.drill == Lab.Target.ACTIVE
	var enabled: bool = v.knight == 1 and not duel
	var defensive: bool = active == demo and selection in [6, KICK_PREVIEW, DODGE_PREVIEW]
	parry_side.visible = not enabled and defensive and selection != DODGE_PREVIEW
	opponent.disabled = enabled or defensive
	opponent.set_item_disabled(Lab.Target.ACTIVE, not testing)
	var drill := int(v.drill)
	if not testing and drill == Lab.Target.ACTIVE:
		drill = Lab.Target.STILL
	opponent.select(Lab.Target.SPAR if opponent.disabled else drill)
	var overhead: bool = v.knight_attack == Knight.OVERHEAD
	var sides := ["Overhead   ·   W + E"] if overhead else ["From left   ·   D + E", "From right   ·   A + E"]
	var choices := ["Training dummy", "Knight"]
	if testing:
		choices.append("Active sparring")
	var lists := [choices, ["Great axe"] if duel else Knight.WEAPONS,
			["Mixed attacks"] if duel else Knight.ATTACKS[int(v.knight_weapon)], ["Mixed sides"] if duel else sides,
			["Adapt to incoming angle", "Previous fixed angle"]]
	for i in Tune.OPPONENT.size():
		var key: String = Tune.OPPONENT[i]
		var field: OptionButton = rivals[key]
		var items: Array = lists[i]
		if field.item_count != items.size() or field.get_item_text(0) != items[0]:
			field.clear()
			for item in items:
				field.add_item(item)
		field.disabled = (i > 0 and not enabled) or items.size() == 1
		if key == "right_parry":
			field.disabled = not enabled or overhead or Knight.guard_side(v) != 1
		if duel:
			field.select(2 if i == 0 else 0)
		else:
			field.select(0 if key == "knight_side" and overhead else int(v[key]))
	for key in ["height", "width"]:
		knobs[key][0].editable = not duel
	if duel:
		rival_hint.text = "F3 → Opponent to tune the knight. Basic hits never interrupt a swing."
	elif not enabled:
		rival_hint.text = "Choose Knight to set up a two-handed attack. Use Target to change the dummy drill."
	elif testing:
		rival_hint.text = "The knight repeats this attack. Press Esc to change it. Directions are from your point of view."
	else:
		rival_hint.text = "Pause to compare at the same frame. Press F2 to try this attack in Playtest."


func select_grip(index: int) -> void:
	if index == tuning.values.grip or not active is Lab:
		return
	_stage_setting(index, "grip")
	notice.text = grip_picker.get_item_text(index) + "   ·   Stance set"


func select_opponent(index: int, key: String) -> void:
	if key == "knight" and testing:
		if index == 2:
			target_changed(Lab.Target.ACTIVE)
			return
		if tuning.values.drill == Lab.Target.ACTIVE:
			tuning.values.drill = Lab.Target.STILL
	_stage_setting(index, key)
	notice.text = "Opponent updated"


func _stage_setting(index: int, key: String) -> void:
	var compare := not testing and (key == "grip" or (_knight_preview() and key != "knight"))
	var stock := Knight.mark(tuning.values).x if tuning.values.knight else 2.0
	var stage_attack := (testing or selection in [6, KICK_PREVIEW, DODGE_PREVIEW]) and is_equal_approx(tuning.values.range, stock)
	tuning.values[key] = index
	if key == "knight_weapon" and tuning.values.knight_attack >= Knight.ATTACKS[index].size():
		tuning.values.knight_attack = 0
	if stage_attack:
		tuning.values.range = Knight.mark(tuning.values).x if tuning.values.knight else 2.0
		_sync()
	_sync_opponent()
	_demo_dirty = testing
	_live_dirty = not testing
	if compare and (not running or (selection == 0 and key == "grip")):
		var resume_after_seek := running
		seek(_elapsed - _segment)
		running = resume_after_seek
	else:
		restart()
	if not testing:
		_playback_help()


func _dummy_side() -> int:
	if parry_side.selected == 2:
		return 0 if tuning.values.grip == Tune.Grip.LEFT else 1
	return 1 - parry_side.selected


func select_parry_side(index: int) -> void:
	parry_side.select(index)
	restart()


func restart() -> void:
	_credit = 0
	_path.clear()
	_trail.clear_surfaces()
	if testing:
		live.drill = int(tuning.values.drill)
		live.reset()
		_refresh()
		return
	_demo_dirty = false
	_finished = 0
	_elapsed = 0
	_segment = 0
	if active == demo:
		demo._clock = 0
		demo.model._breath_phase = 0.0
		demo.reset()
		_sync()
		demo.drill = opponent.selected
		demo.low_finish = selection == LOW_PREVIEW
		demo.high_finish = selection == HIGH_PREVIEW
		demo.recoil_finish = selection == RECOIL_PREVIEW
		demo.miss_finish = selection == MISS_PREVIEW
		demo.overhead_finish = selection == OVERHEAD_PREVIEW
		demo.pull_overhead = not (selection in [3, OVERHEAD_PREVIEW] and previous_recovery.button_pressed)
		demo.extended_overhead = not (selection in [3, OVERHEAD_PREVIEW] and previous_overhead.button_pressed)
		demo.study_openers = comparisons and selection in [3, 4, 9, 11]
		demo.jump_preview = selection == JUMP_PREVIEW or (comparisons and tuning.values.finisher == Tune.Finisher.JUMP)
		if selection in [6, KICK_PREVIEW, DODGE_PREVIEW]:
			demo.drill = Lab.Target.SPAR
			if not _knight_preview():
				demo._spar = _defend_at()
		demo.guard.previous_right = parry_side.visible and parry_side.selected == 2
		var right_side: bool = parry_side.visible and _dummy_side() == 1
		if right_side:
			demo._threat = 1
		if not _knight_preview():
			demo.request(OPENER[selection], Vector2.LEFT if right_side else Vector2.RIGHT, selection in [TRANSFER_PREVIEW, LIGHT_TRANSFER_PREVIEW])
		demo._view()
	elif active == legacy:
		_setup_study()
	else:
		pair.restart()
		pair.playing = true
		pair.panel.speed.value = 1.0
	_orbit()
	_refresh()


func inspect_profile(index: int) -> void:
	profile = index
	picker.select(index)
	_sync()


func select_bash(index: int) -> void:
	# Keep custom distances. Stage each stock preview within its reach.
	if tuning.values.range in [1.15, 1.6]:
		tuning.values.range = 1.6 if index == Tune.Bash.STEP else 1.15
		_live_dirty = true
	adjust("bash_style", index)


func select_light(index: int) -> void:
	tuning.profiles[0] = tuning.light_times_for(index)
	adjust("cut_style", index)


func select_heavy(index: int) -> void:
	tuning.profiles[1] = tuning.heavy_times_for(index)
	adjust("heavy_style", index)


func select_rise(index: int) -> void:
	tuning.profiles[3] = tuning.rise_times_for(index)
	adjust("rise_style", index)


func _sync() -> void:
	_updating = true
	var timing := Tune.Timing.new(tuning.profiles[profile])
	var limit := tuning.end_tick(profile, timing)
	var bounds := tuning.bounds(profile, timing)
	bash_style.select(int(tuning.values.bash_style))
	bash_help.text = ("Drive up to 58 cm\nTwo steps back on contact" if tuning.values.bash_style == Tune.Bash.STEP
			else "Short step in place\nLow hop back on contact")
	rise_style.visible = comparisons and profile == 3 and active is Lab
	rise_style.select(int(tuning.values.rise_style))
	finisher.visible = comparisons and profile in [3, 4] and active is Lab
	finisher.select(int(tuning.values.finisher))
	finish_chain.visible = active == demo and ((selection == 10 and profile == 3) or
			(not comparisons and ((selection == 4 and profile == 3) or (selection == 2 and profile in [1, 3] and follow.button_pressed))))
	finish_chain.position.y = 374 if comparisons else (379 if profile == 1 else 305)
	follow.visible = not comparisons and active == demo and selection in [1, 2] and profile == FIELDS[selection]
	follow.text = "Chain into underhand" if selection == 2 else "Follow hit or miss"
	follow.position.y = 350 if profile == 1 else 305
	heavy_style.visible = comparisons and profile == 1 and active is Lab
	heavy_style.select(int(tuning.values.heavy_style))
	previous_overhead.visible = active == demo and selection in [3, OVERHEAD_PREVIEW]
	previous_overhead.position.y = 140 if selection == OVERHEAD_PREVIEW else 310
	previous_recovery.visible = previous_overhead.visible
	previous_recovery.disabled = previous_overhead.button_pressed
	previous_recovery.position.y = previous_overhead.position.y + 38
	overhead_live.visible = (active == demo and selection == OVERHEAD_PREVIEW) or (testing and profile == 2 and not comparisons)
	overhead_live.position.y = 315 if testing else 102
	miss_live.visible = (active == demo and selection == MISS_PREVIEW) or (testing and profile == 0 and not comparisons)
	miss_live.position.y = 352 if testing else 102
	recoil_live.visible = (active == demo and selection == RECOIL_PREVIEW) or (testing and profile == 0 and not comparisons)
	recoil_live.position.y = 315 if testing else 102
	high_live.visible = (active == demo and selection == HIGH_PREVIEW) or (testing and profile == 3 and not comparisons)
	high_live.position.y = 315 if testing else 160
	low_live.visible = (active == demo and selection == LOW_PREVIEW) or (testing and profile == 1 and not comparisons)
	low_live.position.y = 350 if testing else 102
	var row_height := 43 if profile == 1 else 49
	knobs.hold[0].get_parent().position.y = 6 * row_height
	knobs.miss[0].get_parent().position.y = 7 * row_height
	for i in 6:
		var id := "phase%d" % i
		knobs[id][0].get_parent().position.y = i * row_height
		var names := Tune.Underhand.PHASES if profile in [3, 4] else Tune.Timing.PHASES
		knobs[id][3].text = Tune.OVERHEAD.PHASES[i] if profile == 2 else names[i]
		_set_knob(id, tuning.profiles[profile][i])
	for key in tuning.values:
		if knobs.has(key):
			_set_knob(key, tuning.values[key])
	speed.value = tuning.values.speed
	light_style.visible = comparisons and profile == 0 and active is Lab
	light_style.select(int(tuning.values.cut_style))
	knobs.hold[0].get_parent().visible = profile == 1
	knobs.step[0].get_parent().visible = picker.visible and profile in [0, 1]
	knobs.miss[0].get_parent().visible = profile == 1
	var late: bool = profile == 0 and tuning.values.early == 0
	queue_mode.visible = profile == 0
	queue_mode.select(int(tuning.values.early))
	window_label.visible = profile != 0
	for id in ["hit_ms", "miss_ms"]:
		knobs[id][0].get_parent().visible = late
	for id in ["open", "close"]:
		knobs[id][0].get_parent().visible = limit > 0 and not late
	if late:
		window_help.text = "Wait for contact or a confirmed miss, then right-click while the mint bar is visible. Try 2 m for a hit or 2.5 m for a miss. Changes apply on the next cut."
	elif limit:
		window_help.text = "Drag the mint handles under the timeline. Percentages cover the time from the attack start to its next transition. The strike stays committed."
	else:
		window_help.text = ""
	if limit:
		_set_knob("open", float(bounds.x) * 100 / limit)
		_set_knob("close", float(bounds.y) * 100 / limit)
		window_label.text = "%d – %d ms    /    %d frames" % [roundi(bounds.x / 0.06), roundi(bounds.y / 0.06), bounds.y - bounds.x]
	else:
		window_label.text = "No follow-up for overhead"
	_updating = false


func _set_knob(id: String, number: float) -> void:
	var field: HSlider = knobs[id][0]
	field.value = number
	knobs[id][1].text = ("%.2f" % field.value if field.step < 1 else "%d" % roundi(field.value)) + knobs[id][2]


func adjust(key: String, value: float) -> void:
	if (key in Tune.TRANSFER or key in Tune.LIGHT_TRANSFER or key in ["low_ms", "high_ms", "high_miss", "recoil_ms", "miss_switch_ms", "overhead_switch_ms"]) and not running and active == demo and selection in TRANSFER_PREVIEWS:
		tuning.values[key] = value
		seek(_elapsed - _segment)
		notice.text = "Unsaved changes"
		return
	if key in Tune.RECOVERY:
		tuning.values[key] = value
		_set_knob(key, value)
		if key == "buffer_ms" and not live.can_buffer():
			live.buffered = A.IDLE
		live._view()
		_refresh()
		notice.text = "Recovery updated"
		return
	if key in Tune.REACTIONS:
		tuning.values[key] = value
		_reaction_changed()
		return
	if key in ["open", "close"]:
		var first: float = knobs.open[0].value
		var last: float = knobs.close[0].value
		if key == "open":
			first = minf(first, last - 1)
		else:
			last = maxf(last, first + 1)
		tuning.windows[profile] = Vector2(first, last) / 100.0
		_window_changed()
		return
	if key.begins_with("phase"):
		tuning.profiles[profile][int(key.right(1))] = roundi(value)
	else:
		tuning.values[key] = value
	_sync()
	notice.text = "Unsaved changes"
	if testing:
		_demo_dirty = true
	elif key in ["range", "height", "width"]:
		_live_dirty = true
	if not testing or key in ["range", "height", "width"]:
		var edited := profile
		restart()
		if edited != profile:
			inspect_profile(edited)
	else:
		notice.text = "Applies on the next attack"


func _reaction_changed() -> void:
	_sync()
	if testing:
		_demo_dirty = true
	elif active == demo and OPENER[selection] == A.LIGHT:
		restart()
	notice.text = "Applies on the next cut"


func restore_window() -> void:
	if profile == 0 and tuning.values.early == 0:
		for key in Tune.REACTIONS:
			tuning.values[key] = Tune.BASE[key]
		_reaction_changed()
		return
	tuning.windows.erase(profile)
	_window_changed()


func _action_profile(stage) -> int:
	if stage.swing.regrip and stage.swing.regrip.high:
		return 3
	if stage.action == A.RISE and stage.swing.light_rise:
		return 4
	return ACTION_PROFILE.get(stage.action, 1 if stage.action == A.RETURN else -1)


func edit_bounds(ticks: Vector2i) -> void:
	if active is Lab and active.action == A.LIGHT and (active.reacting or tuning.values.early == 0):
		return
	if not active is Lab or (not ACTION_PROFILE.has(active.action) and active.action != A.RETURN):
		return
	running = false
	profile = _action_profile(active)
	picker.select(profile)
	tuning.windows[profile] = Vector2(ticks - Vector2i.ONE * timeline.limits.x) / float(timeline.limits.y - timeline.limits.x)
	show_tab(1)
	_window_changed()


func _window_changed() -> void:
	for stage in [live, demo]:
		if stage.action == A.LIGHT and stage.reacting:
			continue
		if _action_profile(stage) == profile and profile != 2:
			stage._set_window(profile, stage._delay if stage.action in [A.LIGHT, A.HEAVY, A.RETURN] else 0)
			stage._view()
	_orbit()
	_sync()
	_refresh()
	notice.text = "Input window updated"


func preset(which: int) -> void:
	if which == 0:
		notice.text = "Preset saved locally" if tuning.save(slot.selected) else "Save failed"
		config.message.text = notice.text
		return
	if which == 1 and not tuning.load_slot(slot.selected):
		notice.text = "Empty or invalid preset"
		config.message.text = notice.text
		return
	if which == 2:
		tuning.reset()
	elif not comparisons:
		tuning.use_moveset()
	_sync_switches()
	_sync()
	_sync_opponent()
	if not testing:
		_playback_help()
	demo.drill = opponent.selected
	live.drill = int(tuning.values.drill)
	_demo_dirty = true
	live.reset()
	restart()
	notice.text = ["", "Preset loaded", "Default settings restored", "Imported • Save to keep locally"][which]
	if config.visible:
		config.open()
		config.message.text = notice.text


func target_changed(index: int) -> void:
	opponent.select(index)
	tuning.values.drill = float(index)
	live.drill = index
	demo.drill = Lab.Target.STILL if index == Lab.Target.ACTIVE else index
	if index != Lab.Target.ACTIVE:
		tuning.values.knight = 0
	_sync_opponent()
	_demo_dirty = true
	if not testing:
		live.reset()
	restart()

func toggle() -> void:
	if testing:
		if _captured:
			release()
		else:
			capture()
		return
	if _finished:
		restart()
	running = not running
	_refresh()


func step() -> void:
	if _captured:
		release()
	running = false
	if _finished and not testing:
		restart()
	if active is Lab:
		active._hold = 0
	elif active == legacy:
		legacy._hold = 0.0
	else:
		pair._stop = 0
	_tick()
	_refresh()


func _physics_process(delta: float) -> void:
	if config.visible:
		return
	if running:
		_credit += delta * tuning.values.speed
		while _credit + 0.000001 >= STEP:
			_credit -= STEP
			if not running:
				break
			_tick()
	_refresh()


func _tick() -> void:
	if testing:
		live._physics_process(STEP)
		return
	if _finished:
		if loop.button_pressed:
			_finished += 1
			if _finished > 30:
				restart()
		else:
			running = false
		return
	_elapsed += 1
	if active == demo:
		var before: int = demo.action
		if demo._hold > 0:
			if _replaying:
				demo._hold = 0
			else:
				_elapsed -= 1
		if _knight_preview() and demo.action == A.IDLE:
			var dodge := selection == DODGE_PREVIEW
			if demo._spar == _defend_at():
				var axis: Vector2 = Lab.DIRECTIONS[demo._threat]
				demo.request(OPENER[selection], Vector2.RIGHT if dodge and axis.y else axis)
		if selection == KICK_PREVIEW and demo.can_kick():
			demo.request(A.KICK)
		if _auto_chain() and demo._window() and not demo.queued:
			demo.request(A.HEAVY)
		demo._physics_process(STEP)
		if _knight_preview():
			if _elapsed >= _knight_length():
				_finished = 1
		elif before != demo.action:
			if demo.action == A.IDLE:
				_finished = 1
			elif demo.action != A.RETURN:
				_segment = _elapsed - demo.frame
		if selection == 0 and _elapsed >= demo.swing.light.idle_ticks:
			if loop.button_pressed and not _replaying:
				_elapsed = 0
				_path.clear()
			else:
				_finished = 1
		if trail.button_pressed and not _replaying:
			_path.append(demo.model.human.weapon.global_transform * Lab.TIP)
			_trail.clear_surfaces()
			if _path.size() > 1:
				_trail.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
				for point in _path:
					_trail.surface_add_vertex(point)
				_trail.surface_end()
	elif active == legacy:
		if _replaying:
			legacy._hold = 0.0
		legacy._physics_process(STEP)
		if selection == 7:
			if not legacy._offset.grip_change.frame:
				_finished = 1
		elif selection == 38:
			if _elapsed >= legacy._offset.light.idle_ticks:
				_finished = 1
		elif not legacy.playing or legacy._idle:
			_finished = 1
	elif active == pair:
		if _replaying:
			pair._stop = 0
		pair._physics_process(STEP)
		if pair.tick >= pair.duration():
			_finished = 1
	if not _replaying:
		_orbit()


func _auto_chain() -> bool:
	match selection:
		1: return follow.button_pressed and demo.action == A.LIGHT
		2: return (follow.button_pressed and demo.action == A.HEAVY) or (finish_chain.button_pressed and follow.button_pressed and demo.action == A.RISE)
		4: return finish_chain.button_pressed and demo.action == A.RISE
		JUMP_PREVIEW: return demo.action == A.RISE
		8, 9: return demo.action == A.LIGHT
		10: return demo.action == A.HEAVY or (finish_chain.button_pressed and demo.action == A.RISE and demo.hit)
		11: return demo.action == A.RISE
	return false


func seek(tick: int) -> void:
	if testing:
		notice.text = "Scrub in Playback"
		return
	var destination := _segment + tick
	running = false
	_replaying = true
	demo.seeking = true
	restart()
	for i in destination:
		if _finished:
			break
		_tick()
	demo.seeking = false
	_replaying = false
	_orbit()
	_refresh()


func _orbit() -> void:
	if testing:
		return
	var centre := Vector3(0, 1.16, -0.75)
	var distance := _distance
	if active == demo:
		demo.target.visible = selection != 0 or not solo_idle.button_pressed
		if selection in TRANSFER_PREVIEWS:
			demo.target.visible = not hide_partner.button_pressed
		if demo.target.visible:
			centre.z = demo.actor.position.z * 0.55
		else:
			centre = demo.actor.position + Vector3.UP * 0.99
			distance *= 0.62
	elif active == pair:
		centre.z = -1.02
	active.camera.h_offset = 0
	active.camera.fov = 43.0
	active.camera.position = centre + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * distance
	active.camera.look_at(centre)


func stage_input(event: InputEvent) -> void:
	if testing:
		if not _captured and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			capture()
		return
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_yaw -= event.relative.x * 0.008
		_pitch = clampf(_pitch + event.relative.y * 0.006, -0.05, 1.34)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_distance = clampf(_distance + (-0.35 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.35), 2.4, 10.0)
	_orbit()


func clean_view() -> void:
	_clean = not _clean
	for child in canvas.get_children():
		if child != screen and child != resume and child != config:
			child.visible = not _clean
	screen.position = Vector2.ZERO if _clean else Vector2(222, 62)
	screen.size = canvas.size if _clean else Vector2(772, 486)


func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	var tap: bool = event is InputEventKey and event.pressed and not event.echo
	if config.dialog.visible:
		return
	if tap and (event.keycode == KEY_F3 or (config.visible and event.keycode == KEY_ESCAPE)):
		configure()
		get_viewport().set_input_as_handled()
		return
	if config.visible and not (tap and event.keycode == KEY_F2):
		if tap and event.ctrl_pressed and event.keycode == KEY_S:
			preset(0)
			get_viewport().set_input_as_handled()
		return
	if tap and event.keycode == KEY_F11:
		clean_view()
		get_viewport().set_input_as_handled()
		return
	if tap and event.keycode == KEY_F2:
		mode(not testing)
		get_viewport().set_input_as_handled()
		return
	if tap and event.keycode in [KEY_MINUS, KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_KP_SUBTRACT]:
		speed.value += -0.1 if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT] else 0.1
		return
	if _captured:
		if tap and event.keycode == KEY_ESCAPE:
			release()
		elif tap and event.keycode == KEY_T:
			if live.has_knight():
				release()
				show_tab(3)
			else:
				target_changed((opponent.selected + 1) % Lab.DRILLS.size())
		elif tap and event.keycode == KEY_C:
			guide.button_pressed = not guide.button_pressed
		elif tap and event.keycode == KEY_H:
			keys.visible = not keys.visible
		else:
			live._input(event)
			if event is InputEventMouseMotion or event is InputEventMouseButton:
				live._view()
		get_viewport().set_input_as_handled()
		return
	if not tap:
		return
	match event.keycode:
		KEY_SPACE:
			if active == pair and Input.is_action_pressed("move_right"):
				pair.manual()
			else:
				toggle()
		KEY_RIGHT: step()
		KEY_R: restart()
		KEY_C: guide.button_pressed = not guide.button_pressed
		KEY_Y:
			if not comparisons:
				return
			if active == pair:
				choose(2)
			else:
				parries.select(1)
				select_parry(1)
		KEY_V:
			if active == legacy:
				legacy.hud.front.button_pressed = not legacy.hud.front.button_pressed
			_yaw = PI if _yaw != PI else -1.02
			_orbit()
		_:
			if active == pair and event.keycode in [KEY_1, KEY_2, KEY_M, KEY_F, KEY_Q]:
				pair._unhandled_input(event)
				_orbit()
			elif active == legacy and event.keycode in [KEY_G, KEY_P, KEY_K, KEY_Q, KEY_B, KEY_T, KEY_I]:
				legacy._unhandled_input(event)
			elif not testing and comparisons:
				var number := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_J].find(event.keycode)
				if number >= 0:
					studies.select(number + 1)
					select_study(number + 1)
				elif event.keycode in [KEY_L, KEY_F, KEY_E, KEY_G, KEY_Q]:
					choose({KEY_L: 1, KEY_F: 1, KEY_E: 2, KEY_G: 7, KEY_Q: 5}[event.keycode])


func _refresh() -> void:
	if _replaying:
		return
	transport.text = ("Pause" if running else "Resume") if testing else ("Pause" if running else "Play")
	var track := timeline
	track.show_cancels = cancels.visible and active is Lab
	track.leads = Vector2i.ZERO
	track.reaction = ""
	track.bounds = Vector2i.ZERO
	track.limits = Vector2i.ZERO
	track.phases = PackedFloat32Array()
	track.names = PackedStringArray()
	if active is Lab:
		var a: int = active.action
		if a != _tracked:
			_tracked = a
			if not testing and selection == 10 and a == A.HEAVY:
				inspect_profile(3)
			elif ACTION_PROFILE.has(a):
				inspect_profile(_action_profile(active))
			if testing:
				highlight({A.LIGHT: 1, A.HEAVY: 2, A.OVERHEAD: 3, A.RISE: 4, A.DRAW: 4,
						A.BASH: 5, A.PARRY: 6, A.RETURN: 4 if active.swing.regrip and active.swing.regrip.high else 2, A.FINISH: 3, A.JUMP: JUMP_PREVIEW, A.KICK: KICK_PREVIEW, A.DODGE: DODGE_PREVIEW}.get(a, 0))
			else:
				highlight(selection)
		section.text = Lab.NAMES[a]
		if testing and a == A.RETURN and active.grip == Tune.Grip.LEFT:
			section.text = "Low right guard"
		phase.text = active.hud.phase.text
		status.text = active.hud.feedback.text
		if testing and active.swing.transfer:
			phase.text = "Grip + windup" if active.frame > active._delay else "Grip change"
		if active == demo and selection in TRANSFER_PREVIEWS:
			section.text = "Right → Left" if tuning.values.grip == Tune.Grip.RIGHT else "Left → Right"
			if (selection == RECOIL_PREVIEW and not demo.hit) or (selection == MISS_PREVIEW and demo.hit):
				section.text = "Right grip" if demo.grip == Tune.Grip.RIGHT else "Left grip"
			if demo.swing.transfer:
				phase.text = "Grip + windup" if demo.frame > demo._delay else "Grip change"
			elif a == A.IDLE:
				status.text = "Left grip" if demo.grip == Tune.Grip.LEFT else "Right grip"
		var high: bool = active.swing.regrip != null and active.swing.regrip.high
		if active.swing.regrip:
			section.text = "Right → Left" if active.grip == Tune.Grip.RIGHT else "Left → Right"
			var t: float = active.swing.recovery
			if active.swing.grounded:
				phase.text = "Draw back" if t < 0.18 else ("Grip change" if t < 0.66 else "Settle into guard")
			elif a == A.LIGHT and not active.hit:
				phase.text = "Carry across" if t < 0.18 else ("Low grip change" if t < 0.76 else "Settle into guard")
			elif a == A.LIGHT:
				phase.text = "Recoil" if t < 0.22 else ("Grip change" if t < 0.84 else "Settle into guard")
			elif high:
				phase.text = "Carry upward" if t < 0.20 else ("High grip change" if t < 0.81 else "Settle into guard")
			else:
				phase.text = "Carry through" if t < 0.18 else ("Low grip change" if t < 0.68 else "Settle into guard")
			status.text = "Hit" if active.hit else "Miss"
		if active == demo and selection == 0 and not demo.target.visible:
			status.text = "Right foot forward" if demo.grip == Tune.Grip.LEFT else "Left foot forward"
		if not status.text and active.queued:
			status.text = "Kick queued" if a == A.PARRY and active.follow == A.IDLE else "Follow-up queued"
		if not status.text:
			status.text = "%.2f m  ·  %s" % [active.actor.position.distance_to(active.target.position),
					active.opponent_name()]
		track.cursor = active.frame
		if a in [A.HEAVY, A.RETURN, A.LIGHT, A.RISE, A.OVERHEAD, A.JUMP, A.FINISH]:
			var delay: int = active._delay if a in [A.LIGHT, A.HEAVY, A.RETURN] else 0
			var timing = active.attack.timing
			var phases := PackedFloat32Array()
			for i in 6:
				phases.append(timing.durations[i] * 0.06)
			phases[0] += delay
			phases[1] += active.swing.duration_ms * 0.06
			track.names = PackedStringArray(Tune.Underhand.PHASES if a == A.RISE or high else Tune.Timing.PHASES)
			if active.swing.grounded:
				track.names = PackedStringArray(Lab.Swing.Grounded.PHASES)
			track.phases = phases
			track.total = delay + Tune.frames(timing.total_ms + active.swing.duration_ms)
			var handoff: int = active.overhead_switch_start()
			if handoff >= 0:
				track.names[5] = "Overhead grip change"
				track.phases[5] = Tune.frames(active._return_ms())
				track.total = handoff + int(track.phases[5])
			if a in [A.HEAVY, A.RETURN, A.LIGHT, A.RISE]:
				track.bounds = Vector2i(active._open_frame, active._close_frame)
				track.limits = Vector2i(delay, delay + active._windup_end)
				if a == A.LIGHT and active.reacting:
					if active.outcome_tick >= 0:
						track.reaction = active._light_move()
						track.phases[4 if active.hit else 5] += active.extra_ticks
						track.total = delay + ceili(timing.total_ms * 0.06 + active.extra_ticks - 0.0001)
						status.text = "Hit" if active.hit else "Miss"
						if not active._window() and not active.queued:
							status.text += "  ·  Recovering"
					else:
						if active.preparing():
							status.text = "Preparing"
						elif active.windup_depth() >= 0.0:
							status.text = "Windup"
						else:
							status.text = "Committed"
				var change: int = active.light_switch_start()
				if change >= 0:
					# The reaction window may close before the usual follow-through.
					var remaining := float(change)
					for i in 4:
						track.phases[i] = minf(remaining, track.phases[i])
						remaining -= track.phases[i]
					track.phases[4] = remaining
					track.phases[5] = Tune.frames(active._return_ms())
					track.names[5] = "Recoil grip change" if active.hit else "Miss grip change"
					track.total = change + int(track.phases[5])
				var rising: bool = a == A.RISE and active._switch_after_attack(active.high_finish) and not (active.queued and active.hit)
				if a in [A.HEAVY, A.RETURN] or rising:
					var split := track.limits.y
					track.phases[4] = split - track.phases[0] - track.phases[1] - track.phases[2] - track.phases[3]
					var duration: float = timing.durations[5]
					if high or rising:
						duration = active._cut_settings.high_ms
						track.names[5] = "High grip change"
					elif active.swing.regrip or (a == A.HEAVY and active._switch_after_attack(active.low_finish)):
						duration = active._cut_settings.low_ms
						track.names[5] = "Low grip change"
					track.phases[5] = Tune.frames(active._return_ms() if a == A.RETURN else duration)
					track.total = split + int(track.phases[5])
					if a == A.RETURN:
						track.cursor += split
					elif a == A.HEAVY and (active.queued or (not testing and selection == 10)):
						track.total = split
		else:
			match a:
				A.DRAW: track.total = Clips.LIGHT_LOAD
				A.BASH: track.total = active.swing.bash.duration()
				A.PARRY, A.DODGE: track.total = active.defence_total()
				A.KICK: track.total = Lab.KICK_DURATION
				_:
					track.total = active.swing.light.idle_ticks
					track.cursor = active._clock
			track.names = PackedStringArray([section.text])
			track.phases = PackedFloat32Array([track.total])
			if a == A.KICK:
				track.names = PackedStringArray(["Step", "Lift", "Kick", "Recover"])
				track.phases = PackedFloat32Array([11, 6, 8, Lab.KICK_DURATION - 25])
			if a in [A.DODGE, A.PARRY]:
				var p: Vector3i = active.defence_phases()
				track.names = PackedStringArray(["Push", "Evade", "Land"] if a == A.DODGE else ["Prepare", "Parry", "Recover"])
				track.phases = PackedFloat32Array([p.x, p.y, p.z])
			if a == A.BASH and active.swing.bash is Lab.SteppingBash:
				if active.frame >= Lab.Bash.EXTEND and active.swing.bash.contact < 0:
					track.names = PackedStringArray(["Load", "Drive", "Bash", "Overextended", "Recover"])
					track.phases = PackedFloat32Array(Lab.SteppingBash.DRIVE_PHASES + Lab.SteppingBash.MISS_PHASES)
				else:
					track.names = PackedStringArray(["Load", "Drive", "Bash", "Brace", "Rear step", "Front step", "Settle"])
					track.phases = PackedFloat32Array(Lab.SteppingBash.DRIVE_PHASES + Lab.SteppingBash.HIT_PHASES)
			if not testing and _finished:
				track.total = maxi(1, _elapsed - _segment)
				track.cursor = track.total
				phase.text = "Complete"
				track.names = PackedStringArray(["Ready"])
				track.phases = PackedFloat32Array([track.total])
		if _knight_preview():
			section.text = MOVES[selection]
			track.total = _knight_length()
			track.cursor = _elapsed
			track.names = PackedStringArray(["Windup", "Approach", "Defend", "Kick" if selection == KICK_PREVIEW else "Recover"])
			var defend := _defend_at()
			var approach := mini(48, defend - 1)
			track.phases = PackedFloat32Array([approach, defend - approach, Knight.CONTACT - defend, track.total - Knight.CONTACT])
			if a == A.IDLE:
				phase.text = "Incoming" if _elapsed < Knight.CONTACT else "Ready"
		var span: Vector2i = active.recovery_span()
		track.leads = active.recovery_leads(span)
		track.ready_tick = track.cursor + span.y - active.frame
		if active.buffered != A.IDLE:
			status.text = "Next  ·  " + active.buffered_label()
		if span.y > active.frame and active.frame >= span.x:
			var left: int = span.y - active.frame
			if left <= track.leads.y:
				phase.text = "Move + buffer" if left <= track.leads.x else "Move now"
			elif left <= track.leads.x:
				phase.text = "Buffer open"
	elif active == pair:
		section.text = "Paired parry"
		phase.text = pair.panel._status.text
		status.text = pair.panel._angle.text
		track.total = pair.duration()
		track.phases = PackedFloat32Array([48, 11, 11, track.total - 70])
		track.names = PackedStringArray(["Approach", "Input", "Catch", "Recovery"])
		track.cursor = pair.tick
	else:
		section.text = "Grip change" if selection == 7 else studies.get_item_text(studies.selected)
		phase.text = legacy.hud._phase.text
		status.text = legacy.hud._contact.text
		track.total = Tune.frames(legacy._total_ms)
		if selection == 7:
			track.total = legacy._offset.grip_change.TICKS
		elif selection in [35, 36, 37]:
			track.total = Lab.Bash.TOTAL
		elif selection == 38:
			track.total = legacy._offset.light.idle_ticks
		track.cursor = legacy.tick if legacy.tick else _elapsed
		if selection not in [7, 38]:
			for duration in legacy.hud.phase_durations():
				track.phases.append(duration if selection in [35, 36, 37] else duration * 0.06)
			if track.phases.size() == 6:
				track.names = PackedStringArray(Tune.Timing.PHASES)
	clock.text = "F %03d     %d / %d ms" % [track.cursor, roundi(track.cursor / 0.06), roundi(track.total / 0.06)]
	if track.show_cancels:
		track.cancel_bands(active)
	track.queue_redraw()
