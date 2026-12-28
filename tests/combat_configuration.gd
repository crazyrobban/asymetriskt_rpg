extends SceneTree
## Exercise the same sliders, mode switches and file callbacks a tester uses.
const Lab := preload("res://tools/combat_lab/playtest.gd")
const A := Lab.Action
var b
var c
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func advance(count: int) -> void:
	for i in count:
		b._physics_process(Lab.STEP)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	b._input(event)


func check_profiles() -> void:
	var prefix := "user://configuration_test_%d" % Time.get_ticks_usec()
	var path := prefix + ".json"
	b.tuning.path = prefix + ".cfg"
	b.choose(2)
	b.seek(29)
	key(KEY_F3)
	check(c.visible and not b.running, "Configuration must freeze playback")
	c.select_action(2)
	c._fields.hit_ms[0].value = 450
	c._fields.miss_ms[0].value = 550
	c.select_action(3)
	c._fields.open[0].value = 21
	c._fields.close[0].value = 74
	c.select_tab(1)
	c._fields.duration[0].value = 730
	c._fields.move_heavy[0].value = 225
	for field in c._body.get_children():
		if field is CheckBox:
			field.button_pressed = true
	c.select_action(0)
	c._fields.parry_start[0].value = 5
	c._fields.parry_active[0].value = 4
	c.select_tab(2)
	c._fields.parry_success[0].value = 13
	c._fields.parry_fail[0].value = 26
	check(b.tuning.values.kick_window == 13, "Kick window exceeds recovery")
	c.select_tab(1)
	c._fields.kick_window[0].value = 7
	c._fields.stagger[0].value = 14
	c.select_action(1)
	c._fields.dodge_distance[0].value = 1.25
	c._fields.dodge_start[0].value = 5
	c._fields.dodge_active[0].value = 9
	c.select_tab(1)
	c._fields.dodge_land[0].value = 10
	c.select_action(10)
	c._allow(false, "cancel_bash")
	c.select_tab(1)
	c._fields.dodge_cooldown[0].value = 14
	c._fields.cancel_penalty[0].value = 7
	c.select_tab(2)
	c._fields.parry_heavy_pct[0].value = 53
	c._fields.dodge_heavy_pct[0].value = 37
	c._pick_windup(0)
	c._fields.parry_light_pct[0].value = 65
	c.select_action(2)
	c.select_tab(2)
	check(c._fields.parry_light_pct[0].value == 65, "Action tab and shared tab diverged")
	c._reset_tab()
	check(b.tuning.values.parry_light_pct == 40 and b.tuning.values.parry_heavy_pct == 53, "Tab reset leaked")
	c.select_action(9)
	c._fields.buffer_ms[0].value = 300
	key(KEY_ESCAPE)
	check(not c.visible and b.timeline.cursor == 29 and not b.running, "Lost paused frame")
	check(b.live.low_finish and b.demo.attack.timing.durations[5] == 730, "Recovery not shared")
	check(b.demo._open_frame == roundi(0.21 * b.demo._windup_end), "Follow-up opening ignored")
	check(b.demo._close_frame == roundi(0.74 * b.demo._windup_end), "Follow-up closing ignored")
	key(KEY_F3)
	b.preview_action(2, true)
	check(b.follow.button_pressed, "Follow-up preview did not arm the chain")
	advance(b.demo._join + 5)
	check(b.demo.action == A.RISE, "Follow-up preview failed to chain")
	key(KEY_F3)
	b.preset(0)
	b.preset(2)
	check(not b.live.low_finish, "Reset kept grip switch")
	b.preset(1)
	check(b.live.low_finish and b.tuning.values.parry_active == 4, "Local preset lost settings")
	c._file_mode = true
	c._file_selected(path)
	b.preset(2)
	c._file_mode = false
	c._file_selected(path)
	var v = b.tuning.values
	check(v.dodge_cooldown == 14 and v.cancel_penalty == 7 and v.cancel_bash == 0, "JSON cancellation settings")
	check(v.parry_heavy_pct == 53 and v.dodge_heavy_pct == 37 and v.dodge_bash_pct == 25, "JSON windup")
	check(v.dodge_start == 5 and v.parry_active == 4 and v.hit_ms == 450 and v.miss_ms == 550, "JSON values")
	check(b.live.low_finish and v.buffer_ms == 300 and v.move_heavy == 225, "JSON recovery")
	check(b.tuning.windows.get(1) == Vector2(0.21, 0.74) and b.tuning.profiles[1][5] == 730, "JSON timings")
	var bad = JSON.parse_string(FileAccess.get_file_as_string(path))
	bad.settings.dodge_active = -1
	bad.settings.parry_start = 18
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(bad))
	file.close()
	check(not b.tuning.import_profile(path) and b.tuning.values.parry_start == 5, "Invalid profile changed state")
	var old = JSON.parse_string(JSON.stringify(bad))
	old.settings.dodge_active = 9
	old.settings.parry_start = 5
	for name_key in Lab.Tuning.WINDUP_KEYS:
		old.settings.erase(name_key)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var imported := Lab.Tuning.new()
	check(imported.import_profile(path) and imported.values.parry_heavy_pct == 40 and imported.values.dodge_light_pct == 25, "Previous profile migration")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.tuning.path))


func check_defence() -> void:
	c.select_action(0)
	b.preview_action(6)
	advance(7)
	check(b.demo.can_kick() and b.demo._stagger == 14, "Preview ignored new contact time")
	check(b.timeline.total == 22, "Successful parry timeline")
	key(KEY_F3)
	b.start_drill()
	var live = b.live
	check(b.testing and b.running and live.drill == Lab.Target.SPAR, "Start drill")
	for lead in [4, 5, 8, 9]:
		live.reset()
		live._spar = Lab.Knight.CONTACT - lead
		live.request(A.PARRY, Lab.DIRECTIONS[live._threat])
		advance(lead)
		var success: bool = lead in [5, 8]
		check(live.can_kick() == success, "Parry boundary %d" % lead)
		if success:
			advance(7)
			check(not live.can_kick(), "Kick window did not close")
		var total := 22 if success else 35
		advance(total - live.frame - 1)
		check(live.action == A.PARRY, "Early parry recovery")
		advance(1)
		check(live.action == A.IDLE, "Late parry recovery")
	for lead in [4, 5, 13, 14]:
		live.reset()
		live._spar = Lab.Knight.CONTACT - lead
		live.request(A.DODGE, Vector2.RIGHT)
		advance(lead)
		check((live._result == "Dodged") == (lead in [5, 13]), "Dodge boundary %d" % lead)
		advance(24 - lead)
		check(live.action == A.IDLE and is_equal_approx(live.actor.position.x, 1.25), "Dodge movement")
	live.reset()
	live.request(A.DODGE, Vector2.RIGHT)
	advance(4)
	key(KEY_F3)
	c.select_action(1)
	c._fields.dodge_active[0].value = 20
	advance(40)
	check(live.frame == 4, "Hidden fight advanced")
	key(KEY_F3)
	check(live.defence_total() == 24 and b.running, "Changed active dodge")
	advance(20)
	if live.tuning.values.refined:
		live.request(A.DODGE, Vector2.LEFT)
		check(live.action == A.IDLE and live.dodge_wait == 14, "Dodge cooldown ignored")
		advance(14)
	live.request(A.DODGE, Vector2.LEFT)
	check(live.action == A.DODGE and live.defence_total() == 35, "New dodge did not pick up settings")
	b.mode(false)
	b.choose(6)
	b.select_opponent(1, "knight")
	b.seek(Lab.Knight.CONTACT)
	check(b.demo.can_kick(), "Retimed knight parry missed")
	b.choose(b.DODGE_PREVIEW)
	b.seek(Lab.Knight.CONTACT)
	check(b.demo._result == "Dodged", "Retimed knight dodge missed")


func same_values(a: Dictionary, b_values: Dictionary) -> bool:
	# Slot loading normalizes numeric dropdown indices from float to int.
	if a.size() != b_values.size():
		return false
	for k in a:
		if a[k] != b_values.get(k):
			return false
	return true


func check_cancel_editor() -> void:
	var tune = b.tuning
	tune.reset()
	tune.values.refined = 1
	b.mode(false)
	b.choose(2)
	b.seek(16)
	b.tabs[5].pressed.emit()
	var panel = b.cancels
	check(panel.visible and b.timeline.show_cancels, "Missing cancellation inspector")
	var baseline: Dictionary = tune.values.duplicate()
	var timings: Array = tune.profiles.duplicate(true)
	check(b.timeline.bands.parry[-1].y == 22 and b.timeline.bands.dodge[-1].y == 18, "Heavy timeline disagrees with inputs")
	for mode in Lab.Rules.NAMES.size():
		panel._preset.item_selected.emit(mode)
		check(tune.rule_mode() == mode and tune.profiles == timings, "Combat preset modified timings")
		check(b.timeline.bands.is_empty() == (mode == 0), "Preset did not update bands")
	panel.apply_preset(Lab.Rules.Mode.BALANCED)
	check(tune.values == baseline, "Balanced settings changed")
	panel._open(1)
	panel._fields.prep_heavy_parry.value = 52
	panel._fields.blend_heavy_parry.value = 4
	check(tune.rule_mode() == -1 and b.timeline.bands.parry[0].y == 6, "Custom preparation timing")
	panel._fields.allow_heavy_parry.button_pressed = false
	check(not b.timeline.bands.has("parry"), "Inactive band visible")
	panel._open(0)
	panel._fields.cancel_multiple.button_pressed = true
	panel._fields.cancel_recovery.button_pressed = true
	panel._open(2)
	panel._fields.cancel_cap.value = 4
	panel._fields.recovery_pct.value = 36
	panel._fields.parry_delay.value = 8
	key(KEY_F3)
	c.select_action(10)
	c.select_tab(3)
	c._pick_windup(1)
	check(c._fields.blend_heavy_parry[0].value == 4, "Matrix missing side panel change")
	c._fields.blend_heavy_parry[0].value = 9
	key(KEY_ESCAPE)
	panel._open(1)
	check(panel._fields.blend_heavy_parry.value == 9, "Side panel missing matrix change")
	var snapshot: Dictionary = tune.values.duplicate()
	var path := "user://rules_test_%d" % Time.get_ticks_usec()
	tune.path = path + ".cfg"
	check(tune.save(1) and tune.export_profile(path), "Saving custom rules")
	tune.reset()
	check(tune.load_slot(1) and same_values(tune.values, snapshot), "Slot lost custom rules")
	tune.reset()
	check(tune.import_profile(path) and same_values(tune.values, snapshot), "JSON lost custom rules")
	var old = JSON.parse_string(FileAccess.get_file_as_string(path))
	for k in Lab.Rules.preset(2):
		if not Lab.Tuning.BASE.has(k):
			old.settings.erase(k)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(tune.import_profile(path) and tune.rule_mode() == 2, "Pre-matrix profile migration")
	old.settings.cancel_cap = 12
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(not tune.import_profile(path) and tune.rule_mode() == 2, "Partial matrix corrupted settings")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tune.path))


func run() -> void:
	change_scene_to_file("res://tools/combat_lab/combat_lab.tscn")
	await scene_changed
	b = current_scene
	b.set_physics_process(false)
	c = b.config
	await physics_frame
	await physics_frame
	check_profiles()
	check_defence()
	check_cancel_editor()
	if not failed:
		print("PASS: live controls, attack windows, parry and dodge boundaries, previews and profile round trip")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
