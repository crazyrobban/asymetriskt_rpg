@tool
extends RefCounted
## Cut narrow strips into the existing striking surfaces at import time.
## The two poses share topology, so shadows and blood follow the same chips.
## Each point is (signed edge X, height along the blade, depth) in millimetres.

const CUTS := {
	"sword": [Vector3(32, 354, 7), Vector3(-30, 508, 9), Vector3(-30, 531, 3),
			Vector3(26, 695, 6), Vector3(-22, 813, 4)],
	"greatsword": [Vector3(-56, 441, 10), Vector3(54, 644, 14), Vector3(53, 684, 6),
			Vector3(-50, 934, 16), Vector3(48, 1104, 8), Vector3(-38, 1330, 9)],
	"dagger": [Vector3(-33, 263, 6), Vector3(25, 328, 5), Vector3(-17, 397, 4)],
	"axe": [Vector3(221, 396, 12), Vector3(249, 478, 19), Vector3(254, 508, 6), Vector3(249, 601, 14)],
	"greataxe": [Vector3(-273, 745, 15), Vector3(302, 820, 21), Vector3(-311, 867, 13),
			Vector3(-315, 930, 18), Vector3(310, 980, 14), Vector3(-283, 1061, 13), Vector3(241, 1131, 18)],
	"mace": [Vector3(128, 649, 16), Vector3(-134, 674, 12), Vector3(114, 715, 8)],
	"staff": [Vector3(65, 1024, 13), Vector3(-32, 1096, 14)],
	"shield": [Vector3(-282, 169, 16), Vector3(-281, 145, 7), Vector3(280, 56, 13)],
	"round_shield": [Vector3(-278, 126, 12), Vector3(-293, -86, 13), Vector3(260, 159, 12)],
}

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _codes := PackedVector2Array()
var _indices := PackedInt32Array()


func build(data: Array, item: String) -> Array:
	_points = data[Mesh.ARRAY_VERTEX]
	_normals = data[Mesh.ARRAY_NORMAL]
	_colors = data[Mesh.ARRAY_COLOR]
	_codes = data[Mesh.ARRAY_TEX_UV]
	_indices = data[Mesh.ARRAY_INDEX]
	for cut: Vector3 in CUTS[item]:
		for offset in [-1.17, 0.0, 0.83]:
			_slice(cut, (cut.y + offset * cut.z) * .001)
	var dented := _points.duplicate()
	var bent := _normals.duplicate()
	for i in dented.size():
		var p := dented[i] * 1000.0
		for cut: Vector3 in CUTS[item]:
			var depth := cut.z
			var distance := (p.y - cut.y) / depth
			var falloff := maxf(0.0, 1.0 - absf(distance) / (1.17 if distance < 0 else .83))
			if falloff <= .001:
				continue
			var side := signf(cut.x)
			var weight := clampf(1.0 + (p.x * side - absf(cut.x)) / (1.63 * depth), 0.0, 1.0)
			if weight > 0.0:
				dented[i].x -= side * weight * falloff * depth * .001
				_colors[i].a = 1.0 - weight * falloff
	# Recompute the facets only at the dent. Smooth grips keep their authored normals.
	for i in range(0, _indices.size(), 3):
		var a := _indices[i]
		var b := _indices[i+1]
		var c := _indices[i+2]
		if _colors[a].a == 1.0 and _colors[b].a == 1.0 and _colors[c].a == 1.0:
			continue
		var face := (dented[c]-dented[a]).cross(dented[b]-dented[a]).normalized()
		if face != Vector3.ZERO:
			for j: int in [a, b, c]:
				if _colors[j].a < 1.0:
					bent[j] = face if _normals[j].dot(face) >= 0.0 else -face
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_TEX_UV] = _codes
	data[Mesh.ARRAY_INDEX] = _indices
	var form := []
	form.resize(Mesh.ARRAY_MAX)
	form[Mesh.ARRAY_VERTEX] = dented
	form[Mesh.ARRAY_NORMAL] = bent
	return form


func _slice(cut: Vector3, height: float) -> void:
	var axis := signf(cut.x)
	var inner := (absf(cut.x) - 1.63 * cut.z) * .001
	# A plane through two edges leaves one triangle and a quad. Keep the
	# source winding and separate vertices along sharp material boundaries.
	for i in range(0, _indices.size(), 3):
		var a := _indices[i]
		var b := _indices[i+1]
		var c := _indices[i+2]
		if maxf(axis*_points[a].x, maxf(axis*_points[b].x, axis*_points[c].x)) < inner:
			continue
		var high := _points[a].y > height
		if high == (_points[b].y > height) and high == (_points[c].y > height):
			continue
		if high == (_points[b].y > height):
			var first := c
			c = b
			b = a
			a = first
		elif high == (_points[c].y > height):
			var first := b
			b = c
			c = a
			a = first
		var ab := _split(a, b, height)
		var ac := _split(a, c, height)
		_indices[i] = a
		_indices[i+1] = ab
		_indices[i+2] = ac
		_indices.append_array(PackedInt32Array([ab, b, c, ab, c, ac]))


func _split(a: int, b: int, height: float) -> int:
	var weight := inverse_lerp(_points[a].y, _points[b].y, height)
	_points.append(_points[a].lerp(_points[b], weight))
	_normals.append(_normals[a].lerp(_normals[b], weight).normalized())
	_colors.append(_colors[a])
	_codes.append(_codes[a])
	return _points.size() - 1
