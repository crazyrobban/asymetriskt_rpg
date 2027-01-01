extends SceneTree
## Exercise the opt-in route, loaded kit, leash, defeat and one-time reward.

const King := preload("res://enemies/cinder_king/king.gd")
const Arcade := preload("res://levels/cinder_trial/arcade.gd")
const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
const Practice := "res://levels/block_practice.tscn"
const Trial := "res://levels/cinder_trial/trial.tscn"

var saves := DirAccess.create_temp("cinder")
var failed := false
var defeats := 0
var spoils := 0


func _initialize() -> void:
	run.call_deferred()
	create_timer(95.0, true).timeout.connect(func():
		push_error("Boss trial timed out")
		quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func tap(key: Key, echo := false) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		event.echo = echo
		root.push_input(event)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Sentinel", "Warrior") == OK, "Could not create temporary character")
	var kit := Gear.new(Slots.active)
	check(kit.toggle("Sword") and kit.toggle("Shield"), "Could not equip shield")
	var path := Slots.slot_path(0).path_join("inventory.json")
	var saved := FileAccess.get_file_as_bytes(path)
	change_scene_to_file(Practice)
	await scene_changed
	await frames(5)
	await practice()
	await challenge()
	await isolation()
	await rim()
	await fall()
	await defeat()
	tap(KEY_7)
	await scene_changed
	await frames(3)
	check(current_scene.scene_file_path == Practice, "Missing route back from trial")
	check(current_scene.player.gear.worn == kit.worn and current_scene.player.gear.durability.Shield == 100,
			"Practice loadout changed after trial")
	check(not saved.is_empty() and saved == FileAccess.get_file_as_bytes(path), "Wrote trial equipment to disk")
	check(not FileAccess.file_exists(Slots.slot_path(0).path_join("progression.json")), "Trial farmed XP")
	await placement()
	await torch_loadouts()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: hand placement, practice route, boss rig, leash, death, retry, single chest and save isolation")
	quit(1 if failed else 0)


func enter_trial() -> void:
	await scene_changed
	var room := current_scene
	if DisplayServer.get_name() != "headless" and RenderingServer.is_render_loop_enabled():
		check(room.arriving and paused, "No graphics preparation before the duel")
		tap(KEY_ENTER)
		tap(KEY_R)
		tap(KEY_ESCAPE)
		while room.arriving:
			await process_frame
	check(not paused and room.player._controls_enabled and not room.escape_menu.visible,
			"Combat remained paused after preparation")
	check(not room.get_node("Entrance").playing and room.king.action == King.SLEEP, "Loading started a fight")


func practice() -> void:
	current_scene.raider.target = null
	paused = true
	tap(KEY_7)
	await frames(2)
	paused = false
	tap(KEY_7, true)
	await frames(2)
	check(current_scene.scene_file_path == Practice, "Pause or key repeat entered the trial")
	# Exercise the exact timer callback and all manual practice packs.
	current_scene.imp_timer.timeout.emit()
	for key in [KEY_G, KEY_T, KEY_4, KEY_5, KEY_6]:
		tap(key)
		for enemy in get_nodes_in_group("enemies"):
			check(not enemy is King, "Practice spawn contained the boss")
		for imp in current_scene.get_node("Imps").get_children():
			imp.queue_free()
		await frames(2)
	tap(KEY_7)
	await enter_trial()
	await frames(4)
	check(current_scene.scene_file_path == Trial, "7 didn't enter the trial")
	check(current_scene.get_node("HUD/Status").get_script() == preload("res://levels/cinder_trial/status.gd"),
			"Trial has no boss bar controller")


func placement() -> void:
	# The reusable actor must work in an unrelated room, with no trial UI
	# or practice spawner. Only this in-memory copy of the test plane moves.
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	var hero: CharacterBody3D = current_scene.player
	var room := Node3D.new()
	room.position = Vector3(12, 4, -9)
	room.rotation.y = -1.12
	current_scene.add_child(room)
	current_scene.get_node("Ground").position.y = room.position.y
	var actor: King = preload("res://enemies/cinder_king/king.tscn").instantiate()
	actor.target = hero
	actor.collision_mask = 9
	actor.position = Vector3(2, 0, -3)
	room.add_child(actor)
	var home := actor.global_transform
	hero.global_position = actor.to_global(Vector3.FORWARD * 3.9)
	hero.model.human.wear(0)
	var gate := StaticBody3D.new()
	gate.collision_layer = 8
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(5, 5, 0.4)
	shape.shape = slab
	gate.add_child(shape)
	gate.position = actor.position + Vector3(0, 2.5, -2)
	room.add_child(gate)
	await frames(24)
	check(actor.action == King.SLEEP and not actor.awaken(), "A closed gate let the boss see a target")
	gate.queue_free()
	await frames(226)
	check(actor.action == King.Assault.REAP, "The room never woke after opening the gate")
	if actor.assault._mark:
		var mark := actor.assault._mark.global_transform
		check(mark.origin.distance_to(home.origin) < 0.05 and mark.basis.is_equal_approx(home.basis),
				"Parent transform moved or rotated a pinned warning")
	await frames(82)
	check(hero.health == 64, "The rotated giant missed the centre of the swing")
	var released: Array[Vector3] = []
	actor.burned_out.connect(func(point: Vector3): released.append(point))
	actor.take_damage(actor.health)
	await frames(265)
	check(released.size() == 1 and released.front().is_equal_approx(home.origin), "Incorrect world reward location")
	check(not current_scene.has_node("Spoils"), "The actor created practice loot outside the trial")


func torch_loadouts() -> void:
	# A lone off-hand torch is legal. Supply a weapon without displacing it.
	for slot in range(1, 4):
		var job: String = ["Warrior", "Mage", "Rogue"][slot - 1]
		check(Slots.create(slot, "Visitor", job) == OK, "Could not create " + job)
		var kit := Gear.new(Slots.active)
		check(kit.toggle("Torch"), "Could not equip torch")
		var path := Slots.slot_path(slot).path_join("inventory.json")
		var saved := FileAccess.get_file_as_bytes(path)
		change_scene_to_file(Trial)
		await enter_trial()
		var weapon: int = Gear.ITEMS.Dagger if job == "Rogue" else Gear.ITEMS.Sword
		var worn: int = current_scene.player.gear.worn
		check(Gear.main_hand(worn) == weapon and Gear.off_hand(worn) == Gear.ITEMS.Torch,
				job + " didn't receive a torch-compatible weapon")
		check(saved == FileAccess.get_file_as_bytes(path), "Saved a borrowed weapon")


func challenge() -> void:
	var arena := current_scene
	var camera: Camera3D = arena.camera
	var entrance: Camera3D = arena.get_node("Entrance")
	tap(KEY_ENTER, true)
	await frames(2)
	check(camera.current and arena.king.action == King.SLEEP, "Key repeat began the challenge")
	tap(KEY_ENTER)
	await frames(33)
	check(entrance.current and not arena.player.hud.visible, "Entrance didn't frame the sword")
	tap(KEY_I)
	await frames(3)
	check(paused and arena.inventory.screen.visible and camera.current, "Entrance swallowed inventory input")
	tap(KEY_R)
	tap(KEY_7)
	tap(KEY_ESCAPE)
	await frames(8)
	check(not paused and current_scene == arena and camera.current and arena.king.action == King.INTRO,
			"Leaving inventory lost the awakening, camera or trial")
	tap(KEY_R)
	await enter_trial()
	await frames(6)
	tap(KEY_ENTER)
	await frames(166)
	check(current_scene.get_node("Entrance").current and current_scene.king.action == King.INTRO,
			"Challenge didn't show the roar")
	await frames(92)
	check(current_scene.camera.current and current_scene.player.hud.visible
			and current_scene.king.state == King.State.CHASE, "Entrance outlasted the safe window")
	tap(KEY_R)
	await enter_trial()
	await frames(6)


func isolation() -> void:
	var king: King = current_scene.king
	var player: CharacterBody3D = current_scene.player
	var start := king.global_transform
	var gate := player.global_position
	check(get_nodes_in_group("enemies") == [king] and not king.is_in_group("imps"), "Wrong boss groups")
	check(king.health == 1200 and king.max_health == 1200 and king.model.scale.x > 3.0, "Missing boss scale or HP")
	check(king.model.rig.find_bone("Greatsword") >= 0 and king.model.rig.find_bone("Mandible") >= 0,
			"Lost blade or moving jaw")
	for bone in ["Wing.L", "Wing.R", "Spur4.L", "Spur4.R"]:
		check(king.model.rig.find_bone(bone) >= 0, "Missing wing joint " + bone)
	for clip in ["Dormant", "Walk", "PivotL", "PivotR", "Idle", "Wake",
			"Reap", "Sunder", "Ashfall", "Fury", "Gloat", "Fall"]:
		check(king.model.player.has_animation(clip), "Missing boss animation " + clip)
	for name in ["Cinder", "Blaze", "Membrane"]:
		check(king.model.rig.get_node(name).material_override is ShaderMaterial, "Missing finish " + name)
	check(player.target_lock.target == king and player.drawn_shield == "Shield", "Missing lock or saved gear")
	player.gear.wear_from_hit("Shield", false)
	check(player.gear.durability.Shield == 99 and player.gear.toggle("Mace"), "Travel equipment should work")
	player.refresh_gear()
	for key in [KEY_G, KEY_T, KEY_4, KEY_5, KEY_6]:
		tap(key)
	await frames(1860)
	check(get_nodes_in_group("enemies") == [king] and king.action == King.SLEEP, "Trial spawned or woke at gate")
	king.target = null
	player.position = king.position + Vector3.BACK * 4
	await frames(30)
	check(king.action == King.SLEEP, "King found a player without an assigned target")
	king.target = player
	await frames(10)
	check(king.action == King.INTRO, "No awakening on approach")
	var clock := king.elapsed
	tap(KEY_ESCAPE)
	await frames(22)
	check(paused and clock == king.elapsed, "Boss advanced under Escape")
	tap(KEY_ESCAPE)
	await frames(20)
	check(not paused and king.elapsed > clock, "Didn't resume after Escape")
	await frames(220)
	king.take_damage(30)
	king.leash_radius = 12.5
	player.position = gate
	await frames(3)
	check(king.global_transform.is_equal_approx(start) and king.health == king.max_health
			and king.action == King.SLEEP and king.assault.get_child_count() == 0, "Leaving the encounter didn't reset it")


func rim() -> void:
	# Back up against the curb just inside a brazier, then look at the
	# highest wingbeat. Nothing should get between the camera and hero.
	var king: King = current_scene.king
	var player: CharacterBody3D = current_scene.player
	var view: Camera3D = current_scene.camera
	var away := Arcade.BOWL.normalized()
	player.position = away * 16.1
	king.position = player.position - away * 1.62
	king.rotation.y = atan2(-away.x, -away.z)
	player.target_lock.cycle()
	king._begin(King.Assault.ASHFALL)
	await frames(92)
	var eye := view.get_camera_transform().origin
	var radius := Vector2(eye.x, eye.z).length()
	check(radius > Arcade.LEDGE and eye.y > 1.8, "Camera did not look over the curb")
	check(radius < Arcade.BOWL.length() - 1.3 * Arcade.BOWL_SCALE, "Brazier may obscure close combat")
	var ring := king.assault.floor_circle
	check(ring.z < Arcade.LEDGE and ring.z > player.position.length(), "Combat marks extend past the rim")
	check(not king.assault._rain.is_empty(), "Missing warning at the arena boundary")
	for shot in king.assault._rain:
		check(shot.floor_circle == ring, "A volley ignored the floor boundary")
	tap(KEY_R)
	await enter_trial()
	await frames(5)


func fall() -> void:
	var king: King = current_scene.king
	var player: CharacterBody3D = current_scene.player
	king.defeated.connect(func(): defeats += 1)
	king.burned_out.connect(func(_point: Vector3): spoils += 1)
	player.position = king.position + Vector3.BACK * 3.5
	await frames(3)
	player.target_lock.cycle()
	king.take_damage(king.max_health)
	king.take_damage(100)
	await frames(5)
	check(king.action == King.FALL and king.visible and king.get_node("Collision").disabled, "Skipped death animation")
	check(defeats == 1 and spoils == 0 and not player.target_lock.target, "Death did not disengage immediately")
	await frames(300)
	check(spoils == 1 and not king.visible and not king.is_physics_processing(), "Boss did not finish dissolving")
	check(king.assault.get_child_count() == 0, "Hidden boss retained effects after the final embers")
	check(current_scene.has_node("Spoils") and current_scene.get_node("Spoils").global_position == king.global_position,
			"Missing guaranteed chest")
	check(get_nodes_in_group("fallen_imps").is_empty(), "Shaman could revive the boss")
	check(current_scene.get_node("Entrance").current and player.hud.modulate.a == 0.0,
			"Locked kill didn't clear the view of the chest")
	var aim := InputEventMouseMotion.new()
	aim.relative = Vector2(3.0, 0)
	root.push_input(aim)
	await frames(24)
	check(current_scene.camera.current and player.hud.modulate.a == 1.0, "Mouse didn't return camera and HUD")
	tap(KEY_R)
	await enter_trial()
	await frames(6)


func defeat() -> void:
	var king: King = current_scene.king
	var player: CharacterBody3D = current_scene.player
	check(king.health == 1200 and player.health == 100 and not current_scene.has_node("Spoils"), "Retry kept the old result")
	player.position = king.position + Vector3.BACK * 9.0
	await frames(263)
	king.take_damage(80)
	var here := king.position
	player.take_damage(10000)
	await frames(2)
	check(king.action == King.GLOAT and king.assault.move == &"", "Boss continued fighting after the player fell")
	king.receive_hit(King.Melee.PUNCH, 0, Vector3.ZERO)
	Input.action_press("move_forward")
	var stop := player.position
	await frames(80)
	Input.action_release("move_forward")
	check(king.position.is_equal_approx(here) and king.health == 1120, "Boss moved home or took damage after player death")
	check(player.position.distance_to(stop) < 0.02 and not player.hud.visible, "Dead player kept control")
	check(not player.is_physics_processing() and player.model.position.y < -0.3,
			"Player didn't fall to one knee")
	tap(KEY_R)
	await enter_trial()
	await frames(5)
	check(current_scene.player.health == 100 and current_scene.player.hud.visible, "Could not retry after defeat")
