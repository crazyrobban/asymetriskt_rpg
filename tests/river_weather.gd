extends SceneTree
## Exercise the camera independently from the player's feet and compare the
## same river in three weather phases on both renderers.

const Road := preload("res://levels/world/north_road/north_road.tscn")
const Visit := preload("res://tests/road_visit.gd")
const Slots := preload("res://characters/slots.gd")
const Layout := preload("res://levels/world/valley_layout.gd")
var saves := DirAccess.create_temp("weather_river")
var failed := false
var camera := Camera3D.new()
var road: Node3D
var capture := false


func _initialize() -> void:
	run.call_deferred()
	Visit.time_limit(self, 160, "River weather")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await frames(4)
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if label.begins_with("river-"):
		# Compare the open channel below the bridge, excluding shoreline,
		# sky and HUD. The linear renderer used to wash it out to silver.
		var sample := Color.BLACK
		var amount := 0
		for i in range(37, 64):
			for j in range(57, 73):
				sample += picture.get_pixel(i * picture.get_width() / 100, j * picture.get_height() / 100)
				amount += 1
		sample /= amount
		print("%s mean water colour %s" % [label, sample.to_html(false)])
		check(sample.b - sample.r > 0.095 and sample.b > sample.g, "River lost its blue tint in " + label)
	if capture:
		var path := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
		check(picture.save_png(path) == OK, "Could not capture river")


func check_wading(water: Vector3) -> void:
	var human: Node3D = road.player.model.human
	var film = human.wading
	check(film.wetness == 0.0, "A bridge or submerged camera soaked the player")
	var bed := water
	bed.y = road.plan.height(bed.x, bed.z)
	await Visit.at(road, bed)
	await frames(24)
	check(film.wetness == 1.0 and film.waterline > 0.76 and film.waterline <= 1.0,
			"Wading did not soak the lower body")
	if DisplayServer.get_name() != "headless":
		var legs: MeshInstance3D = human.outer_mesh("Pants")
		check(legs.get_instance_shader_parameter(&"wading") == film.film, "Dry bare legs")
	road.inventory._toggle("Pants")
	road.inventory._toggle("Shoes")
	road.player.orbit.rotation.y = 0.0
	Input.action_press("move_forward")
	for tick in 230:
		await physics_frame
		if road.player.global_position.z < bed.z - 5.88:
			break
	Input.action_release("move_forward")
	await frames(14)
	var p: Vector3 = road.player.global_position
	check(p.y > water.y and human.wetness == 0.0 and film.wetness > 0.65 and film.wetness < 1.0,
			"Dry upper body or gradual drying after a river crossing failed")
	check(film.drips.size() == 2 and film.drips.all(func(s): return s.emitting and not s.local_coords),
			"Boots did not drip in world space")
	if DisplayServer.get_name() != "headless":
		for slot in ["Pants", "Shoes"]:
			var part: MeshInstance3D = human.outer_mesh(slot)
			check(part.get_instance_shader_parameter(&"wading") == film.film, "Dry " + slot)
		RenderingServer.frame_pre_draw.connect(func():
			if is_instance_valid(road):
				road.get_node("HUD").hide()
				road.player.show_game_hud(false))
		# Use the open path for the comparison, clear of the reeds and bank stones.
		await Visit.at(road, road.plan.route_point(bed.z - 10.0))
		await frames(24)
		p = road.player.global_position
		camera.global_position = p + Vector3(-0.88, 0.57, -1.61)
		camera.look_at(p + Vector3.UP * 0.63)
		await shot("wading")
	road._rain_on_party(film.DRY_SECONDS + 1.0)
	check(film.film == Vector2.ZERO and film.drips.all(func(s): return not s.emitting),
			"Water film or drops persisted after drying")
	await frames(22)
	await shot("boots-dry")


func bridge_film() -> void:
	var batches := get_nodes_in_group(&"weather_bridge")
	var wood := false
	var stone := false
	for mesh: MeshInstance3D in batches:
		var film = mesh.get_instance_shader_parameter(&"bridge_rain")
		check(film is Vector2 and film.is_equal_approx(Vector2(road.weather.rain, road.weather.wetness)),
				"%s did not follow rain and drying" % mesh.name)
		wood = wood or mesh.name == &"TimberBridge"
		stone = stone or mesh.name == &"CrossingLanterns"
	check(wood and stone, "Missing deck or stone supports")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Rogue") == OK, "No test slot")
	road = Road.instantiate()
	road.world_seed = 681
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	var crossing: Vector2 = road.plan.crossings[0]
	await Visit.at(road, road.plan.route_point(crossing.y))
	await frames(19)
	capture = DisplayServer.get_name() != "headless" and OS.has_environment("RPG_CAPTURES")
	camera.far = 380
	camera.fov = 52
	road.add_child(camera)
	camera.make_current()
	var x := crossing.x + 9.0
	var water := Vector3(x, Layout.WATER_LEVEL, road.plan.river_z(x, crossing))
	var bank := water + Vector3(3.0, 3.24, 4.26)
	camera.global_position = bank
	camera.look_at(water - Vector3.RIGHT * 2.5)
	var surface: ShaderMaterial = road.get_node("RiverReflection")._surface
	var senses: Node = road.river_senses
	var weather: RefCounted = road.weather
	var mixer := AudioServer.get_bus_effect_count(0)
	var human: Node3D = road.player.model.human
	road.inventory._toggle("Shirt")
	road.inventory._toggle("Cape")
	road.set_street_time(0.0, true)
	await frames(26)
	check(senses.brook.playing and senses.brook.stream.loop and senses.brook.bus == &"SFX"
			and senses.brook.volume_linear > 0.1 and senses.brook.volume_linear < 0.19, "No quiet river ambience")
	await shot("river-clear")
	road.set_street_time(weather.ends[0] + 1.0, true)
	await frames(5)
	check(weather.wetness == 0.0 and human.wetness == 0.0, "Clouds alone soaked the gear")
	await shot("river-cloud")
	road.set_street_time(weather.ends[1] - weather.fades[1] * 0.5, true)
	await frames(5)
	check(weather.wetness > 0.0 and weather.wetness < weather.rain, "Puddles should lag the first drops")
	bridge_film()
	road.set_street_time(weather.ends[1] + 32, true)
	await frames(257)
	check(weather.wetness >= 0.99 and human.wetness > 0.99, "No wetness in the open")
	check(surface.get_shader_parameter("rain") > 0.99, "Missing river ripples")
	if DisplayServer.get_name() != "headless":
		check(human.outer_mesh("Shirt").get_instance_shader_parameter("rain_wetness") > 0.95
				and human.cloak.get_instance_shader_parameter("rain_wetness") > 0.95, "Armour and cape did not get wet")
		# At saturation no further rain updates are needed. Newly equipped
		# meshes must still inherit the current wetness on their first frame.
		road.inventory._toggle("Gloves")
		road.inventory._toggle("Cape")
		check(not human.cloak, "Cape did not come off")
		road.inventory._toggle("Cape")
		check(human.outer_mesh("Gloves").get_instance_shader_parameter("rain_wetness") > 0.95
				and human.cloak.get_instance_shader_parameter("rain_wetness") > 0.95, "Changing gear lost the rain sheen")
	await shot("river-rain")
	bridge_film()
	camera.global_position = road.plan.route_point(crossing.y + 14) + Vector3(0, 1.52, -2.41)
	camera.look_at(camera.global_position + Vector3(0.09, -1.5, 3.15))
	await shot("wet-road")
	var still: Vector3 = road.player.global_position
	camera.global_position = water + Vector3.DOWN * 0.24
	camera.look_at(water + Vector3(-3.2, 0.36, 0.0))
	await frames(3)
	check(senses.underwater and senses.visible and not road.shower.drops.visible and AudioServer.get_bus_effect_count(0) == mixer + 1,
			"Submerged camera did not tint and muffle the scene")
	check(still.distance_to(road.player.global_position) < 0.05, "Camera test moved the player")
	await shot("underwater")
	# Another effect can join the master bus while the camera is submerged.
	var other := AudioEffectAmplify.new()
	AudioServer.add_bus_effect(0, other)
	camera.global_position = water + Vector3.UP * 0.04
	await frames(3)
	check(not senses.underwater and not senses.visible and AudioServer.get_bus_effect_count(0) == mixer + 1
			and AudioServer.get_bus_effect(0, mixer) == other,
			"Water effects lingered on resurfacing")
	AudioServer.remove_bus_effect(0, mixer)
	road.set_street_time(weather.ends[2] + 0.1, true)
	await frames(2)
	check(weather.rain == 0.0 and weather.wetness > 0.1, "Pools vanished with the first dry frame")
	bridge_film()
	camera.global_position = bank + Vector3.BACK * 44.0
	road.set_street_time(weather.ends[2] + 32, true)
	await frames(32)
	check(not senses.brook.playing and not senses.underwater, "Distant river is still audible")
	check(weather.wetness == 0.0 and surface.get_shader_parameter("rain") == 0.0, "Pools did not recede")
	bridge_film()
	human.rainfall(0.0, 14.0)
	check(human.wetness == 0.0, "Gear did not dry")
	if DisplayServer.get_name() != "headless":
		check(is_zero_approx(human.outer_mesh("Gloves").get_instance_shader_parameter("rain_wetness"))
				and is_zero_approx(human.cloak.get_instance_shader_parameter("rain_wetness")), "Dry gear kept its rain sheen")
	var ford_x := crossing.x + 5.5
	await check_wading(Vector3(ford_x, Layout.WATER_LEVEL, road.plan.river_z(ford_x, crossing)))
	camera.global_position = water + Vector3.DOWN * 0.26
	await frames(3)
	check(senses.underwater, "Cannot submerge a second time")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	check(AudioServer.get_bus_effect_count(0) == mixer, "Muffling leaked into the next scene")
	if not failed:
		print("PASS: riverbank gain, isolated submersion, mixer cleanup, wet armour, pools and dry weather")
	quit(1 if failed else 0)
