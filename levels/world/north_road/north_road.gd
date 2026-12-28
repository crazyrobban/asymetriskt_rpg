extends "res://levels/world/exploration.gd"

const Route := preload("res://levels/world/north_road/route.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Landmarks := preload("res://levels/world/north_road/landmarks.gd")
const Wayfinder := preload("res://levels/world/north_road/wayfinder.gd")
const RouteMap := preload("res://levels/world/north_road/route_map.gd")
const Torch := preload("res://levels/world/north_road/torch.gd")

var plan: Route
var current_zone := -1
var _sails: Array[Node3D] = []
var directions := Wayfinder.new()
var route_map := RouteMap.new()
var torch := Torch.new()
var _torch_hint := Label.new()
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
	_ambient = $WorldEnvironment.environment.ambient_light_energy
	_sun = $Sun.light_energy
	_fog = $WorldEnvironment.environment.fog_density
	add_child(torch)
	_torch_hint.position = Vector2(24, 112)
	_torch_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_torch_hint.add_theme_font_size_override("font_size", 18)
	_torch_hint.add_theme_color_override("font_color", Color("f6e5c4"))
	_torch_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_torch_hint.add_theme_constant_override("outline_size", 4)
	$HUD.add_child(_torch_hint)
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
	# Optional playtest start. All zones still exist, including the road behind us.
	var start := 0
	var cave_start := false
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--zone="):
			start = clampi(argument.trim_prefix("--zone=").to_int() - 1, 0, Route.AREAS.size() - 1)
		elif argument == "--cave":
			cave_start = true
	if cave_start:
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
	current_zone = -1


func _process(delta: float) -> void:
	super(delta)
	var skeleton: Skeleton3D = player.model.human.skeleton
	var hand := skeleton.find_bone("LeftHand")
	torch.global_position = skeleton.to_global(skeleton.get_bone_global_pose(hand).origin)
	var p: Vector3 = player.global_position
	_torch_hint.text = "T: Put away torch" if torch.visible else "T: Equip torch"
	_torch_hint.visible = $HUD.visible and not route_map.visible and plan.cave.distance(p.x, p.z) < 12.0
	var darkness := 0.0
	if plan.cave.contains(p.x, p.z) and p.y < plan.height(p.x, p.z) - 1.0:
		darkness = smoothstep(4.0, 9.0, plan.cave.entrance.y - p.y)
	$WorldEnvironment.environment.ambient_light_energy = lerpf(_ambient, 0.003, darkness)
	$WorldEnvironment.environment.fog_density = lerpf(_fog, 0.0, darkness)
	$Sun.light_energy = lerpf(_sun, 0.0, darkness)
	for sail in _sails:
		sail.rotate_z(delta * 0.31)
	route_map.visible = $HUD.visible and Input.is_key_pressed(KEY_M)
	player.show_game_hud($HUD.visible and not route_map.visible)
	$HUD/Travel.visible = not route_map.visible
	if route_map.visible:
		directions.hide()
		route_map.locate(plan, player.position, player.orbit.rotation.y)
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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and $HUD.visible:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if key == KEY_T:
			torch.visible = not torch.visible
			get_viewport().set_input_as_handled()
			return
	super(event)
