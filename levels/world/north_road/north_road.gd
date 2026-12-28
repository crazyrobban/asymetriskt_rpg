extends "res://levels/world/exploration.gd"

const Inn := preload("res://levels/world/tavern/inn.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Landmarks := preload("res://levels/world/north_road/landmarks.gd")
const Wayfinder := preload("res://levels/world/north_road/wayfinder.gd")
const RouteMap := preload("res://levels/world/north_road/route_map.gd")

@export var visit_tavern := false
var tavern: Inn
var party_index := -1
var plan: Route
var current_zone := -1
var _sails: Array[Node3D] = []
var directions := Wayfinder.new()
var route_map := RouteMap.new()
var _ambient: float
var _sun: float
var _fog: float


func _ready() -> void:
	# A scene-local Sky nested in the inherited Environment leaks radiance
	# textures on Compatibility. Give each trip a single sky of its own.
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/world/north_road/daylight.gdshader")
	material.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	sky.sky_material = material
	$WorldEnvironment.environment.sky = sky
	super()
	$HUD/Travel.shared = party_seed > 0
	_ambient = $WorldEnvironment.environment.ambient_light_energy
	_sun = $Sun.light_energy
	_fog = $WorldEnvironment.environment.fog_density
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


func _fit_hud() -> void:
	var viewport := get_viewport().get_visible_rect().size
	if viewport.y <= 0 or viewport.x <= 0:
		return
	var ratio := minf(1, minf(viewport.y / 720.0, viewport.x / 1280.0))
	route_map.offset_left = 22 * ratio
	route_map.offset_right = route_map.offset_left + RouteMap.CENTER * 2
	route_map.scale = Vector2.ONE * ratio * 0.91
	directions.scale = Vector2.ONE * minf(1, viewport.x / 880.0)


func _daylight() -> void:
	var sky: ShaderMaterial = $WorldEnvironment.environment.sky.sky_material
	var day := plan.random_stream("clouds", 0)
	sky.set_shader_parameter("offset", Vector2(day.randf(), day.randf()))
	sky.set_shader_parameter("cover", day.randf_range(0.44, 0.56))
	var sunlight := plan.random_stream("sun", 0)
	var high := sunlight.randf()
	var azimuth := sunlight.randf_range(46, 91) * (-1 if sunlight.randf() > 0.5 else 1)
	$Sun.rotation_degrees = Vector3(-lerpf(23, 56, high), azimuth, 0)
	$Sun.light_color = Color("ffcd95").lerp(Color("fff1de"), high)


func _build(value: int) -> void:
	# The distant landscape is already hidden in the valley fog.
	$Player/Orbit/Shoulder/Camera3D.far = 640
	$RiverReflection/Camera3D.far = 640
	$Sun.light_cull_mask &= ~Inn.INSIDE
	plan = Route.new(value)
	_daylight()
	_sails.clear()
	# Terrain sampling can run independently. Commit meshes, nodes and physics
	# on the scene thread in map order, regardless of which worker finished first.
	var strips: Array[Landscape] = []
	var jobs: Array[int] = []
	for index in Route.ZONES.size():
		var strip := Landscape.new(plan, index)
		strips.append(strip)
		jobs.append(WorkerThreadPool.add_task(strip.sample, true, "North Road terrain"))
	for index in strips.size():
		var zone := Node3D.new()
		zone.name = Route.ZONES[index].id
		_land.add_child(zone)
		var landmarks := Landmarks.new()
		landmarks.build(zone, plan, index)
		_sails.append_array(landmarks.sails)
		WorkerThreadPool.wait_for_task_completion(jobs[index])
		strips[index].build(zone, $RiverReflection.get_texture())
		if index == Route.zone_at(plan.cave.entrance.z):
			plan.cave.build(zone)
		strips[index] = null
	tavern = _land.get_node("highhaven/AmberHart")
	# Optional playtest start. All zones still exist, including the road behind us.
	var start := 0
	var cave_start := false
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--zone="):
			start = clampi(argument.trim_prefix("--zone=").to_int() - 1, 0, Route.AREAS.size() - 1)
		elif argument == "--cave":
			cave_start = true
	if visit_tavern or party_seed or "--tavern" in OS.get_cmdline_user_args():
		spawn.origin = tavern.arrival(party_index)
		player.orbit.rotation.y = tavern.rotation.y
	elif cave_start:
		spawn.origin = plan.cave.entrance + Vector3.LEFT * 8.0
		player.orbit.rotation.y = -PI / 2.0
	elif start >= Route.ZONES.size():
		var trail := plan.byways[start - Route.ZONES.size()]
		var distance := trail.road.get_closest_offset(trail.fork) - Route.START
		var entry := trail.road.sample_baked(distance)
		var ahead := trail.road.sample_baked(distance + 3)
		spawn.origin = trail.point(entry)
		player.orbit.rotation.y = atan2(entry.x - ahead.x, entry.y - ahead.y)
	else:
		var z := -Route.START - start * Route.LENGTH
		spawn.origin = plan.route_point(z)
		player.orbit.rotation.y = atan2(spawn.origin.x - plan.road_x(z - 3), 3)
	spawn.origin += Vector3.UP * 0.12
	tavern.open_for_business(self)
	current_zone = -1


func _process(delta: float) -> void:
	super(delta)
	var p: Vector3 = player.global_position
	var darkness := 0.0
	if plan.cave.contains(p.x, p.z) and p.y < plan.height(p.x, p.z) - 1.0:
		darkness = smoothstep(4.0, 9.0, plan.cave.entrance.y - p.y)
	var indoors := tavern.shelter(p)
	$WorldEnvironment.environment.ambient_light_energy = lerpf(lerpf(_ambient, 0.115, indoors), 0.003, darkness)
	$WorldEnvironment.environment.fog_density = lerpf(_fog, 0.0, maxf(indoors, darkness))
	$Sun.light_energy = lerpf(_sun, 0.0, maxf(indoors, darkness))
	# Even a zero-energy light renders its four outdoor shadow maps.
	$Sun.visible = indoors < 1.0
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
	var p: Vector3 = player.position
	if plan and plan.cave.distance(p.x, p.z) < 5.0 and p.y > plan.cave.entrance.y - 16.0:
		return
	super(delta)
