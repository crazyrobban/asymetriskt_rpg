extends "res://levels/world/exploration.gd"

signal assembled

const Crow := preload("res://levels/world/north_road/havens/crow.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const HighhavenLife := preload("res://levels/world/north_road/havens/highhaven_life.gd")
const Ashwick := preload("res://levels/world/north_road/havens/ashwick.gd")
const Dunmourn := preload("res://levels/world/north_road/havens/dunmourn.gd")
const StreetWear := preload("res://levels/world/north_road/havens/street_wear.gd")
const Day := preload("res://levels/world/north_road/havens/day.gd")
const Inn := preload("res://levels/world/tavern/inn.gd")
const Arrival := preload("res://levels/world/north_road/arrival.gd")
const Journey := preload("res://interface/journey.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Landmarks := preload("res://levels/world/north_road/landmarks.gd")
const Wayfinder := preload("res://levels/world/north_road/wayfinder.gd")
const RouteMap := preload("res://levels/world/north_road/route_map.gd")

@export var visit_tavern := false
var arriving := false
var journey: Journey
var _preview: Arrival
var _jobs: Array[int] = []
var _sampling: Landscape.Sampling
var sanctuary := ""
var tavern: Inn
var party_index := -1
var plan: Route
var current_zone := -1
var _sails: Array[Node3D] = []
var directions: Wayfinder
var route_map: RouteMap
var day: Day
var quarters: Array[Quarter] = []
var street_time := 0.0
var _drift := 0.0
var _synced := false
var _crows: Array[Crow] = []
var _passage := PhysicsShapeQueryParameters3D.new()
var _enabled_interpolation := false


func _enter_tree() -> void:
	# Configure interpolation before instantiating the static landscape.
	# The road and its residents animate every rendered frame. Interpolate
	# only physics-driven actors and the shoulder camera between 60 Hz ticks.
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	$Player.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	$RiverReflection/Camera3D.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	if not get_tree().is_physics_interpolation_enabled():
		get_tree().set_physics_interpolation_enabled(true)
		_enabled_interpolation = true


func _ready() -> void:
	# A scene-local Sky nested in the inherited Environment leaks radiance
	# textures on Compatibility. Give each trip a single sky of its own.
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/world/north_road/daylight.gdshader")
	material.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	sky.sky_material = material
	$WorldEnvironment.environment.sky = sky
	day = Day.new($WorldEnvironment.environment, $Sun)
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.86
	_passage.shape = capsule
	_passage.collision_mask = 1
	_passage.exclude = [player.get_rid()]
	$HUD/Travel.shared = party_seed > 0
	directions = Wayfinder.new()
	route_map = RouteMap.new()
	directions.name = "Directions"
	directions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(directions)
	directions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	directions.position.y = 116
	$HUD.add_child(route_map)
	route_map.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	var half_height := route_map.size.y * 0.5
	route_map.offset_top = -half_height
	route_map.offset_bottom = half_height
	route_map.pivot_offset = Vector2(0, half_height)
	get_viewport().size_changed.connect(_fit_hud)
	_fit_hud()
	await super()


func generate(value: int) -> void:
	if arriving:
		return
	var graphical := DisplayServer.get_name() != "headless" and RenderingServer.is_render_loop_enabled()
	if not journey and graphical:
		journey = Journey.new()
		add_child(journey)
		var town := sanctuary
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--sanctuary=") and arg.get_slice("=", 1) in Route.Biomes.STOPS:
				town = arg.get_slice("=", 1)
		journey.destination("North Road" if town.is_empty() else town, _start_at_inn())
	if journey:
		arriving = true
		journey.hold(self)
		journey.advance(12)
		await journey.next_frame()
		# Forward+ also compiles new pipelines on first sight of a district.
		# Prepare them behind the same loading screen as Compatibility.
		if graphical:
			_preview = Arrival.new()
			add_child(_preview)
	await super(value)
	if arriving:
		journey.advance(62)
		assembled.emit()
		if _preview:
			await _preview.prepare(self)
			_preview.queue_free()
			_preview = null
		journey.show_world()
		journey.advance(98)
		await journey.next_frame()
		arriving = false
		journey.advance(100)
		if not party_seed:
			journey.release(true)
		journey = null


func _start_at_inn() -> bool:
	return sanctuary.is_empty() and (visit_tavern or party_seed > 0 or "--tavern" in OS.get_cmdline_user_args())


func _exit_tree() -> void:
	# A player can leave while the sampling jobs still own the route.
	if _sampling:
		_sampling.cancel()
	for job in _jobs:
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()
	if _enabled_interpolation:
		get_tree().set_physics_interpolation_enabled(false)


func _fit_hud() -> void:
	var viewport := get_viewport().get_visible_rect().size
	if viewport.y <= 0 or viewport.x <= 0:
		return
	var ratio := minf(1, minf(viewport.y / 720.0, viewport.x / 1280.0))
	route_map.offset_left = 22 * ratio
	route_map.offset_right = route_map.offset_left + RouteMap.CENTER * 2
	route_map.scale = Vector2.ONE * ratio * 0.91
	directions.scale = Vector2.ONE * minf(1, viewport.x / 880.0)


func _build(value: int) -> void:
	# The distant landscape is already hidden in the valley fog.
	$Player/Orbit/Shoulder/Camera3D.far = 640
	$RiverReflection/Camera3D.far = 640
	$Sun.light_cull_mask &= ~Inn.INSIDE
	plan = Route.new(value)
	day.sunrise(plan)
	_sails.clear()
	quarters.clear()
	street_time = 0.0
	_drift = 0.0
	_synced = false
	# Terrain sampling can run independently. Commit meshes, nodes and physics
	# on the scene thread in map order, regardless of which worker finished first.
	var strips: Array[Landscape] = []
	_sampling = Landscape.Sampling.new() if arriving else null
	for index in Route.ZONES.size():
		var strip := Landscape.new(plan, index)
		strip.sampling = _sampling
		strips.append(strip)
		_jobs.append(WorkerThreadPool.add_task(strip.sample, true, "North Road terrain"))
	if _preview:
		await _preview.light_player(self)
	var plant_meshes := {}
	for index in strips.size():
		var zone := Node3D.new()
		zone.name = Route.ZONES[index].id
		_land.add_child(zone)
		var landmarks := Landmarks.new()
		landmarks.build(zone, plan, index)
		_sails.append_array(landmarks.sails)
		if Route.ZONES[index].type == "Sanctuary":
			quarters.append_array(populate(zone, plan, index))
		if arriving:
			while not WorkerThreadPool.is_task_completed(_jobs.front()):
				journey.advance(18 + int(20 * _sampling.fraction()))
				await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(_jobs.pop_front())
		strips[index].build(zone, $RiverReflection.get_texture(), plant_meshes)
		if index == Route.zone_at(plan.cave.entrance.z):
			plan.cave.build(zone)
		strips[index] = null
		if arriving:
			journey.advance(38 + 22 * (index + 1) / strips.size())
			await get_tree().process_frame
	_sampling = null
	_crows.clear()
	for bird in get_tree().get_nodes_in_group("sanctuary_crows"):
		if _land.is_ancestor_of(bird):
			_crows.append(bird)
	tavern = _land.get_node("highhaven/AmberHart")
	# Optional playtest start. All zones still exist, including the road behind us.
	var start := 0
	var cave_start := false
	var approach := Vector3.INF
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--zone="):
			start = clampi(argument.trim_prefix("--zone=").to_int() - 1, 0, Route.AREAS.size() - 1)
		elif argument.begins_with("--sanctuary="):
			approach = plan.sanctuary_approach(argument.trim_prefix("--sanctuary=").to_lower())
			if not approach.is_finite():
				push_warning("Choose highhaven, ashwick or dunmourn for --sanctuary.")
		elif argument == "--cave":
			cave_start = true
	if _start_at_inn() or not sanctuary.is_empty():
		spawn.origin = arrival(party_index)
		player.orbit.rotation.y = tavern.rotation.y if sanctuary.is_empty() else 0.0
	elif cave_start:
		spawn.origin = plan.cave.entrance + Vector3.LEFT * 8.0
		player.orbit.rotation.y = -PI / 2.0
	elif approach.is_finite():
		spawn.origin = approach
		player.orbit.rotation.y = 0.0
	elif Route.zone_for_area(start) < 0:
		var trail := plan.byways[start - Route.BYWAY_START]
		var distance := trail.road.get_closest_offset(trail.fork) - Route.START
		var entry := trail.road.sample_baked(distance)
		var ahead := trail.road.sample_baked(distance + 3)
		spawn.origin = trail.point(entry)
		player.orbit.rotation.y = atan2(entry.x - ahead.x, entry.y - ahead.y)
	else:
		var z := -Route.START - Route.zone_for_area(start) * Route.LENGTH
		spawn.origin = plan.route_point(z)
		player.orbit.rotation.y = atan2(spawn.origin.x - plan.road_x(z - 3), 3)
	spawn.origin += Vector3.UP * 0.12
	tavern.open_for_business(self)
	day.illuminate(spawn.origin.z, 0.0, 0.0)
	current_zone = -1


func arrival(index: int) -> Vector3:
	if sanctuary.is_empty():
		return tavern.arrival(index)
	return plan.sanctuary_approach(sanctuary, index)


static func populate(zone: Node3D, route: Route, index: int) -> Array[Quarter]:
	var districts: Array[Quarter] = []
	for site in route.sites:
		if Route.zone_at(site.point.y) != index:
			continue
		var quarter := Quarter.new(route, site)
		zone.add_child(quarter)
		if quarter.hardship == 0:
			HighhavenLife.populate(quarter, site)
		elif quarter.hardship == 1:
			Ashwick.populate(quarter)
		else:
			Dunmourn.populate(quarter)
		if quarter.hardship > 0:
			StreetWear.scatter(quarter)
		districts.append(quarter)
	return districts


func set_street_time(seconds: float, snap := false) -> void:
	if snap or not _synced or absf(seconds - street_time) > 0.85:
		_synced = true
		street_time = seconds
		_drift = 0.0
	else:
		_drift = seconds - street_time


func _process(delta: float) -> void:
	super(delta)
	var p: Vector3 = player.global_position
	var adjustment := clampf(_drift, -delta * 0.12, delta * 0.12)
	_drift -= adjustment
	street_time += delta + adjustment
	var indoors := tavern.shelter(p)
	var guests := PackedVector3Array()
	if party_seed:
		for guest: Node3D in get_tree().get_nodes_in_group("tavern_guests"):
			guests.append(guest.global_position)
	for quarter in quarters:
		quarter.update(street_time, delta, p, indoors, guests)
	for bird in _crows:
		bird.advance(street_time, delta, p, guests)
	var darkness := 0.0
	if plan.cave.contains(p.x, p.z) and p.y < plan.height(p.x, p.z) - 1.0:
		darkness = smoothstep(4.0, 9.0, plan.cave.entrance.y - p.y)
	day.illuminate(p.z, indoors, darkness)
	for sail in _sails:
		sail.rotate_z(delta * 0.31)
	if tavern.service.ordering:
		$HUD.hide()
	route_map.visible = $HUD.visible and Input.is_key_pressed(KEY_M)
	player.show_game_hud($HUD.visible and not route_map.visible)
	$HUD/Travel.visible = not route_map.visible and indoors < 0.86
	if route_map.visible:
		directions.hide()
		route_map.locate(plan, player.position, player.orbit.rotation.y)
	elif not $HUD/Travel.visible:
		directions.hide()
	else:
		directions.update_bearings(plan, player.position, player.orbit.rotation.y)
	var index := Route.area_at(player.position.x, player.position.z)
	if index != current_zone:
		current_zone = index
		$HUD/Travel.area(index, Route.AREAS[index], world_seed)


func _physics_process(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for quarter in quarters:
		quarter.survey(space, _passage)
	var p: Vector3 = player.position
	if plan and plan.cave.distance(p.x, p.z) < 5.0 and p.y > plan.cave.entrance.y - 16.0:
		return
	super(delta)
