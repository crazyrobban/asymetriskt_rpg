extends RefCounted

const Layout := preload("res://levels/world/valley_layout.gd")
const Wind := preload("res://levels/world/wind.gd")
const Grass := preload("res://levels/world/grass.gd")
const Ground := preload("res://levels/world/ground.gdshader")
const River := preload("res://levels/world/river.gdshader")
const Reflection := preload("res://levels/world/river_reflection.gd")
const WIDTH := Layout.HALF_X * 2 + 1
const DEPTH := Layout.HALF_Z * 2 + 1


static func build(root: Node3D, plan: Layout, reflection: Texture2D) -> void:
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
	var ground := surface(vertices, indices, road, vegetation, Ground)
	ground.name = "Terrain"
	ground.material_override.set_shader_parameter("water_level", Layout.WATER_LEVEL)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ground)
	ground.add_to_group(Wind.GROUP)
	var map := HeightMapShape3D.new()
	map.map_width = WIDTH
	map.map_depth = DEPTH
	map.map_data = heights
	Grass.new().plant(root, plan, map)
	var collision := CollisionShape3D.new()
	collision.shape = map
	var body := StaticBody3D.new()
	body.name = "Hills"
	body.set_meta(&"footstep_surface", plan.footstep_surface)
	body.add_child(collision)
	ground.add_child(body)
	for crossing in plan.crossings:
		water(root, func(x): return plan.river_z(crossing, x), Layout.RIVER_END_X, reflection)


static func water(root: Node3D, river_z: Callable, extent: int, reflection: Texture2D) -> void:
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
	stream.material_override.set_shader_parameter("reflection", reflection)
	stream.material_override.set_shader_parameter("reflection_end", Reflection.REFLECTION_END)
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stream, true)


static func surface(vertices: PackedVector3Array, indices: PackedInt32Array, uv: PackedVector2Array,
		uv2: PackedVector2Array, shader: Shader, colors := PackedColorArray()) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var result := MeshInstance3D.new()
	result.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = shader
	if shader == Ground:
		material.set_shader_parameter("grain", preload("res://levels/world/weathering.tres"))
	result.material_override = material
	return result
