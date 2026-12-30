extends SceneTree
## Sample the imported animation and real target capsule at the damage frames.
## Arguments optionally select a physics rate such as 30 or 120.

const King := preload("res://enemies/cinder_king/king.gd")
const Assault := preload("res://enemies/cinder_king/assault.gd")
const Meteor := preload("res://enemies/cinder_king/falling_fire.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Slots := preload("res://characters/slots.gd")

var failed := false
var events: Array[String] = []
var king: King
var player: CharacterBody3D


class Challenger extends CharacterBody3D:
	var health := 100


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		Engine.physics_ticks_per_second = clampi(int(args[0]), 30, 120)
	run.call_deferred()
	create_timer(95.0).timeout.connect(func():
		push_error("Boss attack test timed out")
		quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func enter_trial() -> void:
	change_scene_to_file("res://levels/cinder_trial/trial.tscn")
	await scene_changed
	while current_scene.arriving:
		await process_frame
	king = current_scene.king
	player = current_scene.player
	check(is_zero_approx(eclipse()), "A new trial inherited an enraged sky")


func eclipse() -> float:
	var environment: Environment = current_scene.get_node("WorldEnvironment").environment
	return environment.sky.sky_material.get_shader_parameter(&"fury")


func run() -> void:
	await enter_trial()
	king.strike.connect(func(message: String): events.append(message))
	player.model.human.wear(0)
	await physics_frame
	await reap()
	await sunder()
	await handoff()
	await ashfall()
	await interrupt()
	await counter()
	await jumping()
	await dodge_into_sweep()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: sweep, propagating rift, fixed volleys, defenses, fury and cancellation at %d Hz"
				% Engine.physics_ticks_per_second)
	quit(1 if failed else 0)


func start(attack: StringName, away: float) -> void:
	events.clear()
	player.health = 100
	player.position = king.position + Vector3.BACK * away
	player.velocity = Vector3.ZERO
	player.target_lock.stop()
	king.rotation.y = PI
	king._begin(attack)


func until_frame(goal: float) -> void:
	var clip := king.action
	while king.elapsed * 30.0 < goal - 0.0001 and king.action == clip:
		await physics_frame


func finish() -> void:
	while king.action in King.ORDER:
		await physics_frame


func tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		root.push_input(event)


func reap() -> void:
	start(Assault.REAP, 4.0)
	await until_frame(35)
	check(events.is_empty() and king.assault._mark.visible, "Sweep lacked a safe windup")
	check(king.assault.windup() == 1.0 and king.exposure_remaining() == 0.0, "Incorrect windup cue")
	var sword := king.model.weapon_frame()
	check(king.to_local(sword * (Vector3.UP * king.model.TIP)).x > 4.5, "Blade didn't wind up to his right")
	await until_frame(41)
	check(events == ["-36 HP"], "Blade should hit at centre once")
	check(absf(king.to_local(king.model.weapon_frame() * (Vector3.UP * king.model.TIP)).x) < 0.075,
			"Blade didn't cross the centre at frame 41")
	await until_frame(54)
	var left := king.exposure_remaining()
	check(left > 0.9 and left < 1.0, "Missing exposure after sweep")
	var hp := king.health
	king.receive_hit(Blade.Move.SWEEP, 0, Vector3.RIGHT, Gear.ITEMS.Sword)
	check(king.health == hp - 20 and king.state == King.State.RECOVER and king.opening() == 0,
			"Counter window failed or Sweep knocked down the boss")
	await until_frame(84)
	check(king.exposure_remaining() < 0.3, "Exposure countdown stuck")
	await finish()
	check(king.exposure_remaining() == 0.0, "Exposure carried over into chase")
	check(events.size() == 1, "Follow-through caused a second hit")
	start(Assault.REAP, 1.28)
	await finish()
	check(player.health == 64, "The grip cannot reach a player standing at the capsule")
	start(Assault.REAP, 3.8)
	await until_frame(35)
	tap(KEY_D)
	tap(KEY_D)
	await finish()
	check(events == ["Dodged"] and player.health == 100, "A real dodge didn't escape the sweep")
	start(Assault.REAP, 4.0)
	await until_frame(30)
	player.position = king.position + Vector3.FORWARD * 2.0
	await finish()
	check(events == ["Miss"] and player.health == 100, "Sweep followed a flanking player")
	start(Assault.REAP, 7.0)
	await finish()
	check(player.health == 100, "Swing exceeded the warning radius")


func sunder() -> void:
	start(Assault.SUNDER, 3.7)
	Input.action_press("block")
	await until_frame(49)
	check(events.is_empty() and king.assault._mark.visible, "Early rift hit")
	await until_frame(50)
	var tip := king.model.weapon_frame() * (Vector3.UP * king.model.TIP)
	check(absf(tip.y) < 0.13 and events == ["-23 HP"], "Strike, floor or block out of sync")
	Input.action_release("block")
	await finish()
	check(events.size() == 1, "One rift dealt damage twice")
	start(Assault.SUNDER, 11.0)
	await until_frame(56)
	check(player.health == 100, "Distant target hit before the fissure arrived")
	await until_frame(62)
	check(player.health == 54, "Distant target not reached")
	await finish()
	start(Assault.SUNDER, 4.0)
	await until_frame(28)
	player.position.x += Assault.WIDTH + 0.15
	await until_frame(55)
	player.position.x = 0.0
	await finish()
	check(events == ["Miss"], "Re-entering the spent section caused damage")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(3.0, 3.0, 0.35)
	shape.shape = slab
	wall.add_child(shape)
	wall.position = king.position + Vector3(0, 1.5, 2.6)
	current_scene.add_child(wall)
	await physics_frame
	start(Assault.SUNDER, 4.0)
	check(king.assault._length < 2.6, "Warning passed through cover")
	await finish()
	check(events == ["Miss"], "Sunder damaged a player behind cover")
	wall.position.x += 6.0
	await physics_frame
	start(Assault.SUNDER, 4.0)
	check(king.assault._length > 6, "Open gate blocked launch")
	await until_frame(39)
	wall.position.x -= 6.0
	await finish()
	check(events == ["Miss"] and king.assault._length < 2.6, "Closed gate failed to stop an incoming rift")
	wall.position = king.position + Vector3(6, 1.5, 9.5)
	await physics_frame
	start(Assault.SUNDER, 12.0)
	await until_frame(53)
	check(king.assault._broken > 7.0, "Fissure never left the sword")
	wall.position.x -= 6.0
	await finish()
	check(events == ["Miss"] and king.assault._broken < 9.5, "A travelling fissure passed under a closing gate")
	wall.queue_free()
	await physics_frame


func handoff() -> void:
	start(Assault.ASHFALL, 4.4)
	await until_frame(47)
	var other := Challenger.new()
	other.position = king.position + Vector3.RIGHT * 3.2
	current_scene.add_child(other)
	var hp := king.health
	king.target = other
	await physics_frame
	check(king.state == King.State.CHASE and king.health == hp and king.assault._rain.is_empty(),
			"Changing targets kept fire in flight or restored health")
	other.queue_free()
	king.target = player
	start(Assault.ASHFALL, 4.5)
	await until_frame(37)
	king.target = null
	await physics_frame
	check(king.action == King.SLEEP and king.health == king.max_health and king.assault._rain.is_empty(),
			"Abandoned encounter didn't reset")
	king.target = player


func ashfall() -> void:
	start(Assault.ASHFALL, 4.4)
	await until_frame(28)
	check(king.model.flight_height() > 0.96, "Boss never took off")
	check(not blade_at(0.78) and blade_at(1.95), "Airborne hitbox didn't clear a low swing")
	await until_frame(35)
	check(king.assault._rain.size() == 2, "Wrong opening volley")
	var shot: Meteor = king.assault._rain.front()
	var mark := shot.landing
	player.position.z += 2.4
	await until_frame(53)
	check(shot.landing == mark and shot._seal.global_position.distance_to(mark) < 0.05, "Ground mark moved")
	await until_frame(62)
	check(events == ["Miss"], "Fire followed a moving player")
	await finish()
	check(events == ["Miss", "-18 HP", "-18 HP"] and king.assault._rain.is_empty(),
			"Expected one contact per remaining wing beat")
	check(blade_at(0.78), "Landing left the boss above the floor")
	start(Assault.ASHFALL, 4.4)
	await until_frame(33)
	king.take_damage(king.health - king.max_health / 2)
	await until_frame(68)
	check(not king.furious and events == ["-18 HP"], "Fury interrupted a live attack")
	await finish()
	check(player.health == 46, "One player took overlapping fire damage")
	await physics_frame
	check(king.action == King.FURY, "No half-health roar")
	await until_frame(45)
	check(king.furious and eclipse() > 0.0 and eclipse() < 1.0, "Fury didn't ignite gradually")
	while king.action == King.FURY:
		await physics_frame
	check(is_equal_approx(eclipse(), 1.0), "Eclipse did not open by the end of the roar")


func blade_at(height: float) -> bool:
	var foot := king.global_position + Vector3.UP * height
	var sweep := PhysicsRayQueryParameters3D.create(foot + Vector3.RIGHT * 1.8, foot + Vector3.LEFT * 1.8)
	return king.get_world_3d().direct_space_state.intersect_ray(sweep).get("collider") == king


func interrupt() -> void:
	start(Assault.ASHFALL, 5.2)
	await until_frame(36)
	check(king.assault._rain.size() == 3, "Missing extra flank in fury")
	king.take_damage(king.health)
	await until_frame(66)
	check(player.health == 100 and events.is_empty() and king.assault._rain.is_empty(), "Fire survived the boss")
	check(king.action == King.FALL and king.health == 0, "Lethal interruption failed")
	check(eclipse() < 0.3, "The sky didn't cool as the boss died")


func counter() -> void:
	await enter_trial()
	king.strike.connect(func(message: String):
		events.append(message)
		king.take_damage(king.max_health))
	start(Assault.ASHFALL, 4.5)
	await finish()
	await until_frame(90)
	check(king.action == King.FALL and events.size() == 1 and king.assault._rain.is_empty(),
			"A counter during strike feedback left the boss attacking")


func jumping() -> void:
	Slots.active = {"name": "Acrobat", "base_class": "Rogue"}
	await enter_trial()
	king.strike.connect(func(message: String): events.append(message))
	start(Assault.REAP, 4.0)
	# Off the sword shoulder, underneath the descending blade but beyond
	# the painted edge. Jumping there should never cause an unmarked hit.
	player.position = king.to_global(Vector3(3.9, 0, -0.29))
	await until_frame(21)
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	await until_frame(35)
	check(player.jumping and player.position.y > 1.0, "Rogue wasn't airborne for the sweep")
	await finish()
	check(events == ["Miss"] and player.health == 100, "Jumping outside the warning still took a hit")


func dodge_into_sweep() -> void:
	# The defeat hint recommends dodging left with target lock. Exercise
	# each dodge at the moment the blade leaves its windup.
	for kind in ["Warrior", "Rogue", "Mage", "Blink"]:
		Slots.active = {"name": "Challenger", "base_class": "Mage" if kind == "Blink" else kind,
				"teleport_dodge": kind == "Blink"}
		await enter_trial()
		start(Assault.REAP, 1.71)
		await until_frame(Assault.CUT)
		check(player.target_lock.target == king, "Lost lock before the sweep")
		tap(KEY_A)
		tap(KEY_A)
		await finish()
		check(player.health == 100 and player.position.x < -1.0,
				kind + " couldn't dodge left into the incoming blade")
