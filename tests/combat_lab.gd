extends SceneTree

const Melee := preload("res://player/melee.gd")
const Timing := Melee.Timing
const G := Melee.Gear.ITEMS
const Move := Melee.Blade.Move
var failed := false
var saves := DirAccess.create_temp("combat_lab")


func _initialize() -> void:
	run.call_deferred()
	create_timer(30).timeout.connect(func(): quit(1))


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func check_profile(values: Array) -> void:
	var profile := Timing.new(values)
	var elapsed := 0.0
	for i in values.size():
		var progress := elapsed / profile.total_ms
		check(is_equal_approx(profile.pose_at(progress), Timing.POSES[i]), "Timing marker %d" % i)
		elapsed += values[i]
	var previous := 0.0
	for ms in profile.total_ms + 1:
		var pose := profile.pose_at(float(ms) / profile.total_ms)
		check(pose >= previous and pose <= 1.0, "Invalid pose curve")
		previous = pose
	check(previous == 1.0, "Incomplete recovery")


func run() -> void:
	check_profile([40, 800, 40, 800, 40, 800])
	change_scene_to_file("res://tools/combat_lab/combat_lab.tscn")
	await scene_changed
	var lab = current_scene
	var panel = lab.hud
	panel.save_path = saves.get_current_dir().path_join("preview.cfg")
	panel.loop.button_pressed = false
	check(panel.offset_swing.button_pressed and lab.attack.timing.total_ms == 1500, "Offset lab default")
	var offset_clip = lab.model.overhead.clip
	panel.offset_swing.button_pressed = false
	check(lab.model.overhead.clip != offset_clip and lab.attack.timing.total_ms == 1500, "Compare at equal timing")
	panel.offset_swing.button_pressed = true
	check(lab.model.overhead.clip == offset_clip, "Restore offset swing")
	var attack := Melee.new("Warrior", lab.actor)
	for move in Timing.GREATAXE:
		var times := Timing.profile(G.Greataxe, move)
		check_profile(times)
		attack.start(G.Greataxe, move)
		check(attack.cooldown == Melee.attack_cooldown(G.Greataxe, false), "Inventory cooldown")
		panel.select_move(move)
		var overhead: bool = move == Move.OVERHEAD
		var clock := Timing.new(panel.LAB_OVERHEAD if overhead else times)
		var previous := Vector3.ZERO
		var speed := 0.0
		lab.playing = true
		while lab.playing:
			await physics_frame
			check(clock.pose_at(lab.attack.progress) == lab.attack.pose_progress(true), "Preview drift")
			if overhead:
				var point: Vector3 = lab.model.human.weapon.to_global(Vector3.UP * 1.10)
				var distance := point.distance_to(previous)
				if lab.tick == 22:
					check(point.z > 1.0 and point.y < 0.45, "Missing low backswing behind hip")
				if lab.tick >= 26 and lab.tick <= 46:
					check(distance >= speed * 0.96, "Lost momentum at frame %d" % lab.tick)
				if lab.tick == 40:
					check(point.x > 0.35 and point.y > 2.4 and lab.contact_tick == -1, "Shoulder clearance")
				previous = point
				speed = distance
		check(lab.contact_tick > 0 and lab.target.health == 90, "Expected one hit for move %d" % move)
		check(lab.tick == (90 if overhead else 72) and not lab.attack.locks_movement(), "Recovery or frame count")
	attack.start(G.Sword, Move.LEFT)
	attack.advance(0.1)
	check(attack.timing == null and attack.pose_progress(true) == attack.progress, "Sword fallback")
	attack.start(G.Greataxe, Move.SWEEP)
	check(attack.timing == null, "Special attack fallback")
	panel.select_move(Move.OVERHEAD)
	panel._timings[1].value = 500
	check(lab.attack.timing.total_ms == 1700 and lab.tick == 0, "Edited windup")
	panel.save_timings()
	panel.reset()
	check(lab.attack.timing.total_ms == 1500, "Reset")
	panel.load_timings()
	check(lab.attack.timing.total_ms == 1700, "Reload")
	attack.start(G.Greataxe, Move.OVERHEAD)
	check(attack.timing.total_ms == 1200, "Edited shared defaults")
	panel.select_move(Move.LEFT)
	check(lab.attack.timing.total_ms == 1200, "Edited another direction")
	panel.select_move(Move.OVERHEAD)
	panel.step.emit()
	await physics_frame
	check(lab.tick == 1 and not lab.playing, "Single step")
	panel.speed.value = 0.25
	panel.toggle.emit()
	for i in 12:
		await physics_frame
	check(lab.tick == 4, "Slow motion")
	panel.speed.value = 1.0
	while lab.contact_tick < 0 and lab.playing:
		await physics_frame
	check(lab.contact_tick > 47, "Longer windup should delay contact")
	await physics_frame
	check(lab.tick == lab.contact_tick and lab.camera.v_offset > 0, "Impact hold and camera")
	panel.step.emit()
	await physics_frame
	check(lab.tick == lab.contact_tick + 1 and lab.target.model.position.length() > 0, "Step through contact")
	panel.distance.value = 2.8
	panel.travel.value = 0.25
	panel.toggle.emit()
	while lab.playing:
		await physics_frame
	check(lab.actor.position.z == -0.25, "Preview travel")
	check(lab.contact_tick == -1 and lab.target.health == 100 and lab.tick == 102, "Miss")
	check(lab.camera.v_offset == 0.0 and lab.target.model.position == Vector3.ZERO, "Feedback on miss")
	if not failed:
		print("PASS: timing curves, four contacts, isolation, save/load, step, slow motion, hitstop and miss")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
