extends RefCounted
## Sample the worn blend shapes in the avatar's bind space, before posing.

const Finish := preload("res://player/armor/finish.gd")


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


# Simplifying the entire coat at once loses whole rows of scales and
# the pale cross. Give the outer surfaces their own vertex budgets.
static func coat(src: PackedVector3Array, normal: PackedVector3Array, faces: PackedInt32Array,
		ink: PackedColorArray, edge: PackedVector2Array) -> PackedInt32Array:
	var panels := {}
	for k in range(0, faces.size(), 3):
		var code := ink[faces[k]].a8
		var kind := code % 16
		# Retain the crowns of the scales. Their 3 mm return edges
		# face neighbouring plates and are subpixel beyond 13 metres.
		if code == (Finish.PLATE | Finish.CORDED) and (edge[faces[k]].x < 0
				or edge[faces[k + 1]].x < 0 or edge[faces[k + 2]].x < 0):
			continue
		if not panels.has(kind):
			panels[kind] = PackedInt32Array()
		for j in 3:
			panels[kind].append(faces[k + j])
	var out := PackedInt32Array()
	for kind in panels:
		var group: PackedInt32Array = panels[kind]
		if kind != Finish.LINEN and group.size() > 480:
			var keep := .43 if kind == Finish.PLATE else (.30 if kind == Finish.BARK else .19)
			group = simplify(src, normal, group, keep)
		out.append_array(group)
	return out
