extends SceneTree
## Inspect the generated meshes and physics with the same streamed sections used in play.

const Road := preload("res://levels/world/north_road/north_road.tscn")
const Visit := preload("res://tests/road_visit.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("playtest")
var road: Node
var failed := false
var camera: Camera3D


func _initialize() -> void:
	run.call_deferred()
	Visit.time_limit(self, 140, "Playtest world")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func hit(a: Vector3, b: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1, [road.player.get_rid()])
	return road.get_world_3d().direct_space_state.intersect_ray(query)


func capture(label: String, eye: Vector3, aim: Vector3) -> Image:
	if not camera:
		return null
	camera.global_position = eye
	camera.look_at(aim)
	for i in 6:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if not label.is_empty() and OS.has_environment("RPG_CAPTURES"):
		var path := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
		check(frame.save_png(path) == OK, "Could not capture " + label)
	return frame


func check_banners(zone: Node3D, gate: Vector3, first: Image) -> void:
	# Compare the cloth to itself from a locked camera. Ignore animated
	# fires, sky and shadows outside the two front panels.
	for i in 41:
		await process_frame
	await RenderingServer.frame_post_draw
	var last := root.get_texture().get_image()
	var count := 0
	for panel in zone.find_children("Banner*", "MeshInstance3D", true, false):
		var anchor: Vector3 = panel.position - gate
		if anchor.z < 0 or anchor.z > 3 or absf(anchor.x) > 7:
			continue
		var point := Vector2i(camera.unproject_position(panel.global_position + Vector3.DOWN * 1.65))
		var moved := 0
		for x in range(point.x - 26, point.x + 26):
			for y in range(point.y - 32, point.y + 32):
				if absf(first.get_pixel(x, y).r - last.get_pixel(x, y).r) > 0.07:
					moved += 1
		check(moved > 25, "Banner hem did not move in the wind")
		count += 1
	check(count == 2, "Expected two Frostgate banners")


func check_tracks(p: Vector3) -> void:
	var eye := p + Vector3(0.3, 1.74, 4.84)
	var aim := p + Vector3.BACK * 2.1
	# Keep the moving snowflakes out of the image subtraction.
	road._airborne.hide()
	var tracks := road._tracks as MultiMeshInstance3D
	for bloom in [false, true]:
		road.get_node("WorldEnvironment").configure(0, bloom)
		tracks.hide()
		var snow := await capture("", eye, aim)
		tracks.show()
		var marked := await capture("tracks" if bloom else "tracks-plain", eye, aim)
		if not camera:
			continue
		var dark := 0
		var light := 0
		var size := snow.get_size()
		for y in range(size.y / 3, size.y * 2 / 3, 2):
			for x in range(size.x * 2 / 5, size.x * 3 / 5, 2):
				var diff := marked.get_pixel(x, y).get_luminance() - snow.get_pixel(x, y).get_luminance()
				if diff < -0.07:
					dark += 1
				if diff > 0.045:
					light += 1
		print("Snow with bloom %s, %d darker samples and %d brighter" % [bloom, dark, light])
		check(dark > 130 and light < dark / 40, "Missing footprint contrast or a bright halo")
	tracks._process(tracks.LIFETIME)
	check(tracks.multimesh.visible_instance_count == 0, "Expired prints left on the road")


func land_on(at: Vector3, direction: String) -> void:
	var player: CharacterBody3D = road.player
	player.position = at + Vector3.UP * 0.65
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = 0.0
	player.reset_physics_interpolation()
	for tick in 32:
		await physics_frame
	check(player.is_on_floor() and absf(player.position.y - at.y) < 0.25, "Rogue fell through the surface")
	var start := player.position
	Input.action_press(direction)
	for tick in 19:
		await physics_frame
	Input.action_release(direction)
	check(player.is_on_floor() and player.position.distance_to(start) > 0.43 and
			player.position.y >= at.y - 0.3, "Rogue lost support when crossing the surface")
	for tick in 12:
		await physics_frame


func inspect_gate() -> Vector3:
	var p: Vector3 = road.get_node("Valley/frostgate/SummitGate").global_position
	for side in [-1, 1]:
		for x in [7, 10, 13]:
			var q: Vector3 = p + Vector3(side * x, 3, 0)
			check(not hit(q + Vector3.BACK * 4, q + Vector3.FORWARD * 4).is_empty(), "Gap beside Frostgate")
	check(hit(p + Vector3(0, 2, 5), p + Vector3(0, 2, -5)).is_empty(), "Gate blocks the road")
	return p


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Marten", "Rogue") == OK, "Could not create testing slot")
	road = Road.instantiate()
	road.world_seed = 681
	road.sanctuary = "highhaven"
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	await Visit.settled(road)
	if DisplayServer.get_name() != "headless":
		camera = Camera3D.new()
		camera.far = 550
		camera.fov = 49
		road.add_child(camera)
		camera.make_current()
		road.player.model.hide()
		RenderingServer.frame_pre_draw.connect(func():
			if is_instance_valid(road):
				road.get_node("HUD").hide()
				road.player.show_game_hud(false))
		await create_timer(0.65).timeout
	var town := road.get_node("Valley/highhaven")
	var stall: Node3D = town.get_node("Outfitter")
	for offset in [-1.4, -0.5, 0.6, 1.48]:
		var start := stall.global_position + Vector3(1.0, 5.0, offset)
		var below := start + Vector3.DOWN * 2.45
		for collision in [hit(start, below), hit(below, start)]:
			check(not collision.is_empty() and collision.collider.name.begins_with("Awning"),
					"An awning is passable at " + str(offset))
	var landing := hit(stall.global_position + Vector3(1.0, 5.0, 0.2), stall.global_position)
	if not landing.is_empty():
		await land_on(landing.position, "move_left")
	var house: Node3D = town.get_node("Cottage")
	var ridge := hit(house.global_position + Vector3.UP * 13, house.global_position)
	if not ridge.is_empty():
		# A Rogue can approach from an adjacent roof, below the ridge.
		var attic: Vector3 = ridge.position + Vector3(0.7, -1.6, 0)
		for side: int in [-1, 1]:
			var end := hit(attic + Vector3.BACK * (4.8 * side), attic + Vector3.BACK * (3.4 * side))
			check(not end.is_empty(), "Open end below the cottage roof")
	var slope := hit(house.global_position + Vector3(2, 13, 1), house.global_position + Vector3(2, 0, 1))
	check(not ridge.is_empty() and not slope.is_empty() and ridge.position.y > slope.position.y + 1.4
			and slope.normal.y > 0.71 and slope.normal.y < 0.85, "Roof collision missed the pitch")
	if not slope.is_empty():
		await land_on(slope.position, "move_forward")
	var fountain: Node3D = town.get_node("Fountain")
	await capture("fountain", fountain.global_position + Vector3(3.35, 3.08, 5.65),
			fountain.global_position + Vector3.UP * 1.37)
	var well: Node3D = town.get_node("VillageWell")
	var pool: MeshInstance3D = town.get_node("WellWater")
	check(pool.material_override.get_shader_parameter("well"), "Well lost its water material")
	await Visit.at(road, well.global_position + Vector3.BACK * 4.9)
	await capture("well", well.global_position + Vector3(0.73, 2.43, 3.08),
			well.global_position + Vector3.UP * 1.18)
	await Visit.section(road, 5)
	var pass_zone := road.get_node("Valley/frostgate")
	var p := inspect_gate()
	var first := await capture("frostgate", p + Vector3(2, 3.6, 23), p + Vector3.UP * 4.9)
	if camera:
		await check_banners(pass_zone, p, first)
	await Visit.at(road, p + Vector3.BACK * 2.0)
	for i in 7:
		var foot := p + Vector3(0.14 if i % 2 else -0.14, 0, 1.1 + i * 0.48)
		foot.y = road.plan.height(foot.x, foot.z)
		road._tracks.plant(foot, Vector3.UP, Vector3.FORWARD, &"stone", i%2)
	await check_tracks(p)
	for seed_value in [42, 91273]:
		await road.generate(seed_value)
		await Visit.section(road, 5)
		inspect_gate()
	if not failed:
		print("PASS: pitched roofs, awning upper and lower faces, well water, walls and clear gate passage")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
