extends SceneTree

const Slots := preload("res://characters/slots.gd")
var player: CharacterBody3D
var raider: CharacterBody3D
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(65).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func equip(item: String) -> void:
	var panel = current_scene.inventory
	panel.open()
	panel.board.get_node(item).activated.emit()
	panel.close()
	await frames(3)


func capture(file: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/screenshots/" + file + ".png")


func strike(action: String) -> void:
	var key := "skill_q" if action == "skill_q" else "attack"
	Input.action_press(action)
	Input.action_press(key)
	await player.attack_started
	await physics_frame
	Input.action_release(action)
	Input.action_release(key)
	var i := 0
	while player.attack.progress < 1.0:
		await physics_frame
		i += 1
		if i == 42 and player.model.human.mace.visible and not raider.helmet_on:
			await capture("helmet-off")


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	raider = current_scene.raider
	raider.target = null
	raider.rotation.y = PI
	raider.position = Vector3.FORWARD * 1.30
	player.shoulder.rotation.x = -0.3
	await equip("Dagger")
	player.position = Vector3(1.0, 0, 1.35)
	player.orbit.rotation.y = 0.36
	await frames(24)
	await capture("great-helm")
	player.position = Vector3.ZERO
	player.orbit.rotation.y = 0
	await frames(30)
	await strike("move_forward")
	check(player.attack._hit and raider.health == 100 and raider.helmet_on, "Helmet must block dagger")
	await equip("Mace")
	await strike("move_forward")
	check(raider.helmet_on and raider.health == 88, "Standing overhead")
	await strike("skill_q")
	check(raider.opening() > 0, "Mace sweep missed")
	await strike("move_forward")
	check(not raider.helmet_on and raider.health == 83 and raider.consumed, "Helmet removal failed")
	check(current_scene.has_node("FallenHelmet"), "No detached helmet")
	check(not raider.indicator.visible, "Prone prompt covered helmet feedback")
	await frames(65)
	await equip("Dagger")
	await strike("move_back")
	check(player.attack._hit and raider.health == 83, "Chest exposed by helmet removal")
	await strike("move_forward")
	check(raider.health == 68, "Dagger did not reach exposed head")
	await equip("Mace")
	await strike("skill_q")
	check(raider.opening() > 0, "Second sweep missed")
	await equip("Dagger")
	player.position = Vector3.BACK * 0.35
	await strike("move_back")
	check(raider.health == 53, "Low stab failed on the prone exposed head")
	if not "--capture" in OS.get_cmdline_user_args():
		await check_heights()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: armored dagger, mace sweep, helmet removal, armored body and exposed head")
	quit(1 if failed else 0)


func check_heights() -> void:
	var saves := DirAccess.create_temp("helm")
	Slots.directory = saves.get_current_dir()
	for i in Slots.CLASSES.size():
		var role: String = Slots.CLASSES[i]
		check(Slots.create(i, role, role) == OK, "Slot creation")
		for height in [160, 205]:
			Slots.update_appearance(i, {"height": height})
			change_scene_to_file("res://levels/block_practice.tscn")
			await scene_changed
			player = current_scene.player
			raider = current_scene.raider
			raider.target = null
			raider.rotation.y = PI
			raider.position = Vector3.FORWARD * 1.25
			await equip("Mace")
			await strike("skill_q")
			check(raider.opening() > 0, "Sweep failed %s %d" % [role, height])
			await strike("move_forward")
			check(not raider.helmet_on, "Helmet stayed on %s %d" % [role, height])
			await frames(65)
			await equip("Dagger")
			player.position = Vector3.FORWARD * 0.15
			await strike("move_forward")
			check(raider.health == 80, "Missed head %s %d HP=%d" % [role, height, raider.health])
