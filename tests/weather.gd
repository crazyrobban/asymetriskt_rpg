extends SceneTree
## Scrub the actual weather curve in both directions. Check new terrain
## strips, the inn and the cave, including the ground above the cave.

const Forecast := preload("res://levels/world/weather/forecast.gd")
const Road := preload("res://levels/world/north_road/north_road.tscn")
const Slots := preload("res://characters/slots.gd")
const Visit := preload("res://tests/road_visit.gd")

var failed := false
var saves := DirAccess.create_temp("weather")


func _initialize() -> void:
	run.call_deferred()
	Visit.time_limit(self, 140, "Weather")


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(message)


func check_schedule() -> void:
	var a := Forecast.new()
	var b := Forecast.new()
	for seed_value in 40:
		a.start(seed_value)
		b.start(seed_value + 1)
		check(a.ends != b.ends, "Same forecast on different journeys")
		b.start(seed_value)
		check(a.ends == b.ends and a.fades == b.fades, "Irreproducible forecast")
		for i in a.ends.size():
			var start: float = 0.0 if i == 0 else a.ends[i - 1]
			check(a.ends[i] - a.fades[i] - start >= 75.0, "Rapid weather change")
			var previous: Vector2 = Forecast.PHASES[i % 4]
			var next: Vector2 = Forecast.PHASES[(i + 1) % 4]
			for f in [0.0, 0.1, 0.5, 0.9, 1.0]:
				var time: float = a.ends[i] - (1.0 - f) * a.fades[i]
				a.sample(time, false)
				b.sample(time + a.ends[-1] * 5, true)
				var expected := previous.lerp(next, smoothstep(0, 1, f))
				check(Vector2(a.clouds, a.rain).is_equal_approx(expected), "Abrupt weather change")
				check(Vector2(b.clouds, b.rain).is_equal_approx(expected), "Clock or shelter changed rain")
				check(not b.exposed() and a.exposed() == (a.rain > Forecast.THRESHOLD), "Exposure mismatch")


func check_rain_gear(road: Node) -> void:
	var player: CharacterBody3D = road.player
	var bag: CanvasLayer = road.inventory
	var stamina = player.stamina
	var old: float = stamina.current
	stamina.current = 0.0
	stamina.advance(0.5, player.soaked)
	check(player.soaked and stamina.current == 7.0, "Rain did not reduce stamina recovery")
	bag.open()
	for length in 3:
		check(bag.gear.tailor({"Cape": length + 1}, length), "Could not tailor cape")
		bag._toggle("Cape")
		check(not player.soaked and player.model.human.cloak.length == length, "Wet through cape")
		bag._toggle("Cape")
		check(player.soaked, "Removing cape failed to reapply rain debuff")
	bag.close()
	stamina.current = old


func check_shelters(road: Node) -> void:
	var targets: Dictionary[String, Vector3] = {}
	# Use an unoccupied tent. The weather probe can stand still for
	# over twenty game seconds while the next stretch of road loads.
	var guarded := {}
	for patrol in road.encounters.patrols:
		guarded[patrol.post.camp] = true
	for i in road.plan.sites.size():
		var site: Dictionary = road.plan.sites[i]
		if site.kind == "camp" and not guarded.has(i):
			targets["tent"] = road.plan.destination(site) + Vector3.FORWARD * 3.2
	for cache in road.plan.barns.values():
		if not cache.locked:
			targets["barn"] = cache.origin
	check(targets.size() == 2, "Missing sheltered places")
	for place in targets:
		var point := targets[place]
		await Visit.at(road, point)
		for i in 20:
			await physics_frame
		check(road.player.is_on_floor() and absf(road.player.position.y - point.y) < 0.16,
				"Could not stand inside the " + place)
		check(road.weather.sheltered and road.weather.rain > 0.9 and not road.player.soaked
				and road.shower.drops.visible, "A sheltered player stopped the surrounding rain at " + place)
		var cover = road.shower.cover
		var cell := Vector2i((Vector2(point.x, point.z) / cover.CELL).floor()) - Vector2i(cover.corner)
		check(cover.heights.get_pixelv(cell).r > point.y + 1.8, "Missing rain cover on " + place)
		var outside := point + Vector3.BACK * (8.5 if place == "barn" else 5.0)
		await Visit.at(road, outside)
		cell = Vector2i((Vector2(outside.x, outside.z) / cover.CELL).floor()) - Vector2i(cover.corner)
		check(cover.heights.get_pixelv(cell).r < outside.y + 1.8, "No rain beside " + place)
		check(road.weather.exposed() and road.player.soaked and road.shower.drops.visible,
				"No rain after leaving the " + place)


func run() -> void:
	check_schedule()
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Rogue") == OK, "Could not create temporary character")
	var road := Road.instantiate()
	road.world_seed = 681
	road.visit_tavern = true
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	await Visit.settled(road)
	var weather: Forecast = road.weather
	var rain_sound: AudioStreamPlayer = road.shower.patter
	check(rain_sound.bus == &"SFX" and rain_sound.stream.loop, "Missing rain loop or volume control")
	var sun: DirectionalLight3D = road.get_node("Sun")
	var sky: ShaderMaterial = road.day.sky
	var outdoors: Vector3 = road.tavern.to_global(Vector3(0, 0, 9.0))
	await Visit.at(road, outdoors)
	road.set_street_time(0, true)
	await process_frame
	await process_frame
	var energy := sun.light_energy
	check(energy > 0.0 and not road.shower.drops.visible, "Rain at sunrise")
	road.set_street_time(weather.ends[0], true)
	await process_frame
	await process_frame
	check(weather.clouds == 1 and not weather.exposed() and sun.light_energy < energy,
			"Overcast sky still sunny or already raining")
	var rainy := weather.ends[1] + 1.0
	road.set_street_time(rainy, true)
	await process_frame
	await process_frame
	check(weather.exposed() and road.shower.drops.is_visible_in_tree() and not road._airborne.visible,
			"Missing rain in the market")
	check(rain_sound.playing, "Silent rain")
	check_rain_gear(road)
	check(sky.get_shader_parameter("squall") == 1.0 and sun.light_energy < energy * 0.26, "No rain clouds")
	await Visit.at(road, road.tavern.to_global(Vector3(0, 0, 1.0)))
	check(weather.sheltered and not road.player.soaked and not road.shower.drops.visible and weather.rain > 0.9,
			"Indoor rain")
	await Visit.at(road, outdoors)
	check(weather.exposed() and road.player.soaked and road.shower.drops.visible, "Rain never resumed")
	await check_shelters(road)
	var cave = road.plan.cave
	var below: Vector3 = cave.entrance + Vector3.RIGHT * 18
	below.y = cave.floor_height(below.x)
	await Visit.at(road, below)
	road.set_street_time(rainy, true)
	await process_frame
	await process_frame
	check(weather.sheltered and not road.player.soaked and not road.shower.drops.visible, "Cave rain")
	var above := below
	above.y = road.plan.height(above.x, above.z)
	await Visit.at(road, above)
	check(weather.exposed() and road.player.soaked, "The surface over the cave stayed dry")
	var ground := get_nodes_in_group(&"weather_ground")
	check(not ground.is_empty(), "Missing wet ground")
	for patch in ground:
		check(patch.material_override.get_shader_parameter("rain") > 0.95, "New zone was dry")
	road.set_street_time(weather.ends[3] + 0.1, true)
	await process_frame
	await process_frame
	check(not weather.exposed() and not road.player.soaked and not road.shower.drops.visible and weather.clouds == 0.0,
			"Rain persisted through clearing sky")
	for patch in ground:
		check(patch.material_override.get_shader_parameter("rain") == 0.0, "Stale wet ground")
	await create_timer(0.9).timeout
	check(not rain_sound.playing, "Rain sound in clear weather")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: 40 forecasts, gradual clouds and rain, capes, stamina, inn, tent, barn, cave and clear skies")
	quit(1 if failed else 0)
