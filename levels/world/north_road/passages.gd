extends RefCounted
## Each boundary has a single owner and two faces. Turning around reveals the
## name of the place on the other side, including at the east gate of Highhaven.

const Budget := preload("res://levels/world/build_budget.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Byway := preload("res://levels/world/north_road/byway.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const STONE := Craft.ASHLAR
const OAK := Craft.OAK
const TRIM := Craft.TRIM
const GOLD := Craft.BRASS

var _root: Node3D
var _frame: Craft


func build(root: Node3D, plan: Route, zone: int, budget: Budget) -> void:
	if zone == 0 or zone == Route.ZONES.size() - 1:
		var z := -Route.MILESTONE if zone == 0 else -Route.TOTAL + Route.MILESTONE
		_milestone(root, plan.route_point(z) + Vector3.RIGHT * Route.MILESTONE_OFFSET, zone == 0)
	if zone > 0:
		await budget.pause()
		var link := plan.passes[zone - 1]
		_pass(root, link.origin, 0, link.kind, Route.ZONES[zone].name, Route.ZONES[zone - 1].name)
		if Route.ZONES[zone].id == &"frostgate":
			curtain(root, plan, link.origin, 4.65, 3.65)
	for junction in plan.junctions:
		if Route.zone_at(junction.position.z) == zone:
			await budget.pause()
			_junction(root, junction)
	for trail in plan.byways:
		for exit_point in trail.exits:
			if Route.zone_at(exit_point.y) != zone:
				continue
			await budget.pause()
			var side := trail.side
			var style := "timber" if side < 0 else "stones"
			if Route.ZONES[zone].type == "Sanctuary":
				style = "gatehouse"
			_pass(root, trail.point(Vector2(side * Byway.BORDER, exit_point.y)), -side * PI / 2.0,
					style, trail.profile.name, Route.ZONES[zone].name)


# The cut through the mountains is asymmetric. Follow both sides until
# the whole wall section disappears into the terrain on this seed.
static func curtain(parent: Node3D, plan: Route, p: Vector3, join: float, height: float) -> void:
	var wall := Craft.new()
	var granite := Color("555766", 0.2)
	var coping := Color("9199a5", 0.2)
	var snow := Color("dbe4e9")
	for side: int in [-1, 1]:
		var span := 0.0
		for i in 25:
			var x := p.x + side * (join + span)
			if i > 1 and minf(plan.height(x, p.z - 1.1), plan.height(x, p.z + 1.1)) > p.y + height + 1.8:
				break
			span += 3.0
			var pier := Vector3.RIGHT * side * (join + span - 0.3)
			wall.box(pier + Vector3.UP * (height * 0.5 - 0.85), Vector3(0.63, height + 2.0, 2.16), coping)
			for j in 2:
				var cap := pier + Vector3((j * 1.5 - 1.5) * side, height + 0.54, 0)
				wall.box(cap, Vector3(0.87, 0.85, 1.7), granite)
				wall.box(cap + Vector3.UP * 0.46, Vector3(0.96, 0.12, 1.86), snow)
		var mid := Vector3.RIGHT * side * (join + span * 0.5)
		wall.box(mid + Vector3.UP * (height * 0.5 - 1.0), Vector3(span, height + 2.0, 1.62), granite)
		wall.box(mid + Vector3.UP * (height - 0.08), Vector3(span, 0.31, 1.91), coping)
		wall.box(mid + Vector3.UP * (height + 0.14), Vector3(span, 0.13, 1.97), snow)
		wall.box(mid + Vector3.UP * 0.82, Vector3(span, 0.48, 1.84), coping)
		Craft.solid(parent, p + mid + Vector3.UP * (height * 0.5 - 0.9),
				Vector3(span, height + 2.2, 1.88), "FrostgateWall")
	wall.place(parent, "SnowRampart", p)


func _milestone(parent: Node3D, p: Vector3, start: bool) -> void:
	_root = Node3D.new()
	_root.name = "Trailhead" if start else "RoadEnd"
	_root.position = p
	parent.add_child(_root)
	_frame = Craft.new()
	_frame.taper(Vector3.DOWN * 0.23, 0.85, 0.62, 1.17, STONE, 8)
	_frame.taper(Vector3.UP * 0.83, 0.73, 0.74, 0.18, TRIM, 8)
	_frame.box(Vector3.UP * 2.68, Vector3(0.29, 4.96, 0.28), OAK)
	_frame.box(Vector3.UP * 4.91, Vector3(2.54, 0.14, 0.85), OAK)
	_frame.finial(Vector3.UP * 5.1, 0.23)
	for side: int in [-1, 1]:
		_frame.beam(Vector3.UP * 4.15, Vector3(side * 0.99, 4.91, 0), 0.12, OAK)
		_frame.lantern(Vector3(side * 1.09, 4.42, 0), 1.02)
		var bar := Vector3(0, 4.87, side * 0.45)
		_frame.box(bar, Vector3(1.71, 0.11, 0.11), GOLD)
		Heraldry.banner(_root, bar, Vector2(1.42, 2.65), Heraldry.RIDGE, 0 if side > 0 else PI)
	_plaque("North Road" if start else "Road’s End", "Trailhead" if start else "North Road", 1.54, 0.26, 3.41, 0.78)
	_frame.place(_root, "Waypost")
	Craft.column(_root, Vector3.ZERO, 0.67, 5.1, "Plinth")


func _pass(parent: Node3D, p: Vector3, yaw: float, style: String, forward: String, back: String) -> void:
	_root = Node3D.new()
	_root.name = "Pass"
	_root.position = p
	_root.rotation.y = yaw
	_root.set_meta("destinations", [forward, back])
	parent.add_child(_root, true)
	_root.add_to_group("road_passes")
	_frame = Craft.new()
	match style:
		"gatehouse":
			_gatehouse(forward, back)
		"timber":
			_outpost(forward, back, false)
		"stones":
			_outpost(forward, back, true)
		"ruin":
			_aqueduct(forward, back)
	_frame.place(_root, style.to_pascal_case())


func _plaque(forward: String, back: String, y: float, z: float, width: float, height: float) -> void:
	for face: int in [-1, 1]:
		var center := Vector3(0, y, z * face)
		_frame.box(center, Vector3(width, height, 0.19), OAK.darkened(0.35))
		for edge: int in [-1, 1]:
			var trim := Vector3(0, edge * (0.5 * height - 0.07), face * 0.11)
			_frame.box(center + trim, Vector3(width + 0.08, 0.06, 0.06), GOLD)
			_frame.box(center + Vector3(edge * (width * 0.5 - 0.23), 0, 0.12 * face),
					Vector3(0.19, 0.19, 0.07), GOLD, Basis(Vector3.BACK, PI / 4))
		Heraldry.inscription(_root, forward if face > 0 else back, center + Vector3.BACK * 0.135 * face,
				width - 0.91, height * 1.01, 0.0 if face > 0 else PI)


func _gatehouse(forward: String, back: String) -> void:
	# Round towers flank a vaulted central opening. The stone rim is built
	# from separate voussoirs, with a longer keystone above the lane.
	_frame.arch(Vector3.UP * 3.76, 3.75, 0.72, 3.5, TRIM, 19, 5.34)
	_frame.box(Vector3.UP * 9.16, Vector3(12.2, 0.42, 3.69), TRIM)
	_frame.box(Vector3.UP * 9.64, Vector3(12.2, 0.72, 3.12), STONE)
	for i in range(-4, 5):
		for face: int in [-1, 1]:
			_frame.box(Vector3(i * 1.1, 10.31, face * 1.24), Vector3(0.68, 0.83, 0.65), STONE)
			_frame.box(Vector3(i * 1.1, 10.76, face * 1.24), Vector3(0.76, 0.13, 0.76), TRIM)
			_frame.box(Vector3(i * 1.1, 8.92, face * 1.61), Vector3(0.31, 0.53, 0.38), OAK)
	Craft.solid(_root, Vector3.UP * 8.64, Vector3(9.0, 3.5, 3.24), "Vault")
	_plaque(forward, back, 8.41, 1.88, 6.35, 1.13)
	for side: int in [-1, 1]:
		_frame.box(Vector3(4.3 * side, 4.12, 0), Vector3(1.12, 8.8, 3.27), STONE)
		for y in range(7):
			_frame.box(Vector3(4.07 * side, 0.27 + y * 0.53, 0), Vector3(0.72, 0.514, 3.54),
					TRIM.darkened((y % 3) * 0.066))
		_frame.box(Vector3(side * 4.1, 3.74, 0), Vector3(1.16, 0.31, 3.78), TRIM)
		Craft.solid(_root, Vector3(side * 4.21, 2, 0), Vector3(1.1, 4, 3.46), "Pier")
		_tower(side)
		# The curtain wall disappears into the terrain on the short side passes.
		var length := 26.0 if is_zero_approx(_root.rotation.y) else 12.0
		var wall := Vector3(side * (7.5 + length / 2), 1.93, 0)
		_frame.box(wall, Vector3(length, 6.0, 1.55), STONE.darkened(0.13))
		_frame.box(wall + Vector3.UP * 3, Vector3(length, 0.31, 1.83), TRIM)
		Craft.solid(_root, wall, Vector3(length, 6.2, 1.65), "CurtainWall")
		for i in int(length / 1.65):
			var block := Vector3(side * (8.5 + i * 1.65), 5.45, 0)
			_frame.box(block, Vector3(0.97, 0.92, 1.48), STONE)
			if i % 4 == 1:
				_frame.box(block - Vector3.UP * 3.6, Vector3(1.25, 6.21, 2.27), STONE.darkened(0.15))


func _tower(side: int) -> void:
	var base := Vector3.RIGHT * side * 6.24
	_frame.taper(base - Vector3.UP, 2.94, 2.47, 2.42, STONE.darkened(0.24), 12)
	_frame.taper(base + Vector3.UP * 1.38, 2.45, 2.38, 10.34, STONE, 12)
	for y in [1.32, 3.73, 9.29, 11.46]:
		_frame.taper(base + Vector3.UP * y, 2.6, 2.61, 0.24, TRIM, 12)
	for i in 12:
		var q := Basis(Vector3.UP, TAU * i / 12)
		_frame.box(base + q * Vector3(0, 10.45, 2.35), Vector3(0.24, 1.02, 0.14), Craft.IRON, q)
		_frame.box(base + q * Vector3(0, 11.36, 2.46), Vector3(0.29, 0.61, 0.44), OAK, q)
		_frame.box(base + q * Vector3(0, 12.42, 2.62), Vector3(0.21, 1.59, 0.19), OAK, q)
		_frame.box(base + q * Vector3(0, 12.36, 2.18), Vector3(1.21, 1.49, 0.10), Craft.IRON, q)
	_frame.taper(base + Vector3.UP * 11.62, 2.54, 2.94, 0.49, OAK, 12)
	_frame.taper(base + Vector3.UP * 13, 3.35, 2.51, 0.9, Craft.SLATE, 12)
	_frame.taper(base + Vector3.UP * 13.88, 2.58, 0.1, 5.05, Craft.SLATE, 12)
	_frame.taper(base + Vector3.UP * 12.91, 3.32, 3.34, 0.14, GOLD, 12)
	_frame.finial(base + Vector3.UP * 18.72, 0.37)
	Craft.column(_root, base, 2.58, 13, "Watchtower")
	for face: int in [-1, 1]:
		var bar := base + Vector3(0, 9.05, face * 2.86)
		_frame.box(bar, Vector3(2.42, 0.14, 0.15), GOLD)
		_frame.box(bar - Vector3.BACK * face * 0.31, Vector3(0.32, 0.24, 0.77), OAK)
		Heraldry.banner(_root, bar, Vector2(1.86, 4.75), Heraldry.HAVEN, PI if face < 0 else 0)
		var lamp := base + Vector3(-1.04 * side, 2.98, 2.79 * face)
		_frame.box(lamp + Vector3(0, 0.68, -face * 0.42), Vector3(0.15, 0.16, 1.04), Craft.IRON)
		_frame.lantern(lamp, 1.55)


func _outpost(forward: String, back: String, high: bool) -> void:
	var glen := forward == "Briar Glen" or back == "Briar Glen"
	var snow := forward == "Frostgate Pass"
	var cloth := Heraldry.GLEN if glen else Heraldry.RIDGE
	var post := Color("555463", 0.2) if high else OAK
	_frame.box(Vector3.UP * 5.96, Vector3(10.8, 0.43, 0.78), post)
	_frame.box(Vector3.UP * 5.63, Vector3(9.05, 0.21, 0.57), Craft.PINE)
	_plaque(forward, back, 5.15, 0.39, 5.14, 0.97)
	for side: int in [-1, 1]:
		var p := Vector3.RIGHT * side * 4.23
		var width := 1.08 if high else 0.6
		_frame.box(p + Vector3.UP * 3.11, Vector3(width, 6.78, width), post)
		_frame.beam(p + Vector3.UP * 3.45, Vector3(side * 2.12, 5.74, 0), 0.305, post)
		_frame.box(p + Vector3.UP * 0.51, Vector3(1.39, 1.35, 1.39), STONE)
		for y in [1.22, 3.46, 5.61, 6.26]:
			_frame.box(p + Vector3.UP * y, Vector3(width + 0.35, 0.2, width + 0.35), TRIM if high else Craft.IRON)
		_frame.taper(p + Vector3.UP * 6.39, 1.12, 0, 1.91 if high else 0.86,
				Color("d2dbe4") if snow else Craft.SLATE, 4)
		Craft.solid(_root, p + Vector3.UP * 3.17, Vector3(1.32, 6.72, 1.32), "Post")
		for face: int in [-1, 1]:
			var bar := p + Vector3(0.09 * side, 5.62, 0.95 * face)
			_frame.box(bar, Vector3(1.72, 0.13, 0.15), GOLD)
			_frame.box(bar - Vector3.BACK * face * 0.41, Vector3(0.15, 0.17, 0.87), OAK)
			Heraldry.banner(_root, bar, Vector2(1.25, 2.87), cloth, PI if face < 0 else 0)
			_frame.lantern(p + Vector3(0, 2.07, face * (width * 0.5 + 0.19)), 1.1)
		if high:
			for i in 5:
				var center := p + Vector3(side * 1.85, 0.34 + 0.46 * i, 0)
				var w := 1.26 - i * 0.18
				_frame.crown(center, Vector3(w, 0.49, w), STONE.darkened(0.09 * (i % 3)))
			Craft.column(_root, p + Vector3.RIGHT * side * 1.85, 0.92, 1.98, "Cairn")
		else:
			_frame.beam(Vector3(0, 7.94, 0), Vector3(side * 4.41, 6, 0), 0.23, Craft.PINE)
			_frame.box(Vector3(2.25 * side, 6.94, 0), Vector3(5.3, 0.23, 1.92),
					Color("673828", 0.4), Basis(Vector3.BACK, -side * 0.413))
			_frame.beam(Vector3(0, 6, 0), Vector3(side * 1.73, 7.04, 0), 0.17, OAK)
	Craft.solid(_root, Vector3.UP * 5.45, Vector3(8.7, 1.57, 0.82), "Beam")


func _aqueduct(forward: String, back: String) -> void:
	var old := Color("706956")
	_frame.arch(Vector3.UP * 2.79, 3.63, 0.77, 2.22, old, 17, 4.68)
	_frame.box(Vector3.UP * 7.58, Vector3(11.9, 0.39, 2.59), TRIM)
	_plaque(forward, back, 7.06, 1.28, 4.96, 0.98)
	for side: int in [-1, 1]:
		var p := Vector3.RIGHT * 4.83 * side
		_frame.box(p + Vector3.UP * 3.54, Vector3(2.39, 7.91, 2.01), STONE.darkened(0.18))
		_frame.box(p + Vector3.UP * 2.8, Vector3(2.75, 0.46, 2.74), TRIM)
		_frame.box(p + Vector3.UP * 0.27, Vector3(2.76, 1.08, 2.62), old)
		Craft.solid(_root, p + Vector3.UP * 3.75, Vector3(2.5, 7.69, 2.21), "Buttress")
		var center := p + Vector3(side * 3.48, 4.14, 0)
		_frame.arch(center, 2.27, 0.58, 1.92, old, 13, 3.33)
		_frame.box(center + Vector3.UP * 3.44, Vector3(5.4, 0.37, 2.29), TRIM)
		var pier := p + Vector3.RIGHT * side * 6.77
		_frame.box(pier + Vector3.UP * 3.26, Vector3(2.07, 8.61, 2.1), STONE.darkened(0.18))
		Craft.solid(_root, pier + Vector3.UP * 3.77, Vector3(2.07, 7.7, 2.1), "Pier")
		for i in 7:
			_frame.crown(pier + Vector3(0.09 * i, 7.72, sin(float(i))), Vector3(0.52, 0.6, 0.54), Color("626d2f"))
	_frame.box(Vector3.UP * 8.14, Vector3(24.5, 0.82, 2.22), STONE)
	Craft.solid(_root, Vector3.UP * 7.44, Vector3(23, 2.0, 2), "Arches")


# The post stands opposite the spur. Neither direction of the through road
# nor the spur itself needs to detour around its collision.
func _junction(root: Node3D, junction: Route.Junction) -> void:
	var post := Craft.new()
	var side := junction.turn
	var center := junction.position - Vector3.RIGHT * side * 4.28
	var turn := junction.names[Vector2(side, 0)]
	post.box(Vector3.UP * 2, Vector3(0.24, 4.3, 0.26), OAK)
	post.taper(Vector3.DOWN * 0.45, 0.64, 0.35, 1.25, STONE, 8)
	post.box(Vector3.UP * 3.69, Vector3(1.24, 0.15, 0.36), Craft.PINE)
	post.lantern(Vector3.UP * 4.07, 1.21)
	for face: int in [-1, 1]:
		var yaw := 0.0 if face > 0 else PI
		var straight := junction.caption(Vector2.UP * face)
		board(root, post, center, turn, yaw, 3.23, side * face)
		board(root, post, center, straight, yaw, 2.48, 0)
		# From the third approach both main-road destinations are turns.
		board(root, post, center, straight, side * PI / 2, 1.35 + face * 0.355, side * face)
	var marker := post.place(root, "Junction", center)
	marker.set_meta("turn", turn)
	marker.add_to_group("junction_signs")
	Craft.column(root, center, 0.36, 3.72, "WaypostBase")
	Craft.solid(root, center + Vector3(0.21 * side, 1.36, 0), Vector3(0.18, 1.41, 3.29), "SideBoards")


static func board(root: Node3D, post: Craft, origin: Vector3, text: String, yaw: float, y: float, arrow: int) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var p := Vector3.UP * y + basis.z * 0.23
	post.box(p, Vector3(3.21, 0.68, 0.16), OAK.darkened(0.27), basis)
	for offset in [-0.29, 0.29]:
		post.box(p + basis * Vector3(0, offset, 0.091), Vector3(3.2, 0.04, 0.03), GOLD, basis)
	if arrow:
		var corner := p + basis.x * arrow * 1.58
		var tip := corner + basis.x * arrow * 0.43
		var edge := Vector3.UP * arrow * 0.326
		post.triangle(corner - edge, tip, corner + edge, GOLD)
		post.triangle(corner + edge, tip, corner - edge, GOLD)
	Heraldry.inscription(root, text, origin + p + basis.z * 0.107, 3, 0.64, yaw)
