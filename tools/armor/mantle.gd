@tool
extends "res://tools/armor/pattern.gd"
## Replace the broad cape bib on fitted garments. The yoke covers
## the first row of the same simulated cloak, behind the shoulder guards.

const Cut := preload("res://player/armor/cloak_cut.gd")


func cut(rig: Skeleton3D) -> void:
	var coat: MeshInstance3D = rig.get_node("Shirt")
	var form := Tailor.new(coat.skin, ["Female", "Fit", "Fat"], ["Torso"])
	use(form, _pin)
	panel(Vector2(382, 148), 36, 12, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 382.0, v * 148.0, 0.0)
	, 12)
	# Turn the collar binding back onto the pleated cloth. Two leather
	# points carry the load into a simple open bronze ring and pin.
	for i in 2:
		panel(Vector2(382, 22), 42, 4, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1
			var y := 2.0 + 123.0 * i + v * 20.0 + 2.5 * (1.0 - t * t)
			return Vector3(191.0 * t, y, 4 + sin(PI * v) * 2.7)
		, 9)
	for s in [-1, 1]:
		line(Vector3(s * 185, 13, 4), Vector3(s * 185, 139, 4), 12, BARK | SEWN, 11)
		panel(Vector2(146, 41), 14, 6, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var k := v * 2.0 - 1
			var t := u if s > 0 else 1.0 - u
			var x := 15.0 + t * (141.0 - 12.0 * k * k)
			var y := 50.0 + 49.0 * t * t + k * (12.0 + 10.0 * t)
			return Vector3(x * s, y, 6.0 + 2.0 * (1.0 - k * k))
		, 12)
		for j in 2:
			stud(Vector3(s * (108 + 28 * j), 72 + 15 * j, 9), 4.5, BRONZE)
		patch(Vector3(s * 34, 50, 11), Vector2(17, 35), BARK | SEWN, 7, 8, 5, 6)
	var pin := Vector3(0, 49, 12)
	panel(Vector2(132, 5), 28, 4, BRONZE, func(u: float, v: float) -> Vector3:
		var angle := lerpf(-1.11, PI + 1.11, u)
		var radius := 25.0 - 5.0 * v
		return pin + Vector3(radius * cos(angle), radius * sin(angle), 2 * sin(PI * v))
	, 6)
	for s in [-1, 1]:
		stud(pin + Vector3(22.5 * s * cos(1.11), -20, 0), 5, BRONZE)
	line(pin + Vector3(-15, 17, 3), pin + Vector3(22, -24, 2), 4.0, BRONZE, 6)


func _pin(p: Vector3) -> PackedVector3Array:
	var u := -p.x / 191.0
	var v := p.y / 148.0
	var t := smoothstep(0.12, 1.0, v)
	var start := Cut.pin(u, 0.0, 0.0, false)
	var low := start * 1000.0 + Vector3(12 * u, -63 + 33 * absf(u), 34 + 5 * cos(5 * PI * u))
	# A crescent follows the collar. Dip the centre below the cowl
	# and wrap the two corners forward over the shoulders.
	var high := Vector3(155 * u, 1484 + 42 * u * u - 20 * pow(u, 8), 174 - 85 * u * u)
	var q := low.lerp(high, v)
	q.z += p.z + 8 * sin(PI * v) + 2.5 * cos(8 * PI * u)
	chart.weights = Vector4(1, 0, 0, 0)
	return PackedVector3Array([q,
			((Cut.pin(u, 0, 0, true) - start) * 1000).lerp(Vector3(-12*u, -15*absf(u), 0), t),
			((Cut.pin(u, 1, 0, false) - start) * 1000).lerp(Vector3(8*u, 2, 8), t),
			((Cut.pin(u, 0, 1, false) - start) * 1000).lerp(Vector3(4*u, 3, 5), t)])
