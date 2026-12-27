extends RefCounted
## Each species shares one mesh. Build the crowns independently of the placement RNG.
const Geo := preload("res://levels/world/geometry.gd")
const Wind := preload("res://levels/world/tree.gdshader")
const BARK := Color("69432e", 0.0)

var _rng := RandomNumberGenerator.new()
var _wind := ShaderMaterial.new()


func _init() -> void:
	_rng.seed = 73
	_wind.shader = Wind
	_wind.set_shader_parameter("grain", preload("res://levels/world/weathering.tres"))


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
	tree.keep_at_distance = true
	_limb(tree, Vector3.DOWN * 0.85, Vector3.UP * 0.7, width * 1.65, width, bark, 8)
	_limb(tree, Vector3.UP * 0.7, Vector3.UP * height, width, 0.06, bark, 8)
	tree.keep_at_distance = false
	for i in 5:
		var root := Vector3.RIGHT.rotated(Vector3.UP, i * 1.27) * _rng.randf_range(0.55, 1.02)
		_limb(tree, Vector3.UP * 0.49, root - Vector3.UP * 0.23, width * 0.64, 0.065, bark, 4)


func conifer(spruce: bool) -> ArrayMesh:
	var tree := Geo.new()
	var tint := Color("225448") if spruce else Color("3e663b")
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
			tree.keep_at_distance = i % 2 == 0
			tree.triangle(apex, ridge, left, shade)
			tree.triangle(apex, right, ridge, shade.lightened(0.04))
			tree.triangle(ridge, tip, left, shade.lightened(0.045))
			tree.triangle(ridge, right, tip, shade)
			tree.keep_at_distance = false
			tree.triangle(center, left, tip, shade.darkened(0.31))
			tree.triangle(center, tip, right, shade.darkened(0.25))
			# Short, staggered side shoots break the edge of each fan.
			for sign_value: int in [-1, 1]:
				var shoulder := side * sign_value
				var sprig := tip.lerp(edge, 0.3) + shoulder * 0.87
				sprig.y -= _rng.randf_range(0.13, 0.57)
				tree.triangle(ridge, edge + shoulder, sprig, shade)
				tree.triangle(ridge, sprig, tip, shade.lightened(0.036))
				tree.triangle(edge + shoulder, tip, sprig, shade.darkened(0.17))
		tree.keep_at_distance = true
		tree.crown(center + Vector3.UP * 0.44, Vector3(r * 0.62, 1.18, r * 0.62), green, true, 6)
	var peak := Vector3.UP * (height - 0.55)
	tree.crown(peak, Vector3(0.55, 1.23, 0.55), tint.lightened(0.09), true)
	return _finish(tree)


func broadleaf(birch: bool, blossom := false) -> ArrayMesh:
	var tree := Geo.new()
	var bark := Color("d9d3b6", 0.0) if birch else BARK
	var tint := Color("be8020") if birch else Color("66852d")
	var width := 0.19 if birch else 0.31
	var height := 8.3 if birch else 6.7
	if blossom:
		tint = Color("de8798")
		height = 4.93
		width = 0.25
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
		tree.keep_at_distance = true
		_limb(tree, fork, elbow, width * 0.56, width * 0.39, bark, 5)
		_limb(tree, elbow, top, width * 0.42, 0.045, bark, 5)
		tree.keep_at_distance = false
		_limb(tree, elbow, twig, width * 0.28, 0.036, bark, 4)
		var shade := tint.darkened(0.22 * (1 - t))
		var radius := Vector3(1.1, 1.48, 1.1) if birch else Vector3(1.64, 1.32, 1.5)
		tree.keep_at_distance = true
		tree.crown(top, radius, shade)
		tree.keep_at_distance = false
		tree.crown(twig, radius * 0.61, shade.darkened(0.13), false, 5)
		tree.crown(top + dir * 0.75 + Vector3.UP * 0.5, radius * 0.66, shade.lightened(0.09), false, 5)
		_sprays(tree, top, radius, shade)
	if blossom:
		# Pack the falling petals into the close LOD of the blossom mesh.
		# Their alpha tags give each petal a different wind phase.
		tree.keep_at_distance = false
		for i in 48:
			var shade := Color("ffbdd1", 0.10 + i * 0.007)
			tree.quad(Vector3(-0.049, 0, 0), Vector3(0, 0.012, -0.07),
					Vector3(0.049, 0, 0), Vector3(0, 0.014, 0.067), shade)
	tree.keep_at_distance = true
	tree.crown(Vector3.UP * height, Vector3(1.56, 1.65, 1.62), tint.lightened(0.08))
	return _finish(tree)


func apple() -> ArrayMesh:
	# Short, open crowns let the fruit hang below the leaves. Keep only the
	# forks and main canopy in the distant mesh, as with the larger trees.
	var tree := Geo.new()
	_trunk(tree, 3.43, 0.21, BARK)
	for i in 6:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var reach := _rng.randf_range(1.11, 1.58)
		var fork := Vector3.UP * (1.63 + i * 0.22)
		var elbow := fork + axis * reach * 0.69 + Vector3.UP * 0.45
		var tip := fork + axis * reach + Vector3.UP * 1.44
		var leaf := Color("62852b").lightened(0.026 * i)
		var radius := Vector3(1.12, 0.96, 1.08)
		tree.keep_at_distance = true
		_limb(tree, fork, elbow, 0.122, 0.095, BARK, 5)
		_limb(tree, elbow, tip, 0.105, 0.047, BARK, 5)
		tree.crown(tip, radius, leaf)
		tree.keep_at_distance = false
		_sprays(tree, tip, radius, leaf)
		for j in 5:
			var dir := axis.rotated(Vector3.UP, j * 1.28)
			var apple_pos := tip + dir * 0.84 - Vector3.UP * _rng.randf_range(0.71, 1.03)
			tree.beam(apple_pos, tip + dir * 0.64, 0.022, BARK)
			var red := Color("db3520").lerp(Color("f49321"), _rng.randf_range(0.0, 0.48))
			fruit(tree, apple_pos, _rng.randf_range(0.095, 0.133), red)
	tree.keep_at_distance = true
	tree.crown(Vector3.UP * 4.22, Vector3(1.49, 1.31, 1.45), Color("7ea431"))
	return _finish(tree)


static func fruit(model: Geo, p: Vector3, r: float, color: Color) -> void:
	# A broad shoulder and the small hollow around the stem read at eye level.
	var up := Vector3.UP * r
	for i in 7:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 7) * r
		var b := a.rotated(Vector3.UP, TAU / 7)
		var top := p + up * 0.78
		var base := p - up * 0.71
		model.triangle(top - up * 0.22, top + a * 0.61, top + b * 0.61, color.lightened(0.12))
		model.quad(p + a, p + b, top + b * 0.61, top + a * 0.61, color)
		model.quad(base + a * 0.55, base + b * 0.55, p + b, p + a, color.darkened(0.08))
		model.triangle(base - up * 0.13, base + b * 0.55, base + a * 0.55, color.darkened(0.18))


func _sprays(tree: Geo, center: Vector3, radius: Vector3, tint: Color) -> void:
	# Tilted, overlapping leaf clusters catch the light beyond the solid crown.
	for j in 17:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
		var normal := dir.cross(Vector3.UP)
		var lift := _rng.randf_range(-0.74, 0.64)
		var stem := center + radius * (dir * 0.64 + Vector3.UP * lift)
		var pigment := tint.lightened(_rng.randf_range(0.0, 0.19))
		for i in 3:
			var axis := dir.rotated(Vector3.UP, (i - 1) * 0.73)
			var tip := stem + axis * _rng.randf_range(0.67, 1.16) + Vector3.UP * (lift * 0.57 + 0.16)
			var middle := stem.lerp(tip, 0.54)
			var spread := normal * 0.19 + Vector3.UP * _rng.randf_range(-0.22, 0.22)
			tree.quad(stem, middle + spread, tip, middle - spread, pigment)


func shrub() -> ArrayMesh:
	var plant := Geo.new()
	var tint := Color("50752a")
	plant.keep_at_distance = true
	plant.crown(Vector3(0, 0.22, 0), Vector3(0.81, 0.78, 0.82), tint)
	plant.keep_at_distance = false
	for j in 6:
		var out := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
		var top := out * _rng.randf_range(0.33, 0.71) + Vector3.UP * _rng.randf_range(0.07, 0.52)
		var shade := tint.lightened(_rng.randf_range(0.02, 0.12))
		plant.crown(top, Vector3(0.52, 0.64, 0.42), shade, false, 5)
		for i in 4:
			var tip := top + out.rotated(Vector3.UP, i * 2.4) * 0.59 + Vector3.UP * 0.49
			var w := out.cross(Vector3.UP) * 0.17
			plant.triangle(top - w, top + w, tip, shade.lightened(0.11))
	return _finish(plant)
