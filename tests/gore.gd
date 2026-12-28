extends SceneTree
## Real swings plus controlled contacts on the two different enemy rigs.

const G := preload("res://inventory/gear.gd").ITEMS
const Blade := preload("res://player/one_handed_blade.gd")
const Imp := preload("res://enemies/demon_imp.tscn")
const Raider := preload("res://enemies/raider.tscn")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(25).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func swing(player: Node) -> void:
	Input.action_press("move_left")
	Input.action_press("attack")
	await player.attack_started
	Input.action_release("move_left")
	Input.action_release("attack")
	while player.attack.progress < 1:
		await physics_frame


func check_imp_cuts(original: Mesh, left_shin: Mesh) -> void:
	for name in [&"Shin.L", &"Shin.R", &"Head"]:
		var other := Imp.instantiate()
		current_scene.get_node("Imps").add_child(other)
		var rig: Skeleton3D = other.rig
		var body: MeshInstance3D = rig.get_node("Cinder")
		check(body.mesh == original and not body.material_overlay, "Fresh imp inherited a wound")
		preload("res://enemies/gore/sever.gd").split_skin(rig, rig.find_bone(name))
		match name:
			&"Shin.L":
				check(body.mesh == left_shin, "Identical imp cuts should share geometry")
			&"Shin.R":
				check(body.mesh != left_shin and body.mesh != original, "Wrong leg disconnected")
			&"Head":
				check(body.mesh == original, "The neck seam can keep its original mesh and LODs")
		var caps := rig.find_children("*", "BoneAttachment3D", false, false)
		check(caps.size() == 2 and caps[0].bone_idx == rig.find_bone(name), "Missing local wound caps")
		other.free()


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var prefs := root.get_node("Preferences")
	prefs.values.gore = true
	current_scene.imp_timer.stop()
	var player: CharacterBody3D = current_scene.player
	var raider: CharacterBody3D = current_scene.raider
	raider.set_physics_process(false)
	raider.position = Vector3.FORWARD * 6
	raider.rotation.y = PI
	player.model.human.wear(G.Sword)
	var sword: Node3D = player.model.human.sword
	var edge: MeshInstance3D = sword.get_child(0)
	for i in 6:
		await physics_frame
	await swing(player)
	raider.receive_hit(Blade.Move.LEFT, 0, Vector3.RIGHT, G.Dagger, false,
			raider.head_center(), Vector3.UP, player.model.human.weapons.Dagger)
	check(not edge.material_overlay and not current_scene.has_node("BloodSpray")
			and raider.health == 100, "Miss or deflection produced blood")
	raider.position = Vector3.FORWARD * 1.30
	await physics_frame
	await swing(player)
	check(edge.get_meta("blood_hits", 0) == 1, "Real blade contact did not stain the sword once")
	var stain: float = edge.material_overlay.get_shader_parameter("load_amount")
	var arm: MeshInstance3D = raider.model.left_arm
	var point := arm.to_global(Vector3(0, -0.15, -0.10))
	var velocity := Vector3(4, 2, 0)
	raider.receive_hit(Blade.Move.RIGHT, 0, velocity, G.Sword, false, point, Vector3.UP, sword)
	check(edge.material_overlay.get_shader_parameter("load_amount") > stain, "Blade stain did not build up")
	var mark := arm.get_node("Wounds")._marks.back() as Dictionary
	check((arm.global_basis * mark.direction).dot(velocity.normalized()) > 0.99,
			"Line did not follow the slash")
	for i in 70:
		await physics_frame
	var spray := current_scene.get_node("BloodSpray")
	check(spray.get_child_count() > 0 and spray._droplets.is_empty()
			and absf(spray.get_child(0).global_position.y) < 0.01, "Spray did not land on the floor")
	raider.health = 1
	raider.receive_hit(Blade.Move.RIGHT, 0, velocity, G.Sword, false, point, Vector3.UP, sword)
	var remains := current_scene.get_node("RaiderRemains")
	check(raider.severed == "LeftArm" and remains.has_node("LeftArm")
			and not remains.has_node("BloodTrail/Puddle"), "Wrong limb or midair puddle")
	var other := Raider.instantiate()
	other.position = Vector3(-3, 0, -4)
	current_scene.add_child(other)
	other.health = 1
	other.receive_hit(Blade.Move.OVERHEAD, 0, Vector3(2, -1, 0), G.Sword, true,
			other.head_center(), Vector3.DOWN, sword)
	var head := current_scene.find_children("Head", "RigidBody3D", true, false).front() as RigidBody3D
	check(other.severed == "Head" and head != null, "Raider's head did not separate")
	var imp := Imp.instantiate()
	imp.position = Vector3(3, 0, -4)
	current_scene.get_node("Imps").add_child(imp)
	var rig: Skeleton3D = imp.rig
	var joint := rig.find_bone("Shin.L")
	var original: Mesh = rig.get_node("Cinder").mesh
	point = rig.global_transform * rig.get_bone_global_pose(joint) * (Vector3.UP * 0.14)
	imp.health = 1
	imp.receive_hit(Blade.Move.RIGHT, 0, velocity, G.Sword, false, point, Vector3.UP, sword)
	var fallen: Node = imp.remains
	check(imp.severed == "Shin.L" and not fallen._joints.has(joint)
			and original != rig.get_node("Cinder").mesh, "Imp leg still connected")
	check_imp_cuts(original, rig.get_node("Cinder").mesh)
	for i in 360:
		await physics_frame
	for corpse in [remains, head.get_parent(), fallen]:
		check(corpse.has_node("BloodTrail/Puddle") and corpse.get_node("BloodTrail/Puddle").scale.x > 0.5,
				"No growing puddle under settled piece on " + corpse.name)
	prefs.values.gore = false
	prefs.applied.emit()
	await process_frame
	await process_frame
	check(not is_instance_valid(remains) and not arm.material_overlay
			and edge.material_overlay.get_shader_parameter("load_amount") < 0.0, "Gore setting left effects on")
	var clean := Raider.instantiate()
	current_scene.add_child(clean)
	clean.health = 1
	clean.receive_hit(Blade.Move.LEFT, 0, velocity, G.Sword, true, clean.head_center(), Vector3.UP, sword)
	check(clean.health == 0 and clean.severed == "Head" and not current_scene.has_node("RaiderRemains")
			and not current_scene.has_node("BloodSpray"), "Gore setting changed damage or spawned effects")
	if not failed:
		print("PASS: misses, blade stains, angled cuts, splatter, severing, settling, puddles and Gore setting")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
