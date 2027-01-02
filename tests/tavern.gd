extends SceneTree
## Use real input, an isolated slot and the generated road. No production save
## is touched. Run at 60 fixed frames per second to sample the service motion.

const Inn := preload("res://levels/world/tavern/inn.gd")
const Tab := preload("res://levels/world/tavern/tab.gd")
const Slots := preload("res://characters/slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Action = Tab.Action
const Mug = Tab.Mug

var saves := DirAccess.create_temp("tavern")
var inn: Inn
var failed := false
var player: CharacterBody3D


func _initialize() -> void:
	run.call_deferred()
	create_timer(50.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)
		await process_frame


func click(button: Button) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame


func check_tab() -> void:
	var tab := Tab.new([1, 21, 22, 23])
	var p := Vector3(0, 0, -0.85)
	check(tab.request(inn, 21, Action.ROUND, -1, p).is_empty(), "Round refused")
	check(tab.coins[21] == 16 and tab.mugs.size() == 4, "Wrong price or number of orders")
	check(not tab.request(inn, 1, Action.ONE, -1, p).is_empty(), "Duplicate order")
	check(not tab.request(inn, 1, Action.TAKE, -1, p).is_empty(), "Took an unfinished ale")
	check(not tab.request(inn, 1, Action.SIT, 66, p).is_empty(), "Bad chair")
	check(not tab.request(inn, 1, Action.SIT, 5, inn.chairs[5].origin).is_empty(), "Sat on a regular")
	check(not tab.request(inn, 1, Action.SIT, 1, p).is_empty(), "Sat from the bar")
	check(not tab.request(inn, 1, Action.DRINK, -1, p).is_empty(), "Drank from the queue")
	check(not tab.request(inn, 0, Action.ONE, -1, p).is_empty(), "Unknown visitor")
	tab.remove(1)
	tab.advance(2.0)
	check(tab.mug(21) == Mug.SERVED and tab.mug(22) == Mug.ORDERED, "Interrupted order blocked service")
	check(not tab.request(inn, 22, Action.TAKE, 21, p).is_empty(), "Took a different patron's drink")
	check(not tab.request(inn, 21, Action.TAKE, -1, Vector3.ZERO + Vector3.UP).is_empty(), "Took ale from afar")
	check(tab.request(inn, 21, Action.TAKE, -1, p).is_empty(), "Own ale refused")
	check(tab.request(inn, 21, Action.DRINK, -1, p).is_empty(), "Could not drink")
	tab.advance(3.0)
	check(tab.mug(21) == Mug.NONE and tab.mug(22) == Mug.SERVED, "Drinks did not advance")
	check(not tab.request(inn, 21, Action.ROUND, -1, p).is_empty(), "Overwrote another drink")
	tab.coins[21] = 1
	check(not tab.request(inn, 21, Action.ONE, -1, p).is_empty() and tab.coins[21] == 1, "Overdraft")


func check_portrait() -> void:
	var human := inn.keeper.human
	var face := human.skeleton.get_node("Face") as MeshInstance3D
	check(face.mesh == inn.keeper.PORTRAIT and face.mesh != player.model.human.skeleton.get_node("Face").mesh,
			"Astrid lost her custom sculpt")
	for chair: int in inn.Patron.REGULARS:
		var resident := inn.room.get_node("Residents/Regular%d" % chair).get_child(1)
		check(resident.human.skeleton.get_node("Face").mesh != face.mesh, "A regular reused Astrid's face")
	for pose in [&"Blink", &"Lid_Seal", &"Eye_Size", &"Focus"]:
		check(face.find_blend_shape_by_name(pose) >= 0, "Missing facial expression " + pose)
	human.set_focus(-0.54)
	human._blink_in = 0.0
	human.blink(0.074)
	check(face.get("blend_shapes/Blink") > 0.99 and face.get("blend_shapes/Lid_Seal") > 0.99
			and face.get("blend_shapes/Focus") < -0.5, "Smile or eyelids dislodged during blink")
	human.blink(0.2)
	check(face.get("blend_shapes/Blink") == 0.0, "Eyes did not reopen")


func check_aisles() -> void:
	# Flood-fill from the entrance with the real capsule. Directly placing
	# a player near every seat would miss aisles sealed off by furniture.
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var body := player.get_node("Collision") as CollisionShape3D
	query.shape = body.shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var seen := {}
	var reachable := {}
	var cells: Array[Vector2i] = [Vector2i(0, 29)]
	while not cells.is_empty():
		var cell: Vector2i = cells.pop_back()
		if seen.has(cell) or absi(cell.x) > 59 or absi(cell.y) > 35:
			continue
		seen[cell] = true
		var p := Vector3(cell.x, 0, cell.y) * 0.125
		query.transform.origin = inn.to_global(p) + body.position + Vector3.UP * 0.03
		if not space.intersect_shape(query, 1).is_empty():
			continue
		var i := inn.service._nearest(p)
		if i >= 0:
			reachable[i] = true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			cells.append(cell + step)
	for i in inn.chairs.size():
		check(reachable.has(i) != inn.Patron.REGULARS.has(i), "Unreachable or occupied chair %d" % i)


func check_return(camera: Camera3D, worn: int) -> void:
	var service := inn.service
	var bar := inn.to_global(Vector3(0, 0.04, -0.83))
	player.position = bar
	await frames(12)
	await key(KEY_F)
	await key(KEY_1)
	await key(KEY_ESCAPE)
	check(not service.ordering and root.get_camera_3d() == camera and service.tab.mug(1) == Mug.ORDERED,
			"Leaving the counter cancelled an order or kept the camera")
	player.orbit.rotation.y = inn.rotation.y + PI
	Input.action_press("move_forward")
	for i in 245:
		await physics_frame
		if inn.to_local(player.position).z > 9.75:
			break
	Input.action_release("move_forward")
	await frames(60)
	check(inn.to_local(player.position).z > 9.7 and inn._opening == 1.0 and inn.room.visible,
			"Door closed automatically or blocked the exit")
	check(current_scene.get_node("Sun").visible and current_scene.get_node("Sun").light_energy > 0.1,
			"Daylight did not return")
	# Let the cast unload, as it would on a trip outside Highhaven.
	player.position = inn.to_global(Vector3(0, 2, 85))
	player.velocity = Vector3.ZERO
	await frames(5)
	check(not inn.keeper, "Kept distant NPCs alive")
	player.position = bar
	player.velocity = Vector3.ZERO
	await frames(18)
	check(inn.keeper != null and service.tab.mug(1) == Mug.SERVED and service.glasses.has(1)
			and service.tab.coins[1] == Tab.PURSE - 2 * Tab.PRICE, "Lost the paid ale on return")
	await key(KEY_F)
	await key(KEY_G)
	check(not player.seated and player.hands_busy and service.tab.mug(1) == Mug.DRINKING, "Standing toast failed")
	await frames(150)
	check(get_nodes_in_group("empty_tankards").size() > 0, "No standing throw")
	check(not player.hands_busy and service.glasses.is_empty() and player.model.human.sheathed
			and player.model.human.equipment == worn, "Lost gear or weapon stance after a standing toast")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Sage", "Rogue", {"height": 161, "gender": "Female"}) == OK, "Test slot failed")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	await process_frame
	var bottom: float = current_scene.get_node("Actions/Quit").get_global_rect().end.y
	check(bottom <= current_scene.size.y, "New destination pushed the last menu action off screen")
	current_scene.get_node("Actions/Tavern").pressed.emit()
	await scene_changed
	var level := current_scene
	check(not auto_accept_quit and root.close_requested.is_connected(level._close_window),
			"Road ambience would still be playing on window close")
	while level.arriving:
		await process_frame
	inn = level.tavern
	player = level.player
	var service := inn.service
	var camera := root.get_camera_3d()
	var panel = level.inventory
	var gear: Gear = player.gear
	check(inn.chairs.size() == 16 and inn.Patron.REGULARS.size() == 4, "Dining room incomplete")
	check(inn.keeper.appearance.gender == "Female", "Missing bartender")
	check(inn.keeper.human.skeleton.has_node("Kirtle") and inn.keeper.appearance.breast_size >= 90, "Wrong outfit or fitting")
	check(inn.firelight.get_node("Flames").multimesh.instance_count >= 42, "Missing candlelight")
	check_portrait()
	check_tab()
	# Approach on foot, including on seeds with the inn across the road.
	check(inn.arrival(-1).distance_to(player.position) < 0.21, "Wrong shortcut spawn")
	await frames(19)
	check(player.is_on_floor() and inn._opening < 0.01, "Bad street start")
	Input.action_press("move_forward")
	for i in 235:
		await physics_frame
		if inn.to_local(player.position).z < 6.69 and not inn.door_target:
			Input.action_release("move_forward")
			await frames(9)
			check(inn._opening == 0.0, "Door opened without input")
			await key(KEY_F)
			await frames(20)
			check(inn._opening > 0.0 and inn._opening < 0.59, "Door opened too quickly")
			await frames(43)
			Input.action_press("move_forward")
		if inn.to_local(player.position).z < -0.61:
			break
	Input.action_release("move_forward")
	await frames(33)
	var p := inn.to_local(player.position)
	check(inn.at_bar(p) and player.is_on_floor() and absf(p.y) < 0.01, "Street to counter failed")
	check(inn.shelter(player.position) > 0.99 and level.get_node("Sun").light_energy < 0.005, "Leaking sunlight")
	check_aisles()
	check(inn.sounds.HEARTH.loop and inn.sounds.MURMUR.loop and inn.sounds._fire.bus == &"SFX", "Tavern ambience configuration")
	check(gear.drop("Dagger", player.position, player.model.rotation.y), "Drop near bar failed")
	await key(KEY_F)
	check(not gear.ground.has("Dagger") and not service.ordering, "Tavern swallowed the pickup")
	panel._toggle("Dagger")
	panel._toggle("Cape")
	await key(KEY_H)
	var worn := gear.worn
	check(worn == (Gear.ITEMS.Dagger | Gear.ITEMS.Cape) and player.model.human.sheathed, "Could not stow dagger")
	await key(KEY_F)
	check(service.ordering and root.get_camera_3d() != camera and not player._controls_enabled, "Bar did not open")
	check(service.counter.rounds.disabled and not service.counter.one.disabled, "Solo price choices")
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Invisible order cursor")
	await key(KEY_I)
	check(not panel.screen.visible, "Inventory opened over the bar")
	await key(KEY_ESCAPE)
	check(not service.ordering and not level.escape_menu.visible and player._controls_enabled, "Escape did not leave the bar")
	await key(KEY_F)
	await click(service.counter.one)
	await key(KEY_1)
	check(service.tab.coins[1] == Tab.PURSE - Tab.PRICE and service.tab.mug(1) == Mug.ORDERED, "Double charge or no sale")
	var motion := 0.0
	var grip_error := 0.0
	var keeper := inn.keeper
	for frame in 132:
		await process_frame
		motion = maxf(motion, keeper.lift.length())
		if keeper._service >= 0.40 and keeper._service <= keeper.SLIDE:
			var rig := keeper.human.skeleton
			var palm := rig.get_bone_global_pose(rig.find_bone("LeftHand"))
			var grip := rig.to_global(palm * keeper.human.grip_offset(-1.0))
			grip_error = maxf(grip_error, grip.distance_to(keeper._tankard.to_global(keeper.GRIP)))
	check(motion > 0.002 and motion < 0.04 and keeper.lift.length() < 0.003, "Bodice spring failed to respond or settle")
	check(grip_error < 0.02, "Lost handle during handover by %.3f m" % grip_error)
	check(service.tab.mug(1) == Mug.SERVED and service.glasses.size() == 1, "No actual ale on counter")
	check(service.glasses[1].position.distance_to(inn.serving_place(1)) < 0.002, "Wrong coaster")
	await click(service.counter.collect)
	check(not service.ordering and root.get_camera_3d() == camera and service.tab.mug(1) == Mug.HELD, "Pickup failed")
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Game mouse did not return")
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	check(player.attack.progress >= 1.0, "Attacked while holding ale")
	player.position = inn.to_global(Vector3(-1.91, 0.04, 2.1))
	player.velocity = Vector3.ZERO
	await frames(16)
	var start := player.position
	check(player.model.human.equipment == Gear.ITEMS.Cape and gear.worn == worn, "Mug displaced the wrong gear")
	await key(KEY_F)
	var early_height: float = player.model.position.y
	check(player.seated and service.tab.seats.get(1) == 1, "Wrong chair")
	check(player.model.human.equipment == 0 and gear.worn == worn, "Cloak or dagger left on seat")
	var before := player.global_position
	var heading: float = player.orbit.rotation.y
	player.look(Vector2(51, 2))
	Input.action_press("move_forward")
	await frames(28)
	Input.action_release("move_forward")
	check(player.model.position.y < -0.2 and early_height > player.model.position.y + 0.08, "No settling into chair")
	check(before.distance_to(player.position) < 0.01 and not is_equal_approx(heading, player.orbit.rotation.y), "Seat or camera moved incorrectly")
	await key(KEY_G)
	await frames(32)
	check(service.tab.mug(1) == Mug.DRINKING, "No toast")
	await frames(69)
	check(service.glasses[1].material_override.get_shader_parameter("drained") > 0.99, "Full glass after drinking")
	await frames(55)
	var empty := get_first_node_in_group("empty_tankards") as RigidBody3D
	check(empty != null and empty.linear_velocity.length() > 0.9 and empty.collision_layer == 0,
			"Empty glass was not thrown")
	check(service.tab.mug(1) == Mug.NONE and service.glasses.is_empty() and player.seated, "Mug not consumed")
	await key(KEY_F)
	await frames(12)
	check(not player.seated and not player.hands_busy and start.distance_to(player.position) < 0.05, "Could not stand")
	check(player.model.human.equipment == worn and gear.worn == worn and player.model.human.sheathed, "Equipment lost")
	await check_return(camera, worn)
	player.position = start
	await frames(8)
	await key(KEY_F)
	check(player.seated, "Could not sit again")
	await key(KEY_R)
	await frames(24)
	check(not is_instance_valid(inn) and not player.seated and not player.hands_busy \
			and player.is_on_floor() and player._controls_enabled, "Reroll retained stale seating")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	check(auto_accept_quit, "Closing the tavern did not release its window handler")
	if not failed:
		print("PASS: street to bar, all chair approaches, reservations, payment, camera, animated service, seating, drinking, gear, re-entry and reroll")
	quit(1 if failed else 0)
