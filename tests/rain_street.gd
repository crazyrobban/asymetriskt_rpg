extends "res://tests/playtest_world.gd"
## Compare standing under an open roof, outside it and in a sealed room.
## The two visible outfits of a resident must carry the same individual film.


func step_for(frames: int) -> void:
	for frame in frames:
		await physics_frame


func roof_at(point: Vector3) -> float:
	var mask = road.shower.cover
	var cell := Vector2i((Vector2(point.x, point.z) / mask.CELL).floor()) - Vector2i(mask.corner)
	check(Rect2i(0, 0, mask.SIDE, mask.SIDE).has_point(cell), "Outside rain map at " + str(point))
	return mask.heights.get_pixelv(cell).r


func shelter(label: String, point: Vector3, direction: Vector3) -> void:
	await Visit.at(road, point)
	var outside := point + direction * 5.0
	if camera:
		camera.global_position = point + Vector3.UP * 1.65
		camera.look_at(outside + Vector3.UP * 1.54)
	await step_for(24)
	check(road.weather.sheltered and road.shower.drops.visible and not road.player.in_rain,
			label + " stopped the storm or left the character exposed")
	check(roof_at(point) > point.y + 2.0, label + " missing cover directly overhead")
	check(roof_at(outside) < point.y + 1.75, label + " blocked the rain outside")
	var ground := get_first_node_in_group(&"weather_ground") as MeshInstance3D
	var mat := ground.material_override as ShaderMaterial
	check(mat.get_shader_parameter(&"roof_map") == road.shower.cover._map and
			mat.get_shader_parameter(&"roof_corner") == Vector2(road.shower.cover.corner) * road.shower.cover.CELL,
			label + " puddles do not use the rain mask")
	await capture(label, point + Vector3.UP * 1.65, outside + Vector3.UP * 1.54)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Mage") == OK, "No test slot")
	road = Road.instantiate()
	road.world_seed = 681
	road.sanctuary = "highhaven"
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	await Visit.settled(road)
	var town := road.get_node("Valley/highhaven")
	var stall: Node3D = town.get_node("Outfitter")
	if DisplayServer.get_name() != "headless":
		camera = Camera3D.new()
		camera.far = 550
		camera.fov = 55
		road.add_child(camera)
		camera.make_current()
		road.player.model.hide()
		RenderingServer.frame_pre_draw.connect(func():
			if is_instance_valid(road):
				road.get_node("HUD").hide()
				road.player.show_game_hud(false))
	road.get_node("WorldEnvironment").configure(65, true)
	road.set_street_time(road.weather.ends[1] + 35.0, true)
	await shelter("awning", stall.to_global(Vector3(1.0, 0, -0.07)), Vector3.BACK)
	var batch: MeshInstance3D = road.shower.drops
	var planes := batch.mesh.get_aabb()
	check(batch.mesh.get_surface_count() == 1 and planes.position.z == 0.0 and planes.end.z == 1.0,
			"Missing rain or impact layer in the shared batch")
	check(batch.material_override.get_shader_parameter("strength") > 0.95 and
			batch.material_override.get_shader_parameter("roof_map") == road.shower.cover._map,
			"Drops and splashes lost local roof heights or intensity")
	var vendor := stall.get_node("Vendor/Tailor")
	var marker: Vector3 = road.plan.route_point(stall.global_position.z)
	await Visit.at(road, marker)
	await step_for(35)
	if camera:
		for i in [-2, -1, 0, 1, 2]:
			var p: Vector3 = road.plan.route_point(marker.z + i * 18)
			for side in [-1, 1]:
				var aim: Vector3 = road.plan.route_point(p.z + side * 29)
				await capture("rain-lane-%s-%s" % [i, side], p + Vector3.UP * 2.1, aim + Vector3.UP * 0.6)
	var walker: Node3D
	for shift in town.get_node("MarketQuarter").people:
		if shift.actor and shift.actor.human.skeleton.has_node("Livery") and shift.actor.human.wetness > 0.7:
			walker = shift
			break
	check(vendor.human.wetness == 0.0, "The sheltered tailor got wet")
	check(walker != null, "Crowd remained dry outside")
	if walker:
		var human: Node3D = walker.actor.human
		await Visit.at(road, walker.global_position + Vector3.RIGHT * 3)
		await step_for(14)
		check(human.wetness > 0.5, "Outfit dried when the camera moved closer")
		if camera:
			var coat: MeshInstance3D = human.skeleton.get_node("Livery")
			var far: MeshInstance3D = walker.actor.detail._far[0]
			for part in [coat, far]:
				check(float(part.get_instance_shader_parameter("rain_wetness")) >= 0.5,
						"Missing rain on " + part.name)
		var eye := walker.to_global(Vector3(.56, 1.46, -2.22))
		await capture("rain-resident", eye, walker.global_position + Vector3.UP * 1.19)
		road.set_street_time(0.0, true)
		await step_for(17)
		check(human.wetness < 1.0 and human.wetness > 0.0, "No gradual drying on a resident")
	road.set_street_time(road.weather.ends[1] + 35.0, true)
	var gate := town.get_node("Pass") as Node3D
	if gate:
		await shelter("vault", gate.global_position, Vector3.FORWARD)
	else:
		check(false, "Missing Highhaven pass")
	if not failed:
		print("PASS: localized awning and gate cover, exposed rain and wet residents at both distances")
	road.queue_free()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
