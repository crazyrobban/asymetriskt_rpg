@tool
extends "res://tools/armor/pattern.gd"
## Replace the broad cape bib only on the leather coat. The yoke covers
## the first row of the same simulated cloak, behind the shoulder guards.

const Cut := preload("res://player/armor/cloak_cut.gd")


func cut(rig: Skeleton3D) -> void:
	var coat: MeshInstance3D = rig.get_node("Shirt")
	var form := Tailor.new(coat.skin, ["Female", "Fit", "Fat"], ["Torso"])
	use(form, _pin)
	panel(Vector2(382, 148), 36, 12, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 382.0, v * 148.0, 0.0)
	, 12)
	patch(Vector3(0, 15, 5), Vector2(382, 28), BARK | TOOLED, 0, 9, 36)
	for s in [-1, 1]:
		line(Vector3(0, 26, 4), Vector3(s * 146, 98, 4), 23, OXBLOOD | SEWN, 15, 6, 4)
		patch(Vector3(s * 126, 87, 8), Vector2(42, 42), BARK | TOOLED, 34, 9)
		stud(Vector3(s * 126, 87, 9), 9, BRASS, 12)
	stud(Vector3(0, 24, 8), 13, BRONZE, 12)
	stud(Vector3(0, 24, 13), 7, BRASS, 12)


func _pin(p: Vector3) -> PackedVector3Array:
	var u := -p.x / 191.0
	var v := p.y / 148.0
	var t := smoothstep(0.12, 1.0, v)
	var start := Cut.pin(u, 0.0, 0.0, false)
	var low := start * 1000.0 + Vector3(14 * u, -55 + 21 * absf(u), 48 + 13 * cos(5 * PI * u))
	var high := Vector3(155 * u, 1545 - 16 * u * u, 74 - 39 * u * u)
	var q := low.lerp(high, v)
	q.z += p.z + 24 * sin(PI * v) + 3 * cos(8 * PI * u)
	chart.weights = Vector4(1, 0, 0, 0)
	return PackedVector3Array([q,
			((Cut.pin(u, 0, 0, true) - start) * 1000).lerp(Vector3(-12*u, -15*absf(u), 0), t),
			((Cut.pin(u, 1, 0, false) - start) * 1000).lerp(Vector3(8*u, 2, 8), t),
			((Cut.pin(u, 0, 1, false) - start) * 1000).lerp(Vector3(4*u, 3, 5), t)])
