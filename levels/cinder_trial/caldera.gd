extends "res://levels/world/architecture.gd"
## Scenery below and beyond the training ring. The lava, basalt, fortress
## silhouettes and windows occupy a single mesh with no collisions or AI.

const BED := -8.67
const CLIFF := Color(0.7, 0.0, 0.0, 0.2)
const WALL := Color(1.0, 0.0, 0.0, 0.4)
const ROOF := Color(0.9, 0.0, 0.0, 0.6)
const EMBER := Color(1.0, 0.0, 0.0, 0.9)


func build(parent: Node3D) -> void:
	_rng.seed = 155
	quad(Vector3(-224, BED, 224), Vector3(224, BED, 224),
			Vector3(224, BED, -224), Vector3(-224, BED, -224), Color.TRANSPARENT)
	for i in 79:
		var ray := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 79.0)
		var root := ray * _rng.randf_range(28.0, 48.0)
		var rise := _rng.randf_range(2.4, 10.1)
		var wide := _rng.randf_range(1.25, 4.76)
		crown(root + Vector3.UP * BED, Vector3(wide, rise, wide), CLIFF, true)
	var last := Vector3.ZERO
	for i in 49:
		var a := TAU * (i + _rng.randf_range(-0.2, 0.2)) / 49.0
		var point := Vector3.FORWARD.rotated(Vector3.UP, a) * _rng.randf_range(39.0, 66.0)
		var radius := _rng.randf_range(1.3, 3.5)
		var height := 4.8 + 5.2 * sin(5.0 * a) + _rng.randf_range(-4.3, 4.82)
		# Open up the sightline to the eclipse.
		if point.z < 0 and absf(point.x) < 11.0:
			height = minf(height, 1.0)
			radius *= 0.71
		var top := point + Vector3.UP * height
		_tower(top, radius, i % 4)
		var span := minf(last.y, top.y) - 1.97
		if i % 3 != 0 and span > BED + 1.14:
			_bridge(Vector3(last.x, span, last.z), Vector3(top.x, span, top.z))
		last = top
	for i in 78:
		var ray := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 78.0)
		var base := ray * _rng.randf_range(89.0, 115.0)
		var height := _rng.randf_range(9.0, 18.5)
		crown(base + Vector3.UP * BED, Vector3(15, height, 17), CLIFF, false)
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/cinder_trial/caldera.gdshader")
	material.set_shader_parameter(&"grain", preload("res://levels/world/weathering.tres"))
	var skyline := place(parent, "Caldera")
	skyline.material_override = material
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _tower(top: Vector3, radius: float, style: int) -> void:
	var rise := top.y - BED + 0.24
	taper(top - Vector3.UP * rise, radius * 1.18, radius, rise, WALL, 8)
	taper(top - Vector3.UP * 0.26, radius, radius * 1.14, 0.42, ROOF, 8)
	taper(top + Vector3.UP * 0.16, radius * 1.14, radius * 1.14, 0.135, WALL, 8)
	var spire := radius * _rng.randf_range(1.98, 3.4)
	if style != 0:
		taper(top + Vector3.UP * 0.29, radius, 0, spire, ROOF, 8)
	for i in 8:
		var ray := Vector3.BACK.rotated(Vector3.UP, TAU * i / 8.0)
		var cap := top + ray * radius
		if style == 0:
			taper(cap, 0.32, 0.24, _rng.randf_range(0.45, 1.46), WALL, 5)
		elif i % 2 == 0 and style > 1:
			var length := spire * _rng.randf_range(0.3, 0.72)
			taper(cap - Vector3.UP * 3.8, 0.46, 0.28, 4.6, WALL, 5)
			taper(cap + Vector3.UP * 0.8, 0.37, 0, length, ROOF, 5)
		if ray.dot(top) >= 0.0:
			continue
		var base := cap - ray * radius * 0.064
		var across := ray.rotated(Vector3.UP, PI * 0.5)
		for j in 3:
			if _rng.randf() > 0.71:
				continue
			var step := 2.67 * j + 1.92
			var p := base - Vector3.UP * step + ray * step * radius * 0.17 / rise
			var w := across * radius * 0.044
			var up := Vector3.UP * _rng.randf_range(0.61, 1.41)
			quad(p - w, p + w, p + up + w, p + up - w, EMBER)
			triangle(p + up - w, p + up + w, p + up * 1.31, EMBER)


func _bridge(a: Vector3, b: Vector3) -> void:
	var x := a.direction_to(b)
	var basis := Basis(x, Vector3.UP, x.cross(Vector3.UP))
	box((a + b) * 0.5, Vector3(a.distance_to(b), 0.47, 1.23), WALL, basis)
	for i in 8:
		var t := (i + 0.5) / 8.0
		var depth := 0.25 + 2.63 * pow(2.0 * t - 1.0, 4)
		box(a.lerp(b, t) - Vector3.UP * (0.23 + depth * 0.5),
				Vector3(a.distance_to(b) / 8.0, depth, 0.98), ROOF, basis)
