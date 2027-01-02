extends "res://tests/playtest_world.gd"
## Use the same Road, physics query, seed and clock as the live world.

const Fuel := preload("res://levels/world/fire/fuel.gd")
const Staff := preload("res://spells/firebolt_staff.gd")
const Magic := preload("res://spells/mana.gd")
const Layout := preload("res://levels/world/valley_layout.gd")
var fire: Node
var player: CharacterBody3D


func frames(amount: int) -> void:
	for i in amount:
		await physics_frame


static func first_field(world: Node) -> Rect2:
	for site in world.plan.sites:
		var index: int = site.crops.find("Wheat")
		if index >= 0:
			return site.fields[index]
	return Rect2()


static func firing_point(field: Rect2) -> Vector3:
	return Vector3(field.get_center().x - 0.74, 3.0, field.end.y - 2.4)


static func aim_at_field(actor: CharacterBody3D) -> void:
	actor.orbit.rotation.y = 0.0
	actor.shoulder.rotation.x = -atan2(actor.orbit.position.y - 0.41, 5.2)


func visit() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Mage") == OK, "No test slot")
	road = Road.instantiate()
	road.world_seed = 681
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	await Visit.settled(road)
	fire = road.wildfire
	player = road.player


func shoot() -> void:
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(31)


func run() -> void:
	await check_furrows()
	await visit()
	await check_field()
	if not failed:
		await check_wood()
		await check_revisit()
		await check_defeat()
	road.queue_free()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: close aim, firebolt, wheat spread, contact damage, Enflamed, water, bushes, trees and streamed husks")
	quit(1 if failed else 0)


func check_furrows() -> void:
	# Two strips of wheat with one empty row in between. The second
	# ignition reaches the far end of the first strip a little sooner.
	var poses: Array[Transform3D] = []
	for x in [0, 1, 2, 3, 5, 6]:
		poses.append(Transform3D(Basis.IDENTITY, Vector3(x * Fuel.STEP_X, 3.0, -5821.0)))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.use_custom_data = true
	batch.multimesh.mesh = BoxMesh.new()
	batch.multimesh.instance_count = poses.size()
	root.add_child(batch)
	var times := []
	for replay in [false, true]:
		var strip := Fuel.new()
		await strip.add(batch, "Wheat", poses, Fuel.Budget.new())
		strip.light(Fuel.key(poses[0].origin), 0.0)
		strip.light(Fuel.key(poses[3].origin), 0.3)
		if not replay:
			for n in 51:
				strip.advance(n * 0.1)
		strip.advance(5.0)
		check(strip.active.size() == 4, "A gap failed to stop spread")
		var actual := []
		for pose in poses:
			actual.append(strip.plants[Fuel.key(pose.origin)].start)
		check(not is_finite(actual[4]) and not is_finite(actual[5]), "Fire jumped a missing row")
		if replay:
			check(actual == times, "Replay changed spread times")
		times = actual
	batch.free()


func check_crop_colour() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# In Compatibility, omitting white instance tint can erase the alpha
	# tags in the wheat mesh and turn healthy stalks into black triangles.
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var gold := 0
	for i in range(10, 40):
		for j in range(44, 68):
			var c := frame.get_pixel(frame.get_width() * i / 100, frame.get_height() * j / 100)
			if c.r > 0.57 and c.g > 0.42 and c.r > c.b * 1.24:
				gold += 1
	check(gold > 125, "Healthy wheat lost its gold colour (%d pixels)" % gold)


func check_close_aim() -> void:
	# Several stalks can surround the crystal on release. The camera may
	# already be looking through one beside the tip, at the same depth.
	var eye := root.get_camera_3d()
	var forward := eye.project_ray_normal(root.get_visible_rect().get_center())
	for x in [-0.5, 0.22, 0.46]:
		for y in [0.83, 0.95, 1.08, 1.22]:
			for z in [-1.76, -2.05, -2.34]:
				var tip := player.global_position + Vector3(x, y, z)
				var aim: Vector3 = player.firebolts._aim(player, tip)
				var angle := rad_to_deg(aim.angle_to(forward))
				check(aim.is_normalized() and angle <= 30.01, "Point-blank shot turned %.2f degrees" % angle)
				check(not fire.trace(tip, tip + aim * 5.3).is_empty(), "Shot missed nearby wheat")
				if failed:
					return


func check_field() -> void:
	var field := first_field(road)
	await Visit.at(road, firing_point(field))
	road.inventory._toggle("FireboltStaff")
	aim_at_field(player)
	await frames(24)
	await check_crop_colour()
	check_close_aim()
	check(fire.fuel.plants.size() > 400, "Empty field")
	check(fire.roots.is_empty() and not fire.blaze.visible, "Fires before casting")
	await shoot()
	check(player.mana == Magic.MAXIMUM - Staff.COST, "No release, window focused %s" % player._window_focused)
	check(fire.roots.size() == 1, "Expected one wheat ignition, got %d" % fire.roots.size())
	if fire.roots.is_empty():
		return
	var source: Vector2i = fire.roots.keys()[0]
	var seed: Fuel.Plant = fire.fuel.plants[source]
	check(seed.kind == Fuel.Kind.WHEAT and fire.blaze.visible, "Wrong plant")
	var first := seed.start
	check(fire.fuel.active.size() < 12 and fire.fuel.pending(), "Field ignited all at once")
	for d: Vector2i in Fuel.ADJACENT:
		var adjacent := fire.fuel.plants.get(source + d) as Fuel.Plant
		check(adjacent and adjacent.start > first and adjacent.start <= first + 0.91, "Spread skipped a neighbour")
	check(fire.roots.size() == 1 and player.health == player.MAX_HEALTH, "Unbounded damage or network updates")
	player.position = seed.point
	player.velocity = Vector3.ZERO
	await frames(15)
	check(player.health == player.MAX_HEALTH - fire.CONTACT and not player.enflamed, "Contact must tick once")
	await frames(50)
	check(player.health >= player.MAX_HEALTH - fire.CONTACT * 2 and not player.enflamed, "Stacked contacts")
	await frames(57)
	check(player.enflamed > 0.0 and player.model.has_node("Enflamed") and player.hud._enflamed > 0,
			"Sustained exposure did not start Enflamed")
	check(player.position.distance_to(seed.point) < 0.7, "Panic turned into acceleration")
	if DisplayServer.get_name() != "headless" and OS.has_environment("RPG_CAPTURES"):
		await RenderingServer.frame_post_draw
		var path := OS.get_environment("RPG_CAPTURES").path_join("enflamed.png")
		check(root.get_texture().get_image().save_png(path) == OK, "Could not capture Enflamed")
	var bush := plant_near(Fuel.Kind.BUSH)
	if bush:
		player.position = bush.point
		player.velocity = Vector3.ZERO
		await frames(9)
		check(fire.roots.has(Fuel.key(bush.point)), "Enflamed did not spread on contact")
	var after: int = player.health
	var outside: Vector3 = road.plan.route_point(seed.point.z)
	player.position = outside + Vector3.UP * 0.04
	player.velocity = Vector3.ZERO
	await frames(69)
	check(player.health < after and player.enflamed > 0.0, "Stepping away cleared a burn immediately")
	var crossing: Vector2 = road.plan.crossings[0]
	var x := crossing.x + 7.0
	var water := Vector3(x, Layout.WATER_LEVEL - 0.19, road.plan.river_z(x, crossing))
	await Visit.at(road, water)
	await frames(14)
	check(player.enflamed == 0.0 and not player.model.has_node("Enflamed"), "Wading did not extinguish flames")
	var recovered: int = player.health
	await frames(70)
	check(player.health == recovered, "Stale burn tick in water")


func plant_near(kind: int) -> Fuel.Plant:
	var best: Fuel.Plant
	var distance := INF
	for p: Fuel.Plant in fire.fuel.plants.values():
		if p.kind == kind and is_inf(p.start) and p.point.y > 2.85:
			var d := player.position.distance_squared_to(p.point)
			if d < distance:
				distance = d
				best = p
	return best


func check_wood() -> void:
	for kind in [Fuel.Kind.BUSH, Fuel.Kind.TREE]:
		var plant := plant_near(kind)
		check(plant != null, "Missing woodland plant")
		if not plant:
			return
		var point := plant.point
		var aim := point + Vector3.UP * 0.42
		var touch: Dictionary = fire.trace(aim + Vector3.RIGHT, aim)
		check(not touch.is_empty() and touch.key == Fuel.key(point), "Missed brush or bark")
		if touch.is_empty():
			continue
		fire.ignite(touch)
		var time := plant.start
		await frames(8)
		check(fire.blaze.visible and fire.fuel.active.has(touch.key), "No flames on wood %d" % kind)
		if kind == Fuel.Kind.BUSH:
			player.position = point
			player.velocity = Vector3.ZERO
			var before: int = player.health
			await frames(68)
			check(player.health < before, "No bush damage")
			player.position = road.plan.route_point(point.z)
		road.set_street_time(time + Fuel.LIFETIME[kind] - 3.0, true)
		await frames(13)
		check(fire.fuel.active.has(touch.key), "Wood burned away too fast")
		road.set_street_time(time + Fuel.LIFETIME[kind] + 1.0, true)
		await frames(13)
		check(not fire.fuel.active.has(touch.key) and not fire.valid_plant(touch.key, kind), "Bare husk reignited")
		if kind == Fuel.Kind.TREE:
			var crown := point + Vector3(plant.scale, plant.height * 0.72, 0)
			check(is_inf(plant.along(crown, Vector3.RIGHT, fire.now())), "Bare limbs retained a solid canopy")
		if DisplayServer.get_name() != "headless":
			check(plant.mesh.get_instance_custom_data(plant.index).r > 0.99, "Missing char on instance")


func check_revisit() -> void:
	if fire.roots.is_empty():
		return
	var id: Vector2i = fire.roots.keys()[0]
	await Visit.at(road, firing_point(first_field(road)))
	await frames(19)
	var field := first_field(road)
	var old: Fuel.Plant = fire.fuel.plants.get(id)
	road.set_street_time(road.street_time + 180.0, true)
	await frames(9)
	for i in 45:
		if not fire.fuel.pending():
			break
		await physics_frame
	var expected := (int(field.size.x / Fuel.STEP_X) - 1) * (int(field.size.y / Fuel.STEP_Z) - 1)
	var marked := 0
	for plant: Fuel.Plant in fire.fuel.plants.values():
		if plant.kind == Fuel.Kind.WHEAT and is_finite(plant.start):
			marked += 1
			check(field.has_point(Vector2(plant.point.x, plant.point.z)), "Fire escaped its field")
	check(marked == expected and not fire.fuel.pending(), "Missed a sheaf or crossed a crop boundary")
	check(old != null, "Missing wheat before the return trip")
	await Visit.section(road, Visit.Route.ZONES.size() - 1)
	check(not fire.fuel.plants.has(id) and fire.roots.has(id), "Retained unloaded geometry or forgot fire")
	await Visit.at(road, firing_point(first_field(road)))
	await frames(35)
	var back: Fuel.Plant = fire.fuel.plants.get(id)
	check(back and back != old and is_finite(back.start) and not fire.fuel.active.has(id), "Cold wheat regrew")
	if back and DisplayServer.get_name() != "headless":
		check(back.mesh.get_instance_custom_data(back.index).r > 0.99, "Lost ash on return")
	await road.generate(42)
	await Visit.settled(road)
	check(fire.roots.is_empty() and fire.fuel.active.is_empty() and not fire.blaze.visible, "Fire crossed to new seed")


func check_defeat() -> void:
	var plant := plant_near(Fuel.Kind.BUSH)
	if not plant:
		check(false, "Missing shrub for the respawn check")
		return
	player.position = plant.point
	player.velocity = Vector3.ZERO
	player.health = fire.CONTACT
	fire.ignite({"key": Fuel.key(plant.point), "kind": plant.kind})
	await frames(14)
	check(player.health == 0 and fire._respawn > 0.0, "No recovery after a fatal burn")
	var here := player.position
	Input.action_press("move_forward")
	await frames(12)
	Input.action_release("move_forward")
	check(here.distance_to(player.position) < 0.08, "A defeated character could walk")
	await frames(112)
	await Visit.settled(road)
	check(player.health == player.MAX_HEALTH and player.enflamed == 0.0
			and player.position.distance_to(road.spawn.origin) < 0.2, "Did not return safely to the road")
