extends RefCounted
## Sample the worn blend shapes in the avatar's bind space, before posing.


static func surface(piece: MeshInstance3D, surface_id: int) -> Array:
	var source := piece.mesh as ArrayMesh
	var attrs := source.surface_get_arrays(surface_id)
	var points: PackedVector3Array = attrs[Mesh.ARRAY_VERTEX].duplicate()
	var normals: PackedVector3Array = attrs[Mesh.ARRAY_NORMAL].duplicate()
	var shapes := source.surface_get_blend_shape_arrays(surface_id)
	var relative := source.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	for i in shapes.size():
		var mix_value := piece.get_blend_shape_value(i)
		if absf(mix_value) < 0.00001:
			continue
		var positions: PackedVector3Array = shapes[i][Mesh.ARRAY_VERTEX]
		var facing: PackedVector3Array = shapes[i][Mesh.ARRAY_NORMAL]
		for k in points.size():
			points[k] += (positions[k] - (Vector3.ZERO if relative else attrs[Mesh.ARRAY_VERTEX][k])) * mix_value
			if facing.size():
				normals[k] += (facing[k] - (Vector3.ZERO if relative else attrs[Mesh.ARRAY_NORMAL][k])) * mix_value
	attrs[Mesh.ARRAY_VERTEX] = points
	attrs[Mesh.ARRAY_NORMAL] = normals
	return attrs


static func simplify(points: PackedVector3Array, normal: PackedVector3Array, faces: PackedInt32Array,
		fraction: float, minimum := 270) -> PackedInt32Array:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normal
	data[Mesh.ARRAY_INDEX] = faces
	var builder := ImporterMesh.new()
	builder.add_surface(Mesh.PRIMITIVE_TRIANGLES, data)
	builder.generate_lods(60.0, 26.0, [])
	var target := maxi(minimum, roundi(faces.size()*fraction))
	for k in builder.get_surface_lod_count(0):
		var reduced := builder.get_surface_lod_indices(0, k)
		if reduced.size() < target:
			break
		faces = reduced
	return faces
