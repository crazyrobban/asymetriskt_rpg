extends "res://levels/world/geometry.gd"
## Reusable wind-bent patches for the verges, crops and river margins.

const Stems := preload("res://levels/world/stems.gdshader")
const HERB := Color("587327")
const PETALS := [Color("fff1bf"), Color("a487d8"), Color("ec883e"), Color("6650bd")]


func _plant() -> ArrayMesh:
	var result := mesh()
	var material := ShaderMaterial.new()
	material.shader = Stems
	result.surface_set_material(0, material)
	return result


func _stalk(p: Vector3, top: Vector3, width: float, tint: Color) -> void:
	for dir: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var w := dir * width
		quad(p - w, p + w, top + w * 0.48, top - w * 0.48, tint)


func _blossom(p: Vector3, radius: float, shade: Color) -> void:
	var turn := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(0.13, 0.86))
	var curved := shade.a < 0.9
	var petals := _rng.randi_range(5, 8)
	for j in petals:
		var dir := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * j / petals)
		var across := turn.y.cross(dir) * radius * (2.47 / petals)
		var rise := turn.y * radius * _rng.randf_range(0.35, 0.67)
		var bud := p + dir * radius * 0.67 + rise * 0.76
		var tip := p + dir * radius + rise
		var color := shade.darkened(_rng.randf_range(0, 0.15))
		if curved:
			# Curl the wide ends of the meadow flowers up toward the sun.
			var rim := across * 0.7
			var edge := tip - rise * 0.09
			quad(p, bud + across, edge + rim, tip, color)
			quad(p, tip, edge - rim, bud - across, color.lightened(0.11))
		else:
			# Dense flax fields keep their two-triangle petals.
			triangle(p, bud + across, tip, color)
			triangle(p, tip, bud - across, color.lightened(0.09))
	var heart := Color("f6ae22", 0.64 if curved else 1.0)
	var c := p + turn.y * radius * 0.21
	var u := turn.x * radius * 0.31
	if not curved:
		var v := turn.z * radius * 0.31
		quad(c - u - v, c + u - v, c + u + v, c - u + v, heart)
	else:
		var tip := c + turn.y * radius * 0.17
		for i in 6:
			var end := u.rotated(turn.y, TAU / 6.0)
			triangle(c + u, c + end, tip, heart)
			u = end


func _distant_flower(p: Vector3, radius: float, shade: Color) -> void:
	var a := Vector3.RIGHT * radius
	var b := Vector3(0, radius * 0.56, radius)
	quad(p - a, p - b, p + a, p + b, shade)


# A single pair of wings folded about the stem axis by the vertex shader.
# Only a small fraction of near flower clumps show a visiting butterfly.
func _butterfly() -> void:
	var edge := Color("472922", 0.21)
	for sign_x: int in [-1, 1]:
		var across := Vector3.RIGHT * sign_x
		var bud := Vector3.FORWARD * 0.024
		var top := across * 0.073 + Vector3.FORWARD * 0.056
		var elbow := across * 0.078 + Vector3.FORWARD * 0.013
		var bottom := across * 0.048 + Vector3.BACK * 0.046
		var tail := Vector3.BACK * 0.028
		quad(bud, top, elbow, tail, edge)
		triangle(tail, elbow, bottom, edge)
		for y: float in [-0.002, 0.002]:
			var offset := Vector3.UP * y
			quad(offset + bud, offset + top * 0.84, offset + elbow * 0.82,
					offset + tail * 0.43, Color("ffae25", 0.21))
			triangle(offset + tail * 0.66, offset + elbow * 0.67,
					offset + bottom * 0.85, Color("da5d15", 0.21))
	beam(Vector3.FORWARD * 0.04, Vector3.BACK * 0.034, 0.012, edge)


func flowers() -> ArrayMesh:
	var heads: Array[Vector3] = []
	for i in 5:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var p := out * 0.17 - Vector3.UP * 0.19
		var top := p + Vector3(0, _rng.randf_range(0.51, 0.82), 0) + out * 0.14
		heads.append(top)
		_stalk(p, top, 0.009, HERB)
		for j in 3:
			var mid := p.lerp(top, 0.37 + 0.15 * j)
			var dir := out.rotated(Vector3.UP, j * 2.4)
			var side := dir.cross(Vector3.UP) * 0.039
			var edge := mid + dir * 0.093 + Vector3.UP * 0.092
			quad(mid, edge - side, mid + dir * 0.18 + Vector3.UP * 0.11, edge + side, Color("7a922c"))
		_blossom(top, _rng.randf_range(0.059, 0.092), Color(PETALS[i % PETALS.size()], 0.81))
	_butterfly()
	begin_proxy(0.037)
	for i in heads.size():
		var top := heads[i]
		var side := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 0.024
		triangle(top - side - Vector3.UP * 0.68, top + side - Vector3.UP * 0.68, top, HERB)
		_distant_flower(top, 0.089, Color(PETALS[i % PETALS.size()], 0.81))
	return _plant()


func sheaf(kind: String) -> ArrayMesh:
	var stalks: Array[Vector3] = []
	var heads: Array[Vector3] = []
	var flax := kind == "Flax"
	var barley := kind == "Barley"
	var stem := Color("95823d") if barley else Color("c09544")
	var ear := Color("dec058") if barley else Color("edc476")
	for i in (6 if flax else 10):
		var p := Vector3(_rng.randf_range(-0.31, 0.31), -0.07, _rng.randf_range(-0.28, 0.28))
		var tall := _rng.randf_range(0.65, 0.92)
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var top := p + out * 0.073 + Vector3.UP * tall
		stalks.append(p)
		heads.append(top)
		if flax:
			_stalk(p, top, 0.019, HERB)
			_blossom(top, 0.084, Color("7970d6").lightened(_rng.randf_range(0, 0.31)))
		else:
			var tip := top + out * (0.193 if barley else 0.068) + Vector3.UP * (0.11 if barley else 0.21)
			var w := out.cross(Vector3.UP) * 0.036
			quad(p - w, p + w, top + w * 0.3, top - w * 0.3, stem)
			triangle(p - out * 0.036, p + out * 0.036, top, stem.darkened(0.08))
			quad(top - w * 0.5, top + w * 0.5, tip + w, tip - w, ear)
			triangle(tip - w, tip + w, tip + (tip - top) * 0.53, ear.lightened(0.09))
			var leaf := p.lerp(top, 0.6)
			triangle(leaf - w, leaf + w, leaf + Vector3.UP * 0.14 - out * 0.21, stem.lightened(0.16))
			triangle(tip - out * 0.03, tip + out * 0.03, tip + (tip - top) * 0.76, ear)
	begin_proxy(0.034)
	for i in heads.size():
		var p := stalks[i]
		var top := heads[i]
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var w := out.cross(Vector3.UP) * (0.038 if flax else 0.069)
		triangle(p - w, p + w, top + (Vector3.ZERO if flax else Vector3.UP * 0.2), HERB if flax else stem)
		if flax:
			_distant_flower(top, 0.099, Color("9896ef"))
		else:
			triangle(top - w, top + w, top + out * (0.22 if barley else 0.07) + Vector3.UP * 0.3, ear)
	return _plant()


func reeds() -> ArrayMesh:
	for i in 14:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var p := dir * _rng.randf_range(0.11, 0.47) - Vector3.UP * 0.42
		var w := dir.cross(Vector3.UP) * 0.049
		var top := p + dir * 0.26 + Vector3.UP * _rng.randf_range(1.02, 1.75)
		triangle(p - w, p + w, top + dir * 0.23, HERB.lightened(0.18 * (i % 2)))
		if i % 4 == 0:
			_stalk(p, top, 0.021, HERB)
			_stalk(top - Vector3.UP * 0.12, top + Vector3.UP * 0.21, 0.048, Color("7a4222"))
	return _plant()
