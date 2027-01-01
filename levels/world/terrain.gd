extends RefCounted

const Layout := preload("res://levels/world/valley_layout.gd")
const Wind := preload("res://levels/world/wind.gd")
const Grass := preload("res://levels/world/grass.gd")
const Ground := preload("res://levels/world/ground.gdshader")
const River := preload("res://levels/world/river.gdshader")
const Reflection := preload("res://levels/world/river_reflection.gd")
const WIDTH := Layout.HALF_X * 2 + 1
const DEPTH := Layout.HALF_Z * 2 + 1


static func build(root: Node3D, plan: Layout, reflection: Reflection, grass: ShaderMaterial) -> void:
	var vertices := PackedVector3Array()
	var road := PackedVector2Array()
	var vegetation := PackedVector2Array()
	var indices := PackedInt32Array()
	var heights := PackedFloat32Array()
	for z in range(-Layout.HALF_Z, Layout.HALF_Z + 1):
		for x in range(-Layout.HALF_X, Layout.HALF_X + 1):
			var y := plan.height(x, z)
			heights.append(y)
			var i := vertices.size()
			vertices.append(Vector3(x, y, z))
			road.append(Vector2(plan.lane_distance(x, z), plan.bank_distance(x, z)))
			vegetation.append(Vector2(plan.forest(x, z), float(plan.is_farm(x, z))))
			if z < Layout.HALF_Z and x < Layout.HALF_X:
				indices.append_array(PackedInt32Array([i, i + 1, i + WIDTH, i + WIDTH, i + 1, i + WIDTH + 1]))
	var tints := PackedColorArray()
	var normals := grid_normals(vertices, WIDTH, tints)
	var ground := surface(vertices, indices, road, vegetation, Ground, tints, normals)
	ground.name = "Terrain"
	ground.material_override.set_shader_parameter("water_level", Layout.WATER_LEVEL)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ground)
	ground.add_to_group(Wind.GROUP)
	var map := HeightMapShape3D.new()
	map.map_width = WIDTH
	map.map_depth = DEPTH
	map.map_data = heights
	Grass.new(grass).plant(root, plan, map)
	var collision := CollisionShape3D.new()
	collision.shape = map
	var body := StaticBody3D.new()
	body.name = "Hills"
	body.set_meta(&"footstep_surface", plan.footstep_surface)
	body.add_child(collision)
	ground.add_child(body)
	for crossing in plan.crossings:
		water(root, func(x): return plan.river_z(crossing, x), Layout.RIVER_END_X, reflection)


static func water(root: Node3D, river_z: Callable, extent: int, reflection: Reflection) -> void:
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for x in range(-extent, extent + 1):
		var z: float = river_z.call(x)
		var i := vertices.size()
		# Let the rising banks occlude the edges of the ribbon.
		for offset in [-Layout.RIVER_HALF_WIDTH, Layout.RIVER_HALF_WIDTH]:
			vertices.append(Vector3(x, Layout.WATER_LEVEL, z + offset))
			uv.append(Vector2(x, offset))
		if x < extent:
			indices.append_array(PackedInt32Array([i, i + 2, i + 1, i + 1, i + 2, i + 3]))
	var stream := surface(vertices, indices, uv, PackedVector2Array(), River)
	stream.name = "River"
	stream.layers = Reflection.WATER_MASK
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stream, true)
	reflection.include_river(stream)


# Use central differences from the existing collision grid. North Road supplies
# one extra sample along each shared edge so its strips light identically.
# Alpha carries local concavity into the material, independent of sun shadows.
static func grid_normals(vertices: PackedVector3Array, columns: int, tints: PackedColorArray,
		border := Callable()) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	var step := vertices[1].x - vertices[0].x
	if tints.is_empty():
		tints.resize(vertices.size())
		tints.fill(Color.BLACK)
	for i in vertices.size():
		var p := vertices[i]
		var col := i % columns
		var left := vertices[i - 1].y if col > 0 else p.y
		var right := vertices[i + 1].y if col + 1 < columns else p.y
		var north := vertices[i - columns].y if i >= columns else p.y
		var south := vertices[i + columns].y if i + columns < vertices.size() else p.y
		# Cast external heights to the same precision as packed vertices
		# before differencing, including the shared boundary normals.
		if i < columns and border.is_valid():
			north = Vector2(p.x, border.call(p.x, p.z - step)).y
		if i + columns >= vertices.size() and border.is_valid():
			south = Vector2(p.x, border.call(p.x, p.z + step)).y
		normals[i] = Vector3(left - right, step * 2.0, north - south).normalized()
		var hollow := (left + right + north + south - p.y * 4.0) / step
		tints[i].a = 1.0 - 0.39 * smoothstep(0.0, 3.2, hollow)
	return normals


static func surface(vertices: PackedVector3Array, indices: PackedInt32Array, uv: PackedVector2Array,
		uv2: PackedVector2Array, shader: Shader, colors := PackedColorArray(),
		normals := PackedVector3Array()) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	if not normals.is_empty():
		arrays[Mesh.ARRAY_NORMAL] = normals
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var result := MeshInstance3D.new()
	result.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = shader
	if shader == Ground:
		result.add_to_group(&"weather_ground")
		material.set_shader_parameter("grain", preload("res://levels/world/weathering.tres"))
		material.set_shader_parameter("sod", preload("res://assets/world/turf.png"))
		material.set_shader_parameter("soil", preload("res://assets/world/track.png"))
		material.set_shader_parameter("crag_map", preload("res://assets/world/crag.png"))
	result.material_override = material
	return result
