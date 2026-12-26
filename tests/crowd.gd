extends SceneTree
## Use --fixed-fps 240 to draw several HUD frames between physics ticks.

const Imp := preload("res://enemies/demon_imp.tscn")
const Gear := preload("res://inventory/gear.gd")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var player: CharacterBody3D = current_scene.player
	var lock_on: Control = player.target_lock
	current_scene.raider.target = null
	var imps := current_scene.get_node("Imps")
	for x in [0.0, -0.65, 0.65]:
		var imp := Imp.instantiate()
		imp.position = Vector3(x, 0, -1.2)
		imp.rotation.y = PI
		imps.add_child(imp)
	var victim: CharacterBody3D = imps.get_child(0)
	victim.health = 10
	player.model.human.wear(Gear.ITEMS.Sword)
	await frames(5)
	lock_on.cycle()
	await frames(5)
	check(lock_on.target == victim, "Expected the middle imp")
	Input.action_press("move_forward")
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	Input.action_release("move_forward")
	await frames(55)
	check(not is_instance_valid(victim), "Overhead missed the locked imp")
	check(not lock_on.visible and lock_on.target == null, "Dead target remained locked")
	check(imps.get_child_count() == 2, "Unexpected number of survivors")
	for survivor in imps.get_children():
		check(survivor.health == 40, "Overhead hit a second imp")
	var bar := current_scene.get_node("HUD/EnemyHealth")
	check(bar.visible and bar.value == 40, "HUD did not fall back to a living imp")

	# An unlocked side swing can pass through both survivors in one arc.
	Input.action_press("move_left")
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	Input.action_release("move_left")
	await frames(55)
	var remaining := 0
	for survivor in imps.get_children():
		remaining += survivor.health
	check(remaining == 70, "Unlocked swing should deal one 10 HP hit across the group")

	# Changing targets must detach the old enemy's lifecycle callbacks.
	lock_on.cycle()
	var former: CharacterBody3D = lock_on.target
	lock_on.cycle()
	var selected: CharacterBody3D = lock_on.target
	check(former != selected, "Could not cycle after the kill")
	former.queue_free()
	await frames(3)
	check(lock_on.target == selected, "Removal of the old target cleared the new lock")
	selected.take_damage(selected.health)
	check(lock_on.target == null and not lock_on.visible, "Lock survived the defeat signal")
	await frames(3)
	check(bar.value == current_scene.raider.health, "HUD did not recover after the last imp")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: lethal attack in a crowd, single contact, safe HUD fallback and retargeting")
	quit(1 if failed else 0)
