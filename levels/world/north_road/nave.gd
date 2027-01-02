extends RefCounted
## Highhaven has a deep tower porch. The two stone priories open directly
## into the street. All three are built in church-local space, facing +Z.

const Craft := preload("res://levels/world/architecture.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const STONE := Craft.ASHLAR
const OAK := Craft.OAK
const BRASS := Craft.BRASS
const EDGE := Color("bd9751")
const TILE := Color("55505a", 0.2)
const DARK := Color("32221f", 0.6)
const WAX := Color("f6dcab")

var _work := Craft.new()
var _church: MeshInstance3D
var _cloth: Color
var _width: float
var _back: float


func build(church: MeshInstance3D, cloth: Color, tower := false) -> void:
	_church = church
	_cloth = cloth
	_width = 4.16 if tower else 3.93
	_back = 6.49 if tower else 5.76
	var door := 10.1 if tower else 6.34
	var front := 4.57 if tower else _back
	church.set_meta(&"porch", door)
	var rear := Vector3(0, 3.46, -_back - 0.36)
	Craft.solid(church, rear, Vector3(2 * _width, 7.12, 0.74), "Apse")
	for side: int in [-1, 1]:
		var wall := Vector3((_width + 0.42) * side, 3.46, 0)
		Craft.solid(church, wall, Vector3(0.86, 7.12, _back * 2 + 1.15), "NaveWall")
		var jamb := Vector3((_width + 1.43) * 0.5 * side, 3.46, _back + 0.3)
		Craft.solid(church, jamb, Vector3(_width - 1.43, 7.12, 0.7), "WestWall")
		var pier := Vector3((2.01 if tower else 1.41) * side, 1.82, (front + door) * 0.5)
		var size := Vector3(1.43 if tower else 0.29, 3.72, door - front + 0.06)
		if not tower:
			pier.z -= 0.58
			size.z += 1.16
		Craft.solid(church, pier, size, "DoorJamb")
		for i in 4:
			_pew(Vector3(side * 2.035, 0.05, i * 1.43 - 1.79))
		for i in 3:
			_lancet(side, (i - 1) * 3.13)
		_work.box(Vector3(side * (_width - 0.04), 0.5, 0), Vector3(0.13, 0.91, _back * 2), DARK)
	Craft.solid(church, Vector3(0, 5.28, (door + front) * 0.5),
			Vector3(3.21, 3.67, door - front + 0.23), "Lintel")
	# The vault below the roof is closed at the collar beams.
	Craft.solid(church, Vector3.UP * 6.94, Vector3(2 * _width, 0.55, _back * 2), "VaultCeiling")
	_floor(door)
	_vault()
	_altar()
	var inside := _work.place(church, "Nave")
	inside.visibility_range_end = 63.0
	# One warm pool at the sanctuary and one diffuse fill under the lamp.
	Embers.lamp(church, Vector3(0, 2.37, -_back + 2.22), 5.46, 1.63, Color("ffbf81"))
	Embers.lamp(church, Vector3(0, 3.36, 1.55), 6.7, 1.48, Color("ffe1b8"))


func _floor(door: float) -> void:
	# A shallow sill, including a continuous ramp for the non-jumping classes.
	# Join the porch to the edge of the nave. A second collider under
	# the runner would duplicate every contact across the centre aisle.
	var length := door - _back
	var middle := (door + _back) * 0.5
	var size := Vector3(2.94, 0.16, length)
	var center := Vector3(0, -0.02, middle)
	Craft.solid(_church, center, size, "Aisle")
	Craft.solid(_church, Vector3.DOWN * 0.02, Vector3(2 * _width, 0.16, _back * 2), "Flagstones")
	_work.box(Vector3.DOWN * 0.021, Vector3(2 * _width, 0.16, _back * 2), TILE)
	_work.box(Vector3(0, -0.021, middle), size, TILE)
	var sill := Vector3(0, -0.059, door + 0.51)
	var ramp := Vector3(2.94, 0.14, 1.35)
	var tilt := 0.101
	_work.box(sill, ramp, STONE, Basis(Vector3.RIGHT, tilt))
	Craft.solid(_church, sill, ramp, "ChurchThreshold").rotation.x = tilt
	var runner := door - 0.29 + _back - 1.36
	var rug := Vector3(0, 0.064, door - 0.29 - runner * 0.5)
	_work.box(rug, Vector3(1.58, 0.011, runner), _cloth)
	for x in [-0.74, -0.68, 0.68, 0.74]:
		_work.box(rug + Vector3(x, 0.006, 0), Vector3(0.024, 0.004, runner), EDGE)
	for i in int(runner):
		var mark := Vector3(0, 0.072, door - 0.81 - i)
		var tile := Basis(Vector3.UP, PI/4)
		_work.box(mark, Vector3(0.19, 0.004, 0.19), EDGE, tile)
		_work.box(mark + Vector3.UP * 0.003, Vector3(0.13, 0.004, 0.13), _cloth, tile)


func _pew(at: Vector3) -> void:
	_work.box(at + Vector3.UP * 0.412, Vector3(2.03, 0.12, 0.48), OAK)
	_work.box(at + Vector3(0, 0.694, 0.204), Vector3(2.04, 0.49, 0.079), OAK)
	_work.box(at + Vector3(0, 0.964, 0.204), Vector3(2.13, 0.061, 0.104), Craft.PINE)
	for side: int in [-1, 1]:
		var end := at + Vector3.RIGHT * side * 0.981
		_work.box(end + Vector3.UP * 0.35, Vector3(0.115, 0.74, 0.49), DARK)
		var post := end + Vector3(0, 0.78, 0.17)
		_work.box(post, Vector3(0.131, 0.55, 0.139), DARK)
		_work.finial(post + Vector3.UP * 0.272, 0.047)
		_work.box(end + Vector3.UP * 0.743, Vector3(0.133, 0.046, 0.54), OAK)
	Craft.solid(_church, at + Vector3.UP * 0.51, Vector3(2.12, 1.06, 0.5), "Pew")


func _lancet(side: int, z: float) -> void:
	var basis := Basis(Vector3.UP, -side * PI/2)
	var p := Vector3(side * (_width - 0.022), 3.21, z)
	_work.box(p, Vector3(1.63, 3.82, 0.148), DARK, basis)
	for i in range(-1, 2):
		var glass := Craft.AMBER if i == 0 else Color("5293bd")
		var pane := p + basis * Vector3(0.482 * i, 0, 0.08)
		_work.pane(pane, Vector2(0.428, 3.56 - absf(i) * 0.75), basis, glass)
	for y in [-1.91, 1.91]:
		_work.box(p + Vector3.UP * y, Vector3(1.89, 0.17, 0.33), STONE, basis)
	for y: float in [-1.01, 0.0, 1.01]:
		var stud := p + Vector3.UP * y + basis.z * 0.104
		_work.box(stud, Vector3(1.56, 0.058, 0.045), Craft.IRON, basis)
		_work.ring(stud, basis, 0.235, 0.028, BRASS)


func _vault() -> void:
	_work.box(Vector3.UP * 6.81, Vector3(_width * 2, 0.31, _back * 2), DARK)
	for i in 4:
		var z := (i - 1.5) * 3.13
		var radius := _width - 0.228
		_work.arch(Vector3(0, 2.58, z), radius, 0.21, 0.32, STONE, 19)
		for side: int in [-1, 1]:
			var root := Vector3(side * (_width - 0.109), 0, z)
			_work.box(root + Vector3.UP * 1.28, Vector3(0.26, 2.61, 0.38), STONE)
			_work.box(root + Vector3.UP * 2.55, Vector3(0.39, 0.23, 0.55), Craft.TRIM)
		_work.box(Vector3(0, 6.51, z), Vector3(_width * 2, 0.26, 0.24), OAK)
	var hub := Vector3(0, 3.81, 0)
	_work.ring(hub, Basis(Vector3.RIGHT, PI/2), 0.82, 0.076, Craft.IRON)
	_work.beam(hub + Vector3.UP, hub + Vector3.UP * 2.96, 0.048, Craft.IRON)
	for i in 8:
		var rim := hub + Vector3.RIGHT.rotated(Vector3.UP, i * PI/4) * 0.782
		if i % 2 == 0:
			_work.beam(hub + Vector3.UP, rim, 0.027, BRASS)
		_candle(rim + Vector3.UP * 0.071, 0.21)


func _candle(base: Vector3, height: float) -> void:
	_work.taper(base, 0.1, 0.065, 0.061, BRASS)
	_work.taper(base + Vector3.UP * 0.061, 0.047, 0.044, height, WAX)
	_work.taper(base + Vector3.UP * (height + 0.06), 0.038, 0.004, 0.133, Craft.LIGHT, 6)


func _altar() -> void:
	var base := Vector3(0, 0.05, -_back + 1.74)
	_work.box(base + Vector3.UP * 0.5, Vector3(2.31, 0.99, 0.72), STONE)
	_work.box(base + Vector3.UP * 1.044, Vector3(2.66, 0.17, 0.96), Craft.TRIM)
	_work.box(base + Vector3(0, 0.71, 0.492), Vector3(1.36, 0.85, 0.033), _cloth)
	_work.box(base + Vector3(0, 0.674, 0.512), Vector3(0.39, 0.39, 0.023),
			BRASS, Basis(Vector3.BACK, PI/4))
	Craft.solid(_church, base + Vector3.UP * 0.55, Vector3(2.64, 1.16, 0.98), "Altar")
	for side: int in [-1, 1]:
		for i in 3:
			_candle(base + Vector3(side * (0.72 + i * 0.21), 1.124, 0), 0.17 + i * 0.094)
	_rosette(Vector3(0, 3.979, -_back + 0.06))


func _rosette(rose: Vector3) -> void:
	# The glass follows the same polygon as its frame. Each sector owns
	# one wedge, with the lead, bands and central jewel in front of it.
	const SIDES := 16
	var glass := rose + Vector3.BACK * 0.029
	var lead := rose + Vector3.BACK * 0.064
	var boss := rose + Vector3.BACK * 0.147
	_work.ring(rose, Basis.IDENTITY, 2.05, 0.186, STONE, SIDES)
	_work.ring(rose + Vector3.BACK * 0.18, Basis.IDENTITY, 1.868, 0.053, BRASS, SIDES)
	_work.ring(rose, Basis.IDENTITY, 0.63, 0.12, BRASS, SIDES)
	_work.ring(rose + Vector3.BACK * 0.086, Basis.IDENTITY, 0.188, 0.046, BRASS, SIDES)
	for i in SIDES:
		var a := Vector3.UP.rotated(Vector3.BACK, TAU * i / SIDES)
		var b := a.rotated(Vector3.BACK, TAU / SIDES)
		var tint := Craft.AMBER if i % 2 else Color("4a85b1")
		_work.quad(glass + b * 0.15, glass + a * 0.15, glass + a * 1.84,
				glass + b * 1.84, Color(tint, 0.82))
		_work.map_quad(Vector2.ZERO, Vector2.ONE)
		_work.beam(lead + a * 0.178, lead + a * 1.835, 0.048, DARK)
		var facet := BRASS if i % 2 else BRASS.lightened(0.31)
		_work.triangle(boss + Vector3.BACK * 0.078, boss + a * 0.152, boss + b * 0.152, facet)
