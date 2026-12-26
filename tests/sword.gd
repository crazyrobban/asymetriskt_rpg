extends SceneTree
## Inspect the moving sword and exercise the real inventory and attack inputs.

const Slots := preload("res://characters/slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Imp := preload("res://enemies/demon_imp.tscn")
var saves := DirAccess.create_temp("blade")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(45.0).timeout.connect(func(): quit(1))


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
	if not failed:
		print("PASS: sword arc, free hand, contact, cooldown, misses, switching and imp knockback")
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
	check(blade.global_transform.is_equal_approx(ready), "Failed to return to ready pose")
	check(imp.health == 10 and player.attack.progress == 1.0, "Expected exactly one hit")
	for pos in [Vector3.BACK, Vector3.FORWARD * 2.3]:
		imp.position = pos
		await frames(2)
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		await frames(54)
		check(imp.health == 10, "Hit an enemy behind or beyond reach")
	imp.position = Vector3.FORWARD * 1.04
	Input.action_press("attack")
	await frames(5)
	Input.action_release("attack")
	var panel: Node = current_scene.inventory
	panel.open()
	panel.rows.get_node("Sword/Equip").pressed.emit()
	panel.close()
	await frames(55)
	check(imp.health == 10 and not blade.visible, "Weapon change did not cancel the slash")
	panel.open()
	panel.rows.get_node("Sword/Equip").pressed.emit()
	panel.close()
	await frames(5)
	var victim: Skeleton3D = imp.rig
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	await frames(34)
	check(not is_instance_valid(imp), "Lethal slash missed")
	var head := victim.get_bone_global_pose(victim.find_bone("Head")).origin
	check(head.x < -0.10, "Ragdoll did not follow cutting direction")
