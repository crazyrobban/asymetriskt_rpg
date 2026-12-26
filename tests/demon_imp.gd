extends SceneTree
## Exercise real 30-second gameplay intervals with the physics clock at 60 Hz.

var failed := false
var head_back := 0.0


func _initialize() -> void:
	run.call_deferred()
	create_timer(85.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var level := current_scene
	var player: CharacterBody3D = level.player
	var imps := level.get_node("Imps")
	check(level.imp_timer.wait_time == 30.0, "Incorrect spawn interval")
	await frames(1795)
	paused = true
	await frames(60)
	check(imps.get_child_count() == 0, "Spawned early or during pause")
	paused = false
	await frames(10)
	check(imps.get_child_count() == 1, "Expected one imp after 30 seconds")
	var imp := imps.get_child(0)
	var anim: AnimationPlayer = imp.animation
	check(anim.get_animation("Idle").loop_mode == Animation.LOOP_LINEAR, "Idle must loop")
	check(anim.get_animation("Walk").loop_mode == Animation.LOOP_LINEAR, "Walk must loop")
	check(anim.get_animation("Attack").loop_mode == Animation.LOOP_NONE, "Attack should finish")
	check(anim.current_animation == "Walk" and imp.position.length() > 5.0, "Missing approach")
	check(level.get_node("HUD/EnemyHP").text.begins_with("Demon Imp"), "Missing imp health")
	var rig: Skeleton3D = imp.get_node("Model/ImpRig/Skeleton3D")
	var axe := rig.find_bone("Hatchet")
	var head := rig.find_bone("Head")
	# SkeletonModifier3D restores the base pose after rendering. Sample the
	# final pose while the recoil is applied, in skeleton space.
	imp.recoil.modification_processed.connect(func():
		head_back = maxf(head_back, rig.get_bone_global_pose(head).origin.z))
	imp.take_damage(0)
	check(not imp.recoil.active, "Zero damage triggered a flinch")
	imp.take_damage(1)
	await frames(9)
	check(imp.recoil.active and anim.current_animation == "Walk", "Hit interrupted the walk")
	check(head_back > 0.01, "Head did not recoil during chase")
	await frames(20)
	check(not imp.recoil.active, "Hit reaction did not finish")
	while imp.state != imp.State.SWING:
		await physics_frame
	await frames(25)
	check(anim.current_animation == "Attack" and rig.get_bone_global_pose(axe).origin.y > 1.0,
			"Hatchet did not rise during windup")
	check(player.health == 100, "Early damage")
	imp.take_damage(1)
	await frames(8)
	check(imp.recoil.active and anim.current_animation == "Attack"
			and anim.current_animation_position > 0.5, "Hit restarted the attack")
	var hit: String = await imp.strike
	check(hit == "-5 HP" and player.health == 95, "Expected one hit")
	check(rig.get_bone_global_pose(axe).origin.z < -0.45, "Hatchet did not swing forward")
	Input.action_press("block")
	await frames(50)
	check(anim.current_animation == "Idle", "Attack must return to idle")
	var blocked: String = await imp.strike
	check(blocked == "Blocked" and player.health == 95, "Block failed")
	Input.action_release("block")
	while imp.state != imp.State.SWING:
		await physics_frame
	player.position = Vector3(0, 0, 3)
	var miss: String = await imp.strike
	check(miss == "Miss" and player.health == 95, "Hit after leaving reach")
	# Stay outside detection range until the next spawn, facing off the plane.
	player.position = Vector3(48, 0, -48)
	await frames(10)
	check(imp.state == imp.State.IDLE and anim.current_animation == "Idle", "Failed to disengage")
	while level.imp_timer.time_left > 0.05 and imps.get_child_count() == 1:
		await physics_frame
	check(imps.get_child_count() == 1, "Second imp spawned early")
	await frames(8)
	check(imps.get_child_count() == 2, "Second imp missing while first alive")
	var second := imps.get_child(1)
	check(absf(second.position.x) < 50.0 and absf(second.position.z) < 50.0, "Off-plane spawn")
	imp.take_damage(imp.health)
	player.position = Vector3.ZERO
	second.position = Vector3(0, 0, -1.05)
	second.health = 10
	for expected in [5, 0]:
		Input.action_press("attack")
		await frames(2)
		Input.action_release("attack")
		await frames(15)
		if expected:
			check(second.health == expected and second.recoil.active, "Punch did not trigger recoil")
		await frames(25)
	check(imps.get_child_count() == 0, "Dead imps not removed")
	check(level.raider.health == 100, "Raider took unintended damage")
	level.raider.take_damage(100)
	level.imp_timer.start(0.1)
	await frames(10)
	check(imps.get_child_count() == 1, "Spawning stopped after raider defeat")
	player.health = 5
	await imps.get_child(0).strike
	await frames(14)
	check(level.imp_timer.is_stopped() and level.result.text.begins_with("Defeated"),
			"Player defeat should stop spawns and persist on screen")
	if not failed:
		print("PASS: timed imp spawns, pause, rig, chase, hit reaction, hatchet, blocking, dodge and defeat")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
