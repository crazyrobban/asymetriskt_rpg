extends SceneTree
## Walk the generated route using the real third-person controller and collision shapes.

const Layout := preload("res://levels/world/valley_layout.gd")
const Valley := preload("res://levels/world/valley.tscn")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("valley")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(message)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	root.get_node("Preferences").values.grass = true
	check(Slots.create(0, "Rook", "Warrior") == OK, "Could not create test character")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	current_scene.get_node("Actions/Explore").pressed.emit()
	check(root.has_node("Departure"), "No loading card on departure")
	await scene_changed
	var level := current_scene
	check(level.scene_file_path == Valley.resource_path, "Wrong exploration scene")
	var old_seed: int = level.plan.seed_value
	for i in 22:
		await physics_frame
	check(not root.has_node("Departure"), "Loading card did not clear")
	var panel: Node = level.inventory
	var player: CharacterBody3D = level.player
	panel.open()
	panel.board.get_node("Hat").drop_requested.emit()
	check(panel.gear.ground.has("Hat") and panel.gear.nearest(player.position) == "Hat",
			"Cannot drop an item at the valley spawn")
	check(not FileAccess.file_exists(Slots.slot_path(0).path_join("inventory.json")),
			"Travel kit changed the test plane inventory")
	panel.close()
	await physics_frame
	await physics_frame
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	root.push_input(key)
	await physics_frame
	check(old_seed != level.plan.seed_value and panel.gear.ground.is_empty(),
			"New valley did not reset the layout and drops")
	var last := Vector2.ZERO
	for value in [681, 42, 91273]:
		level.generate(value)
		for i in 12:
			await physics_frame
		var plan: Layout = level.plan
		var replay := Layout.new(value)
		check(plan.town != last and plan.town == replay.town and plan.crossings == replay.crossings,
				"Seed did not generate a repeatable, distinct layout")
		last = plan.town
		var land := level.get_node("Valley")
		check_rivers(land, plan, level.get_node("RiverReflection"))
		check(level._tracks.multimesh.visible_instance_count == 0, "Tracks persisted on reroll")
		check(preload("res://tests/road_visit.gd").trunks(land).size() > 200, "Missing woodland")
		check(count_instances(land, "Wheat") > 1000, "Missing crops")
		check(count_instances(land, "Flowers") > 100, "Missing meadow")
		check(land.find_children("House*", "StaticBody3D", false, false).size() == 6, "Missing house walls")
		var space: PhysicsDirectSpaceState3D = level.player.get_world_3d().direct_space_state
		for field in plan.fields:
			for corner in [field.position, field.end]:
				check(is_equal_approx(plan.height(corner.x, corner.y), 3.0), "Uneven farm terrace")
		var door := Vector3(plan.town.x, 4, plan.town.y)
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(door, door + Vector3.RIGHT * 10))
		check(not wall.is_empty() and wall.collider.name.begins_with("House"), "Village doorway is open")
		for point in plan.crossings:
			var start := Vector3(point.x, 6, point.y)
			var ray := PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * 8)
			var hit := space.intersect_ray(ray)
			check(not hit.is_empty() and hit.collider.name.begins_with("Deck"), "Missing bridge deck")
			check(plan.height(point.x, point.y) < Layout.WATER_LEVEL, "No water below bridge")
		for z in range(-Layout.END, Layout.END + 1):
			var route := plan.route_point(z)
			check(route == replay.route_point(z), "Road not repeatable")
			check(absf(plan.road_height(z + 1) - route.y) < 0.4, "Road too steep")
			for side in [-1, 1]:
				check(plan.height(side * 82, z) - plan.height(side * 78, z) > 8, "Gap in mountain perimeter")
		for x in range(-78, 79):
			for side in [-1, 1]:
				check(plan.height(x, side * 149) - plan.height(x, side * 145) > 8, "Missing end barrier")
		await traverse(level.player, plan)
		if failed:
			break
	if not failed:
		print("PASS: valley generation, seed replay, crops, woodland, village, barriers, reflections, wading and bridge footsteps")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_rivers(land: Node, plan: Layout, reflection: SubViewport) -> void:
	var camera := root.get_camera_3d()
	var mirror := reflection.get_camera_3d()
	var rivers := land.find_children("River*", "MeshInstance3D", false, false)
	check(rivers.size() == plan.crossings.size(), "Missing river surface")
	check(reflection.bounds.size() == rivers.size(), "River bounds retained after regeneration")
	check(reflection.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE, "Reflection asleep at spawn")
	for detail in [land.get_node("Meadow").get_child(0), land.get_node("Flowers"), land.get_node("Wheat")]:
		check((detail.layers & camera.cull_mask) != 0 and not (detail.layers & mirror.cull_mask),
				"Fine ground cover must only draw in the main view")
	var surface: ShaderMaterial = rivers.front().material_override
	for ring in surface.get_shader_parameter("rings"):
		check(ring == Vector4.ZERO, "Reroll carried over a ripple")
	for river in rivers:
		check(river.material_override == surface, "Separate river wake buffers")
		check(river.material_override.get_shader_parameter("reflection") == reflection.get_texture(),
				"River is not using the shared reflection")
		check(river.material_override.get_shader_parameter("reflection_range") == reflection.DISTANCE,
				"River must finish fading before the reflection stops")
		check((river.layers & camera.cull_mask) != 0 and (river.layers & mirror.cull_mask) == 0,
				"River hidden from player or visible to its own reflection")
	# Points on the water plane must line up in both views after the shader's Y flip.
	var crossing := plan.crossings[0]
	for offset in [Vector2(-6, 3), Vector2(4, -2)]:
		var point := Vector3(crossing.x + offset.x, Layout.WATER_LEVEL, crossing.y + offset.y)
		var screen := camera.unproject_position(point) / root.get_visible_rect().size
		var reflected := mirror.unproject_position(point) / Vector2(reflection.size)
		check(screen.distance_to(Vector2(reflected.x, 1.0 - reflected.y)) < 0.001,
				"Reflection does not align with the water plane")


func count_instances(land: Node, kind: String) -> int:
	var total := 0
	for batch in land.find_children(kind + "*", "MultiMeshInstance3D", false, false):
		total += batch.multimesh.instance_count
	return total


func traverse(player: CharacterBody3D, plan: Layout) -> void:
	var surfaces: Array[StringName] = []
	var contacts: Array[Vector3] = []
	var splash := contacts.append
	player.footsteps.splashed.connect(splash)
	var water: ShaderMaterial = current_scene.get_node("Valley/River").material_override
	var record := func(surface: StringName):
		if surfaces.is_empty() or surfaces.back() != surface:
			surfaces.append(surface)
	player.footsteps.stepped.connect(record)
	# Walk from the verge between two cottage paths onto the road.
	player.position = Vector3(plan.town.x + 4.0, 3.1, plan.town.y + 5.0)
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = PI / 2.0
	for i in 14:
		await physics_frame
	Input.action_press("move_forward")
	for i in 68:
		await physics_frame
	Input.action_release("move_forward")
	check(surfaces == [&"grass", &"dirt"], "Wrong verge footsteps %s" % [surfaces])
	check(contacts.is_empty(), "A dry footstep left a wake")
	var tracks: MultiMeshInstance3D = current_scene._tracks
	check(tracks.multimesh.visible_instance_count > 0, "Dirt footsteps left no prints")
	check_tracks(tracks)
	# Wade beside each deck, crossing both shorelines on the actual height map.
	for crossing in plan.crossings:
		surfaces.clear()
		contacts.clear()
		player.position = Vector3(crossing.x + 4.0, 3.1, crossing.y + 8.0)
		player.velocity = Vector3.ZERO
		player.orbit.rotation.y = 0.0
		for i in 14:
			await physics_frame
		Input.action_press("move_forward")
		for i in 360:
			await physics_frame
			if player.position.z <= crossing.y - 7.5:
				break
		Input.action_release("move_forward")
		check(surfaces.count(&"water") == 1 and surfaces.front() == &"grass" and surfaces.back() == &"grass",
				"Wrong wading footsteps %s" % [surfaces])
		check(contacts.size() > 2, "Wading did not create ripples")
		if not contacts.is_empty():
			var found := false
			var rings: PackedVector4Array = water.get_shader_parameter("rings")
			check(rings.size() == 4, "Wake buffer grew with distance")
			for ring in rings:
				if ring.w > 0 and Vector2(ring.x, ring.y).is_equal_approx(Vector2(contacts.back().x, contacts.back().z)):
					found = true
			check(found, "Ripple is not centred on the last footfall")
		# A stride can skip the narrow dirt strip. Check its dry edge directly.
		var bank := Vector3(crossing.x + 4.0, 0, crossing.y - 5.4)
		bank.y = plan.height(bank.x, bank.z)
		check(plan.footstep_surface(bank, Vector3.UP) == &"dirt", "Dry bank played a splash")
	surfaces.clear()
	contacts.clear()
	player.position = plan.route_point(Layout.END) + Vector3.UP * 0.1
	player.velocity = Vector3.ZERO
	for i in 14:
		await physics_frame
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var airborne := 0
	var max_error := 0.0
	for tick in 4200:
		var p := player.position
		var next := plan.route_point(p.z - 1.05)
		player.orbit.rotation.y = atan2(p.x - next.x, p.z - next.z)
		await physics_frame
		if not player.is_on_floor():
			airborne += 1
		max_error = maxf(max_error, absf(p.y - plan.road_height(p.z)))
		if player.position.z <= -Layout.END:
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	player.footsteps.stepped.disconnect(record)
	player.footsteps.splashed.disconnect(splash)
	check(contacts.is_empty(), "Bridge footsteps left ripples in the river")
	check(tracks.multimesh.visible_instance_count == tracks.CAPACITY, "Footprint pool was not reused")
	for ring in water.get_shader_parameter("rings"):
		check(ring == Vector4.ZERO, "Wake did not expire after leaving the river")
	check(surfaces == [&"dirt", &"wood", &"dirt", &"wood", &"dirt"],
			"Wrong bridge footsteps %s" % [surfaces])
	print("Seed ", plan.seed_value, " reached ", player.position, ", airborne ticks ", airborne, ", elevation error ", max_error)
	check(player.position.z <= -Layout.END, "Road blocked before the end")
	check(airborne == 0 and max_error < 0.13, "Gap or step on the road")


func check_tracks(tracks) -> void:
	tracks.clear()
	var p := Vector3(1, 3, 5)
	for material in [&"water", &"grass", &"wood", &"stone"]:
		tracks.plant(p, Vector3.UP, Vector3.FORWARD, material, 1)
	check(tracks.multimesh.visible_instance_count == 0, "A dry boot print appeared on the wrong surface")
	var normal := Vector3(0, 0.96, 0.28)
	tracks.plant(p + Vector3.UP * 30, normal, Vector3.FORWARD, &"stone", 0)
	check(tracks.multimesh.visible_instance_count == 1, "No tracks in high snow")
	if DisplayServer.get_name() != "headless":
		var foot: Transform3D = tracks.multimesh.get_instance_transform(0)
		check(foot.basis.y.is_equal_approx(normal), "Boot floated above the slope")
	tracks._process(tracks.LIFETIME + 0.05)
	check(tracks.multimesh.visible_instance_count == 0 and not tracks.is_processing(),
			"Old prints are still updating")
