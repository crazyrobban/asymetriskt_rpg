extends "res://tests/movement.gd"
## Measure actual velocities and charges. Hold a weapon through sheathing
## instead of testing a multiplier in isolation.

const Gear := preload("res://inventory/gear.gd")
const G := Gear.ITEMS
const Melee := preload("res://player/melee.gd")
var starts := 0


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Mage") == OK, "Slot")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	var player: CharacterBody3D = current_scene.player
	var human = player.model.human
	player.attack_started.connect(func(_w, _m, _p, _l): starts += 1)
	await frames(8)
	for id: int in [0, G.Dagger, G.Sword, G.Mace, G.Axe, G.Staff, G.Greatsword, G.Greataxe]:
		human.wear(id)
		await frames(4)
		var price := Melee.stamina_cost(id)
		var before := starts
		player.stamina.current = price - 1
		player.stamina.spend(0.5) # Hold regeneration during the input edge.
		await strike()
		check(starts == before and player.attack.progress == 1.0, "Free strike at low stamina")
		player.stamina.current = price
		await strike()
		check(starts == before + 1 and player.stamina.current == 0.0, "Wrong price at threshold %d %d %s" % [id, starts, player.stamina.current])
		player.stamina.current = 100.0
		await strike()
		check(starts == before + 1 and player.stamina.current == 100.0, "Paid during cooldown")
		await frames(85)
	check(Melee.stamina_cost(0) < Melee.stamina_cost(G.Dagger) and Melee.stamina_cost(G.Dagger)
			< Melee.stamina_cost(G.Sword) and Melee.stamina_cost(G.Sword) < Melee.stamina_cost(G.Greataxe),
			"Larger weapons should cost more")
	human.wear(G.Sword | G.Staff)
	for hand: int in [G.Sword, G.Staff]:
		player.stamina.current = 100
		await strike()
		check(player.attack.weapon_id == hand and player.stamina.current == 100 - Melee.stamina_cost(hand),
				"Wrong hand charged")
		await frames(64)
	player.stamina.current = 0.0
	await frames(100)
	check(player.stamina.current > 0.0, "Stamina did not recover")
	human.wear(G.Sword)
	for stowed: bool in [true, false]:
		player.position = Vector3.ZERO
		human.sheathed = stowed
		player.stamina.current = 100.0
		Input.action_press("move_forward")
		await frames(30)
		var factor := 1.0 if stowed else 0.90
		check(is_equal_approx(-player.velocity.z, player.walk_speed * factor), "Wrong jog speed")
		check(player.stamina.current == 100.0, "Jogging spent stamina")
		player.slow_walk_enabled = true
		await frames(15)
		check(is_equal_approx(-player.velocity.z, player.slow_walk_speed), "Walking slowed")
		player.slow_walk_enabled = false
		Input.action_press("sprint")
		await frames(60)
		check(is_equal_approx(-player.velocity.z, player.sprint_speed * factor), "Wrong sprint speed")
		check(absf(100 - player.stamina.current - player.SPRINT_COST * (1.0 if stowed else 1.05)) < 0.01,
				"Wrong sprint cost")
		Input.action_release("sprint")
		Input.action_release("move_forward")
		await frames(26)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: stamina thresholds, recovery, actual striking hand, draw speed and sprint cost")
	quit(1 if failed else 0)


func strike() -> void:
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(2)
