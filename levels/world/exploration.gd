extends "res://levels/test_level.gd"

const Day := preload("res://levels/world/north_road/havens/day.gd")
const Forecast := preload("res://levels/world/weather/forecast.gd")
const Shower := preload("res://levels/world/weather/shower.gd")
const Layout := preload("res://levels/world/valley_layout.gd")

@export var world_seed := 0
var party_seed := 0
var day: Day
var weather := Forecast.new()
var shower: Shower
@onready var river_senses := preload("res://levels/world/river_senses.gd").new()
var _forecast_preview := ""
var _land: Node3D
var _grass := preload("res://levels/world/grass.gd").material()
var _trail := Vector3.ZERO
var _respawn := 0.0
var _plants := preload("res://levels/world/vegetation.gd").Library.new()
@onready var wildfire := preload("res://levels/world/fire/wildfire.gd").new()
var _canopy_time := 0.0
var _canopy_origin := Vector3.INF
var _resident_tick := 0.0
var _residents_dry := true
var _covered: Dictionary[int, bool] = {}
var _airborne: MeshInstance3D
@onready var _tracks := preload("res://levels/world/tracks.gd").new()


func _ready() -> void:
	super()
	add_child(_tracks)
	add_child(river_senses)
	add_child(wildfire)
	_plants.wildfire = wildfire
	player.footsteps.planted.connect(_tracks.plant)
	player.footsteps.splashed.connect($RiverReflection.splash)
	_airborne = preload("res://levels/world/wind.gd").airborne($Player/Orbit/Shoulder/Camera3D)
	get_node("/root/Preferences").applied.connect(_detail_setting)
	_detail_setting()
	# A scene-local Sky nested in the inherited Environment leaks radiance
	# textures on Compatibility. Give each trip a single sky of its own.
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/world/daylight.gdshader")
	material.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	sky.sky_material = material
	$WorldEnvironment.environment.sky = sky
	day = Day.new($WorldEnvironment.environment, $Sun)
	shower = Shower.new($Player/Orbit/Shoulder/Camera3D, player)
	for argument in OS.get_cmdline_user_args():
		if not party_seed and argument.begins_with("--weather="):
			_forecast_preview = argument.trim_prefix("--weather=")
		if argument.begins_with("--seed="):
			world_seed = argument.trim_prefix("--seed=").to_int()
	if party_seed:
		world_seed = party_seed
	await generate(world_seed if world_seed != 0 else randi_range(1, 999999))


func _detail_setting() -> void:
	_airborne.visible = get_node("/root/Preferences").values.grass and not weather.exposed()


func _daylight(value: int) -> void:
	# Two independent streams let the same sky replay on both routes without
	# consuming a single random value used for terrain, villages or encounters.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([value, "sun", 0])
	var high := rng.randf()
	var azimuth := rng.randf_range(46, 91) * (-1 if rng.randf() > 0.5 else 1)
	var sun := $Sun as DirectionalLight3D
	sun.rotation_degrees = Vector3(-lerpf(23, 56, high), azimuth, 0)
	sun.light_color = Color("ffc483").lerp(Color("fff1dc"), high)
	sun.light_energy = lerpf(0.615, 0.573, high)
	var world := $WorldEnvironment.environment as Environment
	world.ambient_light_color = Color("b4c6df").lerp(Color("a6c4df"), high)
	world.fog_light_color = Color("a6b0c1").lerp(Color("95b5ce"), high)
	var sky := world.sky.sky_material as ShaderMaterial
	rng.seed = hash([value, "clouds", 0])
	sky.set_shader_parameter("offset", Vector2(rng.randf(), rng.randf()))
	sky.set_shader_parameter("cover", rng.randf_range(0.455, 0.555))
	sky.set_shader_parameter("afternoon", 1.0 - high)
	var mist := world.fog_light_color
	sky.set_shader_parameter("haze", Vector3(mist.r, mist.g, mist.b))


func generate(value: int) -> void:
	player.cancel_spell()
	player.reset_traversal()
	if _land:
		_land.free()
		inventory.reset_travel_drops()
	if _respawn > 0.0:
		player.health = player.MAX_HEALTH
		_respawn = 0.0
	wildfire.clear()
	_land = Node3D.new()
	_land.name = "Valley"
	add_child(_land)
	world_seed = value
	_tracks.clear()
	_plants.trails.clear()
	$RiverReflection.reset_rivers()
	_daylight(value)
	day.sunrise()
	shower.cover.reset()
	weather.start(value, _forecast_preview)
	await _build(value)
	player.transform = spawn
	_trail = player.global_position
	_brush_grass(0.0)
	player.velocity = Vector3.ZERO
	player.shoulder.rotation.x = -0.125
	player.model.rotation.y = player.orbit.rotation.y
	player.reset_physics_interpolation()
	inventory.gear.place_drop = _drop_point
	_detail_setting()


func _weather_at(seconds: float, z: float, indoors := 0.0, darkness := 0.0, underground := false) -> void:
	var falling := weather.exposed()
	var under_roof: bool = _covered.get(player.get_instance_id(), false)
	weather.sample(seconds, indoors >= 0.5 or underground or under_roof)
	day.illuminate(z, indoors, darkness, weather.clouds, weather.rain)
	shower.apply(weather, indoors >= 0.5 or underground)
	var surface: ShaderMaterial = $RiverReflection._surface
	if surface and surface.get_shader_parameter("rain") != weather.rain:
		surface.set_shader_parameter("rain", weather.rain)
	player.in_rain = weather.exposed()
	if falling != weather.exposed():
		_detail_setting()


func _build(_value: int) -> void:
	pass


func _drop_point(p: Vector3) -> Vector3:
	# Reject roofs, river beds and the far side of solid scenery.
	var origin := player.position + Vector3.UP
	var start := Vector3(p.x, origin.y, p.z)
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(origin, start, 1, [player.get_rid()])
	if not space.intersect_ray(ray).is_empty():
		return Vector3.INF
	ray.from = start
	ray.to = start + Vector3.DOWN * 1.85
	var ground := space.intersect_ray(ray)
	if ground.is_empty():
		return Vector3.INF
	if ground.position.y < Layout.WATER_LEVEL and not ground.collider.get_meta(&"dry_underground", false):
		return Vector3.INF
	return ground.position


func _brush_grass(delta: float) -> void:
	# A short trailing segment lets flattened grass spring back. Discard
	# pending movement on respawn, fast travel or crossing a portal.
	var feet := player.global_position
	if feet.distance_squared_to(_trail) > 9.0:
		_trail = feet
	else:
		_trail = _trail.lerp(feet, 1.0 - exp(-6.0 * delta))
	_grass.set_shader_parameter("walker", feet)
	_grass.set_shader_parameter("trail", _trail)
	var actors: Array = [player]
	if party_seed:
		actors.append_array(get_tree().get_nodes_in_group("tavern_guests"))
	_plants.bend(actors, delta)


func _rain_on_residents(delta: float) -> void:
	if _residents_dry and weather.rain == 0.0:
		return
	_resident_tick += delta
	if _resident_tick < 0.21:
		return
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.UP, 1, [player.get_rid()])
	_residents_dry = true
	for human: Node3D in get_tree().get_nodes_in_group(&"weather_residents"):
		if human.get_world_3d() != get_world_3d():
			continue
		var strength := weather.rain
		if strength > 0.0:
			ray.from = human.global_position + Vector3.UP * 1.58
			ray.to = ray.from + Vector3.UP * 36.0
			if not space.intersect_ray(ray).is_empty():
				strength = 0.0
		# Newly streamed residents should already match the street.
		if not human.has_meta(&"was_outside"):
			human.wetness = minf(strength, weather.wetness)
			human.set_meta(&"was_outside", true)
		human.rainfall(strength, _resident_tick)
		if human.wetness > 0.0:
			_residents_dry = false
	_resident_tick = 0.0


func _rain_on_party(delta: float) -> void:
	# A companion may be outdoors while we are at the bar. Sample actual
	# cover infrequently, including awnings and enterable outbuildings.
	_canopy_time -= delta
	# Recheck immediately after fast movement or crossing into a new area.
	# The same cover drives gear drying, falling drops and stamina recovery.
	var moved := player.global_position.distance_squared_to(_canopy_origin) > 0.54 * 0.54
	var check_cover := (_canopy_time <= 0.0 or moved) and weather.rain > 0.0
	if check_cover:
		_covered.clear()
		_canopy_time = 0.18
		_canopy_origin = player.global_position
	elif not weather.rain and not _covered.is_empty():
		_covered.clear()
		_canopy_origin = Vector3.INF
	if not party_seed and weather.rain == 0.0 and player.model.human.wetness == 0.0 \
			and player.model.human.wading.wetness == 0.0 and player.global_position.y >= Layout.WATER_LEVEL:
		return
	var actors: Array = [player]
	if party_seed:
		actors.append_array(get_tree().get_nodes_in_group("tavern_guests"))
	for actor: Node3D in actors:
		var human: Node3D = actor.model.human
		var depth := river_senses.depth_at(actor.global_position)
		if (depth > 0.0 or human.wading.wetness > 0.0) and human.wading.advance(human, depth, delta):
			human._wet_gear()
		if not weather.rain and not human.wetness:
			continue
		var id := actor.get_instance_id()
		if check_cover:
			var start := actor.global_position + Vector3.UP * 1.75
			var ray := PhysicsRayQueryParameters3D.create(start, start + Vector3.UP * 36.0, 1)
			if actor is CollisionObject3D:
				ray.exclude = [actor.get_rid()]
			_covered[id] = not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		var sheltered: bool = _covered.get(id, false) or (actor == player and weather.sheltered)
		human.rainfall(0.0 if sheltered else weather.rain, delta)


func _physics_process(delta: float) -> void:
	# Both weapon damage and contact with fire lead back to the same
	# entry point. The North Road holds gravity until that ground streams in.
	if player.health <= 0:
		if _respawn == 0.0:
			_respawn = 2.0
			player.attack.cancel()
		_respawn = maxf(0.0, _respawn - delta)
		if _respawn == 0.0:
			player.health = player.MAX_HEALTH
			player.transform = spawn
			player.velocity = Vector3.ZERO
			player.reset_traversal()
			player.reset_physics_interpolation()
		return
	super(delta)


func _process(delta: float) -> void:
	_brush_grass(delta)
	_rain_on_party(delta)
	_rain_on_residents(delta)
	$HUD.visible = not escape_menu.visible and not inventory.screen.visible
	if $HUD.visible:
		$HUD/Travel.face(player.orbit.rotation.y)


func _unhandled_input(event: InputEvent) -> void:
	if not party_seed and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		generate(1 + (world_seed + randi_range(0, 999997)) % 999999)
