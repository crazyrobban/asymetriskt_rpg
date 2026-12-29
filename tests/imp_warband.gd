extends SceneTree
## Exercise the actual practice shortcuts, enemy clips, player defense and swept bolts.

const Imp := preload("res://enemies/imp_actor.gd")
const Archer := preload("res://enemies/warband/crossbow.gd")
const Shaman := preload("res://enemies/warband/shaman.gd")
const Axeman := preload("res://enemies/warband/axeman.gd")
const State := Imp.State

var failed := false
var player: CharacterBody3D
var imps: Node3D
var shots := 0


func _initialize() -> void:
	run.call_deferred()
	create_timer(48.0, true).timeout.connect(func():
		push_error("Warband encounter did not finish")
		quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func tap(code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	current_scene.raider.target = null
	imps = current_scene.get_node("Imps")
	await frames(5)
	await hotkeys()
	current_scene.imp_timer.stop()
	await armor_contact()
	await axe()
	await shoot()
	await cover()
	await parting_shot()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: mixed pack, sparse armor, two-handed chop, ranged AI, swept bolts, defense and shooter death")
	quit(1 if failed else 0)


func clear_pack() -> void:
	for imp in imps.get_children():
		imp.queue_free()
	for bolt in get_nodes_in_group("flying_bolts"):
		bolt.queue_free()
	player.health = 100
	player.position = Vector3.ZERO
	await frames(3)


func hotkeys() -> void:
	paused = true
	tap(KEY_T)
	paused = false
	tap(KEY_T, true)
	check(imps.get_child_count() == 0, "Spawned on key repeat or while paused")
	var left: float = current_scene.imp_timer.time_left
	tap(KEY_T)
	check(imps.get_child_count() == 3, "T must call three specialists")
	var group := imps.get_children()
	check(group[0] is Axeman and group[1] is Archer and group[2] is Shaman,
			"Mixed pack is missing a role")
	for imp in group:
		check(imp.target == player and imp.is_in_group("enemies"), "Untargetable practice imp")
		check(imp.rig.get_bone_count() == 18 and imp.animation.has_animation("Hit"), "Incomplete rig")
		check(is_equal_approx(imp.get_node("Collision").shape.height, 1.25 * imp.stature),
				"Hitbox and model use different sizes")
	check(group[0].stature > group[2].stature and group[2].stature > 1.0, "Incorrect stature order")
	await frames(10)
	check(current_scene.imp_timer.time_left < left and group[1].state == State.SWING,
			"Pack reset the clock or archer failed to acquire at range")
	tap(KEY_4)
	tap(KEY_5)
	tap(KEY_6)
	tap(KEY_T)
	check(imps.get_child_count() == 6 and imps.get_child(3) is Archer
			and imps.get_child(4) is Shaman and imps.get_child(5) is Axeman,
			"Individual keys or pack limit failed")
	await clear_pack()


func spawn(code: Key, distance: float) -> Imp:
	tap(code)
	var imp := imps.get_child(-1) as Imp
	imp.position = Vector3.FORWARD * distance
	imp.rotation.y = PI
	return imp


func armor_contact() -> void:
	var enemy := spawn(KEY_6, 4.0) as Axeman
	var rig := enemy.rig
	enemy.target = null
	for piece in Axeman.MOUNTS:
		rig.get_node(piece).hide()
	var plate := rig.get_node("GreaveR") as MeshInstance3D
	plate.show()
	enemy.animation.play(&"Attack")
	enemy.animation.seek(0.64, true)
	enemy.animation.pause()
	var shin := rig.global_transform * rig.get_bone_global_pose(rig.find_bone(&"Shin.R"))
	var point := shin * Vector3(0, 0.073, 0.082)
	var wound := Imp.Gore.new()
	wound.locate(enemy, point, false)
	check(wound.part == "Shin.R" and is_equal_approx(wound.radius, 0.062 * enemy.stature),
			"Contact ignored the axeman's size or animation")
	var damage := Imp.Blade.base_damage(Imp.Gear.ITEMS.Sword)
	enemy.receive_hit(Imp.Blade.Move.RIGHT, 0, Vector3.RIGHT, Imp.Gear.ITEMS.Sword, false, point)
	check(enemy.health == enemy.max_health - damage and enemy.hit_sound.stream == Imp.CLANG
			and not rig.has_node("Cinder/Wounds"), "Plate hit missed metal or cut a covered limb")
	plate.hide()
	enemy.receive_hit(Imp.Blade.Move.RIGHT, 0, Vector3.RIGHT, Imp.Gear.ITEMS.Sword, false, point)
	check(enemy.health == enemy.max_health - 2 * damage and enemy.hit_sound.stream == Imp.FLESH,
			"Hidden guard affected the second strike")
	await clear_pack()


func axe() -> void:
	var kits := {}
	seed(136)
	for i in 12:
		var candidate := spawn(KEY_6, 4.0) as Axeman
		var kit := []
		for part in Axeman.PLATES + Axeman.GUARDS:
			if candidate.rig.get_node(part).visible:
				kit.append(part)
		check(kit.size() in [2, 3] and kit[0] in Axeman.PLATES, "Expected sparse armor")
		kits[str(kit)] = true
		candidate.free()
	check(kits.size() >= 4, "Axemen keep spawning in the same kit")
	var enemy := spawn(KEY_6, 1.42) as Axeman
	await frames(5)
	check(enemy.state == State.SWING and enemy.animation.current_animation == "Attack", "No heavy windup")
	var high := 0.0
	for i in 60:
		var weapon := enemy.weapon_frame()
		high = maxf(high, (weapon * (Vector3.UP * 0.72)).y)
		for hand in ["Hand.R", "Hand.L"]:
			var wrist := enemy.rig.global_transform * enemy.rig.get_bone_global_pose(enemy.rig.find_bone(hand))
			var local := weapon.affine_inverse() * wrist.origin
			check(Vector2(local.x, local.z).length() < 0.094 and absf(local.y) < 0.42, "Hand left axe shaft")
		await physics_frame
	check(high > 1.63 and player.health == 100, "Axe did not lift or struck too early")
	var outcome: String = await enemy.strike
	await frames(48)
	check(outcome == "-16 HP" and player.health == 84 and enemy.state == State.RECOVER,
			"Expected one heavy impact and a recovery window")
	while enemy.state != State.SWING:
		await physics_frame
	player.position.z += 2.0
	outcome = await enemy.strike
	check(outcome == "Miss" and player.health == 84, "Axe tracked through a retreat")
	await clear_pack()


func shoot() -> void:
	var bow := spawn(KEY_4, 7.5) as Archer
	bow.fired.connect(func(_bolt): shots += 1)
	await frames(47)
	check(bow.position.distance_to(player.position) > 7.4 and bow.animation.current_animation == "Shoot"
			and shots == 0 and player.health == 100, "Missing stationary aim")
	var bolt: MeshInstance3D = await bow.fired
	await frames(6)
	var at := bolt.global_position
	check(shots == 1 and player.health == 100 and at.distance_to(bow.position) > 1.3, "No flight interval")
	paused = true
	await frames(15)
	check(at.is_equal_approx(bolt.global_position), "Bolt moved while paused")
	paused = false
	var outcome: String = await bow.strike
	check(outcome == "-8 HP" and player.health == 92, "Bolt failed to hit the player")
	Input.action_press("block")
	await frames(75)
	check(shots == 1 and bow.state == State.RECOVER, "Skipped reload")
	outcome = await bow.strike
	Input.action_release("block")
	check(outcome == "-4 HP" and player.health == 88 and shots == 2, "Block bypassed player defenses")
	await bow.fired
	player.position.x += 2.0
	outcome = await bow.strike
	check(outcome == "Miss" and player.health == 88, "A released bolt followed a moving target")
	player.position.x = 0.0
	await bow.fired
	player.set_physics_process(false)
	player.dodge.move = player.dodge.Kind.HOP
	player.dodge.phase = 0.4
	outcome = await bow.strike
	player.dodge.move = 0
	player.set_physics_process(true)
	check(outcome == "Dodged" and player.health == 88, "Evading player took a bolt")
	await clear_pack()


func cover() -> void:
	var bow := spawn(KEY_4, 1.15) as Archer
	await frames(28)
	check(bow.position.z < -1.9 and bow.animation.get_playing_speed() < 0.0, "Archer did not back away")
	await clear_pack()
	bow = spawn(KEY_4, 7.0)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.2, 2.5, 0.035)
	wall.add_child(shape)
	wall.position = Vector3(0, 1.0, -3.2)
	current_scene.add_child(wall)
	await frames(22)
	check(absf(bow.position.x) > 0.65 and bow.state == State.CHASE, "Archer did not seek a clear lane")
	wall.queue_free()
	await bow.fired
	# A thin blocker enters after release, between discrete projectile samples.
	var barrier := StaticBody3D.new()
	var shield := CollisionShape3D.new()
	shield.shape = BoxShape3D.new()
	shield.shape.size = Vector3(6, 2.5, 0.015)
	barrier.add_child(shield)
	barrier.position = Vector3(0, 1.0, -2.91)
	current_scene.add_child(barrier)
	var outcome: String = await bow.strike
	check(outcome == "Miss" and player.health == 100, "Bolt passed through thin cover")
	barrier.queue_free()
	await clear_pack()


func parting_shot() -> void:
	current_scene.imp_timer.start()
	var bow := spawn(KEY_4, 8.0) as Archer
	player.health = bow.damage
	await bow.fired
	bow.take_damage(100)
	await frames(54)
	check(not is_instance_valid(bow) and player.health == 0 and current_scene.imp_timer.is_stopped()
			and current_scene.result.text.begins_with("Defeated"), "Killing shooter lost a lethal bolt or retry HUD")
