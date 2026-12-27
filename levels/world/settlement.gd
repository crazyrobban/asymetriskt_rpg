extends RefCounted

const Layout := preload("res://levels/world/valley_layout.gd")
const Geo := preload("res://levels/world/geometry.gd")
const OAK := Color("68422b")
const BEAM := Color("49302a")
const WOOD := Color("aa7542")
const STONE := Color("858078")
const GOLD := Color("edb259")
const PLASTER := Color("efd6a4")

var _rng := RandomNumberGenerator.new()
var _root: Node3D


func prepare(root: Node3D, world_seed: int) -> void:
	_root = root
	_rng.seed = world_seed


func build(root: Node3D, plan: Layout) -> Node3D:
	prepare(root, plan.seed_value)
	for point in plan.crossings:
		bridge_at(point)
	var village := Vector3(plan.town.x, 3, plan.town.y)
	cottages(village)
	for field in plan.fields:
		fence_at(field)
	for z in [-Layout.END, Layout.END, int(plan.town.y) + 18, int(plan.pass_at.y)]:
		sign_at(plan.route_point(z) + Vector3(3.1, 0, 0))
	var tower := village + Vector3(plan.forest_side * 18, 0, 20)
	tower.y = plan.height(tower.x, tower.z)
	return mill_at(tower)


func cottages(village: Vector3) -> void:
	for side in [-1, 1]:
		for i in range(-1, 2):
			var p := village + Vector3(side * _rng.randf_range(8.0, 9.5), 0, i * 10)
			_house(p, -side, i == 0 or _rng.randf() > 0.62)


func bridge_at(point: Vector2) -> void:
	var p := Vector3(point.x, 3.0, point.y)
	var bridge := Geo.new()
	var length := Layout.DECK * 2.0
	for i in 40:
		var color := WOOD.lightened(_rng.randf_range(0, 0.19))
		bridge.box(Vector3(0, -0.07, -Layout.DECK + 0.175 + i * 0.35),
				Vector3(_rng.randf_range(4.54, 4.68), 0.15, 0.341), color)
	for side in [-1, 1]:
		var x: float = 2.08 * side
		bridge.box(Vector3(x, -0.29, 0), Vector3(0.33, 0.36, length), BEAM)
		for y in [0.46, 1.0]:
			bridge.box(Vector3(x, y, 0), Vector3(0.14, 0.14, length), WOOD)
		for i in range(-3, 4):
			var z := i * 2.27
			bridge.box(Vector3(x, -0.34, z), Vector3(0.26, 3.16, 0.26), OAK)
			bridge.box(Vector3(x, 1.23, z), Vector3(0.32, 0.13, 0.32), GOLD)
			if i < 3:
				bridge.beam(Vector3(x, 0.18, z), Vector3(x, 0.96, z + 2.27), 0.11, OAK)
			if absi(i) == 3:
				bridge.box(Vector3(x, 0.0, z), Vector3(0.7, 0.92, 0.8), STONE)
				bridge.box(Vector3(x, 0.5, z), Vector3(0.82, 0.12, 0.92), STONE.lightened(0.25))
		Geo.solid(_root, p + Vector3(x, 0.54, 0), Vector3(0.31, 1.1, length), "Railing")
	bridge.place(_root, "TimberBridge", p, true)
	var deck := Geo.solid(_root, p - Vector3.UP * 0.16, Vector3(4.6, 0.32, length), "Deck")
	deck.set_meta(&"footstep_surface", &"wood")


func _house(p: Vector3, face: int, tall: bool) -> void:
	var h := 5.3 if tall else 3.05
	var roof: Color = [Color("8b3926"), Color("a64729"), Color("435363"), Color("975431")][_rng.randi_range(0, 3)]
	var house := Geo.new()
	house.box(Vector3(0, h / 2.0, 0), Vector3(6, h, 7.6), PLASTER.darkened(_rng.randf_range(0.0, 0.18)))
	house.box(Vector3(0, 0.13, 0), Vector3(6.28, 0.72, 7.88), STONE)
	house.box(Vector3(1.7, h + 1.2, -2.2), Vector3(0.76, 3.9, 0.86), STONE)
	house.box(Vector3(1.7, h + 3.1, -2.2), Vector3(0.94, 0.26, 1.05), BEAM)
	for y in ([0.51, 2.86, h] if tall else [0.51, h]):
		house.box(Vector3(0, y, 0), Vector3(6.32, 0.19, 7.92), BEAM)
	for side in [-1, 1]:
		var end: float = side * 3.82
		house.triangle(Vector3(3 * side, h, end), Vector3(0, h + 2.6, end),
				Vector3(-3 * side, h, end), PLASTER)
		house.box(Vector3(0, h + 1.3, end), Vector3(0.18, 2.65, 0.18), BEAM)
		for x in [-2.94, 0.0, 2.94]:
			house.box(Vector3(x, h / 2, end), Vector3(0.18, h, 0.19), BEAM)
		for z in [-3.75, -1.15, 1.15, 3.75]:
			house.box(Vector3(3 * side, h / 2, z), Vector3(0.21, h, 0.18), BEAM)
		for i in 9:
			var u := (i + 0.5) / 9.0
			house.box(Vector3(3.62 * u * side, h + 2.77 - 3.1 * u, 0), Vector3(0.6, 0.23, 8.67),
					roof.lightened(_rng.randf_range(0, 0.07)), Basis(Vector3.BACK, -side * 0.71))
		house.beam(Vector3(0, h + 2.62, end * 1.13), Vector3(-3.65, h - 0.46, end * 1.13), 0.19, BEAM)
		house.beam(Vector3(0, h + 2.62, end * 1.13), Vector3(3.65, h - 0.46, end * 1.13), 0.19, BEAM)
		for x in [-1.46, 1.46]:
			_window(house, Vector3(x, 1.71, end), Basis(Vector3.UP, PI if side < 0 else 0.0))
		for y in ([1.71, 4.05] if tall else [1.71]):
			_window(house, Vector3(face * 3.03, y, side * 2.35), Basis(Vector3.UP, face * PI / 2))
		if tall:
			for x in [-1.46, 1.46]:
				house.beam(Vector3(x - 1.42, 2.9, end), Vector3(x + 1.42, 5.28, end), 0.16, BEAM)
				house.beam(Vector3(x + 1.42, 2.9, end), Vector3(x - 1.42, 5.28, end), 0.16, BEAM)
	house.box(Vector3(face * 3.14, 1.2, 0), Vector3(0.14, 2.4, 1.52), BEAM)
	for i in range(-2, 3):
		house.box(Vector3(face * 3.23, 1.11, i * 0.25), Vector3(0.09, 2.22, 0.23), WOOD)
	house.box(Vector3(face * 3.31, 1.06, 0.42), Vector3(0.12, 0.16, 0.12), GOLD)
	house.box(Vector3(face * 3.60, 2.6, 0), Vector3(1.35, 0.2, 2.4), roof, Basis(Vector3.BACK, -face * 0.26))
	house.place(_root, "Cottage", p)
	Geo.solid(_root, p + Vector3.UP * h / 2, Vector3(6.6, h + 0.3, 7.95), "House")


func _window(house: Geo, p: Vector3, basis: Basis) -> void:
	house.box(p, Vector3(1.24, 1.41, 0.15), BEAM, basis)
	for x in [-0.24, 0.24]:
		for y in [-0.27, 0.27]:
			house.box(p + basis * Vector3(x, y, 0.1), Vector3(0.39, 0.46, 0.06), GOLD, basis)
		house.box(p + basis * Vector3(x * 3.55, 0, 0.05), Vector3(0.39, 1.32, 0.09), Color("476560"), basis)
	house.box(p + basis * Vector3(0, -0.72, 0.12), Vector3(1.52, 0.14, 0.3), WOOD, basis)


func fence_at(field: Rect2) -> void:
	var fence := Geo.new()
	var x := field.position.x
	for z in [field.position.y, field.end.y]:
		var count := ceili(field.size.x / 2.7)
		for i in count + 1:
			var pos := x + field.size.x * i / count
			fence.box(Vector3(pos, 3.53, z), Vector3(0.16, 1.26, 0.16), OAK)
		for h in [3.42, 3.87]:
			fence.box(Vector3(field.get_center().x, h, z), Vector3(field.size.x, 0.13, 0.11), WOOD)
		Geo.solid(_root, Vector3(field.get_center().x, 3.5, z), Vector3(field.size.x, 1.1, 0.16), "Fence")
	fence.place(_root, "FarmRails")


func mill_at(p: Vector3) -> Node3D:
	var tower := Geo.new()
	tower.box(Vector3(0, 4, 0), Vector3(4.4, 9.2, 4.4), PLASTER)
	for y in [0.48, 4.0, 8.4]:
		tower.box(Vector3(0, y, 0), Vector3(4.68, 0.36, 4.68), OAK)
	tower.crown(Vector3(0, 10.1, 0), Vector3(3.92, 2.8, 3.92), Color("99402b"), true, 10)
	for side in [-1, 1]:
		tower.box(Vector3(side * 2.15, 4.2, 2.17), Vector3(0.23, 8.5, 0.24), BEAM)
		_window(tower, Vector3(side * 2.22, 5.85, 0), Basis(Vector3.UP, side * PI / 2))
	tower.box(Vector3(0, 1.25, 2.26), Vector3(1.68, 2.55, 0.21), OAK)
	tower.place(_root, "Windmill", p)
	Geo.solid(_root, p + Vector3.UP * 4, Vector3(4.66, 9, 4.66), "Mill")
	var sails := Geo.new()
	for i in 4:
		var angle := Basis(Vector3.BACK, PI / 2 * i)
		sails.box(angle * Vector3(0, 3, 0), Vector3(0.18, 6.2, 0.2), BEAM, angle)
		sails.box(angle * Vector3(0.67, 3.95, 0), Vector3(1.22, 4.3, 0.08), Color("fff0c1"), angle)
		for j in 6:
			sails.box(angle * Vector3(0.62, 1.8 + j * 0.86, 0.05), Vector3(1.39, 0.08, 0.09), WOOD, angle)
	sails.box(Vector3.ZERO, Vector3(0.68, 0.68, 0.62), OAK)
	return sails.place(_root, "Sails", p + Vector3(0, 7.52, 3.34))


func sign_at(p: Vector3) -> void:
	var signpost := Geo.new()
	signpost.box(Vector3.UP * 1.56, Vector3(0.16, 3.6, 0.16), OAK)
	signpost.box(Vector3(0, 3.16, 0), Vector3(1.33, 0.12, 0.14), WOOD)
	signpost.box(Vector3(0, 3.39, 0), Vector3(0.24, 0.18, 0.24), GOLD)
	var cloth := Color("913b2b")
	for side in [-1, 1]:
		var z: float = side * 0.11
		signpost.box(Vector3(0, 2.44, z), Vector3(0.92, 1.33, 0.04), cloth)
		signpost.triangle(Vector3(0, 1.42, z), Vector3(0.46 * side, 1.78, z), Vector3(-0.46 * side, 1.78, z), cloth)
		signpost.box(Vector3(0, 2.42, z * 1.25), Vector3(0.39, 0.39, 0.04), GOLD, Basis(Vector3.BACK, PI / 4))
		signpost.box(Vector3(0, 2.42, z * 1.43), Vector3(0.22, 0.22, 0.04), cloth, Basis(Vector3.BACK, PI / 4))
	signpost.place(_root, "Waypost", p)
