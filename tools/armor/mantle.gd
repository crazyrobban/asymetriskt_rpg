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
	# Turn the leather welt back towards the cloth. The raised edge
	# under the clasp is visible almost edge-on in the portrait.
	patch(Vector3(0, 15, 5), Vector2(382, 28), BARK | TOOLED, 0, 14, 36)
	patch(Vector3(0, 138, 4), Vector2(382, 19), BARK | SEWN, 0, 8, 36)
	for s in [-1, 1]:
		line(Vector3(s * 184, 12, 4), Vector3(s * 184, 141, 4), 14, BARK | SEWN, 11)
		line(Vector3(0, 24, 5), Vector3(s * 139, 94, 5), 22, OXBLOOD | SEWN, 15, 6, 4)
		var pin := Vector3(s * 128, 88, 8)
		patch(pin, Vector2(42, 42), BARK | TOOLED, 34, 9)
		ring(pin + Vector3(0, 0, 3), 15, 3, BRONZE, 16)
		stud(pin + Vector3(0, 0, 5), 9, BRASS, 12)
		for edge in [42, 111, 178]:
			stud(Vector3(s * edge, 15, 8), 3.8, BRASS)
	var clasp := Vector3(0, 30, 11)
	ring(clasp, 22, 6, BRONZE)
	diamond(clasp + Vector3(0, 0, 3), Vector2(24, 42), BRASS, 6)
	stud(clasp + Vector3(0, 0, 9), 6, BRASS, 12)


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
