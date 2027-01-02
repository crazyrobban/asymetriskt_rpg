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


func capture(label: String, eye: Vector3, aim: Vector3) -> void:
	if not camera:
		return
	camera.global_position = eye
	camera.look_at(aim)
	for i in 6:
		await RenderingServer.frame_post_draw
	var path := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
	check(root.get_texture().get_image().save_png(path) == OK, "Could not capture " + label)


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
	if DisplayServer.get_name() != "headless" and OS.has_environment("RPG_CAPTURES"):
		camera = Camera3D.new()
		camera.far = 550
		camera.fov = 49
		road.add_child(camera)
		camera.make_current()
		road.get_node("HUD").hide()
		road.player.model.hide()
		road.player.show_game_hud(false)
	var town := road.get_node("Valley/highhaven")
	var stall: Node3D = town.get_node("Outfitter")
	for offset in [-1.4, -0.5, 0.6, 1.48]:
		var start := stall.global_position + Vector3(1.0, 5.0, offset)
		var below := start + Vector3.DOWN * 2.45
		for collision in [hit(start, below), hit(below, start)]:
			check(not collision.is_empty() and collision.collider.name.begins_with("Awning"),
					"An awning is passable at " + str(offset))
	var house: Node3D = town.get_node("Cottage")
	var ridge := hit(house.global_position + Vector3.UP * 13, house.global_position)
	var slope := hit(house.global_position + Vector3(2, 13, 1), house.global_position + Vector3(2, 0, 1))
	check(not ridge.is_empty() and not slope.is_empty() and ridge.position.y > slope.position.y + 1.4
			and slope.normal.y > 0.71 and slope.normal.y < 0.85, "Roof collision missed the pitch")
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
	var gate: Node3D = pass_zone.get_node("SummitGate")
	var p := gate.global_position
	for side in [-1, 1]:
		for x in [7, 10, 13]:
			var q := p + Vector3(side * x, 3, 0)
			check(not hit(q + Vector3.BACK * 4, q + Vector3.FORWARD * 4).is_empty(), "Gap beside Frostgate")
	check(hit(p + Vector3(0, 2, 5), p + Vector3(0, 2, -5)).is_empty(), "Gate blocks the road")
	await capture("frostgate", p + Vector3(2, 3.6, 23), p + Vector3.UP * 4.9)
	await Visit.at(road, p + Vector3.BACK * 2.0)
	for i in 7:
		var foot := p + Vector3(0.14 if i % 2 else -0.14, 0, 1.1 + i * 0.48)
		foot.y = road.plan.height(foot.x, foot.z)
		road._tracks.plant(foot, Vector3.UP, Vector3.FORWARD, &"stone", i%2)
	road.get_node("WorldEnvironment").configure(0, true)
	await capture("tracks", p + Vector3(0.3, 1.74, 4.84), p + Vector3.BACK * 2.1)
	if not failed:
		print("PASS: pitched roofs, awning upper and lower faces, well water, walls and clear gate passage")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
