extends SceneTree

const Editor := preload("res://tools/combat_lab_beta/combat_lab_beta.tscn")
const A := preload("res://tools/combat_lab_beta/preview.gd").Action
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _run() -> void:
	var editor = Editor.instantiate()
	editor.settings_path = "res://.godot/config-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	await physics_frame
	await process_frame
	editor.set_physics_process(false)
	var rig = editor.preview
	editor.select_action(A.HEAVY)
	editor._physics_process(0.0)
	var original: Dictionary = rig.snapshot()
	editor.tabs[3].pressed.emit()
	var arena = editor.playtest
	arena.set_physics_process(false)
	var live = arena.rig
	var trial = live.trial
	await capture("beta-playtest")
	arena._choice(1, "behavior")
	arena.settings.select(3)
	trial.apply()
	arena._play()
	for i in 145: live.tick_world()
	arena._physics_process(0.0)
	await capture("beta-playtest-effects")
	arena._fullscreen()
	await capture("beta-playtest-full")
	arena._fullscreen()
	arena.settings.select(5)
	await capture("beta-playtest-stats")
	arena.select(1)
	await capture("beta-playtest-npc")
	check(arena.monitor.visible and live.study.enemy != null, "NPC test loads a game scene")
	arena.select(2)
	await capture("beta-playtest-encounter")
	check(not arena.running and arena.holder.visible and arena.rig.encounter != null, "Encounter opens a paused group")
	arena.select(1)
	arena.browser.kind = "Demon"
	arena.browser.query = "imp"
	arena.browser.refresh()
	check(arena.browser.ids == ["imp"], "NPC browser must combine search and type filters")
	arena.select(0)
	check(editor.current_tab == 3 and arena.holder.visible, "Training dummy page")
	arena.key_press(KEY_H)
	check(arena.guide.visible and not arena.running, "Help pauses the test")
	await capture("beta-playtest-controls")
	arena.key_press(KEY_ESCAPE)
	await process_frame
	var click := InputEventMouseButton.new()
	click.position = arena.holder.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)
	check(live.action == A.LIGHT and arena.running, "Arena click must reach the player")
	arena._reset()
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	root.push_input(key, true)
	check(live.action == A.HEAVY and arena.running, "Keyboard attack via the editor")
	for i in 180: live.tick_world()
	check(trial.hits[0] == 1, "The default heavy attack can hit at the initial gap")
	_drills(arena)
	_modifiers(arena)
	_effects(arena)
	check(rig.snapshot() == original, "A session must never edit the Actions or Config draft")
	editor.tabs[0].pressed.emit()
	check(not arena.visible and not arena.running, "Leaving stops the arena")
	rig.balance.capacity += 1
	editor._edit()
	editor.tabs[3].pressed.emit()
	check(editor.unsaved and trial.maximum == rig.balance.capacity, "Use current unsaved draft")
	live.balance.capacity += 1
	check(live.balance.capacity != rig.balance.capacity, "Playtest owns an independent copy")
	editor.free()
	if not failed: print("PASS: Playtest drills, timing, damage, weight, effects, encounter and draft isolation")
	quit(int(failed))


func _drills(arena) -> void:
	var sim = arena.rig
	var t = sim.trial
	arena._defaults()
	arena.settings.select(0)
	arena.settings.controls.speed.value = 50
	sim.simulate(0.2)
	check(t.elapsed == 6, "Global speed must scale the entire simulation")
	arena.key_press(KEY_RIGHT)
	check(t.elapsed == 7 and not arena.running, "Single step while paused")
	arena.settings._restore()
	check(arena.v.speed == 100, "Reset speed group")
	arena.key_press(KEY_R)
	for i in 200: sim.tick_world()
	check(sim._turns == 0 and not sim.attacking, "Passive dummy stays idle")
	arena.key_press(KEY_T)
	check(arena.running and arena.v.behavior == 3, "Trigger switches to on-command mode")
	for i in sim.Knight.CONTACT - sim.defence.parry_start - 1: sim.tick_world()
	check("Parry now" in sim.cue_text(), "Cue matches the parry window")
	sim.request(A.PARRY, sim.DIRECTIONS[sim._threat])
	for i in sim.defence.parry_start + 1: sim.tick_world()
	check(t.parries == 1 and t.damage[1] == 0 and sim.can_kick(), "Directional parry and kick window")
	sim.request(A.KICK)
	for i in 300: sim.tick_world()
	check(t.hits[0] == 1 and t.damage[0] == 15, "A successful parry allows a kick")
	check(sim._turns == 1, "On-command attacks only once")
	arena.v.dummy_attack = 50
	arena._reset()
	arena._trigger()
	for i in sim.Knight.CONTACT * 2 - sim.defence.parry_start - 1: sim.tick_world()
	check("Parry now" in sim.cue_text(), "Cue adjusts to a slower dummy")
	sim.request(A.PARRY, sim.DIRECTIONS[sim._threat])
	for i in sim.defence.parry_start + 1: sim.tick_world()
	check(t.parries == 1, "Parry against half-speed dummy")
	arena.v.dummy_attack = 100
	arena._choice(1, "behavior")
	for weapon in 2:
		arena._choice(weapon, "weapon")
		for move in sim.Trial.ATTACKS[weapon].size():
			arena._choice(move, "move")
			arena._choice(move % 2, "side")
			for i in 180: sim.tick_world()
			check(t.hits[1] == 1 and t.damage[1] > 0, "Repeat drill %s / %s" % [weapon, move])
	arena._choice(2, "behavior")
	arena.controls.delay.value = 0.0
	for i in 400: sim.tick_world()
	check(sim._turns >= 2 and t.hits[1] >= 2, "Multiple random drills")
	arena._defaults()
	arena.controls.gap.value = 2.0
	arena.key_press(KEY_F)
	for i in 180: sim.tick_world()
	check(t.hits[0] == 1 and t.damage[0] == 100 and t.spent == 31, "Heavy damage and stamina")
	arena._reset()
	check(t.hits[0] == 0 and t.elapsed == 0 and not arena.running, "Round reset clears results")


func _modifiers(arena) -> void:
	var sim = arena.rig
	var t = sim.trial
	var v = arena.v
	v.unlimited = false
	v.weight = 60
	v.capacity = 60
	v.dealt = 150
	v.dummy_taken = 50
	v.armor = 20
	v.dummy_endless = false
	sim.restart()
	check(is_equal_approx(t.movement(0), 0.5) and t.attack_rate(0) == 1, "Load affects movement only")
	sim.request(A.HEAVY)
	for i in 180: sim.tick_world()
	check(t.spent == 39 and t.hp[1] == 440, "Weight, damage multipliers and armour")
	t.stamina = 0
	sim.request(A.HEAVY)
	check(sim.action == A.IDLE, "Reject unaffordable attack")
	v.endless = false
	t.strike(1, 200)
	check(t.finished and t.hp[0] == 0, "Finite health ends a round")
	v.merge(sim.Trial.BASE, true)
	arena._reset()


func _effects(arena) -> void:
	var t = arena.rig.trial
	var v = arena.v
	v.dummy_endless = false
	v.stacks = 2
	arena.settings.select(3)
	arena.settings.apply_button.pressed.emit()
	check(t.calculate().total == 100, "Stacked effect calculator")
	for i in 59: t.tick(0)
	check(t.hp[1] == 500, "No early damage tick")
	t.tick(0)
	check(t.hp[1] == 490, "First tick after one second")
	v.effect = 4
	v.power = 50
	t.apply()
	check(t.attack_rate(1) == 0.5 and t.movement(1) == 1, "Attack slow only affects attacks")
	for i in 540: t.tick(0)
	check(t.hp[1] == 400 and t.active.size() == 1, "Only complete ticks up to expiry")
	for i in 60: t.tick(0)
	check(t.active.is_empty() and t.attack_rate(1) == 1, "Slow expires on the world clock")
	v.target = 0
	v.effect = 8
	v.unlimited = false
	v.interval = 0.3
	v.duration = 1.0
	t.apply()
	for i in 60: t.tick(0)
	check(t.stamina == t.maximum - 15 and t.active.is_empty(), "Three complete stamina ticks")
	t.apply()
	arena.settings._restore()
	check(t.active.is_empty() and v.interval == 1, "Reset clears effects")


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
