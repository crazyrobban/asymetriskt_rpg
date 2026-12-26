extends RefCounted
## Each species shares one mesh. Build the crowns independently of the placement RNG.
const Geo := preload("res://levels/world/geometry.gd")
const Wind := preload("res://levels/world/tree.gdshader")
const BARK := Color("69432e")

var _rng := RandomNumberGenerator.new()
var _wind := ShaderMaterial.new()


func _init() -> void:
	_rng.seed = 73
	_wind.shader = Wind


func _finish(tree: Geo) -> ArrayMesh:
	var mesh := tree.mesh()
	mesh.surface_set_material(0, _wind)
	return mesh


func _limb(tree: Geo, a: Vector3, b: Vector3, start: float, end: float, bark: Color, sides := 6) -> void:
	var axis := (b - a).normalized()
	var normal := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.UP).normalized()
	for i in sides:
		var u := normal.rotated(axis, TAU * i / sides)
		var v := normal.rotated(axis, TAU * (i + 1) / sides)
		tree.quad(a + u * start, a + v * start, b + v * end, b + u * end,
				bark.darkened(_rng.randf_range(0.0, 0.20)))


func _trunk(tree: Geo, height: float, width: float, bark: Color) -> void:
	_limb(tree, Vector3.DOWN * 0.85, Vector3.UP * 0.7, width * 1.65, width, bark, 8)
	_limb(tree, Vector3.UP * 0.7, Vector3.UP * height, width, 0.06, bark, 8)
	for i in 5:
		var root := Vector3.RIGHT.rotated(Vector3.UP, i * 1.27) * _rng.randf_range(0.55, 1.02)
		_limb(tree, Vector3.UP * 0.49, root - Vector3.UP * 0.23, width * 0.64, 0.065, bark, 4)


func conifer(spruce: bool) -> ArrayMesh:
	var tree := Geo.new()
	var tint := Color("216151") if spruce else Color("447c48")
	var height := 10.2 if spruce else 8.4
	_trunk(tree, height - 1.0, 0.25, BARK)
	# Stagger the fans around the trunk. Each has a raised spine and drooping tips.
	var tiers := 8 if spruce else 6
	for i in tiers:
		var t := float(i) / tiers
		var r := (1.97 if spruce else 2.45) * (1.0 - t * 0.79)
		var center := Vector3.UP * lerpf(2.15, height - 0.9, t)
		var green := tint.darkened(0.18 * (1 - t)).lightened(0.10 * t)
		var count := 8 if i < 4 else 6
		for j in count:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / count + i * 2.4)
			var span := r * _rng.randf_range(0.82, 1.18)
			var side := dir.cross(Vector3.UP) * span * 0.43
			var edge := center + dir * span * 0.67
			var left := edge - side
			var right := edge + side
			var tip := center + dir * span - Vector3.UP * _rng.randf_range(0.06, 0.45)
			var ridge := center + dir * span * 0.54 + Vector3.UP * 0.48
			var apex := center + Vector3.UP * (0.95 + r * 0.49)
			var shade := green.darkened(_rng.randf_range(0.0, 0.18))
			tree.triangle(apex, ridge, left, shade)
			tree.triangle(apex, right, ridge, shade.lightened(0.04))
			tree.triangle(ridge, tip, left, shade.lightened(0.045))
			tree.triangle(ridge, right, tip, shade)
			tree.triangle(center, left, tip, shade.darkened(0.31))
			tree.triangle(center, tip, right, shade.darkened(0.25))
		tree.crown(center + Vector3.UP * 0.44, Vector3(r * 0.62, 1.18, r * 0.62), green, true, 6)
	var peak := Vector3.UP * (height - 0.55)
	tree.crown(peak, Vector3(0.55, 1.23, 0.55), tint.lightened(0.09), true)
	return _finish(tree)


func broadleaf(birch: bool) -> ArrayMesh:
	var tree := Geo.new()
	var bark := Color("d9d3b6") if birch else BARK
	var tint := Color("cf9428") if birch else Color("789a36")
	var width := 0.19 if birch else 0.31
	var height := 8.3 if birch else 6.7
	_trunk(tree, height, width, bark)
	if birch:
		for i in 12:
			var y := 0.82 + i * 0.29
			var radius := lerpf(width, 0.06, (y - 0.7) / (height - 0.7))
			var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
			var mark := Vector3.UP * y + dir * (radius * 0.93)
			tree.box(mark, Vector3(0.04, 0.052, radius), Color("524739"), Basis(Vector3.UP, i * 2.4))
	for i in 8:
		var t := i / 8.0
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var span := _rng.randf_range(1.7, 2.45) * (1 - 0.46 * t) * (0.66 if birch else 1.0)
		var fork := Vector3.UP * (1.85 + t * (height - 2.8))
		var elbow := fork + dir * span * 0.52 + Vector3.UP * 0.66
		var top := fork + dir * span + Vector3.UP * _rng.randf_range(1.45, 2.04)
		var twig := top + dir.cross(Vector3.UP) * 0.85 - Vector3.UP * 0.49
		_limb(tree, fork, elbow, width * 0.56, width * 0.39, bark, 5)
		_limb(tree, elbow, top, width * 0.42, 0.045, bark, 5)
		_limb(tree, elbow, twig, width * 0.28, 0.036, bark, 4)
		var shade := tint.darkened(0.22 * (1 - t))
		var radius := Vector3(1.1, 1.48, 1.1) if birch else Vector3(1.64, 1.32, 1.5)
		tree.crown(top, radius, shade)
		tree.crown(twig, radius * 0.61, shade.darkened(0.13), false, 5)
		tree.crown(top + dir * 0.75 + Vector3.UP * 0.5, radius * 0.66, shade.lightened(0.09), false, 5)
	tree.crown(Vector3.UP * height, Vector3(1.56, 1.65, 1.62), tint.lightened(0.08))
	return _finish(tree)
