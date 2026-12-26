extends SceneTree
## Compare a real killing punch with two simulated blade velocities at contact.

const Imp := preload("res://enemies/demon_imp.tscn")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(18.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func bone(rig: Skeleton3D, key: String) -> Vector3:
	return (rig.global_transform * rig.get_bone_global_pose(rig.find_bone(key))).origin


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var level := current_scene
	var player: CharacterBody3D = level.player
	var victims: Array[Node] = []
	var rigs: Array[Skeleton3D] = []
	var starts: Array[Vector3] = []
	for side in [0, -1, 1]:
		var imp := Imp.instantiate()
		imp.target = player
		imp.position = Vector3(3.0 * side, 0.0, -1.02)
		imp.rotation.y = PI
		level.get_node("Imps").add_child(imp)
		victims.append(imp)
		rigs.append(imp.rig)
	await frames(4)
	victims[0].take_damage(35)
	await frames(24)
	for victim in victims:
		starts.append(victim.position)
	player.attack.punch(player, Vector3.FORWARD)
	for i in [1, 2]:
		var strike := Vector3(-11 if i == 1 else 11, 2, 0)
		var release := bone(rigs[i], "Hatchet")
		victims[i].take_damage(40, strike, 5.0)
		check(bone(rigs[i], "Hatchet").distance_to(release) < 0.001, "Weapon jumped on release")
	await frames(10)
	check(level.get_node("Imps").get_child_count() == 0, "Defeated actors still active")
	check(get_nodes_in_group("enemies") == [level.raider], "Corpse remains targetable")
	check(player.health == 100, "A dead attacker dealt damage")
	check(bone(rigs[1], "Hips").x < starts[1].x - 0.2 and bone(rigs[2], "Hips").x > starts[2].x + 0.2,
			"Blade velocity did not determine throw direction")
	var airborne := bone(rigs[0], "Head")
	paused = true
	await frames(20)
	check(bone(rigs[0], "Head").is_equal_approx(airborne), "Fall advanced while paused")
	paused = false
	await frames(530)
	var punch_distance := starts[0].z - bone(rigs[0], "Head").z
	check(punch_distance > 0.3 and punch_distance < 1.5, "Punch should topple the imp backwards")
	var poses: Array[Transform3D] = []
	for i in rigs.size():
		var rig := rigs[i]
		var remains := rig.get_node("../../..")
		check(not remains.is_physics_processing(), "Ragdoll did not settle")
		check(remains.find_children("*", "PhysicsBody3D", true, false).is_empty(),
				"Frozen pose still owns physics bodies")
		check(rig.is_visible_in_tree() and bone(rig, "Head").y < 0.5, "Missing fallen body")
		if i > 0:
			check(absf(bone(rig, "Hips").x - starts[i].x) > punch_distance, "Weak blade impulse")
		var axe := bone(rig, "Hatchet")
		check(axe.y < 0.14 and axe.y > -0.05, "Hatchet missed the floor")
		check(axe.distance_to(bone(rig, "Hand.R")) > 0.18, "Hatchet still held")
		check(level.inventory.gear.nearest(axe).is_empty(), "Hatchet registered as loot")
		for index in rig.get_bone_count():
			poses.append(rig.get_bone_global_pose(index))
	level._spawn_imp()
	await frames(60)
	check(level.get_node("Imps").get_child_count() == 1, "Remains blocked a new spawn")
	for rig in rigs:
		for index in rig.get_bone_count():
			check(rig.get_bone_global_pose(index).is_equal_approx(poses.pop_front()), "Frozen pose moved")
	if not failed:
		print("PASS: punch, lateral throws, pause, weapon drop, no pickup, frozen remains and respawn")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
