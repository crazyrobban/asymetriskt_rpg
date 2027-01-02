extends RefCounted

const Budget := preload("res://levels/world/build_budget.gd")
const Layout := preload("res://levels/world/valley_layout.gd")
const Geo := preload("res://levels/world/geometry.gd")
const Craft := preload("res://levels/world/architecture.gd")
const OAK := Color("68422b", 0.6)
const BEAM := Color("422b21", 0.6)
const WOOD := Color("aa7542", 0.6)
const STONE := Color("807a73", 0.2)
const GOLD := Craft.BRASS
const PLASTER := Color("dcc799")
const ROOFS := [Color("7d3929", 0.4), Color("9b4524", 0.4), Craft.SLATE, Color("7d5235", 0.4)]

var _rng := RandomNumberGenerator.new()
var _root: Node3D
var _smoke: QuadMesh
var ridges: Array[Vector3] = []


func prepare(root: Node3D, world_seed: int) -> void:
	_root = root
	_rng.seed = world_seed


func build(root: Node3D, plan: Layout) -> Node3D:
	prepare(root, plan.seed_value)
	for point in plan.crossings:
		bridge_at(point)
	var village := Vector3(plan.town.x, 3, plan.town.y)
	await cottages(village)
	for field in plan.fields:
		fence_at(field)
	for z in [-Layout.END, Layout.END, int(plan.town.y) + 18, int(plan.pass_at.y)]:
		sign_at(plan.route_point(z) + Vector3(3.1, 0, 0))
	var tower := village + Vector3(plan.forest_side * 18, 0, 20)
	tower.y = plan.height(tower.x, tower.z)
	return mill_at(tower)


func cottages(village: Vector3, inn_side := 0, budget := Budget.new()) -> void:
	for side in [-1, 1]:
		for i in range(-1, 2):
			if side == inn_side and i >= 0:
				continue # Two adjoining plots in Highhaven belong to the tavern.
			await budget.pause()
			var p := village + Vector3(side * _rng.randf_range(8.0, 9.5), 0, i * 10)
			house(p, -side, i == 0 or _rng.randf() > 0.62)


func bridge_at(point: Vector2) -> void:
	var p := Vector3(point.x, 3.0, point.y)
	var bridge := Geo.new()
	var fittings := Craft.new()
	var length := Layout.DECK * 2.0
	for i in 40:
		var color := Color(WOOD.darkened(_rng.randf_range(0.0, 0.135)), 0.5)
		bridge.box(Vector3(0, -0.07, -Layout.DECK + 0.175 + i * 0.35),
				Vector3(_rng.randf_range(4.54, 4.68), 0.15, 0.341), color)
	for side: int in [-1, 1]:
		var x: float = 2.08 * side
		bridge.box(Vector3(x, -0.29, 0), Vector3(0.33, 0.36, length), BEAM)
		for y in [0.46, 1.0]:
			bridge.box(Vector3(x, y, 0), Vector3(0.14, 0.14, length), Color(WOOD, 0.64))
		for i in range(-3, 4):
			var z := i * 2.27
			bridge.box(Vector3(x, -0.34, z), Vector3(0.26, 3.16, 0.26), OAK)
			fittings.box(Vector3(x, 1.21, z), Vector3(0.32, 0.085, 0.32), Craft.BRASS)
			if absi(i) < 3:
				fittings.taper(Vector3(x, 1.25, z), 0.237, 0.095, 0.114, Craft.IRON, 4)
				fittings.taper(Vector3(x, 1.36, z), 0.112, 0.0, 0.073, Craft.BRASS, 4)
				fittings.box(Vector3(x, 0.21, z), Vector3(0.31, 0.25, 0.31), Craft.IRON)
			fittings.box(Vector3(x, 0.96, z), Vector3(0.31, 0.21, 0.31), Craft.IRON)
			fittings.box(Vector3(x - side * 0.166, 0.96, z), Vector3(0.07, 0.089, 0.089), Craft.BRASS)
			if i < 3:
				for dir: int in [-1, 1]:
					var toe := Vector3(x, 0.39, z + 1.135 + dir * 1.092)
					bridge.beam(toe, Vector3(x, 0.97, z + 1.135), 0.102, OAK)
				fittings.box(Vector3(x, 0.98, z + 1.135), Vector3(0.17, 0.206, 0.181), Craft.IRON)
				fittings.box(Vector3(x, 0.978, z + 1.135), Vector3(0.204, 0.083, 0.083),
						Craft.BRASS, Basis(Vector3.RIGHT, PI / 4))
			if absi(i) == 3:
				fittings.box(Vector3(x, 0.0, z), Vector3(0.7, 0.92, 0.8), STONE)
				fittings.box(Vector3(x, 0.5, z), Vector3(0.82, 0.12, 0.92), STONE.lightened(0.25))
				fittings.box(Vector3(x, 1.88, z), Vector3(0.24, 2.57, 0.24), BEAM)
				fittings.box(Vector3(x + side * 0.29, 2.98, z), Vector3(1.34, 0.144, 0.16), WOOD)
				fittings.beam(Vector3(x, 2.39, z), Vector3(x + side * 0.55, 2.97, z), 0.124, BEAM)
				fittings.lantern(Vector3(x + side * 0.84, 2.48, z), 1.29)
				fittings.finial(Vector3(x, 3.14, z), 0.147)
				Geo.solid(_root, p + Vector3(x, 1.34, z), Vector3(0.61, 2.69, 0.73), "LampPost")
		Geo.solid(_root, p + Vector3(x, 0.54, 0), Vector3(0.31, 1.1, length), "Railing")
	bridge.place(_root, "TimberBridge", p, true).add_to_group(&"weather_bridge")
	fittings.place(_root, "CrossingLanterns", p).add_to_group(&"weather_bridge")
	var deck := Geo.solid(_root, p - Vector3.UP * 0.16, Vector3(4.6, 0.32, length), "Deck")
	deck.set_meta(&"footstep_surface", &"wood")


func house(p: Vector3, face: int, tall: bool) -> void:
	var h := 5.3 if tall else 3.05
	var roof: Color = ROOFS[_rng.randi_range(0, ROOFS.size() - 1)]
	var plaster := PLASTER.lerp(Color("b3ad9c"), _rng.randf_range(0.0, 0.82))
	var house := Craft.new()
	house.keep_at_distance = true
	house.detail_size = 0.066
	house.box(Vector3(0, h / 2.0, 0), Vector3(6, h, 7.6), plaster)
	house.box(Vector3(0, 0.13, 0), Vector3(6.28, 0.72, 7.88), STONE)
	var chimney := Vector3(1.7 * face, h + 1.2, _rng.randf_range(-2.87, -1.74))
	house.box(chimney, Vector3(0.82, 3.98, 0.88), STONE)
	house.box(chimney + Vector3.UP * 1.89, Vector3(0.97, 0.26, 1.05), BEAM)
	house.taper(chimney + Vector3.UP * 2, 0.31, 0.22, 0.52, roof, 8)
	house.taper(chimney + Vector3.UP * 2.48, 0.27, 0.28, 0.13, BEAM, 8)
	house.box(Vector3(0, h + 2.87, 0), Vector3(0.32, 0.24, 8.82), roof.darkened(0.13))
	for y in ([0.51, 2.86, h] if tall else [0.51, h]):
		house.box(Vector3(0, y, 0), Vector3(6.32, 0.19, 7.92), BEAM)
	for side in [-1, 1]:
		var end: float = side * 3.82
		house.triangle(Vector3(3 * side, h, end), Vector3(0, h + 2.6, end),
				Vector3(-3 * side, h, end), plaster)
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
		for x in [-1.47, 1.47]:
			house.box(Vector3(x, h + 0.61, end), Vector3(0.13, 1.39, 0.15), BEAM)
		house.box(Vector3(0, h + 1.15, end), Vector3(3.42, 0.15, 0.19), BEAM)
		house.beam(Vector3(2.94 * face, 2.05, side * 0.89),
				Vector3(4.01 * face, 2.54, side * 0.89), 0.12, OAK)
		house.box(Vector3(3.19 * face, 1.14, side * 0.79), Vector3(0.21, 2.27, 0.15), BEAM)
		house.box(Vector3(face * 3.34, 1.15 + side * 0.73, 0), Vector3(0.08, 0.091, 1.43), Craft.IRON)
		if _rng.randf() < 0.75:
			_flower_box(house, Vector3(face * 3.24, 0.84, side * 2.35))
		if tall:
			for x in [-1.46, 1.46]:
				house.beam(Vector3(x - 1.42, 2.9, end), Vector3(x + 1.42, 5.28, end), 0.16, BEAM)
				house.beam(Vector3(x + 1.42, 2.9, end), Vector3(x - 1.42, 5.28, end), 0.16, BEAM)
		# The backs of the houses open onto the mill and chapel lanes.
		var rear := -face * 3.03
		_window(house, Vector3(rear, 1.71, side * 2.35), Basis(Vector3.UP, -face * PI / 2))
		if tall:
			house.beam(Vector3(rear, 2.88, 1.18 * side), Vector3(rear, h, 3.71 * side), 0.16, BEAM)
	if tall:
		_window(house, Vector3(-face * 3.03, 4.05, 0), Basis(Vector3.UP, -face * PI / 2))
	house.box(Vector3(face * 3.14, 1.2, 0), Vector3(0.14, 2.4, 1.52), BEAM)
	for i in range(-2, 3):
		house.box(Vector3(face * 3.23, 1.11, i * 0.25), Vector3(0.09, 2.22, 0.23), WOOD)
	house.box(Vector3(face * 3.31, 1.06, 0.42), Vector3(0.12, 0.23, 0.16), Craft.IRON)
	house.box(Vector3(face * 3.60, 2.6, 0), Vector3(1.35, 0.2, 2.4), roof, Basis(Vector3.BACK, -face * 0.26))
	house.lantern(Vector3(face * 3.78, 2.13, 0), 0.73)
	house.box(Vector3(face * 3.33, 0.064, 0), Vector3(0.49, 0.14, 1.76), STONE)
	house.keep_at_distance = false
	_entry_trim(house, face)
	house.place(_root, "Cottage", p)
	ridges.append(p + Vector3.UP * (h + 2.99))
	Geo.solid(_root, p + Vector3.UP * h / 2, Vector3(6.6, h + 0.3, 7.95), "House")
	Craft.roof(_root, p + Vector3.UP * (h - 0.18), 3.62, 3.12, 8.67)
	Craft.gable(_root, p + Vector3.UP * h, 3.04, 2.77, 7.79)
	Geo.solid(_root, p + chimney + Vector3.UP * 0.26, Vector3(0.89, 4.65, 0.95), "Chimney")
	var canopy := Geo.solid(_root, p + Vector3(face * 3.60, 2.6, 0), Vector3(1.35, 0.2, 2.4), "Awning")
	canopy.rotation.z = -face * 0.26
	if tall:
		_hearth(p + chimney + Vector3.UP * 2.51)


func _entry_trim(house: Craft, face: int) -> void:
	var basis := Basis(Vector3.UP, face * PI / 2)
	house.ring(Vector3(face * 3.406, 0.989, 0.42), basis, 0.086, 0.02, GOLD)
	house.box(Vector3(face * 3.378, 1.066, 0.42), Vector3(0.092, 0.065, 0.068), GOLD)
	for y in [0.42, 1.88]:
		for z in [-0.49, -0.24, 0.0, 0.24, 0.49]:
			house.box(Vector3(face * 3.388, y, z), Vector3(0.032, 0.041, 0.041), GOLD, Basis(Vector3.RIGHT, PI / 4))
	for dir: int in [-1, 1]:
		house.box(Vector3(face * 3.66, 2.49, dir * 1.18), Vector3(1.44, 0.134, 0.144),
				OAK, Basis(Vector3.BACK, -face * 0.26))
		house.box(Vector3(face * 3.175, 0.63, dir * 0.83), Vector3(0.32, 0.14, 0.29), WOOD)
		house.box(Vector3(face * 3.175, 2.22, dir * 0.83), Vector3(0.32, 0.138, 0.29), WOOD)


func _hearth(p: Vector3) -> void:
	if not _smoke:
		_smoke = QuadMesh.new()
		_smoke.size = Vector2(4, 6)
		_smoke.subdivide_depth = 8
		var draft := ShaderMaterial.new()
		draft.shader = preload("res://levels/world/hearth.gdshader")
		draft.set_shader_parameter("smoke", preload("res://levels/world/weathering.tres"))
		_smoke.material = draft
	var plume := MeshInstance3D.new()
	plume.name = "Woodsmoke"
	plume.mesh = _smoke
	plume.position = p + Vector3.UP * 2.96
	plume.extra_cull_margin = 2.4
	plume.visibility_range_end = 145
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(plume, true)


func _window(house: Craft, p: Vector3, basis: Basis) -> void:
	house.box(p, Vector3(1.24, 1.41, 0.15), BEAM, basis)
	var shutter: Color = [Color("526b64"), Color("48605e"), Color("744733")][_rng.randi_range(0, 2)]
	var glass := Craft.AMBER if hash([p, _rng.state]) % 3 == 0 else Craft.GLASS
	for x in [-0.24, 0.24]:
		for y in [-0.27, 0.27]:
			house.pane(p + basis * Vector3(x, y, 0.092), Vector2(0.405, 0.463), basis, glass)
		house.box(p + basis * Vector3(x * 3.55, 0, 0.05), Vector3(0.39, 1.32, 0.09), Color(shutter, 0.6), basis)
		for y in [-0.48, 0.48]:
			house.box(p + basis * Vector3(x * 3.55, y, 0.11), Vector3(0.37, 0.063, 0.035), BEAM, basis)
	house.box(p + basis * Vector3(0, -0.72, 0.12), Vector3(1.52, 0.14, 0.3), WOOD, basis)
	house.box(p + basis * Vector3(0, 0.73, 0.12), Vector3(1.43, 0.12, 0.27), BEAM, basis)


func _flower_box(model: Craft, p: Vector3) -> void:
	model.box(p, Vector3(0.43, 0.28, 1.45), OAK)
	model.box(p + Vector3.UP * 0.112, Vector3(0.48, 0.07, 1.53), WOOD)
	var petals: Color = [Color("ca5543"), Color("ffcf61"), Color("c990d9")][_rng.randi_range(0, 2)]
	for i in 7:
		var bud := p + Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf_range(0.22, 0.35), 0.2 * (i - 3))
		model.shrub(bud - Vector3.UP * 0.045, 0.21, Color("506e31"), petals)


func fence_at(field: Rect2) -> void:
	var fence := Craft.new()
	var x := field.position.x
	for z in [field.position.y, field.end.y]:
		var count := ceili(field.size.x / 2.7)
		for i in count + 1:
			var pos := x + field.size.x * i / count
			fence.box(Vector3(pos, 3.53, z), Vector3(0.16, 1.26, 0.16), OAK)
		for h in [3.42, 3.87]:
			fence.box(Vector3(field.get_center().x, h, z), Vector3(field.size.x, 0.13, 0.11), WOOD)
		var rail := Geo.solid(_root, Vector3(field.get_center().x, 3.5, z),
				Vector3(field.size.x, 1.1, 0.16), "Fence")
		rail.add_to_group(&"vaultable")
	fence.place(_root, "FarmRails")


func mill_at(p: Vector3) -> Node3D:
	var tower := Craft.new()
	tower.taper(Vector3.DOWN * 0.62, 3.04, 2.67, 3.28, STONE, 12)
	tower.taper(Vector3.UP * 2.36, 2.66, 2.02, 7.61, PLASTER, 12)
	for i in 12:
		var q := Basis(Vector3.UP, i * TAU / 12)
		tower.beam(q * Vector3(0, 2.49, 2.59), q * Vector3(0, 9.84, 1.99), 0.15, OAK)
		tower.beam(q * Vector3(0, 3.11, 2.44), q * Vector3(0, 4.07, 3.26), 0.17, BEAM)
		tower.box(q * Vector3(0, 4.59, 3.26), Vector3(0.13, 1.14, 0.13), BEAM, q)
		tower.box(q * Vector3(0, 5.09, 3.26), Vector3(1.81, 0.11, 0.12), WOOD, q)
		if i % 3 == 0:
			_window(tower, q * Vector3(0, 6.42, 2.25), q)
	for ring in [[2.56, 2.8], [4.08, 3.63], [7.71, 2.39], [9.58, 2.61]]:
		tower.taper(Vector3.UP * ring[0], ring[1], ring[1], 0.23, OAK, 12)
	tower.taper(Vector3.UP * 9.78, 3.14, 1.28, 2.85, ROOFS[0], 12)
	tower.taper(Vector3.UP * 12.63, 1.36, 0.2, 1.2, ROOFS[0], 12)
	tower.finial(Vector3.UP * 13.77, 0.23)
	tower.box(Vector3(0, 1.28, 2.81), Vector3(1.57, 2.55, 0.26), OAK)
	tower.box(Vector3(0, 1.18, 2.95), Vector3(1.24, 2.35, 0.11), WOOD)
	tower.box(Vector3(0, 8.67, 2.89), Vector3(0.48, 0.48, 2.21), OAK)
	tower.place(_root, "Windmill", p)
	Craft.column(_root, p - Vector3.UP, 2.76, 11, "Mill")
	var cone := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for i in 12:
		points.append(Vector3.BACK.rotated(Vector3.UP, (i - 0.5) * TAU / 12) * 3.14)
	points.append(Vector3.UP * 4.12)
	cone.points = points
	var top := StaticBody3D.new()
	top.name = "MillRoof"
	var surface := CollisionShape3D.new()
	surface.shape = cone
	top.add_child(surface)
	top.position = p + Vector3.UP * 9.78
	_root.add_child(top, true)
	var sails := Craft.new()
	for i in 4:
		var angle := Basis(Vector3.BACK, PI / 2 * i)
		sails.box(angle * Vector3(0, 3.67, 0), Vector3(0.2, 7.39, 0.22), BEAM, angle)
		sails.box(angle * Vector3(1.25, 4.82, 0), Vector3(0.12, 4.92, 0.13), WOOD, angle)
		for j in 9:
			var y := 2.37 + j * 0.6
			sails.box(angle * Vector3(0.67, y, 0.103), Vector3(1.52, 0.058, 0.076), WOOD, angle)
			if j < 8:
				sails.box(angle * Vector3(0.61, y + 0.31, 0), Vector3(1.18, 0.588, 0.052),
						Color("e7d2ab").darkened(0.032 * (j % 2)), angle)
		sails.beam(angle * Vector3(0, 1.06, 0), angle * Vector3(1.3, 2.36, 0), 0.104, OAK)
	sails.box(Vector3.ZERO, Vector3(0.68, 0.68, 0.63), OAK)
	sails.box(Vector3.BACK * 0.35, Vector3(0.4, 0.4, 0.17), Craft.BRASS, Basis(Vector3.BACK, PI / 4))
	return sails.place(_root, "Sails", p + Vector3(0, 8.67, 3.98))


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
