extends "res://levels/world/exploration.gd"

signal assembled

const Crow := preload("res://levels/world/north_road/havens/crow.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const HighhavenLife := preload("res://levels/world/north_road/havens/highhaven_life.gd")
const Ashwick := preload("res://levels/world/north_road/havens/ashwick.gd")
const Dunmourn := preload("res://levels/world/north_road/havens/dunmourn.gd")
const StreetWear := preload("res://levels/world/north_road/havens/street_wear.gd")
const Inn := preload("res://levels/world/tavern/inn.gd")
const Arrival := preload("res://levels/world/north_road/arrival.gd")
const Journey := preload("res://interface/journey.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Stream := preload("res://levels/world/north_road/stream.gd")
const Budget := preload("res://levels/world/build_budget.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Landmarks := preload("res://levels/world/north_road/landmarks.gd")
const Wayfinder := preload("res://levels/world/north_road/wayfinder.gd")
const Encounters := preload("res://levels/world/north_road/encounters/encounters.gd")
const CacheService := preload("res://loot/cache_service.gd")
const RouteMap := preload("res://levels/world/north_road/route_map.gd")

@export var visit_tavern := false
var arriving := false
var journey: Journey
var _preview: Arrival
var stream: Stream
var sanctuary := ""
var barns: CacheService
var encounters: Encounters
var tavern: Inn
var inns: Dictionary[String, Inn] = {}
var party_index := -1
var plan: Route
var current_zone := -1
var _sails: Array[Node3D] = []
var directions: Wayfinder
var route_map: RouteMap
var quarters: Array[Quarter] = []
var street_time := 0.0
var _drift := 0.0
var _synced := false
var _crows: Array[Crow] = []
var _passage := PhysicsShapeQueryParameters3D.new()
var _enabled_interpolation := false
var _awaiting_ground := false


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
	_drain_audio_on_close()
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
	route_map.set_anchors_preset(Control.PRESET_CENTER)
	var half_height := route_map.size.y * 0.5
	route_map.offset_top = -half_height
	route_map.offset_bottom = half_height
	route_map.pivot_offset = Vector2(RouteMap.WIDTH * 0.5, half_height)
	get_node("/root/Preferences").applied.connect(_fit_hud)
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
		if is_queued_for_deletion():
			return
		# Forward+ also compiles new pipelines on first sight of a district.
		# Prepare them behind the same loading screen as Compatibility.
		if graphical:
			_preview = Arrival.new()
			add_child(_preview)
	if stream:
		stream.free()
		# Free the service while every seat and venue is still accessible.
		encounters.free()
		barns.free()
		tavern.service.free()
		for place in inns.values():
			place.free()
		inns.clear()
	await super(value)
	# ENet may cancel the level just before this frame's await resumes.
	# The lobby has already released its party and queued us for deletion.
	if arriving and not is_queued_for_deletion():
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
	if _enabled_interpolation:
		get_tree().set_physics_interpolation_enabled(false)


func _fit_hud() -> void:
	var viewport := get_viewport().get_visible_rect().size
	if viewport.y <= 0 or viewport.x <= 0:
		return
	var ratio := minf(1, minf(viewport.y / 720.0, viewport.x / 1280.0))
	route_map.offset_left = -RouteMap.WIDTH * 0.5
	route_map.offset_right = route_map.offset_left + RouteMap.CENTER * 2
	route_map.scale = Vector2.ONE * ratio * get_node("/root/Preferences").window_factor()
	directions.scale = Vector2.ONE * minf(1, viewport.x / 880.0) * get_node("/root/Preferences").window_factor()
	directions.position.y = 116.0 * directions.scale.y


func _build(value: int) -> void:
	# The distant landscape is already hidden in the valley fog.
	$Player/Orbit/Shoulder/Camera3D.far = Stream.SIGHT
	$Sun.light_cull_mask &= ~Inn.INSIDE
	plan = Route.new(value)
	_sails.clear()
	quarters.clear()
	street_time = 0.0
	_drift = 0.0
	_synced = false
	_crows.clear()
	for town: String in Inn.PLOTS:
		inns[town] = Inn.new(plan, town)
		add_child(inns[town])
	tavern = inns.highhaven
	route_map.trace(plan, inns)
	_start_position()
	stream = Stream.new()
	stream.name = "Streaming"
	stream.unloaded.connect(route_map.survey.retire)
	add_child(stream)
	inventory.drop_visible = stream.contains
	await stream.open(spawn.origin, _preview, journey)
	if is_queued_for_deletion():
		return
	tavern.open_for_business(self)
	# All players see the same chest location. The contents and lid are local.
	var chest := plan.route_point(-Route.START - 1.4) + Vector3.LEFT * 1.96
	var yaw := 0.65
	if _start_at_inn():
		chest = tavern.to_global(Vector3(-2.6, 0, 10.1))
		yaw += tavern.rotation.y
	elif not sanctuary.is_empty() and sanctuary != Route.Biomes.TRAILHEAD:
		chest = plan.sanctuary_approach(sanctuary, 0) + Vector3.LEFT * 1.5
	else:
		chest.y = plan.height(chest.x, chest.z)
	inventory.place_debug_chest(stream, chest, yaw)
	barns = CacheService.new()
	add_child(barns)
	encounters = Encounters.new()
	add_child(encounters)
	for place in inns.values():
		place.service = tavern.service
		if place.room and place != tavern and place.to_local(spawn.origin).length_squared() < 47.0 * 47.0:
			place._populate()
	_weather_at(0.0, spawn.origin.z, inn_at(spawn.origin).shelter(spawn.origin))
	_update_area(spawn.origin, true)


# The host can validate interactions even when its own terrain strip is unloaded.
func inn_at(point: Vector3) -> Inn:
	var nearest := tavern
	for place in inns.values():
		if absf(point.z - place.position.z) < absf(point.z - nearest.position.z):
			nearest = place
	return nearest


func build_section(strip: Landscape, budget: Budget) -> Node3D:
	var index := strip.zone
	var zone := Node3D.new()
	zone.name = Route.ZONES[index].id
	_land.add_child(zone)
	var landmarks := Landmarks.new()
	await landmarks.build(zone, plan, index, tavern, budget)
	var districts: Array[Quarter] = []
	if Route.ZONES[index].type == "Sanctuary":
		districts = await populate(zone, plan, index, budget)
		if zone.name != &"highhaven":
			inns[String(zone.name)].furnish(zone)
	await budget.pause()
	await strip.build(zone, $RiverReflection, _plants, _grass, budget)
	await budget.pause()
	route_map.survey.install(strip, zone)
	if index == Route.zone_at(plan.cave.entrance.z):
		await budget.pause()
		plan.cave.build(zone)
	_sails.append_array(landmarks.sails)
	quarters.append_array(districts)
	for bird in get_tree().get_nodes_in_group("sanctuary_crows"):
		if zone.is_ancestor_of(bird):
			_crows.append(bird)
	return zone


func leave_section(zone: Node3D) -> void:
	for district in quarters.duplicate():
		if zone.is_ancestor_of(district):
			quarters.erase(district)
	for bird in _crows.duplicate():
		if zone.is_ancestor_of(bird):
			_crows.erase(bird)
	for sail in _sails.duplicate():
		if zone.is_ancestor_of(sail):
			_sails.erase(sail)


func _start_position() -> void:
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
		if sanctuary == Route.Biomes.TRAILHEAD:
			var z := -Route.START
			player.orbit.rotation.y = atan2(plan.road_x(z) - plan.road_x(z - 3), 3)
	elif cave_start:
		spawn.origin = plan.cave.entrance + Vector3.LEFT * 8.0
		# The approach slopes away from the cave mouth on some seeds.
		spawn.origin.y = plan.height(spawn.origin.x, spawn.origin.z)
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


func arrival(index: int) -> Vector3:
	if sanctuary.is_empty():
		return tavern.arrival(index)
	if sanctuary == Route.Biomes.TRAILHEAD:
		var point := plan.route_point(-Route.START)
		point.x += (index - 1.5) * 1.22
		point.y = plan.height(point.x, point.z)
		return point
	return plan.sanctuary_approach(sanctuary, index)


static func populate(zone: Node3D, route: Route, index: int, budget := Budget.new()) -> Array[Quarter]:
	var districts: Array[Quarter] = []
	for site in route.sites:
		if Route.zone_at(site.point.y) != index:
			continue
		await budget.pause()
		districts.append(await district(zone, route, site, budget))
	return districts


static func district(zone: Node3D, route: Route, site: Dictionary, budget := Budget.new()) -> Quarter:
	var quarter := Quarter.new(route, site)
	zone.add_child(quarter)
	if quarter.hardship == 0:
		HighhavenLife.populate(quarter, site)
	elif quarter.hardship == 1:
		Ashwick.populate(quarter)
	else:
		await Dunmourn.populate(quarter, budget)
	if quarter.hardship > 0:
		await budget.pause()
		StreetWear.scatter(quarter)
	return quarter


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
	stream.follow(p)
	var adjustment := clampf(_drift, -delta * 0.12, delta * 0.12)
	_drift -= adjustment
	street_time += delta + adjustment
	var indoors := inn_at(p).shelter(p)
	var guests := PackedVector3Array()
	if party_seed:
		for guest: Node3D in get_tree().get_nodes_in_group("tavern_guests"):
			guests.append(guest.global_position)
	for quarter in quarters:
		quarter.update(street_time, delta, p, indoors, guests)
	for bird in _crows:
		bird.advance(street_time, delta, p, guests)
	var darkness := 0.0
	var underground := plan.cave.contains(p.x, p.z) and p.y < plan.height(p.x, p.z) - 1.0
	if underground:
		darkness = smoothstep(4.0, 9.0, plan.cave.entrance.y - p.y)
	_weather_at(street_time, p.z, indoors, darkness, underground)
	for sail in _sails:
		sail.rotate_z(delta * 0.31)
	if tavern.service.ordering or barns.active:
		$HUD.hide()
	route_map.survey.visit(player.position)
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
	_update_area(player.position)


func _update_area(point: Vector3, refresh := false) -> void:
	var index := Route.area_at(point.x, point.z)
	if refresh or index != current_zone:
		current_zone = index
		$HUD/Travel.area(index, Route.AREAS[index], world_seed)


func _physics_process(delta: float) -> void:
	# A fall can reset the player to a start that is no longer resident.
	# Hold gravity there until the replacement collision shapes are live.
	# Walking, sprinting and short spells stay on preloaded ground.
	if not stream.contains(player.position):
		if player.is_physics_processing():
			_awaiting_ground = true
			player.set_physics_process(false)
			player.velocity = Vector3.ZERO
		return
	if _awaiting_ground:
		_awaiting_ground = false
		player.set_physics_process(true)
		player.reset_physics_interpolation()
	var space := get_world_3d().direct_space_state
	for quarter in quarters:
		quarter.survey(space, _passage)
	var p: Vector3 = player.position
	if plan and plan.cave.distance(p.x, p.z) < 5.0 and p.y > plan.cave.entrance.y - 16.0:
		return
	super(delta)
