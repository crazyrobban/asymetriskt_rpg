extends RefCounted
## Compose the static proportions with Astrid's sculpt once, offline. Keep the
## four live morphs used by Human.blink and set_focus relative to this face.

const Astrid := preload("res://levels/world/tavern/astrid.gd")
const Appearance := preload("res://characters/appearance.gd")
const LIVE := [&"Eye_Size", &"Blink", &"Focus", &"Lid_Seal"]


static func _bell(x: float, y: float, w: float, h: float) -> float:
	return exp(-x*x/(w*w) - y*y/(h*h))


# UV2 tracks the original face in millimetres, relative to the eye line.
# Zero displacement at the neck seam, eyelids and hairline.
static func _sculpt(p: Vector2) -> Vector3:
	var x := absf(p.x)
	var y := p.y
	var cheek := _bell(x - 44, y + 34, 20, 17)
	var lower := _bell(x - 45, y + 66, 17, 18)
	var nose := _bell(x, y + 44, 11, 9)
	var bridge := _bell(x, y + 26, 10, 11)
	var dimple := _bell(x - 31, y + 73, 4.3, 5.6)
	var smile := _bell(x - 24, y + 77, 12, 9)
	var chin := _bell(x, y + 105, 19, 9)
	var weight := smoothstep(-125.0, -107.0, y) * (1.0 - smoothstep(59.0, 76.0, x))
	weight *= 1.0 - smoothstep(-18.0, -9.0, y)
	var width := 1.2 * cheek - 1.1 * lower
	var height := 1.85 * nose + (2.1 if p.x < 0 else 0.9) * smile + cheek
	var depth := 2.3 * cheek - 0.9 * lower + 2.0 * nose - 1.8 * bridge - 1.45 * dimple + 1.3 * chin
	return Vector3(signf(p.x) * width, height, -depth) * weight


static func bake(face: MeshInstance3D) -> ArrayMesh:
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
		offsets[i] = _sculpt(p) * (0.001 * front)
		var u := Vector3.RIGHT + (_sculpt(p + dx) - _sculpt(p - dx)) * front
		var v := Vector3.UP + (_sculpt(p + dy) - _sculpt(p - dy)) * front
		slopes[i] = Basis(u, v, Vector3.BACK).inverse().transposed()
		# A small beauty mark under one eye, stored in the pigment mask.
		marks[i].r *= 1.0 - 0.92 * front * _bell(p.x + 43, p.y + 32, 2.05, 2.25)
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
	result.resource_name = "Astrid"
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
