extends SceneTree

const G := preload("res://inventory/gear.gd").ITEMS
const Blade := preload("res://player/one_handed_blade.gd")
const Raider := preload("res://enemies/raider.tscn")
const Imp := preload("res://enemies/demon_imp.tscn")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func hit(raider: Node, weapon: int, blade: Node3D) -> void:
	raider.receive_hit(Blade.Move.RIGHT, 0, Vector3.RIGHT * 6.0, weapon, false,
			raider.model.torso.to_global(Vector3(0, 0.53, -0.15)), Vector3.UP, blade)


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var prefs := root.get_node("Preferences")
	prefs.values.gore = true
	current_scene.imp_timer.stop()
	var player: CharacterBody3D = current_scene.player
	var human: Node = player.model.human
	var inventory: Node = current_scene.inventory
	inventory.gear.worn = G.Sword | G.IronPlate | G.Pants
	inventory._refresh()
	var raider: CharacterBody3D = current_scene.raider
	raider.set_physics_process(false)
	raider.position = Vector3.FORWARD * 1.45
	raider.rotation.y = PI
	for i in 10:
		await physics_frame
	hit(raider, G.Sword, human.sword)
	check(not raider.jugular_cut and not current_scene.has_node("JugularSpray"),
			"Nonlethal contact triggered a jugular cut")
	raider.health = 1
	hit(raider, G.Sword, human.sword)
	check(raider.jugular_cut and raider.severed.is_empty() and current_scene.has_node("JugularSpray")
			and not current_scene.has_node("RaiderRemains/Head"), "Throat cut failed to leave the head attached")
	check(not human.find_child("Wounds", true, false), "Decals appeared before blood arrived")
	for i in 60:
		await physics_frame
	var plate: MeshInstance3D = human.outer_mesh("Shirt")
	var marks := plate.get_node("Wounds")
	check(marks._marks.size() > 0 and marks._marks.size() <= 6 and plate.material_overlay != null,
			"Spray left no marks on the equipped armor")
	var center: Vector3 = plate.material_overlay.get_shader_parameter("centers")[0]
	player.position.x += 2.0
	for i in 4:
		await process_frame
	var moved: Vector3 = plate.material_overlay.get_shader_parameter("centers")[0]
	check(absf(moved.x - center.x - 2.0) < 0.05, "Decals failed to follow the player")
	inventory.open()
	var portrait: MeshInstance3D = inventory.preview.model.human.outer_mesh("Shirt")
	check(portrait.material_overlay != null and portrait.material_overlay != plate.material_overlay,
			"Stains were not projected into the inventory portrait")
	inventory.close()
	prefs.values.gore = false
	prefs.applied.emit()
	await process_frame
	await process_frame
	check(not plate.material_overlay and not portrait.material_overlay and not current_scene.has_node("JugularSpray"),
			"Turning Gore off left decals or spray behind")
	var clean := Raider.instantiate()
	current_scene.add_child(clean)
	clean.health = 1
	hit(clean, G.Sword, human.sword)
	check(clean.health == 0 and clean.jugular_cut and not current_scene.has_node("JugularSpray"),
			"Local Gore disabled damage or allowed spray")
	prefs.values.gore = true
	player.position = Vector3.BACK * 4.0
	var distant := Raider.instantiate()
	current_scene.add_child(distant)
	distant.health = 1
	hit(distant, G.Sword, human.sword)
	for i in 60:
		await physics_frame
	check(not human.find_child("Wounds", true, false), "Spray marked a distant player")
	# Inside the radius but beside the jet, no droplets cross the player.
	var blood := preload("res://enemies/gore/blood.gd")
	blood.jet(current_scene, distant, player.position + Vector3(1, 1.4, 0), Vector3.FORWARD)
	for i in 60:
		await physics_frame
	check(not human.find_child("Wounds", true, false), "Proximity alone applied a decal")
	var imp := Imp.instantiate()
	imp.position = player.position + Vector3.FORWARD
	current_scene.get_node("Imps").add_child(imp)
	var rig: Skeleton3D = imp.rig
	var joint := rig.find_bone("Head")
	var neck := rig.global_transform * rig.get_bone_global_pose(joint)
	imp.health = 1
	imp.receive_hit(Blade.Move.LEFT, 0, Vector3.LEFT, G.Sword, false,
			neck * Vector3(0, 0.07, 0), Vector3.UP, human.sword)
	check(imp.jugular_cut and imp.severed.is_empty() and imp.remains._joints.has(joint),
			"Imp lost its head on a low hit")
	for i in 80:
		await physics_frame
	check(human.find_child("Wounds", true, false) != null, "Nearby imp spray missed the player")
	# Actual overhead input must be able to reach the lower head band.
	var target := Raider.instantiate()
	target.position = player.position + Vector3.FORWARD * 1.40
	target.rotation.y = PI
	current_scene.add_child(target)
	target.set_physics_process(false)
	target.health = 1
	for i in 6:
		await physics_frame
	Input.action_press("move_forward")
	Input.action_press("attack")
	await player.attack_started
	Input.action_release("move_forward")
	Input.action_release("attack")
	while player.attack.progress < 1:
		await physics_frame
	check(target.jugular_cut, "Overhead input did not reach the lower head")
	if not failed:
		print("PASS: lethal throat cuts, intact heads, nearby and distant spray, moving armor, portrait and Gore")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
