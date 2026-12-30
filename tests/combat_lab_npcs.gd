extends SceneTree

const Editor := preload("res://tools/combat_lab_beta/combat_lab_beta.tscn")
const Study := preload("res://tools/combat_lab_beta/npc_study.gd")
const A := Study.A
var failed := false
var editor
var arena
var panel
var rig
var study
var setup: Dictionary
var trial


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func advance(ticks: int) -> void:
	for i in ticks: rig.tick_world()
	rig.update_view()
	arena._refresh()


func history(word: String) -> bool:
	return word in "\n".join(study.events)


func _run() -> void:
	# Pin the existing roster independently of the loop that exercises every
	# discovered resident. New roles can be added without breaking this check.
	var roster := Study.Data.catalog()
	for id in [
		"raider", "imp", "crow", "astrid", "mourner", "patron_ingrid", "patron_leif", "patron_magnus", "patron_runa",
		"guard", "patrol", "smith", "herbalist", "wounded", "sexton", "bearer", "cook", "sawyer", "cobbler",
		"sweep", "basket", "porter", "water", "draw", "mend", "reap", "rake", "sheaf", "flax",
		"walk", "limp", "talk", "supper", "warm"
	]:
		check(roster.has(id), "Missing playtest NPC " + id)
	editor = Editor.instantiate()
	editor.settings_path = "res://.godot/npc-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	current_scene = editor
	await physics_frame
	await process_frame
	editor.set_physics_process(false)
	var snapshot: Dictionary = editor.preview.snapshot()
	editor.tabs[3].pressed.emit()
	arena = editor.playtest
	arena.set_physics_process(false)
	arena.tabs[1].pressed.emit()
	rig = arena.rig
	trial = rig.trial
	panel = arena.browser
	study = rig.study
	setup = panel.setup
	check(study.enemy.scene_file_path == "res://enemies/demon_imp.tscn", "Real Imp scene")
	check(study.enemy.target == study.visitor and not study.enemy.is_physics_processing(), "AI only ticks on arena clock")
	await capture("beta-playtest-npc")
	arena._play()
	advance(226)
	check(history("Chasing") and history("Hatchet swing") and history("Recovering") and trial.damage[1] == 10, "Actual chase and strikes")
	check(arena.monitor.history.item_count == study.events.size(), "History mirrors events")
	await capture("beta-npc-live")
	var seen: int = study.events.size()
	editor.tabs[0].pressed.emit()
	editor.tabs[3].pressed.emit()
	check(study.events.size() == seen and trial.elapsed == 226 and not arena.running, "Returning to the same test keeps a paused history")
	setup.gap = 2.8
	arena._reset()
	for i in 20:
		await physics_frame
		rig.tick_world()
	rig.request(A.HEAVY)
	check(study.state == "Backstepping", "Imp reacts to real attack signal")
	setup.gap = 4.0
	panel.choose("raider")
	panel.controls_by_key.fixed.item_selected.emit(1)
	panel.controls_by_key.attack.item_selected.emit(1)
	panel.controls_by_key.gap.value = 1.25
	var pos: Vector3 = study.enemy.position
	advance(180)
	check(study.enemy.position == pos and trial.damage[1] == 0, "Stationary on-command holds")
	arena.key_press(KEY_T)
	advance(27)
	await capture("beta-npc-stationary")
	advance(180)
	check(trial.damage[1] == 10 and study.enemy.position == pos, "One commanded attack, then rest")
	arena._reset_subject()
	check(trial.damage[1] == 10 and history("NPC reset"), "Reset NPC retains the round")
	arena._reset()
	check(trial.elapsed == 0 and not history("NPC reset"), "Full reset clears events")
	panel.controls_by_key.gap.value = 1.8
	arena._trigger()
	advance(80)
	check(history("Mace swing missed") and trial.damage[1] == 0, "Outside reach the real attack misses")
	panel.controls_by_key.attack.item_selected.emit(2)
	panel.controls_by_key.gap.value = 2.0
	arena._panel(false)
	arena.settings.select(1)
	arena.settings.controls.dealt.value = 50
	arena.key_press(KEY_F)
	advance(180)
	check(study.enemy.health == 50 and trial.hp[1] == 50, "Real enemy receives scaled weapon damage")
	await capture("beta-npc-settings")
	arena.settings.select(3)
	arena.settings.apply_button.pressed.emit()
	advance(60)
	check(study.enemy.health == 45 and history("Effect"), "Effects reduce enemy health")
	arena._panel(true)
	arena.settings.select(1)
	arena.settings._restore()
	arena.key_press(KEY_F)
	advance(180)
	check(study.dead and trial.finished, "Raider defeat")
	arena._reset_subject()
	check(not trial.finished and study.enemy.health == 100, "NPC reset restores the enemy")
	panel.choose("imp")
	rig.request(A.LIGHT)
	advance(160)
	check(study.dead and trial.finished, "Imp defeat")
	await physics_frame
	arena._refresh()
	arena._reset_subject()
	check(not trial.finished and study.enemy.health == 40 and not rig.find_child("FallenImp", true, false), "Clean Imp reset")
	setup.fixed = false
	setup.gap = 12.0
	setup.sneak = false
	panel.choose("raider")
	advance(4)
	check(study.state == "Idle", "Unaware outside detection")
	arena._trigger()
	advance(3)
	check(study.state == "Chasing", "Alert bypasses detection")
	setup.sneak = true
	setup.gap = 7.0
	panel.choose("raider")
	advance(3)
	check(study.state == "Idle", "Sneak detection multiplier")
	panel.controls_by_key.sneak.button_pressed = false
	advance(2)
	check(study.state == "Chasing" and history("Player detected"), "Sneaking toggle changes detection without reset")
	setup.alert = true
	panel.choose("raider")
	advance(3)
	check(study.state == "Chasing", "Start alerted")
	_civilians()
	await capture("beta-npc-greeting")
	panel.choose("crow")
	advance(35)
	check(study.state == "Flying away", "Crow reacts to approach")
	arena.key_press(KEY_T)
	advance(385)
	check(study.state == "Feeding" and history("Returning"), "Crow returns after retreat")
	arena.key_press(KEY_T)
	advance(20)
	check(study.state == "Flying away" and history("Player approached"), "Repeat approach without resetting behaviour")
	for id in Study.Data.catalog():
		if id in Study.Data.ENEMIES: continue
		panel.choose(id)
		advance(6)
		check(study.resident and study.state != "", "Civilian routine " + id)
		await physics_frame
	check(snapshot == editor.preview.snapshot(), "Testing preserves draft")
	_config()
	editor.free()
	if not failed: print("PASS: game NPCs, AI, stationary attacks, monitoring, damage, resets, civilian routines, filters and Config")
	quit(int(failed))


func _civilians() -> void:
	setup.gap = 2.0
	panel.filter.item_selected.emit(2)
	panel.types.item_selected.emit(1)
	panel.search.grab_focus()
	panel.search.text_changed.emit("town")
	check(panel.search.has_focus(), "Changing filtered subject keeps search focus")
	panel.search.release_focus()
	panel.search.text = "town"
	panel.search.text_changed.emit("town")
	check(panel.ids == ["guard"], "Combined NPC filters")
	arena._play()
	advance(35)
	check(study.state == "Greeting", "Actual guard greeting")
	arena.key_press(KEY_F)
	advance(165)
	check(history("No hit response") and trial.damage[0] == 0, "Civilian contact reports absence of reaction")
	arena._reset()
	arena._play()
	advance(35)


func _config() -> void:
	panel.query = ""
	panel.search.text = ""
	panel.types.item_selected.emit(0)
	panel.filter.item_selected.emit(1)
	panel.choose("raider")
	panel.inspect_config.emit("raider")
	check(editor.current_tab == 2 and editor.config.npc.selected == "raider", "Edit selected NPC in Config")
	editor.preview.npc_edits.raider = {"max_health": 233, "damage": 17, "sight_range": 3.0}
	editor._edit()
	editor.tabs[3].pressed.emit()
	check(study.enemy.health == 233 and study.enemy.damage == 17 and study.enemy.get_node("Detection").sight_range == 3, "Draft stats reach game actor")
	check(editor.unsaved, "Config draft remains unsaved")
	arena.select(0)
	check(not rig.study and rig.target.visible and rig.opts.dummy_endless, "Restore dummy after testing")
	arena._trigger()
	advance(100)
	check(trial.damage[1] == 28 and trial.hp_cap[1] == 500, "Dummy still runs independently")
	arena.select(1)
	check(rig.study.enemy.health == 233, "NPC test reopens cleanly")


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
