extends SceneTree
## Inspect the moving sword and exercise the real inventory and attack inputs.

const Slots := preload("res://characters/slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Imp := preload("res://enemies/demon_imp.tscn")
const DIRECTIONS := {
	"move_left": Blade.Move.LEFT, "move_right": Blade.Move.RIGHT,
	"move_forward": Blade.Move.OVERHEAD, "move_back": Blade.Move.STAB,
}
var saves := DirAccess.create_temp("blade")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(85.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		push_error("%s: %s" % [Slots.active.base_class, message])
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	Slots.directory = saves.get_current_dir()
	for i in Slots.CLASSES.size():
		var role: String = Slots.CLASSES[i]
		check(Slots.create(i, role, role) == OK, "Slot creation")
		check(Gear.new(Slots.active).toggle("Sword"), "Could not equip sword")
		for height in [160, 205]:
			Slots.update_appearance(i, {"height": height, "fat": 100 if height == 205 else 0,
					"gender": "Female" if height == 160 else "Male"})
			change_scene_to_file("res://levels/block_practice.tscn")
			await scene_changed
			current_scene.imp_timer.stop()
			await exercise(current_scene.player)
			await frames(24)
			for key in DIRECTIONS:
				await directional_attack(current_scene.player, key)
			await sprint_attack(current_scene.player)
	if not failed:
		print("PASS: four directional sword attacks, movement lock and restart, free hand, contact, cooldown, misses, switching and imp knockback")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func exercise(player: CharacterBody3D) -> void:
	var human = player.model.human
	var rig: Skeleton3D = human.skeleton
	var blade: Node3D = human.sword
	var hand := rig.find_bone("LeftHand")
	var imp := Imp.instantiate()
	imp.position = Vector3(0, 0, -1.4)
	current_scene.get_node("Imps").add_child(imp)
	imp.set_physics_process(false)
	await frames(5)
	var ready := blade.global_transform
	Input.action_press("attack")
	var high := false
	var crossed := false
	for i in 65:
		await physics_frame
		var tip := blade.global_position + blade.global_basis.y * Blade.TIP
		var left := (rig.global_transform * rig.get_bone_global_pose(hand)).origin
		var nearest := Geometry3D.get_closest_point_to_segment(left, blade.global_position, tip)
		check(left.distance_to(nearest) > 0.17, "Blade crossed the empty hand")
		high = high or (tip.x > 0.8 and tip.y > 2.0)
		crossed = crossed or (high and tip.x < -0.75)
		if i == 10:
			check(imp.health == 40, "Windup dealt damage")
			Input.action_release("attack")
			Input.action_press("attack")
	Input.action_release("attack")
	check(high and crossed, "Missing windup or follow-through")
	check(blade.global_basis.is_equal_approx(ready.basis) and blade.global_position.distance_to(ready.origin) < 0.019, "Failed to return to ready pose")
	check(imp.health == 30 and player.attack.progress == 1.0, "Expected exactly one hit")
	for pos in [Vector3.BACK, Vector3.FORWARD * 2.3]:
		imp.position = pos
		await frames(2)
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		await frames(54)
		check(imp.health == 30, "Hit an enemy behind or beyond reach")
	imp.position = Vector3.FORWARD * 1.04
	Input.action_press("attack")
	await frames(5)
	Input.action_release("attack")
	var panel: Node = current_scene.inventory
	panel.open()
	panel.board.get_node("Sword").activated.emit()
	panel.close()
	await frames(55)
	check(imp.health == 30 and not blade.visible, "Weapon change did not cancel the slash")
	panel.open()
	panel.board.get_node("Sword").activated.emit()
	panel.close()
	await frames(5)
	imp.health = 10
	var victim: Skeleton3D = imp.rig
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	await frames(34)
	check(not is_instance_valid(imp), "Lethal slash missed")
	var head := victim.get_bone_global_pose(victim.find_bone("Head")).origin
	check(head.x < -0.10, "Ragdoll did not follow cutting direction")


func directional_attack(player: CharacterBody3D, key: String) -> void:
	player.position = Vector3.ZERO
	var blade: Node3D = player.model.human.sword
	var rig: Skeleton3D = player.model.human.skeleton
	var hand := rig.find_bone("LeftHand")
	var imp := Imp.instantiate()
	imp.position = Vector3.FORWARD * 1.3
	current_scene.get_node("Imps").add_child(imp)
	imp.set_physics_process(false)
	await frames(3)
	var ready := blade.global_transform
	Input.action_press(key)
	Input.action_press("attack")
	await player.attack_started
	var stop := player.position
	var windup := Vector3.ZERO
	var finish := Vector3.ZERO
	for i in 60:
		await physics_frame
		var point := blade.global_position + blade.global_basis.y * Blade.TIP
		var tip := player.to_local(point)
		var left := (rig.global_transform * rig.get_bone_global_pose(hand)).origin
		var near := Geometry3D.get_closest_point_to_segment(left, blade.global_position, point)
		check(left.distance_to(near) > 0.17, "Blade crossed the empty hand during " + key)
		if i == 3:
			Input.action_release("attack")
		if i == 15:
			Input.action_release(key)
			Input.action_press("move_forward" if key != "move_forward" else "move_left")
		if i == 20:
			Input.action_release("move_forward")
			Input.action_release("move_left")
		if player.attack.progress <= Blade.WINDUP:
			windup = tip
			check(imp.health == 40, "Early hit during " + key)
		if player.attack.progress <= Blade.FOLLOW:
			finish = tip
		check(player.attack.move == DIRECTIONS[key], "Move changed during " + key)
		check(player.position.is_equal_approx(stop),
				"Moved during attack or after key release: %s %s %s" % [key, i, player.position])
		check(absf(player.model.rotation.y) < 0.01, "Lost facing during " + key)
	match DIRECTIONS[key]:
		Blade.Move.LEFT:
			check(windup.x > 0.75 and finish.x < -0.75, "Missing right-to-left arc")
		Blade.Move.RIGHT:
			check(windup.x < -0.65 and finish.x > 0.75, "Missing left-to-right arc")
		Blade.Move.OVERHEAD:
			check(windup.y > 2.2 and finish.y < 0.7 and absf(finish.x) < 0.4, "Missing overhead cut")
		Blade.Move.STAB:
			check(finish.z < windup.z - 0.45 and absf(finish.x) < 0.3, "Missing forward thrust")
	check(imp.health == 30, "Expected one hit during " + key)
	check(blade.global_basis.is_equal_approx(ready.basis)
			and player.to_local(blade.global_position).distance_to(ready.origin) < 0.019,
			"Did not return to ready after " + key)
	imp.queue_free()


func sprint_attack(player: CharacterBody3D) -> void:
	Input.action_press("sprint")
	Input.action_press("move_forward")
	await frames(24)
	check(is_equal_approx(-player.velocity.z, player.sprint_speed * 0.9), "Drawn sprint setup failed")
	Input.action_press("attack")
	await player.attack_started
	var stop := player.position
	await physics_frame
	Input.action_release("attack")
	Input.action_release("move_forward")
	Input.action_press("move_right")
	Input.action_press("jump")
	check(player.attack.progress == 0.0, "Sprint attack did not start")
	while player.attack.progress < Blade.READY:
		check(player.position.is_equal_approx(stop) and not player.jumping,
				"Sprint, jump or new input moved the attacker")
		check(player.attack.move == Blade.Move.OVERHEAD, "Changed move during recovery")
		await physics_frame
	check(player.position.x > stop.x and is_equal_approx(player.position.z, stop.z),
			"Expected only the newly held direction on return to ready")
	Input.action_release("jump")
	Input.action_release("move_right")
	Input.action_release("sprint")
