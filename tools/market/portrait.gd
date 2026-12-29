extends RefCounted
## Bake one original named portrait. Combine the chosen proportions with
## the sculpt, correct its normals and keep the live eyelid and focus morphs.

const LIVE := [&"Eye_Size", &"Blink", &"Focus", &"Lid_Seal"]


static func bake(face: MeshInstance3D, label: String, sculpt: Callable, pigment: Callable) -> ArrayMesh:
	var source := face.mesh as ArrayMesh
	var parts := source.surface_get_blend_shape_arrays(0)
	assert(source.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	var base := source.surface_get_arrays(0)
	var points: PackedVector3Array = base[Mesh.ARRAY_VERTEX].duplicate()
	var normals: PackedVector3Array = base[Mesh.ARRAY_NORMAL].duplicate()
	var marks: PackedColorArray = base[Mesh.ARRAY_COLOR]
	var landmarks: PackedVector2Array = base[Mesh.ARRAY_TEX_UV2]
	var count := points.size()
	var offsets := PackedVector3Array()
	var slopes: Array[Basis] = []
	offsets.resize(count)
	slopes.resize(count)
	var dx := Vector2(0.5, 0)
	var dy := Vector2(0, 0.5)
	for i in count:
		var p := (landmarks[i] - Vector2(0.5, 1.685)) * 1000.0
		var front := smoothstep(0.62, 0.76, marks[i].g)
		offsets[i] = sculpt.call(p) * (0.001 * front)
		var u: Vector3 = Vector3.RIGHT + (sculpt.call(p + dx) - sculpt.call(p - dx)) * front
		var v: Vector3 = Vector3.UP + (sculpt.call(p + dy) - sculpt.call(p - dy)) * front
		slopes[i] = Basis(u, v, Vector3.BACK).inverse().transposed()
		marks[i].r *= 1.0 - front * float(pigment.call(p))
	for k in parts.size():
		if source.get_blend_shape_name(k) in LIVE:
			continue
		var amount := face.get_blend_shape_value(k)
		if is_zero_approx(amount):
			continue
		var target: PackedVector3Array = parts[k][Mesh.ARRAY_VERTEX]
		var smooth: PackedVector3Array = parts[k][Mesh.ARRAY_NORMAL]
		var original: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
		var original_n: PackedVector3Array = base[Mesh.ARRAY_NORMAL]
		for i in count:
			points[i] += amount * (target[i] - original[i])
			normals[i] += amount * (smooth[i] - original_n[i])
	var result := ArrayMesh.new()
	result.resource_name = label
	result.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var dynamic: Array[Array] = []
	for key in LIVE:
		result.add_blend_shape(key)
		var target: Array = parts[face.find_blend_shape_by_name(key)]
		var v: PackedVector3Array = target[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = target[Mesh.ARRAY_NORMAL]
		var original: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
		var original_n: PackedVector3Array = base[Mesh.ARRAY_NORMAL]
		for i in count:
			v[i] += points[i] - original[i] + offsets[i]
			n[i] = slopes[i] * (n[i] + normals[i] - original_n[i])
		target[Mesh.ARRAY_VERTEX] = v
		target[Mesh.ARRAY_NORMAL] = n
		dynamic.append(target)
	for i in count:
		points[i] += offsets[i]
		normals[i] = slopes[i] * normals[i]
	base[Mesh.ARRAY_VERTEX] = points
	base[Mesh.ARRAY_NORMAL] = normals
	base[Mesh.ARRAY_COLOR] = marks
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base, dynamic)
	var skin := StandardMaterial3D.new()
	skin.resource_name = "Skin"
	result.surface_set_material(0, skin)
	return result
