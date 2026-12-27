extends SceneTree

var hits: Array[String] = []
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(20.0).timeout.connect(func(): quit(1))


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var player: CharacterBody3D = current_scene.player
	var enemy: CharacterBody3D = current_scene.raider
	enemy.strike.connect(func(result): hits.append(result))
	await create_timer(0.25).timeout
	check(enemy.state == enemy.State.IDLE, "Enemy should wait outside detection range")
	Input.action_press("sneak")
	await physics_frame
	await physics_frame
	Input.action_release("sneak")
	player.position = enemy.position + Vector3(0, 0, 7.5)
	await create_timer(0.25).timeout
	check(enemy.state == enemy.State.IDLE, "Sneaking should avoid detection at 7.5 metres")
	Input.action_press("sneak")
	await physics_frame
	await physics_frame
	Input.action_release("sneak")
	await create_timer(0.5).timeout
	check(enemy.position.z > -10 and hits.is_empty(), "Enemy should chase without hitting")
	await enemy.strike
	check(hits == ["-10 HP"] and player.health == 90, "First strike should hit once")
	Input.action_press("block")
	await enemy.strike
	check(hits.back() == "-5 HP" and player.health == 85, "Ordinary guard should halve damage")
	Input.action_release("block")
	await enemy.strike
	check(hits.back() == "-10 HP" and player.health == 75, "Release should restore damage")
	while enemy.state != enemy.State.SWING:
		await physics_frame
	Input.action_press("move_back")
	await enemy.strike
	check(hits.back() == "Miss" and player.health == 75, "Moving out of reach should dodge")
	Input.action_press("sprint")
	await create_timer(3.6).timeout
	check(enemy.state == enemy.State.IDLE and hits.size() == 4, "Enemy should stop pursuit")
	if not failed:
		print("PASS: detection, stealth, chase, hit, block, release, dodge and escape")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
