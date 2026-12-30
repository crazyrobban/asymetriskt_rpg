extends "res://levels/world/architecture.gd"
## One bay of the training ring. Its pillars, chains and carved stone are
## repeated as a MultiMesh, well outside the fighting and camera space.

const ROCK := Color("534b56", 0.20)
const BASALT := Color("282335", 0.20)
const SLAG := Color("322531", 0.72)
const TRACERY := Color("a37451", 0.72)
const BAYS := 12
const APOTHEM := 26.0
const LEDGE := 17.0
const CURB_WIDTH := 0.94
# Both the bowl and its chain must clear the camera behind a cornered
# player, including the extra pullback when the king takes flight.
const BOWL := Vector3(3.76, 0, -25.6)
const BOWL_SCALE := 1.21


func build(broken: bool) -> ArrayMesh:
	var x := APOTHEM * tan(PI / BAYS)
	var joint := Vector3(x, 0, 0)
	# Square piers with narrow clustered shafts, copper bands and a broken spire.
	var height := 9.5 if broken else 14.5
	box(joint + Vector3.UP * 0.5 * (height - 10.0), Vector3(3.55, height + 10.0, 2.45), BASALT)
	for dx in [-1.23, 0.0, 1.23]:
		var root := joint + Vector3(dx, -7, 1.05)
		var thick := 0.83 if dx == 0.0 else 0.52
		var tower := height + (2.1 if dx == 0.0 else -1.0)
		taper(root, thick * 1.2, thick, tower + 7, ROCK, 8)
		for y: float in [-0.2, 6.67, tower - 0.74, tower]:
			var p := root + Vector3.UP * (7.0 + y)
			taper(p, thick * 1.43, thick * 1.43, 0.3, SLAG, 8)
			taper(p + Vector3.UP * 0.28, thick * 1.48, thick * 1.48, 0.09, TRACERY, 8)
		taper(root + Vector3.UP * (tower + 7.3), thick * 1.27, 0.0, thick * 6.9, SLAG, 8)
	var shrine := joint + Vector3(0, 3.2, 1.89)
	box(shrine, Vector3(0.75, 4.3, 0.27), SLAG)
	box(shrine + Vector3.BACK * 0.16, Vector3(0.082, 3.82, 0.16), LIGHT)
	ring(shrine + Vector3.BACK * 0.18, Basis.IDENTITY, 0.74, 0.10, TRACERY)
	for s: float in [-1.0, 1.0]:
		var parts := (3 if s < 0 else 5) if broken else 12
		_lancet(s, 4.77, 7.8, 1.09, 1.28, ROCK, parts)
		_lancet(s, 5.57, 8.6, 0.19, 1.73, SLAG, parts)
		_lancet(s, 4.7, 7.72, 0.13, 1.52, TRACERY, parts)
		if not broken:
			_lancet(s, 4.35, 7.21, 0.14, 0.63, SLAG, parts)
		if s > 0.0:
			var anchor := BOWL + Vector3(0.52, 0.64, APOTHEM)
			_chain(Vector3(6.78, height * 0.64, 1.84), anchor)
	if not broken:
		var tip := Vector3(0, 14.78, 0)
		ring(tip + Vector3.BACK, Basis.IDENTITY, 0.74, 0.16, TRACERY)
		taper(tip, 0.67, 0, 2.83, SLAG, 6)
	else:
		for i in 5:
			var p := joint + Vector3(_rng.randf_range(-1.3, 1.3), height - 0.3, 0)
			crown(p, Vector3(0.67, _rng.randf_range(0.62, 1.9), 0.69), BASALT, true)
	return mesh()


func _lancet(s: float, radius: float, rise: float, thickness: float, depth: float, tint: Color, count: int) -> void:
	for i in count:
		var u := (float(i) + 0.008) / 12.0
		var v := (float(i) + 0.992) / 12.0
		var p := Vector3(s * (1.0 - u * u), u, 0)
		var q := Vector3(s * (1.0 - v * v), v, 0)
		var foot := Vector3.UP * 6.61
		var inner := Vector3(radius, rise, 0)
		var outer := inner + Vector3.ONE * thickness
		var color := tint.darkened(_rng.randf_range(0, 0.13))
		if s > 0:
			slab(foot + inner * p, foot + outer * p, foot + outer * q, foot + inner * q, depth, color)
		else:
			slab(foot + inner * q, foot + outer * q, foot + outer * p, foot + inner * p, depth, color)


func _chain(a: Vector3, b: Vector3) -> void:
	var direction := b - a
	var width := direction.cross(Vector3.UP).normalized()
	var count := roundi(direction.length() / 0.53)
	for i in count:
		var t := float(i) / count
		var p := a.lerp(b, t) - Vector3.UP * (5.0 * t * (1.0 - t))
		var x := (direction - Vector3.UP * (5.0 - 10.0 * t)).normalized()
		var y := width.rotated(x, PI * 0.5 * (i % 2))
		var axes := Basis(x * 1.64, y, x.cross(y))
		ring(p, axes, 0.26, 0.071, IRON)


func edge() -> ArrayMesh:
	var half := PI / 36.0
	var a := Vector3.FORWARD.rotated(Vector3.UP, -half) * LEDGE
	var b := Vector3.FORWARD.rotated(Vector3.UP, half) * LEDGE
	for j in 3:
		var p := a.lerp(b, (j + 0.5) / 3.0)
		box(p - Vector3.UP * 0.29, Vector3(0.97, 0.87, 0.91), ROCK)
		box(p + Vector3.UP * 0.164, Vector3(0.98, 0.12, CURB_WIDTH), SLAG)
		box(p + Vector3(0, 0.07, 0.474), Vector3(0.96, 0.035, 0.041), TRACERY)
	# The shoulder camera can look back across the outside of the ring.
	# Continue its foundation down to the lava instead of exposing the cap.
	var width := 2.0 * LEDGE * tan(half)
	var outer := Vector3.FORWARD * LEDGE
	box(outer + Vector3.DOWN * 4.65, Vector3(width + 0.06, 8.86, 0.69), BASALT)
	box(outer + Vector3.DOWN * 0.33, Vector3(width + 0.11, 0.17, 1.03), SLAG)
	box(outer + Vector3.DOWN * 0.51, Vector3(width + 0.12, 0.058, 0.98), TRACERY)
	box(outer + Vector3.DOWN * 1.77, Vector3(width + 0.08, 0.22, 0.95), SLAG)
	box(outer + Vector3(0, -4.74, -0.51), Vector3(0.42, 8.53, 0.44), ROCK)
	box(outer + Vector3(0, -1.08, -0.74), Vector3(0.19, 0.87, 0.04), TRACERY)
	return mesh()


func brazier() -> ArrayMesh:
	taper(Vector3(0, -6.5, 0), 0.93, 0.54, 7.13, BASALT, 8)
	taper(Vector3.UP * 0.13, 0.68, 0.69, 0.2, TRACERY, 8)
	taper(Vector3.UP * 0.60, 0.55, 0.94, 0.56, SLAG, 8)
	taper(Vector3.UP * 1.17, 0.99, 0.98, 0.13, TRACERY, 8)
	taper(Vector3.UP * 1.29, 0.78, 0.61, 0.09, LIGHT, 8)
	for i in 8:
		var e := Vector3.BACK.rotated(Vector3.UP, i * TAU / 8.0)
		taper(e * 0.84 + Vector3.UP * 1.24, 0.145, 0.0, 0.57, IRON, 5)
	return mesh()
