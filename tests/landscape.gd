extends SceneTree
## Inspect the actual generated chunks, their boundaries and GPU materials.
## The dummy renderer cannot read index, texture or vertex buffers back.

const Visit := preload("res://tests/road_visit.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Road := preload("res://levels/world/north_road/north_road.tscn")
const Strip := preload("res://levels/world/north_road/landscape.gd")
const Valley := preload("res://levels/world/valley.tscn")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("landscape")
var readback := DisplayServer.get_name() != "headless"
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(message)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Rogue") == OK and Slots.select(0), "Cannot create local slot")
	for scene in [Road, Valley]:
		var level = scene.instantiate()
		level.world_seed = 681
		root.add_child(level)
		current_scene = level
		if scene == Road:
			while level.arriving:
				await process_frame
		# Let the weathering texture reach the GPU before replacing the scene.
		for tick in 12:
			await process_frame
		var land := level.get_node("Valley") as Node3D
		if scene == Road:
			var grass := land.get_node("goldfields/Verge").get_child(0) as MultiMeshInstance3D
			var shared := grass.multimesh.mesh.surface_get_material(0)
			# Travel south, in increasing Z, following the mesh vertex order.
			var seam := {}
			for i in range(Route.ZONES.size() - 1, -1, -1):
				if not level.stream.resident.has(i):
					await Visit.section(level, maxi(i - 1, 0))
				var section: Node3D = level.stream.resident[i]
				if section.name == &"thornwood":
					var forest := section.get_node("Verge").get_child(0) as MultiMeshInstance3D
					check(shared == forest.multimesh.mesh.surface_get_material(0), "Duplicated grass uniforms")
					check(section.has_node("Fern"), "Missing woodland ferns")
				var terrain := section.get_node("Terrain") as MeshInstance3D
				check_ground(terrain)
				check_trees(section)
				var parts := [terrain] + terrain.find_children("Band*", "MeshInstance3D", false, false)
				check(parts.size() * Strip.BAND == Strip.ROWS - 1, "Missing terrain rows")
				for part: MeshInstance3D in parts:
					check(part.material_override == terrain.material_override, "Duplicated terrain material")
					if readback:
						seam = check_band(part, seam, level.plan.cave.entrance)
		else:
			check_ground(land.get_node("Terrain"))
		if scene == Road:
			await Visit.section(level, 3)
		var mirror := level.get_node("RiverReflection") as SubViewport
		var point: Vector2 = level.plan.crossings[0]
		mirror.splash(Vector3(point.x + 4.0, 1.35, point.y))
		await process_frame
		var light := lighting(level)
		var old_land: WeakRef = weakref(land)
		await level.generate(42)
		await process_frame
		check(old_land.get_ref() == null, "Old landscape retained after reroll")
		if scene == Road:
			await Visit.section(level, 3)
		var rivers: Array[Node] = level.get_node("Valley").find_children("River*", "MeshInstance3D", true, false)
		check(rivers.size() == 2, "River count changed on reroll")
		for stream in rivers:
			for ring in stream.material_override.get_shader_parameter("rings"):
				check(ring == Vector4.ZERO, "Reroll retained a wake from the previous river")
		check(lighting(level) != light, "Lighting never changes with the seed")
		await level.generate(681)
		if scene == Road:
			await Visit.section(level, 3)
		for tick in 5:
			await process_frame
		check(lighting(level) == light, "Lighting did not replay")
		await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: terrain bands, ground contact maps, daylight replay and reroll cleanup")
		if readback:
			print("PASS: rendered vertices, normals, cavity and texture readback at every join")
	quit(1 if failed else 0)


func lighting(level: Node) -> Array:
	var environment: Environment = level.get_node("WorldEnvironment").environment
	var sky := environment.sky.sky_material as ShaderMaterial
	check(sky != null and sky.get_shader_parameter("clouds") is Texture2D, "Missing cloud layers")
	# Walking all ten sections takes longer than jumping straight to section
	# three. Compare the same seed at the same two times in the forecast.
	var z: float = level.player.position.z if level.scene_file_path == Road.resource_path else 0.0
	level._weather_at(0.0, z)
	var clear := environment.fog_light_color
	level._weather_at(level.weather.ends[1] + 1.0, z)
	check(clear != environment.fog_light_color, "Rain did not change the valley haze")
	return [level.get_node("Sun").rotation, clear, environment.fog_light_color,
			sky.get_shader_parameter("offset"), sky.get_shader_parameter("cover")]


func check_trees(section: Node3D) -> void:
	var space := section.get_world_3d().direct_space_state
	var query := PhysicsPointQueryParameters3D.new()
	var cylinders := {}
	for patch: StaticBody3D in section.get_node("Trunks").get_children():
		var owners := patch.get_shape_owners()
		for id in owners:
			var pose := patch.shape_owner_get_transform(id)
			var p := pose.origin
			cylinders[Vector2(p.x, p.z)] = pose
			# Check actual physics registration on the inside and outside
			# of a scaled trunk, even with no renderer to read meshes back.
			if id == owners[0]:
				for offset in [0.20, 0.28]:
					query.position = p + pose.basis.x * offset
					var hit := space.intersect_point(query).any(func(result): return result.collider == patch)
					check(hit == (offset < 0.24), "Wrong trunk collision at %s" % p)
	if not readback:
		return
	for kind in ["Spruce", "Fir", "Oak", "Birch", "Blossom", "Apple"]:
		for group in section.find_children(kind + "*", "MultiMeshInstance3D", false, false):
			var batch: MultiMesh = group.multimesh
			for i in batch.instance_count:
				var tree := batch.get_instance_transform(i)
				var key := Vector2(tree.origin.x, tree.origin.z)
				if not cylinders.has(key):
					check(false, "Missing tree collider at %s" % tree.origin)
					return
				var trunk: Transform3D = cylinders[key]
				check(is_equal_approx(trunk.basis.y.y, tree.basis.y.y)
						and absf(trunk.origin.y - tree.origin.y - tree.basis.y.y * 1.85) < 0.001,
						"Trunk height or scale differs from its tree at %s" % key)
				cylinders.erase(key)
	check(cylinders.is_empty(), "Orphan tree collision in " + section.name)


func check_ground(terrain: MeshInstance3D) -> void:
	var material := terrain.material_override as ShaderMaterial
	for uniform in ["shade_map", "sod", "soil", "crag_map"]:
		check(material.get_shader_parameter(uniform) is Texture2D, "Missing terrain input " + uniform)
	var shade: Texture2D = material.get_shader_parameter("shade_map")
	var area: Vector4 = material.get_shader_parameter("bounds")
	check(shade.get_size().aspect() == Vector2(area.z, area.w).aspect(), "Contact map stretched")
	if readback:
		var image := shade.get_image()
		check(image.get_format() == Image.FORMAT_R8 and image.has_mipmaps(), "Contact texture cost changed")
		var pixels := image.get_data()
		var shade_found := false
		for i in range(0, pixels.size(), 13):
			if pixels[i] < 190:
				shade_found = true
				break
		check(pixels.has(255) and shade_found, "Expected exposed terrain and shaded foundations")


func check_band(part: MeshInstance3D, seam: Dictionary, entrance: Vector3) -> Dictionary:
	var data := part.mesh.surface_get_arrays(0)
	var columns := Strip.COLUMNS
	var count := columns * (Strip.BAND + 1)
	check(count < 65536 and data[Mesh.ARRAY_VERTEX].size() == count, "Index no longer fits 16 bits")
	# The cave cuts eight cells across and four rows deep. Count only the
	# rows in this band, including seeds where the entrance crosses a seam.
	var north: float = data[Mesh.ARRAY_VERTEX][0].z
	var start := roundi((entrance.z - 4.0 - north) / Strip.STEP)
	var rows := clampi(start + 4, 0, Strip.BAND) - clampi(start, 0, Strip.BAND)
	var cells := (columns - 1) * Strip.BAND - 8 * rows
	check(data[Mesh.ARRAY_INDEX].size() == cells * 6, "Wrong terrain cutout at " + str(part.get_path()))
	var edge := {}
	for channel in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		var buffer = data[channel]
		if not seam.is_empty():
			check(seam[channel] == buffer.slice(0, columns), "Mismatched surface channel %d at %s" %
					[channel, part.get_path()])
		edge[channel] = buffer.slice(count - columns)
	return edge
