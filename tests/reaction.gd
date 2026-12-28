extends SceneTree

const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
var failed := false
var player: CharacterBody3D
var enemy: CharacterBody3D


func _initialize() -> void:
	run.call_deferred()
	create_timer(30).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func strike(action: String) -> void:
	Input.action_press(action)
	await frames(3)
	Input.action_release(action)


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	enemy = current_scene.raider
	player.shoulder.rotation.x = -0.36
	player.model.human.wear(Gear.ITEMS.Sword)
	enemy.position = Vector3.FORWARD * 1.3
	enemy.rotation.y = PI
	await frames(5)
	# Start during a raider windup. The sweep must interrupt the incoming blow.
	await strike("skill_q")
	await frames(32)
	check(enemy.opening() > 0 and enemy.health == 100, "Sweep failed")
	var token: int = enemy.opening()
	await frames(50)
	check(player.health == 100 and enemy.velocity.is_zero_approx(), "Prone enemy acted")
	check(is_instance_valid(enemy.indicator) and enemy.indicator.visible and enemy.get_node("Model").rotation.x < -1.5, "Missing Prone pose or timer")
	await capture("prone")
	# Commit just before the deadline. The blade lands after it expires.
	while enemy.opening() and enemy.elapsed < 1.90:
		await physics_frame
	await overhead()
	await frames(7)
	check(enemy.opening() == 0 and enemy.health == 100, "Window did not close before contact")
	await frames(22)
	check(enemy.health == 80 and enemy.consumed, "Late landing did not crit")
	var label := current_scene.get_node_or_null("CriticalHit")
	check(label != null and label.text == "CRITICAL HIT!", "Missing critical feedback")
	await capture("critical")
	enemy.receive_hit(Blade.Move.OVERHEAD, token, Vector3.ZERO)
	check(enemy.health == 70, "Two critical hits consumed one opening")
	await frames(65)
	check(not is_instance_valid(label), "Critical feedback did not expire")

	enemy.target = null
	enemy.position = Vector3.FORWARD * 4
	await strike("skill_q")
	await frames(57)
	check(enemy.opening() == 0, "Out-of-range sweep connected")
	enemy.position = Vector3.FORWARD * 1.25
	await strike("skill_q")
	await frames(32)
	check(enemy.opening() > token, "Second knockdown failed")
	var elapsed: float = enemy.elapsed
	enemy.receive_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
	check(enemy.elapsed == elapsed, "Sweep refreshed active window")
	while enemy.opening() > 0:
		await physics_frame
		elapsed += 1.0 / 60.0
	check(absf(elapsed - 2.0) < 0.001, "Expected exactly two seconds")
	await frames(32)
	check(enemy.state == enemy.State.IDLE and enemy.get_node("Model").rotation.x == 0,
			"Enemy did not recover")
	enemy.health = 100
	await overhead()
	await frames(32)
	check(enemy.health == 90, "Overhead after expiry should deal normal damage")
	await frames(32)
	enemy.position = Vector3.FORWARD * 6
	var imp := preload("res://enemies/demon_imp.tscn").instantiate()
	current_scene.get_node("Imps").add_child(imp)
	imp.position = player.position + Vector3.FORWARD * 1.15
	imp.rotation.y = PI
	await frames(3)
	await strike("skill_q")
	await frames(30)
	check(imp.opening() > 0, "Imp missed the sweep")
	# A missed overhead must leave the opening available.
	player.position.x += 3.0
	await frames(24)
	await overhead()
	await frames(54)
	check(imp.opening() > 0 and imp.health == 40, "Miss consumed Prone")
	imp.health = 20
	player.position.x -= 3.0
	await frames(2)
	await overhead()
	await frames(32)
	check(not is_instance_valid(imp) and current_scene.get_node("Imps").has_node("CriticalHit"),
			"Killing critical should outlive the imp")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: sweep, Prone, two-second expiry, late impact, single critical, miss and recovery")
	quit(1 if failed else 0)


func overhead() -> void:
	Input.action_press("move_forward")
	await strike("attack")
	Input.action_release("move_forward")


func capture(file: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/screenshots/" + file + ".png")
