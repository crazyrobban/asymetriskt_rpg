extends "res://tests/wildfire.gd"
## Play through adjacent harvests, rain arriving during spread, then
## restore the same plots from their ignition records after streaming.

const Forecast := preload("res://levels/world/weather/forecast.gd")


func run() -> void:
	check_forecast()
	await visit()
	road.weather.start(road.world_seed, "clear")
	road.inventory._toggle("FireboltStaff")
	var fields: Array[Rect2] = []
	var types: Array[String] = []
	for site in road.plan.sites:
		fields.append_array(site.fields)
		types.append_array(site.crops)
	for i in 5:
		await check_plot(fields[i], types[i])
		if failed:
			break
	if not failed:
		await check_shower(fields[5])
	if not failed:
		await check_trunk()
	if not failed and DisplayServer.get_name() != "headless":
		await check_wind()
	road.queue_free()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: successive crops, wet ignition, spread cutoff, streamed scorch, smoking and cooling")
	quit(1 if failed else 0)


func check_forecast() -> void:
	var sky := Forecast.new()
	for seed_value in [1, 42, 681, 91273]:
		for preview in ["", "fast"]:
			sky.start(seed_value, preview)
			var rate := 6.0 if preview == "fast" else 1.0
			for i in range(1, sky.ends.size(), 4):
				var time := (sky.ends[i] - sky.fades[i]) / rate
				var first := sky.next_rain(time)
				sky.sample(first - 0.02, false)
				check(not sky.exposed(), "Spread stopped ahead of a shower")
				sky.sample(first + 0.02, false)
				check(sky.exposed(), "Forecast missed rain")
				sky.sample(first + 0.02, true)
				check(sky.next_rain(first + 0.02) == first + 0.02, "Standing under cover dried distant crops")
				check(absf(sky.next_rain(time + sky.ends[-1] / rate) - first - sky.ends[-1] / rate) < 0.001,
						"Forecast drift across cycles")
	sky.start(681, "clear")
	check(is_inf(sky.next_rain(300.0)), "Rain in forced clear skies")
	sky.start(681, "rain")
	check(sky.next_rain(0.0) == 0.0, "Dry fire preview in forced rain")


func settle(at: float) -> void:
	road.set_street_time(at, true)
	await frames(9)
	for i in 80:
		if not fire.fuel.behind:
			break
		await physics_frame
	await frames(7)


func marked(field: Rect2) -> int:
	var count := 0
	for plant: Fuel.Plant in fire.fuel.plants.values():
		if plant.kind == Fuel.Kind.CROP and field.has_point(Vector2(plant.point.x, plant.point.z)) \
				and plant.start <= fire.now():
			count += 1
	return count


func shoot() -> void:
	# A graphical regression may be running behind another window.
	# Simulate the focus signal along with the scripted attack input.
	if not player._window_focused:
		root.focus_entered.emit()
	await super()


func check_plot(field: Rect2, crop: String) -> void:
	await Visit.at(road, firing_point(field))
	aim_at_field(player)
	await frames(32)
	check(marked(field) == 0, "Spread jumped a field boundary")
	var before: int = fire.roots.size()
	await shoot()
	check(fire.roots.size() == before + 1, "Failed to ignite %s (mana %d, focused %s)" % [crop, player.mana, player._window_focused])
	if failed:
		return
	var root_plant: Fuel.Plant = fire.fuel.plants[fire.roots.keys()[-1]]
	check(root_plant.mesh.mesh == road._plants.meshes[crop], "Wrong harvest on impact")
	player.position = road.plan.route_point(field.get_center().y) + Vector3.UP * 0.1
	await settle(fire.now() + 70.0)
	var total := (int(field.size.x / Fuel.STEP_X) - 1) * (int(field.size.y / Fuel.STEP_Z) - 1)
	var count := marked(field)
	print("Shot ", before + 1, " ", crop, " ", count, "/", total, " scorched")
	check(count == total and fire.fuel.active.is_empty(), "Incomplete burn in " + crop)


func check_shower(field: Rect2) -> void:
	await Visit.at(road, firing_point(field))
	var sky: Forecast = road.weather
	sky.start(road.world_seed)
	var rain := sky.next_rain(0.0)
	if rain < fire.now() + 12.0:
		rain = sky.next_rain(sky.ends[2] + 1.0)
	await settle(rain - 8.0)
	aim_at_field(player)
	await shoot()
	var hit: Vector2i = fire.roots.keys()[-1]
	var tree := plant_near(Fuel.Kind.TREE)
	var wood := {"key": Fuel.key(tree.point), "kind": tree.kind}
	fire.ignite(wood)
	await settle(rain - 0.7)
	check(fire.fuel.active.size() > 60 and marked(field) > 40, "No dry spread before storm")
	fire._publish(fire.now() + fire.DURATION)
	await settle(rain + 0.25)
	check(sky.rain > sky.THRESHOLD and not sky.sheltered, "Not standing in rain")
	check(fire.fuel.active.is_empty() and not fire.fuel.pending(), "Rain left fire or delayed sparks")
	check(not fire.blaze.visible and not fire.blaze._light.visible and not fire.blaze._audio.playing,
			"Fire effects survived rain")
	check(not player.enflamed and tree.singed(), "Rain did not quench exposed player or save wood")
	var count := marked(field)
	var unlit := plant_near(Fuel.Kind.CROP)
	var target := {"key": Fuel.key(unlit.point), "kind": unlit.kind}
	player.position = fire.fuel.plants[hit].point
	var health: int = player.health
	var roots: int = fire.roots.size()
	fire.ignite(target)
	await settle(rain + 33.0)
	check(marked(field) == count and roots == fire.roots.size(), "Fresh ignition in rain")
	check(health == player.health, "Doused crop still inflicted damage")
	await round_trip(firing_point(field))
	await settle(fire.now() + 3.0)
	check(marked(field) == count, "Travel forgot the rain cutoff")
	var dry := sky.ends[2] + 1.0
	if dry < rain:
		dry = sky.ends[6] + 1.0
	await settle(dry)
	check(marked(field) == count and fire.fuel.active.is_empty(), "Old fire restarted after the rain")
	fire.ignite(target)
	fire.ignite(wood)
	await frames(9)
	check(fire.fuel.active.has(target.key) and fire.fuel.active.has(wood.key), "New fire blocked in dry weather")
	print("Shower stopped spread after ", count, " sheaves. Untouched crops and singed wood relit.")


# Fixed FPS can run hundreds of seconds during a renderless stream.
# Hold the street clock still while the terrain worker builds each end.
func round_trip(point: Vector3, id := Vector2i.ZERO) -> void:
	var time: float = fire.now()
	var hold := func(): road.set_street_time(time, true)
	process_frame.connect(hold)
	await Visit.section(road, Visit.Route.ZONES.size() - 1)
	if id != Vector2i.ZERO:
		check(not fire.fuel.smoking.has(id), "Held an unloaded tree")
	await Visit.at(road, point)
	process_frame.disconnect(hold)


func check_trunk() -> void:
	await settle(fire.now() + 80.0)
	var tree := plant_near(Fuel.Kind.TREE)
	var id := Fuel.key(tree.point)
	var p := tree.point
	await Visit.at(road, road.plan.route_point(p.z))
	fire.ignite({"key": id, "kind": tree.kind})
	var at := tree.stop
	check(is_finite(at), "No tree ignition")
	if not is_finite(at):
		return
	await settle(at + 0.5)
	check(not fire.fuel.active.has(id) and fire.fuel.smoking.has(id), "No smoke after burnout")
	check(fire.blaze.visible and not fire.blaze._light.visible and not fire.blaze._audio.playing, "Smoke cast firelight or crackled")
	await round_trip(road.plan.route_point(p.z), id)
	await settle(at + 120.0)
	check(fire.fuel.smoking.has(id) and fire.blaze.visible, "Left or cooled too soon")
	await settle(at + Fuel.SMOKE_SECONDS + 1.0)
	check(fire.fuel.smoking.is_empty() and not fire.blaze.visible, "Smoke never cleared")


# A fixed camera and an isolated background keep moving clouds, grass
# and smoke out of this comparison. Both oaks share the same draw call.
func check_wind() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(640, 320)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 12.0
	eye.position = Vector3(0, 5, 16)
	view.add_child(eye)
	var grove := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = road._plants.meshes.Oak
	batch.use_custom_data = true
	batch.use_colors = true
	batch.instance_count = 2
	for i in 2:
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(12 * i - 6, 0, 0)))
		batch.set_instance_color(i, Color.WHITE)
		batch.set_instance_custom_data(i, Color(i, 0, 0, 0))
	grove.multimesh = batch
	view.add_child(grove)
	await frames(9)
	await RenderingServer.frame_post_draw
	var a := view.get_texture().get_image()
	await frames(48)
	await RenderingServer.frame_post_draw
	var b := view.get_texture().get_image()
	var changed := [0, 0]
	var covered := [0, 0]
	for x in 640:
		for y in 320:
			var left := a.get_pixel(x, y).a > 0.5
			if left:
				covered[x / 320] += 1
			if left != (b.get_pixel(x, y).a > 0.5):
				changed[x / 320] += 1
	print("Silhouette pixels ", covered, ", moved in wind ", changed)
	check(covered[0] > covered[1] * 2 and covered[1] > 300, "Burned oak kept its leaves or lost its trunk")
	check(changed[0] > 100 and changed[1] == 0, "Burned and living oak wind response")
	view.queue_free()
