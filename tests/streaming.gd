extends SceneTree
## Exercise the same worker, scene and physics paths as the North Road.
## No forced cache flushes or alternate build path for accelerated runs.

const Visit := preload("res://tests/road_visit.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Road := preload("res://levels/world/north_road/north_road.gd")
const Slots := preload("res://characters/slots.gd")
const MIB := 1024 * 1024
const HEADROOM := 96 * MIB
const MAX_NODES := 9000

var saves := DirAccess.create_temp("streaming")
var road: Road
var failed := false
var events := PackedStringArray()
var high_nodes := 0
var high_bytes := 0
var baseline := 0
var shade_ids := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(message)


func observe() -> void:
	if not is_instance_valid(road) or road.arriving:
		return
	var count := road.get_node("Valley").get_child_count()
	check(count <= 3 and road.stream.resident.size() <= 3, "More than three sections in the tree")
	check(not road.has_node("Arrival"), "Opened a loading screen while travelling")
	high_nodes = maxi(high_nodes, get_node_count())
	high_bytes = maxi(high_bytes, OS.get_static_memory_usage())


func verify(center: int) -> void:
	var land := road.get_node("Valley")
	var keys := road.stream.resident.keys()
	keys.sort()
	var wanted := range(maxi(0, center - 1), mini(Route.ZONES.size(), center + 2))
	check(keys == wanted and land.get_child_count() == wanted.size(), "Wrong live sections %s" % [keys])
	check(road.stream.settled() and road.stream.center == center, "Window did not finish")
	var busy_maps: Array[ImageTexture] = []
	var rivers := 0
	var districts := 0
	for i in wanted:
		var section: Node3D = road.stream.resident[i]
		check(section.name == Route.ZONES[i].id and section.get_parent() == land, "Duplicate or renamed section")
		check(section.has_node("Terrain/Hills") and section.has_node("Trunks"), "Incomplete landscape")
		var shade: ImageTexture = section.get_node("Terrain").material_override.get_shader_parameter("shade_map")
		check(shade and not busy_maps.has(shade) and not road._plants.available.has(shade),
				"Ground contact texture still in use")
		busy_maps.append(shade)
		shade_ids[shade.get_instance_id()] = true
		if section.has_node("River"):
			rivers += 1
		if Route.ZONES[i].type == "Sanctuary":
			districts += 5
	check(shade_ids.size() <= 3 and busy_maps.size() + road._plants.available.size() <= 3,
			"Allocated more than three ground contact textures")
	var mirror := road.get_node("RiverReflection")
	check(mirror.bounds.size() == rivers and (mirror._surface != null) == (rivers > 0), "Stale river")
	check(road.quarters.size() == districts, "Stale district")
	check(road._crows.size() == get_nodes_in_group("sanctuary_crows").size(), "Stale perch")
	check(road._sails.size() == int(3 in wanted), "Stale windmill")
	check((road.tavern.room != null) == (3 in wanted), "Incorrect taproom residency")
	check(get_nodes_in_group("vendor_sites").size() == 2 * int(3 in wanted), "Stale vendor")
	check(get_nodes_in_group("encounter_sites").size() == 2 * int(2 in wanted), "Stale encounter")


func place(z: float) -> void:
	road.player.position = road.plan.route_point(z) + Vector3.UP * 0.1
	road.player.velocity = Vector3.ZERO
	road.player.reset_physics_interpolation()
	await process_frame
	await process_frame


func sight_lines() -> void:
	var camera := root.get_camera_3d()
	var size := root.get_visible_rect().size
	var yaw: float = road.player.orbit.rotation.y
	var pitch: float = road.player.shoulder.rotation.x
	for angle in [0, -42, 42, -139, 139, 180]:
		road.player.orbit.rotation_degrees.y = angle
		road.player.shoulder.rotation.x = 0.0 if angle == 0 else -0.22
		for i in 5:
			await physics_frame
		if angle == 0:
			check(camera.far == Road.Stream.SIGHT, "Shortened a direct view down the road")
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			var p := camera.project_position(size * corner, camera.far)
			var reach := absf(camera.get_camera_transform().origin.z - p.z)
			check(reach <= Road.Stream.HORIZON + 0.05, "Could see unfinished terrain when turning")
	road.player.orbit.rotation.y = yaw
	road.player.shoulder.rotation.x = pitch


func reverse_at_pass() -> void:
	road.stream.loaded.connect(func(i): events.append("in%d" % i))
	road.stream.unloaded.connect(func(i): events.append("out%d" % i))
	# Start the worker before crossing, while only two sections are live.
	await place(-Route.LENGTH + 80)
	verify(0)
	check(road.stream.sampling_index() == 2, "Did not sample Reedford on approach")
	if failed:
		return
	var preview: WeakRef = weakref(road.stream._jobs[2].data)
	for i in 12:
		await place(-Route.LENGTH + (-8 if i % 2 else 8))
		check(road.current_zone == i % 2, "HUD followed the cache rather than the gate")
	check(events.is_empty(), "Oscillating at the sign rebuilt scenery")
	check(road.stream._jobs.has(2) and road.stream._jobs[2].data == preview.get_ref(),
			"Restarted sampling while backing through a gate")
	# Enter, retreat beyond the approach and immediately return. This
	# discards the first worker even if it completes during the reversal.
	for offset in [-42, 152, -42]:
		await place(-Route.LENGTH + offset)
	await Visit.settled(road)
	verify(1)
	check(not preview.get_ref(), "Retained samples after abandoning the approach")
	check(events == PackedStringArray(["in2"]), "Installed an abandoned job or loaded twice")
	var terrain := road.get_node("Valley/reedford/Terrain/Hills") as StaticBody3D
	var map: HeightMapShape3D = terrain.get_child(0).shape
	var last := map.map_data.size() - 1
	var corner := road.plan.height(Route.WIDTH / 2.0, -2.0 * Route.LENGTH)
	check(is_equal_approx(map.map_data[last] * 2.0, corner), "Installed cancelled terrain data")


func wait_at_gate() -> void:
	# A traveller can wait at a sign with the next height field ready.
	# Highhaven must not create actors, a river or a fourth strip yet.
	await place(-2 * Route.LENGTH + 74)
	var deadline := Time.get_ticks_msec() + 20000
	while not road.stream.sampled(3) and Time.get_ticks_msec() < deadline:
		await process_frame
	verify(1)
	check(road.stream.sampled(3) and not road.has_node("Valley/highhaven"),
			"Could not keep a prepared section outside the live scene")
	await place(-2 * Route.LENGTH + 150)
	for i in 4:
		await process_frame
	verify(1)
	check(road.stream._jobs.is_empty(), "Retained unneeded samples after walking away")


func revisit() -> void:
	var bag = road.inventory.gear
	var prefs := root.get_node("Preferences")
	var grass: bool = prefs.values.grass
	prefs.values.grass = false
	prefs.applied.emit()
	var field := road.get_node("Valley/goldfields")
	var home: WeakRef = weakref(field)
	var trunks := Visit.trunks(field)
	var terrain: HeightMapShape3D = field.get_node("Terrain/Hills").get_child(0).shape
	var heights := terrain.map_data
	terrain = null
	var old_bundle: WeakRef = weakref(road.get_node("Drops/Hat"))
	var dropped: Vector3 = bag.ground.Hat
	var inn := road.tavern
	var tab := inn.service.tab
	await Visit.at(road, road.plan.sanctuary_approach("highhaven"))
	verify(3)
	check(not home.get_ref() and not old_bundle.get_ref(), "Distant section or drop retained")
	check(not road.get_node("Valley/thornwood/Verge").visible, "New grass ignored current settings")
	prefs.values.grass = grass
	prefs.applied.emit()
	var market: WeakRef = weakref(road.get_node("Valley/highhaven"))
	var room: WeakRef = weakref(inn.room)
	var mirror := road.get_node("RiverReflection")
	var river: WeakRef = weakref(road.get_node("Valley/reedford/River"))
	var material: ShaderMaterial = mirror._surface
	await Visit.section(road, 4)
	verify(4)
	check(not river.get_ref() and material == mirror._surface, "Unloading one bank broke the other")
	var ford := road.plan.crossings[1]
	mirror.splash(Vector3(ford.x + 5.0, 1.35, ford.y))
	check(mirror._remaining > 0.0, "Surviving river lost its wake")
	await Visit.section(road, 6)
	verify(6)
	check(not market.get_ref() and not room.get_ref(), "Highhaven was retained")
	check(road.tavern.service.tab == tab and inn == road.tavern, "Replaced the inn controller")
	check(mirror._remaining == 0.0, "Retained ripples without a river")
	# Reset to an unloaded trailhead, with no second loading card or fall loop.
	road.player.position.y = -10.0
	await physics_frame
	await physics_frame
	await Visit.settled(road)
	for i in 16:
		await physics_frame
	verify(0)
	field = road.get_node("Valley/goldfields")
	terrain = field.get_node("Terrain/Hills").get_child(0).shape
	check(terrain.map_data == heights and Visit.trunks(field) == trunks,
			"The same seed did not restore the terrain and tree placements")
	check(road.player.is_on_floor() and road.player.position.distance_to(road.spawn.origin) < 0.16,
			"Respawn fell through the returning section")
	check(road.get_node("Drops/Hat").position == dropped and bag.pickup("Hat", road.player.position),
			"Lost dropped gear or could not pick it up")
	road.inventory.refresh_drops()
	await Visit.section(road, 3)
	verify(3)
	check(inn.room and inn.service.tab == tab and mirror._sprays.size() == 2, "Incorrect state on revisit")
	await Visit.section(road, 0)
	verify(0)
	check(not road.has_node("Drops/Hat") and bag.cells.has("Hat"), "Collected item respawned")


func reroll() -> void:
	# Leave once during worker sampling and once during scene assembly.
	for assembly in [false, true]:
		var past: WeakRef = weakref(road.stream)
		var land: WeakRef = weakref(road.get_node("Valley"))
		await place(-Route.LENGTH - 42)
		var deadline := Time.get_ticks_msec() + 20000
		if assembly:
			while not road.has_node("Valley/reedford") and Time.get_ticks_msec() < deadline:
				await process_frame
			check(road.stream._busy, "Did not interrupt a live installation")
		else:
			check(not road.stream._jobs.is_empty(), "Did not interrupt sampling")
		await road.generate(42 if assembly else 91273)
		for frame in 20:
			await process_frame
		check(not past.get_ref() and not land.get_ref(), "A reroll retained an earlier road")
		check(not road.has_node("Valley/reedford"), "Old job published after a reroll")
		verify(0)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Walker", "Rogue") == OK and Slots.select(0), "Cannot create traveller")
	road = preload("res://levels/world/north_road/north_road.tscn").instantiate()
	road.world_seed = 681
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	for i in 22:
		await physics_frame
	verify(0)
	baseline = OS.get_static_memory_usage()
	process_frame.connect(observe)
	var gear = road.inventory.gear
	check(gear.drop("Hat", road.player.position, 0.0), "Could not drop test gear")
	road.inventory.refresh_drops()
	await sight_lines()
	await reverse_at_pass()
	await wait_at_gate()
	await revisit()
	process_frame.disconnect(observe)
	var extra := high_bytes - baseline
	print("Peak %d nodes, %.1f MiB allocated, %.1f MiB above the trailhead" % [
			high_nodes, high_bytes / float(MIB), extra / float(MIB)])
	check(high_nodes <= MAX_NODES and extra <= HEADROOM, "Exceeded the North Road residency budget")
	await reroll()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: resident window, reversal, memory, drops, rivers, town, respawn and interrupted builds")
	quit(1 if failed else 0)
