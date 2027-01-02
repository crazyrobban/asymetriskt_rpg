extends SceneTree
## Use real input, player damage, arrow flight and a clean practice kit.
## The animation-only pose checks live in road_animations.gd.

const Road := preload("res://levels/road_practice/road.gd")
const Portrait := preload("res://levels/road_practice/portrait.gd")
const Roster := preload("res://levels/road_practice/roster.gd")
const Enemy := preload("res://enemies/road/road_enemy.gd")
const Wolf := preload("res://enemies/road/dire_wolf.gd")
const Archer := preload("res://enemies/road/archer.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")

var failed := false
var steps := 0
var level: Road
var player: CharacterBody3D


func _initialize() -> void:
	for rate in [30, 60, 120]:
		if "--physics-%d" % rate in OS.get_cmdline_user_args():
			Engine.physics_ticks_per_second = rate
	run.call_deferred()
	create_timer(180.0, true).timeout.connect(func():
		push_error("Road practice timed out")
		quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func advance(seconds: float) -> void:
	for i in ceili(Engine.physics_ticks_per_second * seconds):
		await physics_frame


func tap(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		root.push_input(event)


func run() -> void:
	Slots.active = {"name": "Scout", "base_class": "Warrior"}
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	await advance(0.1)
	await book()
	await quick_restart()
	for i in Roster.FOES.size():
		await duel(i)
		await book()
		check(level.selection == i, "Lost selection after a duel")
	await gauntlet()
	await book()
	tap(KEY_8)
	await scene_changed
	check(current_scene.name == &"BlockPractice", "Could not return to Combat Practice")
	# The test plane supplies an uncluttered floor for cover and moving-target tests.
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	player = current_scene.player
	await advance(0.1)
	await arrows()
	await footwork()
	await low_strikes()
	await knockdown()
	await boundaries()
	await stasis()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: Bestiary, framing, five duels, attack timing, sidesteps, arrows, cover, low swings, defeat, retry, gauntlet, rails and Stasis")
	quit(1 if failed else 0)


func book() -> void:
	tap(KEY_8)
	await scene_changed
	level = current_scene
	player = level.player
	await advance(0.12)
	check(level.mode == Road.Mode.GUIDE and not player.hud.visible, "Guide left combat controls active")
	check(root.get_camera_3d() == level.guide.portrait, "Wrong preview camera")
	check(level.inventory.travel_kit and level.inventory.gear._path.is_empty(), "Inventory could write to the save")
	check(not has_group("enemies") and not has_group("flying_bolts"), "Inspection left a live opponent")
	tap(KEY_I)
	check(not level.inventory.screen.visible, "Inventory opened over the guide")


func quick_restart() -> void:
	# Exercise both ticks of the input guard. With a low render rate the
	# old scene can still exist, detached, during the next physics step.
	await process_frame
	await physics_frame
	tap(KEY_ENTER)
	tap(KEY_R)
	await scene_changed
	level = current_scene
	await advance(0.13)
	check(level.mode == Road.Mode.DUEL and level.player.hud.visible, "Fast retry lost controls")
	await process_frame
	await physics_frame
	tap(KEY_I)
	check(level.inventory.screen.visible, "Duel inventory did not open")
	tap(KEY_I)
	check(not paused and not level.inventory.screen.visible, "Duel inventory did not close")
	await book()
	await process_frame
	await physics_frame
	tap(KEY_G)
	await physics_frame
	tap(KEY_8)
	await scene_changed
	level = current_scene
	player = level.player
	await advance(0.13)
	check(level.mode == Road.Mode.GUIDE and not player.hud.visible, "Fast return restored combat controls")


func duel(index: int) -> void:
	tap(KEY_1 + index)
	var preview: Enemy = level.guide.portrait.actor
	var title := preview.display_name
	framing(level.guide.portrait, title)
	check(level.selection == index, "Wrong shortcut for " + title)
	for clip in [&"Idle", &"Run", &"Attack", &"Alternate"]:
		await advance(0.17)
		check(preview.motion.player.current_animation == clip, title + " missing " + clip)
		if clip == &"Run":
			var before := preview.motion.player.current_animation_position
			Input.action_press("sprint")
			await advance(0.20)
			Input.action_release("sprint")
			var moved := preview.motion.player.current_animation_position - before
			check(absf(moved - 0.05) < 0.003, "Shift did not slow the guide to quarter speed")
		if clip in [&"Attack", &"Alternate"]:
			await advance(preview.windup)
			check(not has_group("flying_bolts") and player.health == 100, "A preview hit the player")
		tap(KEY_SPACE)
	await advance(0.1)
	check(preview.motion.active and preview.motion.player.current_animation == &"Idle",
			title + " missing a layered hit reaction")
	tap(KEY_SPACE)
	await advance(0.7)
	check(preview.motion.player.assigned_animation == &"Fall", title + " missing knockdown")
	check(preview.health == preview.max_health and preview.opening() == 0, "Inspection caused damage")
	await advance(1.46)
	check(preview.motion.player.current_animation == &"Idle", "Failed to get up in preview")
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	await advance(0.15)
	check(level.mode == Road.Mode.DUEL and player.hud.visible, "Duel did not transfer control")
	var foe: Enemy = level.opponents.get_child(0)
	check(foe.display_name == title and foe.target == player, "Wrong live opponent")
	check(player.target_lock.target == foe, "Preview took focus")
	check(foe.motion.player.current_animation == &"Run" and foe.velocity.length() > 0.1, "Missing approach")
	steps = 0
	foe._feet.stepped.connect(func(_surface): steps += 1)
	while foe.state != Enemy.State.SWING:
		await physics_frame
	check(steps > 0, "No footsteps for " + title)
	steps = 0
	check(foe.motion.player.current_animation == &"Attack", "Missing attack for " + title)
	var health: int = player.health
	var first_time := foe.windup
	var at := foe.global_position
	await advance(foe.windup * 0.53)
	check(player.health == health and at.is_equal_approx(foe.global_position), title + " hit early or slid")
	var release_time := 0.0
	if foe is Archer:
		var arrow: MeshInstance3D = await foe.fired
		release_time = foe.motion.player.current_animation_position
		check(player.health == health and arrow.global_position.distance_to(foe.position) > 1.0,
				"Archer dealt instant damage")
	var result: String = await foe.strike
	if not foe is Archer:
		release_time = foe.motion.player.current_animation_position
	check(absf(foe.windup - release_time) < 0.0001, title + " hit outside the contact pose")
	check(result.begins_with("-") and player.health < health, title + " could not hit the player")
	# Check actual blade contact at the distance where each melee opponent stopped.
	if not foe is Archer:
		await slash()
		check(foe.health == foe.max_health - Blade.base_damage(Gear.ITEMS.Sword),
				"Sword missed or double-hit " + title)
	while foe.state != Enemy.State.SWING:
		await physics_frame
	check(steps >= 2 and steps <= 4, title + " had %d attack footfalls" % steps)
	check(foe.motion.player.current_animation == &"Alternate", "Second attack missing for " + title)
	check(foe.windup != first_time and is_equal_approx(foe.windup, foe.alternate_frame / 30.0),
			"Second attack timing did not change for " + title)
	if foe is Archer:
		await foe.fired
		release_time = foe.motion.player.current_animation_position
	result = await foe.strike
	if not foe is Archer:
		release_time = foe.motion.player.current_animation_position
	check(result.begins_with("-") and is_equal_approx(release_time, foe.windup),
			"Alternate strike missed its contact frame for " + title)
	foe.receive_hit(Blade.Move.SWEEP, 0, Vector3.FORWARD)
	await advance(0.6)
	check(foe.state == Enemy.State.PRONE and foe.opening() > 0, title + " failed knockdown")
	await advance(2.0)
	check(foe.state not in [Enemy.State.PRONE, Enemy.State.RISING], title + " did not recover")
	foe.take_damage(foe.max_health)
	await advance(1.25)
	check(not foe.is_physics_processing() and not foe.is_in_group("enemies"), title + " still fighting")
	if foe is Wolf:
		check(not foe.motion.player.is_playing(), "Wolf animation fought the ragdoll")
	else:
		check(foe.motion.player.assigned_animation == &"Fall", "Death did not settle")
	check(not player.target_lock.target, "Dead actor retained target lock")
	check(level.won and not has_group("flying_bolts"), "Duel did not finish")


func framing(camera: Portrait, title: String) -> void:
	# Facing the camera, side view, rear view and two steep angles. Check
	# each action's swept outline against the space beside the controls.
	var centre := camera._angle
	for pose in Portrait.Pose.size():
		camera.play(pose)
		var clip: StringName = Portrait.CLIPS[pose]
		var points: PackedVector3Array = camera._page.outline.get_meta(clip)
		check(not points.is_empty(), "Missing outline for " + title)
		for view in [Vector2(centre, 0), Vector2(0, -0.17), Vector2(PI * 0.5, 0),
				Vector2(PI, 0.81), Vector2(-PI * 0.5, 0.61)]:
			camera._angle = view.x
			camera._rise = view.y
			camera.actor.rotation.y = PI - view.x
			camera._frame(0.0)
			for point in points:
				var xy := camera.unproject_position(camera.actor.to_global(point))
				if not Rect2(493, 15, 769, 633).has_point(xy):
					check(false, "%s clipped in %s at %s" % [title, clip, xy])
					break
	camera._angle = centre
	camera._rise = 0.0
	camera.actor.rotation.y = PI - centre
	camera.play(Portrait.Pose.IDLE)
	camera._frame(0.0)


func slash() -> void:
	Input.action_press("attack")
	await advance(0.06)
	Input.action_release("attack")
	await advance(player.attack.cooldown + 0.05)


func gauntlet() -> void:
	tap(KEY_G)
	await advance(0.25)
	check(level.mode == Road.Mode.GAUNTLET, "Gauntlet shortcut failed")
	player.health = 60
	for i in Roster.WAVES.size():
		check(level.wave == i and get_node_count_in_group("enemies") == Roster.WAVES[i].size(),
				"Wrong group in round %d" % (i + 1))
		for enemy in get_nodes_in_group("enemies"):
			enemy.take_damage(enemy.max_health)
		await advance(Road.INTERVAL + 0.25)
		var expected := mini(100, 60 + (i + 1) * Roster.RESTORE)
		check(player.health == expected, "Wrong recovery between rounds")
	check(level.won and level.opponents.get_child_count() == 5, "Incorrect gauntlet victory")
	tap(KEY_R)
	await scene_changed
	level = current_scene
	await advance(0.25)
	check(not level.won and level.wave == 0 and level.opponents.get_child_count() == 2, "Retry carried state")
	level.player.health = 1
	await advance(4.5)
	check(level.player.health == 0 and not level.player.hud.visible and not level.won, "No defeat state")


func arrows() -> void:
	var bow: Archer = Roster.FOES[Roster.Kind.ARCHER].scene.instantiate()
	bow.position = Vector3(0, 0, -1.6)
	bow.target = player
	current_scene.add_child(bow)
	await advance(0.4)
	check(bow.position.z < -2.2 and bow.motion.player.current_animation == &"Run", "Archer did not back away")
	bow.position.z = -7.0
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.2, 2.45, 0.012)
	wall.add_child(shape)
	wall.position = Vector3(0, 1, -3.2)
	current_scene.add_child(wall)
	await advance(0.3)
	check(absf(bow.position.x) > 0.65 and bow.state == Enemy.State.CHASE, "Archer did not seek a clear lane")
	wall.position.x = 9.0
	await bow.fired
	wall.position.x = 0.0
	shape.shape.size.x = 6.0
	var outcome: String = await bow.strike
	check(outcome == "Miss" and player.health == 100, "Arrow passed through cover")
	wall.queue_free()
	await bow.fired
	player.position.x += 2.0
	outcome = await bow.strike
	check(outcome == "Miss" and player.health == 100, "Arrow homed after release")
	Input.action_press("block")
	outcome = await bow.strike
	Input.action_release("block")
	check(outcome == "-5 HP" and player.health == 95, "Arrow bypassed block")
	await bow.fired
	player.set_physics_process(false)
	player.dodge.move = player.dodge.Kind.HOP
	player.dodge.phase = 0.4
	outcome = await bow.strike
	player.dodge.move = 0
	player.set_physics_process(true)
	check(outcome == "Dodged" and player.health == 95, "Arrow bypassed dodge")
	var arrow: MeshInstance3D = await bow.fired
	await advance(0.067)
	paused = true
	var position := arrow.global_position
	await advance(0.21)
	check(position.is_equal_approx(arrow.global_position), "Arrow moved during pause")
	paused = false
	bow.take_damage(999)
	outcome = await bow.strike
	check(outcome == "-10 HP" and player.health == 85, "A released arrow vanished with the archer")
	bow.queue_free()


func footwork() -> void:
	# Leave the broad facing cone satisfied, but get clear of the actual
	# blade or snout after the enemy has committed to its direction.
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	await physics_frame
	for i in [Roster.Kind.GOBLIN, Roster.Kind.WOLF, Roster.Kind.BANDIT, Roster.Kind.RAT]:
		var foe: Enemy = Roster.FOES[i].scene.instantiate()
		foe.position.z = 0.24 - foe.attack_distance
		foe.target = player
		current_scene.add_child(foe)
		for side in [0.86, -0.86]:
			while foe.state != Enemy.State.SWING:
				await physics_frame
			player.position.x = side
			check(player.position.distance_to(foe.position) < foe.reach, "Sidestep test left reach")
			var result: String = await foe.strike
			check(result == "Miss", "Sidestep did not clear " + foe.display_name)
			player.position.x = 0.0
		foe.queue_free()
		await physics_frame
	player.set_physics_process(true)


func low_strikes() -> void:
	player.position = Vector3.ZERO
	player.orbit.rotation.y = 0
	var rat: Enemy = Roster.FOES[Roster.Kind.RAT].scene.instantiate()
	rat.position.z = -1.20
	rat.rotation.y = PI
	current_scene.add_child(rat)
	player.target_lock.cycle()
	for weapon: int in [0, Gear.ITEMS.Sword, Gear.ITEMS.Greatsword, Gear.ITEMS.Staff, Gear.ITEMS.Dagger]:
		player.model.human.wear(weapon)
		player.model.human.sheathed = false
		player.model.human.stow = 0.0
		await advance(0.2)
		rat.health = rat.max_health
		await slash()
		check(rat.health < rat.max_health, "Could not reach low target with weapon %d" % weapon)
	player.target_lock.clear()
	rat.position.z = 1.0
	await slash()
	check(is_zero_approx(player.model.low_aim), "Rat behind the player lowered a forward attack")


func knockdown() -> void:
	# Use the top of the height slider. Without a change of aim the staff
	# passes above the bandit's chest when he is flat on his back.
	Slots.active = {"name": "Wren", "base_class": "Mage", "appearance": {"height": 205}}
	change_scene_to_file("res://levels/road_practice/road.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	tap(KEY_3)
	tap(KEY_ENTER)
	var foe: Enemy = level.opponents.get_child(0)
	await advance(0.13)
	foe.position = player.position + Vector3.FORWARD * 1.38
	Input.action_press("skill_q")
	await advance(0.06)
	Input.action_release("skill_q")
	await advance(player.attack.cooldown + 0.02)
	check(foe.opening() > 0, "Staff Sweep failed to knock down a bandit")
	Input.action_press("move_forward")
	Input.action_press("attack")
	await advance(0.06)
	Input.action_release("attack")
	Input.action_release("move_forward")
	await advance(player.attack.cooldown)
	var critical := 2 * Blade.base_damage(Gear.ITEMS.Staff)
	check(foe.health == foe.max_health - critical, "Tall Mage missed a downed opponent")


func stasis() -> void:
	Slots.active = {"name": "Wren", "base_class": "Mage"}
	for i in Roster.FOES.size():
		change_scene_to_file("res://levels/road_practice/road.tscn")
		await scene_changed
		level = current_scene
		player = level.player
		tap(KEY_1 + i)
		check(not player.spell_ready, "Selecting a portrait readied a spell")
		tap(KEY_ENTER)
		var foe: Enemy = level.opponents.get_child(0)
		while foe.state != Enemy.State.SWING:
			await physics_frame
		await advance(foe.windup * 0.52)
		tap(KEY_2)
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = true
		root.push_input(button)
		await advance(0.06)
		var at := foe.motion.player.current_animation_position
		var head := foe.motion.rig.find_bone(&"Head")
		var held := foe.motion.rig.get_bone_global_pose(head)
		var title := foe.display_name
		await advance(foe.windup)
		check(foe.in_stasis and player.focusing and player.mana < 100, title + " resisted Stasis")
		check(foe.motion.player.current_animation_position == at and foe.motion.rig.get_bone_global_pose(head) == held,
				title + " changed pose while frozen")
		check(player.health == 100 and not has_group("flying_bolts"), title + " struck while frozen")
		button.pressed = false
		root.push_input(button)
		var hit: String = await foe.strike
		# Let the strike finish its physics tick before replacing the scene.
		await physics_frame
		check(not foe.in_stasis and hit.begins_with("-") and player.health < 100,
				title + " did not finish attacking after Stasis")


func boundaries() -> void:
	Slots.active = {"name": "Wren", "base_class": "Mage"}
	change_scene_to_file("res://levels/road_practice/road.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	tap(KEY_ENTER)
	await advance(0.13)
	check(player.model.human.drawn_id == Gear.ITEMS.Staff, "Mage did not receive a practice staff")
	# The camera can pass through the fence. A portal must stop short,
	# even when aiming over it or sweeping across it in a single frame.
	var door = player.door
	for yaw: float in [0.23, PI * 0.5, PI, -PI * 0.5]:
		for pitch: float in [-0.2, 0.33]:
			door.prepare(player)
			door.distance = door.MAX_RANGE
			player.orbit.rotation.y = yaw
			player.shoulder.rotation.x = pitch
			await advance(0.04)
			var pos: Vector3 = door.entrance.global_position
			check(door.entrance.visible and door.blocked, "Missing portal at boundary (%.2f, %.2f)" % [yaw, pitch])
			check(absf(pos.x) < 7.84 and absf(pos.z) < 11.15, "Mage escaped the arena")
			door.cancel()
