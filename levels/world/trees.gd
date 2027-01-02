extends RefCounted
## Rooted, tapered trunks and folded leaf sprays share one draw per species
## and tile. The secondary index buffer omits fine shoots and fruit.
const Geo := preload("res://levels/world/geometry.gd")
const Wind := preload("res://levels/world/tree.gdshader")
const LEAVES := preload("res://assets/world/leaves.png")
const NEEDLES := preload("res://assets/world/spruce.png")
const BLOSSOM := preload("res://assets/world/blossom.png")
const BARK := Color("926e50", 0.0)

var _rng := RandomNumberGenerator.new()


func _finish(tree: Geo, leaf: Texture2D) -> ArrayMesh:
	var wind := ShaderMaterial.new()
	wind.shader = Wind
	wind.set_shader_parameter("bark", preload("res://assets/world/bark.png"))
	wind.set_shader_parameter("foliage", leaf)
	wind.set_shader_parameter("bloom", leaf == BLOSSOM)
	tree.detail_size = 0.044
	var mesh := tree.mesh()
	mesh.surface_set_material(0, wind)
	return mesh


func _limb(tree: Geo, a: Vector3, b: Vector3, start: float, end: float, bark: Color, sides := 6) -> void:
	var axis := (b - a).normalized()
	var normal := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.UP).normalized()
	var top := a.y + a.distance_to(b)
	for i in sides:
		var u := normal.rotated(axis, TAU * i / sides)
		var v := normal.rotated(axis, TAU * (i + 1) / sides)
		tree.quad(a + u * start, a + v * start, b + v * end, b + u * end,
				bark.darkened(_rng.randf_range(0.0, 0.1)))
		tree.map_quad(Vector2(float(i) / sides, -a.y * 0.42), Vector2(float(i + 1) / sides, -top * 0.42))


func _trunk(tree: Geo, height: float, width: float, bark: Color) -> void:
	tree.keep_at_distance = true
	_limb(tree, Vector3.DOWN * 0.85, Vector3.UP * 0.7, width * 1.65, width, bark, 9)
	_limb(tree, Vector3.UP * 0.7, Vector3.UP * height, width, 0.05, bark, 9)
	tree.keep_at_distance = false
	for i in 6:
		var root := Vector3.RIGHT.rotated(Vector3.UP, i * 1.047) * _rng.randf_range(0.63, 1.14)
		_limb(tree, Vector3.UP * 0.58, root - Vector3.UP * 0.23, width * 0.65, 0.04, bark, 4)


# Alpha tags distinguish bark (0), airborne petals, leaves (0.8) and fruit (1).
# The spine follows the branch. Drooping sides still read edge-on or from below.
func _fan(tree: Geo, stem: Vector3, tip: Vector3, wing: Vector3, fold: Vector3, tint: Color) -> void:
	var leaf := Color(tint, 0.8)
	tree.quad(stem - wing + fold, stem, tip, tip - wing + fold, leaf)
	tree.map_quad(Vector2(0, 1), Vector2(0.5, 0))
	tree.quad(stem, stem + wing + fold, tip + wing + fold, tip, leaf)
	tree.map_quad(Vector2(0.5, 1), Vector2(1, 0))


# Split the spine as well as the two sides. A loaded bough sags in
# the middle and its fresh tips turn back toward the sun.
func _bough(tree: Geo, a: Vector3, b: Vector3, across: Vector3, tint: Color) -> void:
	var axis := (b - a).normalized()
	var mid := a.lerp(b, 0.57) - Vector3.UP * minf(0.33, across.length() * 0.31)
	var leaf := Color(tint, 0.8)
	for side: int in [-1, 1]:
		var fringe := across * side
		var drop := Vector3.DOWN * (0.61 * across.length() + 0.08)
		var root := a + fringe * 0.69 + drop
		var elbow := mid + fringe + drop * 0.56
		var tip := b + fringe.rotated(axis, 0.52) * 0.75 + drop * 0.16
		var u := 0.0 if side < 0 else 1.0
		tree.quad(a, root, elbow, mid, leaf)
		tree.map_quad(Vector2(0.5, 1), Vector2(u, 0.43))
		tree.quad(mid, elbow, tip, b, leaf)
		tree.map_quad(Vector2(0.5, 0.43), Vector2(u, 0))


func conifer(spruce: bool) -> ArrayMesh:
	_rng.seed = 81 if spruce else 107
	var tree := Geo.new()
	var tint := Color("7eb69e") if spruce else Color("afc482")
	var height := 11.6 if spruce else 9.16
	_trunk(tree, height - 0.18, 0.245, BARK)
	var tiers := 11 if spruce else 9
	for i in tiers:
		var t := float(i) / tiers
		var r := (2.12 if spruce else 2.67) * pow(1.0 - t, 0.73)
		var center := Vector3.UP * lerpf(2.28, height - 0.19, t)
		var count := 7 if i < 5 else 5
		for j in count:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / count + i * 2.4 + _rng.randf_range(-0.15, 0.15))
			var span := r * _rng.randf_range(0.85, 1.2)
			var start := center + Vector3.UP * _rng.randf_range(-0.24, 0.24)
			var lift := lerpf(-0.63 if spruce else -0.22, 0.8, t) + _rng.randf_range(-0.41, 0.37)
			var tip := start + dir * span + Vector3.UP * lift
			var across := dir.cross(Vector3.UP)
			var wing := across.rotated(dir, _rng.randf_range(-0.37, 0.37)) * span * 0.5
			var color := tint.lerp(Color("daeba8"), 0.24 * t).darkened(_rng.randf_range(0, 0.17))
			tree.keep_at_distance = false
			if i < 4:
				_limb(tree, start, start.lerp(tip, 0.54) - Vector3.UP * 0.22, 0.052, 0.008, BARK, 4)
			tree.keep_at_distance = true
			_bough(tree, start, tip, wing, color)
			# Short, raised tips fill the space between whorls.
			tree.keep_at_distance = false
			var fork := start.lerp(tip, 0.55) - Vector3.UP * 0.2
			var shoot := fork + dir * span * 0.29 + Vector3.UP * (0.6 + 0.19 * span) + wing * 0.33
			_fan(tree, fork, shoot, wing * 0.64, -dir * 0.24, color.lightened(0.12))
	for i in 4:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var top := Vector3.UP * height
		tree.keep_at_distance = true
		_fan(tree, top - Vector3.UP, top + dir * 0.29 + Vector3.UP * (0.27 + 0.09 * i),
				dir.cross(Vector3.UP) * 0.6, dir * 0.27, tint.lightened(0.19))
	# At the far end of the forest the pointed shape of a whole spray
	# reads as one crown. Keep the trunk visible below the skirt.
	tree.begin_proxy()
	_limb(tree, Vector3.DOWN * 0.86, Vector3.UP * height * 0.76, 0.34, 0.1, BARK, 4)
	for i in 4:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4.0)
		var base := Vector3.UP * (0.73 + 0.2 * i)
		var tip := Vector3.UP * (height + 0.84) + dir * 0.27
		var wing := dir.cross(Vector3.UP) * (2.31 if spruce else 2.85)
		_fan(tree, base, tip, wing, dir * 0.68, tint)
	return _finish(tree, NEEDLES)


func broadleaf(birch: bool, blossom := false) -> ArrayMesh:
	_rng.seed = 291 if birch else (16 if blossom else 104)
	var tree := Geo.new()
	var bark := Color("ebdec3", 0.0) if birch else BARK
	var tint := Color("ffac3a") if birch else Color("bbd477")
	var width := 0.19 if birch else 0.31
	var height := 8.3 if birch else 6.7
	if blossom:
		tint = Color("fff3e9")
		height = 4.93
		width = 0.25
	_trunk(tree, height, width, bark)
	var forks: Array[Vector3] = []
	for i in 9:
		var t := i / 9.0
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var span := _rng.randf_range(1.61, 2.47) * (1 - 0.61 * t) * (0.66 if birch else 1.0)
		var fork := Vector3.UP * (1.85 + t * (height - 2.8))
		var elbow := fork + dir * span * 0.52 + Vector3.UP * 0.66
		var top := fork + dir * span + Vector3.UP * _rng.randf_range(1.55, 2.18)
		forks.append(top)
		var twig := top + dir.cross(Vector3.UP) * 0.85 - Vector3.UP * 0.49
		tree.keep_at_distance = true
		_limb(tree, fork, elbow, width * 0.56, width * 0.39, bark, 5)
		_limb(tree, elbow, top, width * 0.42, 0.045, bark, 5)
		tree.keep_at_distance = false
		_limb(tree, elbow, twig, width * 0.28, 0.036, bark, 4)
		var shade := tint.darkened(0.24 * (1.0 - t))
		var radius := Vector3(1.35, 1.7, 1.35) if birch else Vector3(1.97, 1.62, 1.97)
		_sprays(tree, top, radius, shade, 10)
		_sprays(tree, twig, radius * 0.68, shade.darkened(0.13), 4)
	_sprays(tree, Vector3.UP * height, Vector3(1.8, 1.96, 1.8), tint.lightened(0.1), 18)
	if blossom or birch:
		tree.keep_at_distance = false
		for i in (48 if blossom else 7):
			var shade := Color("ffbdd1" if blossom else "d79228", 0.10 + i * 0.007)
			tree.quad(Vector3(-0.049, 0, 0), Vector3(0, 0.012, -0.07),
					Vector3(0.049, 0, 0), Vector3(0, 0.014, 0.067), shade)
	tree.begin_proxy()
	_limb(tree, Vector3.DOWN * 0.86, Vector3.UP * height, width * 1.24, 0.11, bark, 4)
	for i in forks.size():
		var p := forks[i]
		var up := Vector3.UP * (1.67 if birch else 1.45)
		var across := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (1.24 if birch else 1.8)
		var side := across.cross(Vector3.UP)
		_limb(tree, Vector3.UP * (p.y - 1.8), p, 0.16, 0.045, bark, 3)
		_fan(tree, p - up, p + up + side * 0.28, across, side * 0.31, tint)
		_fan(tree, p - up, p + up - across * 0.45, side, across * 0.35, tint)
	return _finish(tree, BLOSSOM if blossom else LEAVES)


func _sprays(tree: Geo, center: Vector3, radius: Vector3, tint: Color, count: int) -> void:
	var phase := _rng.randf() * TAU
	for j in count:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, phase + j * 2.4)
		var lift := _rng.randf_range(-0.75, 0.94)
		var axis := (dir + Vector3.UP * lift).normalized()
		var wing := dir.cross(Vector3.UP).rotated(axis, _rng.randf_range(-1.3, 1.3))
		var reach := _rng.randf_range(0.74, 1.2)
		var tip := center + radius * (axis * reach + Vector3.UP * 0.12)
		var fold := wing.cross(axis) * radius.y * 0.23
		var color := tint.darkened(_rng.randf_range(0, 0.13)).lightened(maxf(0, lift) * 0.15)
		tree.keep_at_distance = j % 2 == 0
		_fan(tree, center - radius * axis * 0.19, tip, wing * radius.x * 0.61, fold, color)


func apple() -> ArrayMesh:
	_rng.seed = 73
	var tree := Geo.new()
	_trunk(tree, 3.43, 0.21, BARK)
	for i in 6:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var reach := _rng.randf_range(1.11, 1.58)
		var fork := Vector3.UP * (1.63 + i * 0.22)
		var elbow := fork + axis * reach * 0.69 + Vector3.UP * 0.45
		var tip := fork + axis * reach + Vector3.UP * 1.44
		var leaf := Color("bacc7c").lightened(0.026 * i)
		tree.keep_at_distance = true
		_limb(tree, fork, elbow, 0.122, 0.095, BARK, 5)
		_limb(tree, elbow, tip, 0.105, 0.047, BARK, 5)
		_sprays(tree, tip, Vector3(1.42, 1.14, 1.32), leaf, 15)
		tree.keep_at_distance = false
		for j in 5:
			var dir := axis.rotated(Vector3.UP, j * 1.28)
			var apple_pos := tip + dir * 0.88 - Vector3.UP * _rng.randf_range(0.57, 0.92)
			var spur := apple_pos + Vector3.UP * 0.174 - dir * 0.032
			tree.beam(tip, spur, 0.024, BARK)
			tree.beam(apple_pos, spur, 0.017, BARK)
			_fan(tree, spur, spur + dir * 0.338, dir.cross(Vector3.UP) * 0.134, Vector3.DOWN * 0.092, leaf)
			var red := Color("a51621").lerp(Color("f4892c"), _rng.randf_range(0.0, 0.68))
			fruit(tree, apple_pos, _rng.randf_range(0.077, 0.118), red)
	_sprays(tree, Vector3.UP * 4.22, Vector3(1.53, 1.46, 1.47), Color("bdd87c"), 17)
	return _finish(tree, LEAVES)


static func fruit(model: Geo, p: Vector3, r: float, color: Color, pear := false) -> void:
	# Round shoulders and a shallow dimple around the stem. Pears narrow
	# above the widest ring. All rows reuse this profile, including trees.
	var start := model.vertex_count()
	var up := Vector3.UP * r
	var top := p + up * (1.36 if pear else 0.81)
	var shoulder := p + up * (0.97 if pear else 0.43)
	var base := p - up * 0.61
	var crown := 0.24 if pear else 0.57
	var neck := 0.46 if pear else 0.92
	for i in 9:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9) * r
		var b := a.rotated(Vector3.UP, TAU / 9)
		model.triangle(top - up * 0.16, top + a * crown, top + b * crown, color.lightened(0.13))
		model.quad(shoulder + a * neck, shoulder + b * neck, top + b * crown, top + a * crown,
				color.lightened(0.055))
		model.quad(p + a, p + b, shoulder + b * neck, shoulder + a * neck, color)
		model.quad(base + a * 0.72, base + b * 0.72, p + b, p + a, color.darkened(0.09))
		model.triangle(base - up * 0.22, base + b * 0.72, base + a * 0.72, color.darkened(0.21))
	model.round_since(start, p, 0.83 if pear else 1.0)


# Curled woodland fronds. Each strip grows outwards from a sunk root,
# arcs over a shoulder and settles lower at the tip. Adjacent strips share
# the same edges so the midrib stays continuous in the wind.
func fern() -> ArrayMesh:
	_rng.seed = 246
	var fern_mesh := Geo.new()
	for i in 11:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var across := dir.cross(Vector3.UP)
		var vigor := _rng.randf_range(0.73, 1.14)
		var tall := i >= 7
		var reach := (0.32 if tall else 0.651) * vigor
		var lift := (0.77 if tall else 0.392) * vigor
		var shade := Color("a6c76f", 0.8).darkened(0.024 * (i % 6))
		var p := Vector3.DOWN * 0.111
		var side := across * 0.149
		fern_mesh.keep_at_distance = i % 2 == 0
		for j in 4:
			var u := (j + 1) * 0.25
			var arch := (0.088 if tall else 0.217) * sin(PI * u)
			var q := dir * (0.036 + reach * u * u) + Vector3.UP * (arch + lift * u)
			var next := across.rotated(dir, 0.36 * sin(i + u * PI)) * 0.202 * vigor
			fern_mesh.quad(p - side, p + side, q + next, q - next, shade)
			fern_mesh.map_quad(Vector2(0, 1.25 - u), Vector2(1, 1 - u))
			p = q
			side = next
	fern_mesh.begin_proxy(0.063)
	for dir: Vector3 in [Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]:
		var across := dir.cross(Vector3.UP) * 0.31
		var p := Vector3.DOWN * 0.11
		var q := Vector3.UP * 0.7 + dir * 0.52
		fern_mesh.quad(p - across, p + across, q + across, q - across, Color("98b476", 0.8))
		fern_mesh.map_quad(Vector2(0, 1), Vector2(1, 0))
	var mesh := _finish(fern_mesh, preload("res://assets/world/bracken.png"))
	mesh.surface_get_material(0).set_shader_parameter("bracken", true)
	return mesh


func shrub() -> ArrayMesh:
	_rng.seed = 134
	var plant := Geo.new()
	for i in 5:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var p := out * 0.42 + Vector3.UP * _rng.randf_range(0.17, 0.47)
		_sprays(plant, p, Vector3(0.74, 0.88, 0.74), Color("9bb05d"), 7)
	# Leave woody forks when a fire has consumed the leaves.
	for i in 6:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var elbow := out * 0.26 + Vector3.UP * 0.23
		var end := out * 0.48 + Vector3.UP * (0.62 + 0.18 * cos(i * 3.8))
		_limb(plant, Vector3.DOWN * 0.07, elbow, 0.042, 0.028, BARK, 4)
		_limb(plant, elbow, end, 0.028, 0.009, BARK, 4)
		_limb(plant, elbow, end.rotated(Vector3.UP, 0.47) - Vector3.UP * 0.17, 0.019, 0.006, BARK, 3)
	var mesh := _finish(plant, LEAVES)
	mesh.surface_get_material(0).set_shader_parameter("shrub", true)
	return mesh
