extends SceneTree

const Editor := preload("res://tools/combat_lab_beta/combat_lab_beta.tscn")
const Study := preload("res://tools/combat_lab_beta/npc_study.gd")
const A := Study.A
var failed := false
var editor
var arena
var panel
var rig
var group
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


func _run() -> void:
	editor = Editor.instantiate()
	editor.settings_path = "res://.godot/encounter-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	current_scene = editor
	await physics_frame
	await process_frame
	editor.set_physics_process(false)
	var snapshot: Dictionary = editor.preview.snapshot()
	editor.tabs[3].pressed.emit()
	arena = editor.playtest
	arena.set_physics_process(false)
	arena.tabs[2].pressed.emit()
	rig = arena.rig
	trial = rig.trial
	panel = arena.groups
	group = rig.encounter
	setup = panel.setup
	check(rig.camera_mode == 1 and not arena.running and panel.visible, "Ready in gameplay")
	check(group.members.size() == 3 and group.members[2].id == "imp", "Mixed roster")
	for npc in group.members:
		check(npc.enemy.scene_file_path == Study.Data.ENEMIES[npc.id].resource_path, "Shipped scene")
		check(not npc.enemy.is_physics_processing() and npc.enemy.target == npc.visitor, "Controlled clock")
	await capture("beta-playtest-encounter")
	arena.key_press(KEY_T)
	var locked = rig.body.target_lock.target
	arena.key_press(KEY_T)
	check(locked != null and rig.body.target_lock.target != locked, "Cycle between living enemies")
	rig.body.target_lock.clear()
	advance(35)
	check(group.members[0].state == "Chasing" and group.members[1].state != "Idle", "Independent pursuit")
	arena._camera(2)
	await capture("beta-encounter-live")
	advance(202)
	check(trial.damage[1] > 10 and "Player hit" in "\n".join(group.events), "AI attacks and shared history")
	arena._inspect(1)
	check(arena.monitor.source == group.members[1] and arena.monitor.history.item_count == group.members[1].events.size(), "Individual history")
	await capture("beta-encounter-member")
	arena._reset()
	check(trial.elapsed == 0 and arena.monitor.source == group, "Reset clears monitor")
	_formations()
	_combat()
	await physics_frame
	arena._reset()
	arena.select(1)
	check(not rig.encounter and rig.study.enemy != null and not trial.group_effect.is_valid(), "Return to single NPC")
	arena.select(2)
	arena.select(0)
	check(rig.target.visible and rig.opts.dummy_endless and rig.camera_mode == 0, "Restored dummy")
	check(snapshot == editor.preview.snapshot(), "Draft unchanged")
	if not failed: print("PASS: group setup, formations, independent AI, targeting, history, damage, effects and resets")
	quit(int(failed))


func _formations() -> void:
	panel.add.pressed.emit()
	check(group.members.size() == 4, "Add group")
	panel._resize_group(setup.groups[2], 4)
	check(group.members.size() == 8 and panel.add.disabled, "Limit")
	for i in 5:
		for gap in [2.0, 6.0]:
			for count in range(1, 9):
				var checks = group.positions(count, i, gap, 19)
				for a in count:
					check(checks[a].length() < 7.9, "Position fits arena at both distance limits")
					for b in a:
						check(checks[a].distance_to(checks[b]) > 0.9, "Spacing at both limits")
	var layouts := []
	for i in 5:
		panel.formation.select(i)
		panel.formation.item_selected.emit(i)
		var points := []
		for npc in group.members:
			var point: Vector3 = npc.enemy.position
			check(point.length() <= 7.9, "Inside arena")
			for other in points: check(point.distance_to(other) >= 0.9, "Separate starts")
			points.append(point)
		check(not points in layouts, "Distinct layout")
		layouts.append(points)
	var start: Vector3 = group.members[0].enemy.position
	arena.key_press(KEY_RIGHT)
	check(trial.elapsed == 1 and not arena.running, "Advance a full group one tick")
	advance(180)
	check(trial.damage[1] > 0 and group.events.size() <= group.LIMIT, "Eight active enemies")
	arena._reset()
	check(group.members[0].enemy.position == start, "Repeatable reset")
	panel.shuffle.pressed.emit()
	check(group.members[0].enemy.position != start, "Random shuffle")
	panel._remove(2)
	panel.formation.select(0)
	panel.formation.item_selected.emit(0)
	check(group.members.size() == 3, "Remove group")


func _combat() -> void:
	setup.groups[0].fixed = true
	setup.groups[1].fixed = true
	panel.gap.value = 2
	var start: Vector3 = group.members[0].enemy.position
	var hp: float = trial.hp[1]
	advance(80)
	check(start == group.members[0].enemy.position and trial.damage[1] == 0, "Hold position")
	trial.apply()
	advance(60)
	check(trial.hp[1] == hp - 15 and group.members[0].enemy.health == 95, "Per-enemy effect")
	group.apply_effect(3.5, true)
	check(trial.hp[1] == hp - 4.5, "Fractional healing stays per enemy")
	arena._reset()
	arena._camera(1)
	# Lock onto a different enemy, then swing into the nearest capsule.
	rig.body.target_lock.cycle()
	var victim = group.members[1]
	check(rig.body.target_lock.target == victim.enemy, "Centre target")
	victim.enemy.position = Vector3(0, 0, -5)
	group.members[0].enemy.position = Vector3(0, 0, -2)
	rig.request(A.HEAVY)
	advance(170)
	check(group.members[0].dead and not victim.dead and not trial.finished, "Real blade hits the nearer enemy only")
	group.struck = victim
	group.contact(999)
	check(not trial.finished and trial.hp[1] == group.members[2].enemy.health, "Overkill stays local")
	group.struck = group.members[2]
	group.contact(999)
	check(trial.finished and trial.hp[1] == 0, "Last defeat ends fight")
	arena._inspect(2)
	check(arena.monitor.current.text == "Defeated", "Inspect defeated Imp")
	arena._reset()
	trial.options.endless = false
	setup.groups[0].fixed = false
	arena._reset()
	trial.hp[0] = 1
	advance(180)
	check(trial.finished and trial.hp[0] == 0, "Player defeat")
	trial.options.endless = true
	rig.npc_edits.raider = {"max_health": 233, "damage": 17, "sight_range": 3.0}
	arena._reset()
	check(group.members[0].enemy.health == 233 and group.members[1].enemy.damage == 17, "Group uses Config edits")
	check(trial.hp_cap[1] == 506, "Combined HP includes all overrides")


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		for i in 4:
			await physics_frame
			rig.update_view()
			arena._refresh()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
