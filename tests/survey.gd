extends SceneTree
## Hold M over a live streamed world, follow a marker on foot and replay the seed.

const Road := preload("res://levels/world/north_road/north_road.tscn")
const Route := preload("res://levels/world/north_road/route.gd")
const Survey := preload("res://levels/world/north_road/survey.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Slots := preload("res://characters/slots.gd")
const Visit := preload("res://tests/road_visit.gd")

var saves := DirAccess.create_temp("survey")
var road: Node3D
var chart: Survey
var failed := false
var display := DisplayServer.get_name() != "headless"


func _initialize() -> void:
	Visit.time_limit(self, 230, "Survey")
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func hold(show: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.pressed = show
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await process_frame
	await process_frame
	check(road.route_map.visible == show, "M did not change map visibility")


func view(label: String) -> void:
	await hold(true)
	var pane := chart.get_global_rect()
	var viewport := root.get_visible_rect()
	check(viewport.encloses(pane) and viewport.encloses(road.route_map.get_global_rect()), "Window clipped")
	check(chart.plan == road.plan and chart.sheets.size() == road.stream.resident.size(), "Stale sheets")
	var zone := Route.zone_at(road.player.position.z)
	check(chart.sheets.has(zone), "Blank area in current zone")
	if display and chart.sheets.has(zone):
		var screen := chart.sheets[zone]
		var grid := screen.texture.get_image()
		for pixel: Vector2i in [Vector2i(16, 95), Vector2i(120, 262), Vector2i(230, 380)]:
			var point := Vector2(pixel * Landscape.STEP) - Vector2(Route.WIDTH / 2, (zone + 1) * Route.LENGTH)
			var sample := grid.get_pixelv(pixel).r * Landscape.STEP
			check(absf(sample - road.plan.height(point.x, point.y)) < 0.02, "Wrong terrain altitude")
			var plotted := screen.position + (Vector2(pixel) + Vector2.ONE * 0.5) * Landscape.STEP * Survey.PIXELS
			check(plotted.distance_to(chart.project(point)) < 0.01, "Landmarks do not follow terrain")
	if display and OS.has_environment("RPG_CAPTURES"):
		await RenderingServer.frame_post_draw
		var path := OS.get_environment("RPG_CAPTURES").path_join("map-" + label + ".png")
		check(root.get_texture().get_image().save_png(path) == OK, "Could not capture map")
	await hold(false)


func details() -> Array:
	var result := []
	for sight in chart.places:
		check(sight.kind in Survey.PLACE_NAMES and not result.has(sight.id), "Unknown or duplicate location")
		result.append(sight.id)
	check(chart._inns.size() == 3 and chart.cave.point == Vector2(road.plan.cave.entrance.x,
			road.plan.cave.entrance.z), "Missing inn or incorrect cave")
	check(chart._rivers.size() == road.plan.crossings.size(), "Missing river")
	for i in chart._rivers.size():
		var p := chart._rivers[i][94]
		check(is_equal_approx(p.y, road.plan.river_z(p.x, road.plan.crossings[i])), "Invented river course")
	return result


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Sage", "Mage") == OK, "Slot creation")
	road = Road.instantiate()
	road.world_seed = 681
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	chart = road.route_map.survey
	await Visit.settled(road)
	var original := details()
	await create_timer(0.7).timeout
	for side in [-1, 1]:
		for x in [198, 208, 222]:
			var point := Vector3(side * x, 0, -1170)
			road.route_map.locate(road.plan, point, 0.1)
			check(chart._here == Vector2(point.x, point.z), "Local marker stuck at edge of overview")
	await view("start")
	var barn: Survey.Sight
	for sight in chart.places:
		if sight.kind == "barn":
			barn = sight
			break
	var player: CharacterBody3D = road.player
	check(chart.sheets[Route.zone_at(barn.point.y)].get_child_count() == 1, "Buildings missing from map")
	var start: Vector3 = road.plan.route_point(barn.point.y)
	await Visit.at(road, start)
	check(not barn.known and chart._roads[0][roundi(-start.z / 2)].distance_to(Vector2(start.x, start.z)) < 1.5,
			"Road or discovery radius does not match the terrain")
	await view("barn")
	var last_position := player.position
	var last_yaw: float = player.orbit.rotation.y
	check(chart._nearest == barn, "The bearing did not point to the barn")
	var found := chart.found
	player.orbit.rotation.y = -signf(barn.point.x - start.x) * PI * 0.5
	Input.action_press("move_forward")
	for tick in 240:
		await physics_frame
		if barn.known:
			break
	Input.action_release("move_forward")
	check(barn.known and chart.found == found + 1, "Walking to a question mark did not reveal the barn")
	road.route_map.locate(road.plan, last_position, last_yaw)
	check(chart._nearest != barn, "An old bearing survived a round trip with the map closed")
	await view("found")
	await Visit.at(road, road.plan.route_point(road.plan.crossings[0].y + 61))
	await view("river")
	await Visit.at(road, road.plan.route_point(road.tavern.position.z + 60))
	await view("highhaven")
	await Visit.at(road, road.plan.route_point(road.plan.byways[0].sights[0].point.y))
	await view("trail")
	await Visit.section(road, Route.ZONES.size() - 1)
	await view("peak")
	check(not chart.sheets.has(Route.zone_at(start.z)) and barn.known, "Streaming lost discovery or retained terrain")
	await Visit.at(road, start)
	check(barn.known, "Returning to the site forgot it")
	await road.generate(91273)
	await Visit.settled(road)
	check(original != details() and chart.found == 0, "Reroll carried over discoveries or locations")
	await view("reroll")
	await road.generate(681)
	await Visit.settled(road)
	check(details() == original and chart.found == 0, "Seed replay did not restore the sites")
	if not failed:
		print("PASS: terrain survey, %d destinations, on-foot discovery, streaming, reroll and replay" % original.size())
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
