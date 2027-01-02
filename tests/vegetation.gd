extends SceneTree
## Exercise real valley batches without writing any player settings.

const Valley := preload("res://levels/world/valley.tscn")
const Layout := preload("res://levels/world/valley_layout.gd")
const GrassWind := preload("res://levels/world/grass.gdshader")
const TreeWind := preload("res://levels/world/tree.gdshader")
# The headless display uses a dummy renderer with no MultiMesh buffer readback.
var readback := DisplayServer.get_name() != "headless"
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	var prefs := root.get_node("Preferences")
	prefs.values.grass = false
	var level := Valley.instantiate()
	level.world_seed = 681
	root.add_child(level)
	current_scene = level
	await process_frame
	var meadow := level.get_node("Valley/Meadow")
	check(not meadow.visible and meadow.get_child_count() == 0, "Disabled grass built batches")
	prefs.values.grass = true
	prefs.applied.emit()
	check(level._airborne.is_visible_in_tree(), "Missing airborne particles when grass is on")
	var signature := inspect_valley(level)
	if readback and OS.has_environment("RPG_CAPTURES"):
		await view_fields(level)
	var first := meadow.get_child(0)
	var terrain: ShaderMaterial = level.get_node("Valley/Terrain").material_override
	check(terrain.get_shader_parameter("distant_grass"), "Distant meadow disabled")
	check_grass(level, first)
	if readback:
		await check_contact_frames(level)
	prefs.values.grass = false
	prefs.applied.emit()
	check(not level._airborne.is_visible_in_tree(), "Disabling grass left airborne particles active")
	check(not terrain.get_shader_parameter("distant_grass"), "Distant grass ignored preferences")
	check(not first.is_visible_in_tree(), "Grass was not hidden")
	for kind in ["Spruce", "Fir", "Oak", "Birch", "Fern", "Wheat", "Flowers", "Reeds"]:
		var node: MultiMeshInstance3D = level.get_node("Valley/" + kind)
		check(node.is_visible_in_tree(), "Grass toggle hid " + kind)
		if kind not in ["Wheat", "Flowers", "Reeds"]:
			var mesh := node.multimesh.mesh as ArrayMesh
			var canopy := mesh.surface_get_material(0) as ShaderMaterial
			check(canopy.shader == TreeWind, "Static " + kind)
			check(canopy.get_shader_parameter("bark") is Texture2D and
					canopy.get_shader_parameter("foliage") is Texture2D, "Missing textures on " + kind)
			if readback:
				var arrays := mesh.surface_get_arrays(0)
				check(arrays[Mesh.ARRAY_VERTEX].size() == arrays[Mesh.ARRAY_TEX_UV].size(),
						"Unmapped tree branches on " + kind)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var last := -1
				for index in indices:
					last = maxi(last, index)
				check(last >= 0 and last < arrays[Mesh.ARRAY_VERTEX].size() - 1,
						"Tree proxy included in close-up mesh on " + kind)
	prefs.values.grass = true
	prefs.applied.emit()
	check(first.is_visible_in_tree() and first == meadow.get_child(0), "Grass tiles were replaced")
	for value in [42, 91273, 681]:
		level.generate(value)
		var replay := inspect_valley(level)
		check((replay == signature) == (value == 681), "Layout or wind phase not seed-dependent")
	if not failed:
		print("PASS: grass contact, banks, seed replay, wind materials and grass toggle")
		if readback:
			print("PASS: farm edges, clear paths and rivers, and per-instance wind phases")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_grass(level: Node, first: MultiMeshInstance3D) -> void:
	var meadow := first.multimesh.mesh
	var material := meadow.surface_get_material(0) as ShaderMaterial
	check(material.get_shader_parameter("tussock") is Texture2D, "Missing meadow texture")
	if readback:
		var data := meadow.surface_get_arrays(0)
		var blades := 0
		var clumps := 0
		for index in data[Mesh.ARRAY_INDEX]:
			if data[Mesh.ARRAY_TEX_UV][index].x > 0.5:
				clumps += 1
			else:
				blades += 1
		check(blades > 0 and clumps > 0, "Solid and cutout grass must coexist")
	# A short step bends a strip, then the stalks rise as the player stops.
	var origin: Vector3 = level.player.position
	level.player.position += Vector3.RIGHT * 0.75
	level._brush_grass(1.0 / 60)
	var feet: Vector3 = material.get_shader_parameter("walker")
	var trail: Vector3 = material.get_shader_parameter("trail")
	check(feet == level.player.position and trail.x < feet.x, "Missing response to a short step")
	for kind in ["Wheat", "Shrub", "Barley", "Flax", "Reeds", "Fern"]:
		var stalk: ShaderMaterial = level._plants.meshes[kind].surface_get_material(0)
		var contacts: PackedVector4Array = stalk.get_shader_parameter("brush")
		check(stalk.get_shader_parameter("walker_count") == 1 and contacts.size() == 8
				and is_equal_approx(contacts[0].x, feet.x) and contacts[0].w > 0.36 and contacts[1].x < feet.x,
				"Missing contact on " + kind)
	level._brush_grass(1.0)
	check(level._plants.brush[0].w == 0.0, "Crops stayed bent after a stop")
	level._brush_grass(0.5)
	var settled: Vector3 = material.get_shader_parameter("trail")
	check(feet.distance_to(settled) < 0.06, "Bent grass did not recover")
	level.player.position += Vector3.RIGHT * 14
	level._brush_grass(1.0 / 60)
	check(material.get_shader_parameter("trail") == level.player.position, "Teleport left a long grass trail")
	level.player.position = origin
	level._brush_grass(0.0)


# Compare two identical batches on the same frame so wind and plant phase
# cancel out. Only the fourth member of the party is near the actual stalks.
func check_contact_frames(level: Node) -> void:
	var views: Array[SubViewport] = []
	var crops: Array[MultiMeshInstance3D] = []
	for i in 2:
		var view := SubViewport.new()
		view.own_world_3d = true
		view.size = Vector2i(232, 232)
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var eye := Camera3D.new()
		eye.projection = Camera3D.PROJECTION_ORTHOGONAL
		eye.size = 2.64
		eye.position = Vector3(0, 1.16, 5)
		view.add_child(eye)
		var crop := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.instance_count = 1
		batch.set_instance_transform(0, Transform3D.IDENTITY)
		crop.multimesh = batch
		view.add_child(crop)
		views.append(view)
		crops.append(crop)
	var party := []
	for i in 4:
		var walker := Node3D.new()
		level.add_child(walker)
		walker.position = Vector3(19 + i, 0, 0)
		party.append(walker)
	level.set_process(false)
	for kind in ["Wheat", "Shrub"]:
		var mesh: ArrayMesh = level._plants.meshes[kind]
		for crop in crops:
			crop.multimesh.mesh = mesh
		var control := mesh.surface_get_material(0).duplicate() as ShaderMaterial
		control.set_shader_parameter("walker_count", 0)
		crops[0].material_override = control
		for x in [-1.23, -0.29, 9.0]:
			party[3].position.x = x
			level._plants.bend(party, 1.0 / 60.0)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if x < -1:
				continue
			var source := views[0].get_texture().get_image()
			var contact := views[1].get_texture().get_image()
			var changed := 0
			for y in source.get_height():
				for u in source.get_width():
					if absf(source.get_pixel(u, y).a - contact.get_pixel(u, y).a) > 0.4:
						changed += 1
			print(kind, " at ", x, " changed ", changed, " silhouette pixels")
			check(changed > 200 if x < 0 else changed < 15, "Contact or recovery failed for " + kind)
	for visitor in party:
		visitor.queue_free()
	for view in views:
		view.queue_free()
	level.set_process(true)
	level._brush_grass(0.0)
	await process_frame


func inspect_valley(level: Node) -> Array:
	var meadow := level.get_node("Valley/Meadow")
	var plan: Layout = level.plan
	var count := 0
	var edges := 0
	var field_a := plan.fields[0].grow(2.0)
	var field_b := plan.fields[1].grow(2.0)
	var signature := []
	var min_phase := 1.0
	var max_phase := 0.0
	for tile in meadow.get_children():
		var batch: MultiMesh = tile.multimesh
		check(batch.use_custom_data and batch.mesh.surface_get_material(0).shader == GrassWind,
				"Missing wind data or shader")
		check(tile.visibility_range_end >= 101 and batch.instance_count <= 4096, "Unbounded tile")
		count += batch.instance_count
		if not readback:
			signature.append(batch.instance_count)
			continue
		var phase := batch.get_instance_custom_data(0).r
		min_phase = minf(min_phase, phase)
		max_phase = maxf(max_phase, phase)
		signature.append([batch.instance_count, batch.get_instance_transform(0), phase])
		for i in batch.instance_count:
			var p := batch.get_instance_transform(i).origin
			if plan.road_distance(p.x, p.z) < Layout.ROAD_HALF or plan.footpath(p.x, p.z) < 1.12 \
					or plan.bank_distance(p.x, p.z) < 5.0 or p.y <= Layout.WATER_LEVEL or plan.is_farm(p.x, p.z):
				check(false, "Grass on a path, river or farm at %s, seed %d" % [p, plan.seed_value])
				return []
			if field_a.has_point(Vector2(p.x, p.z)) or field_b.has_point(Vector2(p.x, p.z)):
				edges += 1
	print("Seed ", plan.seed_value, " grass tufts ", count, ", tiles ", meadow.get_child_count())
	check(count > 50000, "Insufficient meadow coverage")
	if readback:
		check(edges > 100, "Missing field edge grass")
		check(max_phase - min_phase > 0.5, "Wind phases too similar")
	return signature


func view_fields(level: Node) -> void:
	var camera := Camera3D.new()
	level.add_child(camera)
	camera.make_current()
	camera.fov = 49
	var centre: Vector2 = level.plan.fields[0].get_center()
	var spot := Vector3(centre.x, 3.09, centre.y)
	level.player.position = spot
	level.player.model.rotation.y = PI
	level.player.orbit.rotation.y = PI
	camera.global_position = spot + Vector3(1.65, 2.71, 2.87)
	camera.look_at(spot + Vector3.UP * 0.79)
	for kind in ["wheat", "meadow"]:
		if kind == "meadow":
			camera.global_position = spot + Vector3(0, 9.0, 24.0)
			camera.look_at(spot + Vector3.FORWARD * 20.0)
		for frame in 7:
			await RenderingServer.frame_post_draw
		var path := OS.get_environment("RPG_CAPTURES").path_join(kind + ".png")
		check(root.get_texture().get_image().save_png(path) == OK, "Could not capture plants")
	camera.queue_free()
