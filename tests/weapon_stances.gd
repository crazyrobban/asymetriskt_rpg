extends SceneTree
## Exercise the same inventory and H key used in a running level.

const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("stances")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(30.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func toggle(repeat := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_H
	event.pressed = true
	event.echo = repeat
	root.push_input(event)


func in_stance(current: Transform3D, ready: Transform3D) -> bool:
	return current.basis.is_equal_approx(ready.basis) and current.origin.distance_to(ready.origin) < 0.019


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Rook", "Rogue") == OK, "Could not create character")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	var player: CharacterBody3D = current_scene.player
	var panel: Node = current_scene.inventory
	var model = player.model
	var human = model.human
	await frames(8)
	toggle()
	check(not human.sheathed, "Empty hands should ignore H")
	var rest: Array[Transform3D] = []
	var rig: Skeleton3D = human.skeleton
	for i in rig.get_bone_count():
		rest.append(rig.get_bone_global_pose(i))
	for item in ["Sword", "Mace", "Dagger"]:
		panel.open()
		panel.board.get_node(item).activated.emit()
		toggle()
		check(not human.sheathed, "Inventory must capture input")
		panel.close()
		await frames(6)
		var id: int = Gear.ITEMS[item]
		var ready: Transform3D = human.weapon.global_transform
		check(human.drawn_id == id and human.weapon.visible, "Missing " + item)
		match item:
			"Sword": check(ready.basis.y.z < -0.5 and ready.basis.y.y > 0.3, "Sword point not raised")
			"Mace": check(ready.basis.y.y > 0.85, "Mace not upright")
			"Dagger": check(ready.basis.y.y < -0.25 and model.left_arm.rotation.x > 0.6, "Missing knife guard")
		Input.action_press("block")
		await frames(12)
		toggle()
		Input.action_release("block")
		await frames(16)
		check(in_stance(human.weapon.global_transform, ready), item + " guard recovery")
		Input.action_press("attack")
		await frames(4)
		Input.action_release("attack")
		toggle()
		check(player.attack.weapon_id == id and not human.sheathed, "H interrupted " + item)
		await frames(62)
		check(in_stance(human.weapon.global_transform, ready), item + " strike recovery")
		toggle()
		toggle(true)
		await frames(11)
		check(human.stow > 0.0 and human.stow < 1.0, "Missing transition")
		await frames(22)
		check(human.sheathed and human.drawn_id == 0 and panel.gear.worn == id, "Lost equipment")
		check(human.weapon.visible and human.weapon.global_transform.is_equal_approx(
				human.carrier.global_transform), "Weapon not in mount")
		for i in rest.size():
			var pose := rig.get_bone_global_pose(i)
			var drift := pose.origin - rest[i].origin
			check(rest[i].basis.is_equal_approx(pose.basis) and absf(drift.y) < 0.020
					and drift.slide(Vector3.UP).length() < 0.0001, "Rest pose mismatch " + rig.get_bone_name(i))
		Input.action_press("skill_q")
		await frames(2)
		Input.action_release("skill_q")
		check(player.attack.progress == 1.0 and player.trauma_move() == -1, "Sheathed skill")
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		check(not player.attack.armed and player.attack.progress < 1.0, "Expected punch")
		await frames(28)
		toggle()
		await frames(33)
		check(in_stance(human.weapon.global_transform, ready), "Redraw " + item)
		toggle()
		await frames(32)
	panel.open()
	panel.board.get_node("Dagger").activated.emit()
	check(not human.weapon.visible and not is_instance_valid(human.carrier), "Orphaned mount")
	panel.close()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: three ready poses, attack and block recovery, stowed rest pose, punch and redraw")
	quit(1 if failed else 0)
