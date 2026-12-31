extends RefCounted
## Highhaven's square is aligned with the southern gate. The bell tower and
## mill stand on opposite sides, leaving a continuous lane between the stalls.

const Budget := preload("res://levels/world/build_budget.gd")
const Village := preload("res://levels/world/settlement.gd")
const Wayside := preload("res://levels/world/north_road/wayside.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Inn := preload("res://levels/world/tavern/inn.gd")
const ClimbPrompt := preload("res://player/climbing/prompt.gd")
const Court := preload("res://levels/rooftops/court.gd")
const Passages := preload("res://levels/world/north_road/passages.gd")
const Market := preload("res://levels/world/north_road/market.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Flow := preload("res://levels/world/north_road/fountain.gdshader")
const STONE := Craft.ASHLAR
const TRIM := Craft.TRIM
const GOLD := Craft.BRASS
const TEAL := Heraldry.HAVEN
const BEAM := Craft.OAK
const TILE := Craft.SLATE
const CORD := Color("412b20")

var _root: Node3D
var _rng: RandomNumberGenerator


static func lamps(root: Node3D, plan: Route, zone: int) -> void:
	# Stagger the lights along the paved road. Leave clear sightlines at
	# the fork and use the square's own lighting near the stalls.
	var rng := plan.random_stream("lamps", zone)
	var side := 1
	var lamp := Craft.new()
	lamp.taper(Vector3.DOWN * 0.33, 0.52, 0.331, 1.21, STONE, 8)
	lamp.taper(Vector3.UP * 0.79, 0.149, 0.11, 3.28, BEAM, 8)
	lamp.box(Vector3(0.42, 3.83, 0), Vector3(1.43, 0.15, 0.15), BEAM)
	lamp.beam(Vector3.UP * 3.16, Vector3(0.66, 3.83, 0), 0.102, BEAM)
	lamp.lantern(Vector3(0.98, 3.31, 0), 1.21)
	lamp.finial(Vector3.UP * 4.0, 0.16)
	var mesh := lamp.mesh()
	var d := 16
	while d < Route.LENGTH - 15:
		var z := float(-Route.LENGTH * zone - d)
		d += rng.randi_range(32, 46)
		var x := plan.road_x(z) + side * 4.31 * plan.road_stretch(z)
		if plan.reserved(x, z, 1.09) or plan.paving(x, z) > 0.1:
			continue
		var p := Vector3(x, plan.height(x, z), z)
		var post := MeshInstance3D.new()
		post.mesh = mesh
		post.name = "Streetlight"
		post.position = p
		post.rotation.y = PI if side > 0 else 0.0
		root.add_child(post, true)
		Craft.column(root, p, 0.34, 3.97, "Post")
		side *= -1


func build(root: Node3D, village: Village, p: Vector3, side: int, rng: RandomNumberGenerator,
		tavern: Inn, budget: Budget) -> Node3D:
	_root = root
	_rng = rng
	await village.cottages(p, side, budget)
	await budget.pause()
	tavern.furnish(root)
	await budget.pause()
	var mill := p + Vector3(side * 21, 0, 5)
	var sails := village.mill_at(mill)
	await budget.pause()
	_chapel(p + Vector3(-side * 20.25, 0, 0))
	await budget.pause()
	_fountain(p + Vector3(-side * 12.35, 0, 22.65))
	await budget.pause()
	await Market.new().build(root, p, rng, budget)
	await budget.pause()
	var court := Court.new()
	court.name = "KestrelCourt"
	court.position = p + Court.MARKET
	court.build_on_ready = false
	root.add_child(court)
	await court.build(budget)
	for front in [Vector3.BACK, Vector3.FORWARD]:
		ClimbPrompt.mark(court, front * Court.DEPTH * 0.5, -front)
	ClimbPrompt.mark(court, Vector3.UP * Court.DECK, Vector3.LEFT, true)
	await budget.pause()
	_fair(p + Vector3.BACK * 25.65, 8.82)
	await budget.pause()
	_fair(p + Vector3.FORWARD * 17.4, 4.35, true)
	await budget.pause()
	await _garden(p + Vector3(15.75 * side, 0, 21.7), budget)
	for edge: int in [-1, 1]:
		await budget.pause()
		_border(p + Vector3(10.47 * edge, 0, 27.1), p + Vector3(22.09 * edge, 0, 27.1), true)
		await budget.pause()
		var end := 11.32 if edge > 0 else -15.67
		_border(p + Vector3(4.44 * edge, 0, -20.48), p + Vector3(end, 0, -20.48), true)
		await budget.pause()
		_border(p + Vector3(24.26 * edge, 0, 25.57), p + Vector3(24.26 * edge, 0, 13.95), false)
	for z in [-10, 0, 10]:
		for direction: int in [-1, 1]:
			await budget.pause()
			var edge := p + Vector3(4.09 * direction, 0, z - 2.67)
			if z == 0:
				_seat(edge)
			else:
				_planter(edge)
	return sails


func _chapel(p: Vector3) -> void:
	var chapel := Craft.new()
	chapel.box(Vector3(0, 3.47, 0), Vector3(9.25, 7.24, 14), STONE)
	chapel.box(Vector3(0, 0.31, 0), Vector3(9.78, 0.91, 14.45), STONE.darkened(0.21))
	for side: int in [-1, 1]:
		var z := side * 7.04
		chapel.triangle(Vector3(4.61 * side, 7, z), Vector3(0, 12.15, z),
				Vector3(-4.61 * side, 7, z), STONE)
		chapel.box(Vector3(2.5 * side, 9.53, 0), Vector3(7.5, 0.42, 15.26),
				TILE, Basis(Vector3.BACK, -side * 0.84))
		chapel.box(Vector3(side * 4.65, 6.82, 0), Vector3(0.52, 0.36, 14.42), TRIM)
		for i in range(-2, 3):
			var buttress := Vector3(side * 4.69, 0, i * 3.4)
			chapel.box(buttress + Vector3.UP * 2.89, Vector3(0.71, 5.84, 0.56), STONE.darkened(0.13))
			chapel.box(buttress + Vector3.UP * 5.84, Vector3(0.84, 0.37, 0.73), TRIM)
			if i < 2:
				_window(chapel, buttress + Vector3(0, 3.68, 1.71), Basis(Vector3.UP, side * PI / 2))
		_window(chapel, Vector3(side * 3.62, 3.95, 7.04), Basis.IDENTITY)
		Heraldry.banner(_root, p + Vector3(3.64 * side, 6.29, 7.4), Vector2(1.34, 3.27), TEAL)
		chapel.box(Vector3(3.54 * side, 6.32, 7.39), Vector3(2.11, 0.094, 0.2), GOLD)
	chapel.box(Vector3(0, 12.31, 0), Vector3(0.44, 0.36, 15.54), GOLD)
	# Square entry tower, rose window and a visible brass bell in the open belfry.
	chapel.box(Vector3(0, 6.85, 7.28), Vector3(5.42, 13.95, 5.43), STONE.lightened(0.06))
	for side: int in [-1, 1]:
		chapel.box(Vector3(side * 2.53, 6.95, 9.93), Vector3(0.57, 14.12, 0.55), TRIM.darkened(0.1))
		chapel.box(Vector3(side * 1.64, 1.43, 10.04), Vector3(0.41, 2.88, 0.58), TRIM)
		chapel.lantern(Vector3(side * 2.39, 3.05, 10.44), 1.25)
		for sign_value: int in [-1, 1]:
			var pillar := Vector3(side * 2.26, 15.53, 7.28 + sign_value * 2.26)
			chapel.box(pillar, Vector3(0.54, 4.15, 0.54), TRIM)
			chapel.box(pillar + Vector3.UP * 1.39, Vector3(0.89, 0.58, 0.89), STONE)
	chapel.arch(Vector3(0, 2.83, 10.07), 1.43, 0.42, 0.58, TRIM, 13)
	for i in range(-5, 6):
		var x := i * 0.256
		var h := 2.81 + sqrt(1.43 * 1.43 - x * x)
		chapel.box(Vector3(x, h * 0.5, 10.06), Vector3(0.251, h, 0.17), BEAM)
	for y in [0.6, 2.3]:
		chapel.box(Vector3(0, y, 10.16), Vector3(2.79, 0.14, 0.12), Craft.IRON)
	for y in [5.26, 10.82, 13.52, 17.27]:
		chapel.box(Vector3(0, y, 7.32), Vector3(5.96, 0.36, 6.07), TRIM)
	for i in 12:
		var a := Vector3.UP.rotated(Vector3.BACK, TAU * i / 12)
		var b := a.rotated(Vector3.BACK, TAU / 12)
		var hub := Vector3(0, 8.06, 10.08)
		chapel.triangle(hub, hub + a * 1.66, hub + b * 1.66, TEAL.lightened(0.16 * (i % 2)))
		chapel.beam(hub + a * 1.66, hub + b * 1.66, 0.24, TRIM)
		chapel.beam(hub + a * 0.34, hub + b * 1.64, 0.091, GOLD)
	chapel.crown(Vector3(0, 8.06, 10.17), Vector3(0.54, 0.54, 0.14), GOLD)
	chapel.box(Vector3(0, 16.65, 7.28), Vector3(4.77, 0.45, 0.46), BEAM)
	chapel.taper(Vector3(0, 14.91, 7.28), 1.01, 0.62, 0.65, GOLD)
	chapel.taper(Vector3(0, 15.54, 7.28), 0.65, 0.48, 0.97, GOLD)
	chapel.crown(Vector3(0, 14.63, 7.28), Vector3.ONE * 0.27, BEAM)
	chapel.taper(Vector3(0, 17.49, 7.28), 4.82, 2.82, 1.73, TILE, 4)
	chapel.taper(Vector3(0, 19.19, 7.28), 2.84, 0.13, 6.68, TILE, 4)
	chapel.finial(Vector3(0, 25.78, 7.28), 0.48)
	chapel.place(_root, "Belfry", p)
	Craft.solid(_root, p + Vector3.UP * 3.49, Vector3(9.83, 7.19, 14.2), "Chapel")
	Craft.solid(_root, p + Vector3(0, 6.89, 7.64), Vector3(5.54, 14.1, 5.2), "BellTower")


func _window(chapel: Craft, p: Vector3, facing: Basis) -> void:
	chapel.box(p, Vector3(1.67, 3.59, 0.19), BEAM, facing)
	for i in [-1, 0, 1]:
		chapel.pane(p + facing * Vector3(i * 0.46, 0, 0.113), Vector2(0.36, 3.22),
				facing, Craft.AMBER if i == 0 else TEAL)
	for y in [-1.76, 1.76]:
		chapel.box(p + facing * Vector3(0, y, 0.19), Vector3(1.88, 0.21, 0.43), TRIM, facing)


func _fountain(p: Vector3) -> void:
	var stone := Craft.new()
	var flow := Craft.new()
	stone.taper(Vector3.DOWN * 0.1, 2.71, 2.66, 0.26, TRIM, 16)
	stone.taper(Vector3.UP * 0.15, 2.44, 2.39, 0.44, STONE, 16)
	flow.taper(Vector3.UP * 0.61, 2.32, 2.32, 0.047, Color.BLACK, 16)
	stone.taper(Vector3.UP * 0.55, 0.61, 0.36, 1.21, TRIM)
	stone.taper(Vector3.UP * 1.73, 0.38, 1.09, 0.36, STONE, 16)
	stone.taper(Vector3.UP * 2.08, 1.13, 1.12, 0.16, TRIM, 16)
	flow.taper(Vector3.UP * 2.22, 1.09, 1.08, 0.043, Color.BLACK, 16)
	stone.taper(Vector3.UP * 2.21, 0.38, 0.19, 0.79, TRIM)
	stone.finial(Vector3.UP * 2.96, 0.26)
	for i in 16:
		var q := Basis(Vector3.UP, i * TAU / 16)
		stone.box(q * Vector3(0, 0.65, 2.32), Vector3(0.94, 0.28, 0.32), TRIM, q)
		if i % 2:
			continue
		var prev := Vector3(0, 2.21, 0.99)
		for j in 10:
			var u := (j + 1) / 10.0
			var stream := Vector3(0, 2.27 + 0.51 * u - 2.14 * u * u, 1.02 + 0.84 * u)
			flow.beam(q * prev, q * stream, 0.058 + 0.025 * u, Color.WHITE)
			prev = stream
		flow.crown(q * prev, Vector3(0.18, 0.092, 0.18), Color.WHITE)
	stone.place(_root, "Fountain", p)
	var water := flow.place(_root, "FountainWater", p)
	var material := ShaderMaterial.new()
	material.shader = Flow
	material.set_shader_parameter("ripples", preload("res://levels/world/weathering.tres"))
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Craft.column(_root, p, 2.49, 0.77, "Basin")


func _fair(p: Vector3, span: float, court_turn := false) -> void:
	var posts := Craft.new()
	for side: int in [-1, 1]:
		var base := Vector3.RIGHT * span * side
		posts.taper(base - Vector3.UP * 0.16, 0.44, 0.32, 0.97, STONE)
		posts.taper(base + Vector3.UP * 0.73, 0.166, 0.098, 4.96, BEAM)
		posts.finial(base + Vector3.UP * 5.57, 0.16)
		posts.box(base + Vector3.UP * 3.28, Vector3(1.33, 0.11, 0.15), BEAM)
		posts.lantern(base + Vector3(side * 0.54, 2.86, 0), 0.96)
		Craft.column(_root, p + base, 0.27, 5.49, "FestivalPole")
	if court_turn:
		# Use the festival pole at the turn so the lane and the arrow stay clear.
		var turn := p + Vector3.RIGHT * span
		var sign := Craft.new()
		sign.box(Vector3.UP * 3.79, Vector3(3.12, 0.64, 0.32), BEAM)
		Passages.board(_root, sign, turn, "Kestrel Court", 0.0, 3.79, 1)
		Passages.board(_root, sign, turn, "Kestrel Court", PI, 3.79, -1)
		sign.place(_root, "KestrelSign", turn)
	var dyes := [TEAL, TRIM, Color("a63520"), GOLD]
	var start := _rng.randi_range(0, dyes.size() - 1)
	var count := roundi(span * 4)
	for i in count:
		var x := lerpf(-1, 1, float(i) / count)
		var xx := x + 2.0 / count
		var a := Vector3(x * span, 4.38 + x * x * 1.14, 0)
		var b := Vector3(xx * span, 4.38 + xx * xx * 1.14, 0)
		var c := (a + b) / 2 + Vector3(0.034, -0.57, _rng.randf_range(-0.15, 0.17))
		var color: Color = dyes[(i + start) % dyes.size()]
		posts.beam(a, b, 0.032, CORD)
		posts.triangle(a, c, b, color)
		posts.triangle(a, b, c, color)
	posts.place(_root, "Pennants", p)


func _garden(p: Vector3, budget: Budget) -> void:
	var beds := Craft.new()
	beds.keep_at_distance = true
	beds.detail_size = 0.043
	for i in 3:
		await budget.pause()
		var base := Vector3((i - 1) * 2.21, 0, (i % 2) * 1.49)
		beds.taper(base, 1.1, 1.17, 0.54, STONE, 10)
		beds.taper(base + Vector3.UP * 0.49, 1.25, 1.24, 0.15, TRIM, 10)
		for j in 17:
			var offset := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * j) * sqrt(j / 16.0)
			var bud := base + offset + Vector3.UP * _rng.randf_range(0.83, 1.21)
			beds.shrub(bud - Vector3.UP * 0.08, 0.39, Color("4a692b"),
					Color("cb382e") if j % 3 else Color("ffc055"))
		Craft.column(_root, p + base, 1.13, 0.78, "FlowerBed")
	beds.place(_root, "RoseGarden", p)


func _seat(p: Vector3) -> void:
	var seat := Craft.new()
	seat.box(Vector3.UP * 0.49, Vector3(0.6, 0.14, 2.25), Craft.PINE)
	for z in [-0.88, 0.88]:
		seat.box(Vector3(0, 0.23, z), Vector3(0.53, 0.48, 0.33), STONE)
		seat.box(Vector3(0.0, 0.63, z), Vector3(0.09, 0.21, 0.43), BEAM)
	seat.place(_root, "Bench", p)
	Craft.solid(_root, p + Vector3.UP * 0.26, Vector3(0.58, 0.55, 2.19), "BenchSeat")


func _planter(p: Vector3) -> void:
	var planter := Craft.new()
	planter.keep_at_distance = true
	planter.detail_size = 0.043
	planter.taper(Vector3.ZERO, 0.27, 0.42, 0.54, Color("944f34"))
	planter.taper(Vector3.UP * 0.49, 0.46, 0.47, 0.16, Color("c07041"))
	for i in 7:
		var bud := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 0.29
		bud.y = _rng.randf_range(0.72, 0.84)
		planter.shrub(bud, 0.285, Color("426432"), Color("d7363e"))
	planter.place(_root, "Planter", p)
	Craft.column(_root, p, 0.44, 0.79, "Pot")


func outskirts(root: Node3D, village: Village, site: Dictionary, p: Vector3, rng: RandomNumberGenerator,
		budget: Budget) -> void:
	_root = root
	_rng = rng
	var side: int = site.side
	var yard := p + Vector3.RIGHT * side * _rng.randf_range(12.1, 13.7)
	var tall: bool = site.kind == "guardhouse"
	for direction: int in [-1, 1]:
		var lot := yard + Vector3.RIGHT * side * _rng.randf_range(0.7, 3.34)
		lot.z += direction * _rng.randf_range(10.27, 11.46)
		await budget.pause()
		village.house(lot, -side, tall or _rng.randf() > 0.61)
		await budget.pause()
		_planter(p + Vector3(5.4 * side, 0, direction * 11.36))
		_seat(p + Vector3(4.57 * side, 0, direction * 7.59))
		await budget.pause()
		var line := p + Vector3.BACK * direction * 13.15
		_border(line + Vector3.RIGHT * side * 4.52, line + Vector3.RIGHT * side * 8.48, true)
	await budget.pause()
	if site.kind == "well":
		_well(yard - Vector3.RIGHT * side * 3.3)
		await _garden(yard + Vector3.RIGHT * side * 4.81, budget)
	else:
		var kind := "apple" if site.kind == "orchard" else "guardhouse"
		Wayside.new().build(root, {"point": Vector2(yard.x, yard.z), "height": yard.y,
				"kind": kind, "yaw": -side * PI / 2.0})
		if site.kind == "orchard":
			await budget.pause()
			village.fence_at(Route.orchard_bounds(site))


func _well(p: Vector3) -> void:
	var model := Craft.new()
	model.taper(Vector3.DOWN * 0.21, 1.53, 1.43, 0.87, STONE, 12)
	model.taper(Vector3.UP * 0.66, 1.4, 1.41, 0.07, Color("244348"), 12)
	for i in 12:
		var q := Basis(Vector3.UP, i * TAU / 12)
		model.box(q * Vector3(0, 0.691, 1.29), Vector3(0.72, 0.23, 0.33), STONE, q)
		model.box(q * Vector3(0, 0.94, 1.29), Vector3(0.72, 0.31, 0.33), TRIM, q)
	for side: int in [-1, 1]:
		var pole := Vector3.RIGHT * 1.46 * side
		model.box(pole + Vector3.UP * 1.75, Vector3(0.24, 3.57, 0.24), BEAM)
		model.box(pole + Vector3.UP * 0.31, Vector3(0.36, 0.68, 0.36), TRIM)
		model.beam(pole + Vector3.UP * 3.61, pole + Vector3(0, 2.57, 1.68), 0.12, BEAM)
		model.beam(pole + Vector3.UP * 3.61, pole + Vector3(0, 2.57, -1.68), 0.12, BEAM)
		model.box(Vector3(0, 3.21, side * 0.91), Vector3(3.84, 0.15, 2.23),
				Color("803b26", 0.4), Basis(Vector3.RIGHT, 0.55 * side))
	model.box(Vector3.UP * 3.82, Vector3(4.16, 0.24, 0.29), BEAM)
	model.place(_root, "VillageWell", p)
	Craft.column(_root, p, 1.58, 2.34, "Well")


func _border(a: Vector3, b: Vector3, lit: bool) -> void:
	var wall := Craft.new()
	wall.keep_at_distance = true
	wall.detail_size = 0.043
	var center := (a + b) / 2
	var span := (b - a).abs()
	var size := span + Vector3(0.54, 0.78, 0.54)
	var count := ceili(span.length() / 4.2)
	wall.box(Vector3.UP * 0.31, size, STONE.darkened(0.19))
	wall.box(Vector3.UP * 0.71, size + Vector3(0.07, -0.62, 0.07), TRIM)
	for i in count + 1:
		var base := a.lerp(b, float(i) / count) - center
		wall.box(base + Vector3.UP * 0.61, Vector3(0.78, 1.38, 0.78), STONE)
		wall.box(base + Vector3.UP * 1.34, Vector3(0.87, 0.18, 0.87), TRIM)
		if lit and i == 0:
			wall.taper(base + Vector3.UP * 1.4, 0.15, 0.095, 0.78, BEAM)
			wall.lantern(base + Vector3.UP * 2.51, 1.31)
		else:
			wall.taper(base + Vector3.UP * 1.4, 0.56, 0.18, 0.21, TILE, 4)
	for i in range(1, count * 8):
		var sprig := a.lerp(b, float(i) / (count * 8)) - center
		sprig.y = _rng.randf_range(0.73, 1.06)
		wall.shrub(sprig, 0.51, Color("466526").lightened(_rng.randf() * 0.088),
				Color("d34836") if i % 3 else Color.TRANSPARENT)
	wall.place(_root, "RoseHedge", center)
	Craft.solid(_root, center + Vector3.UP * 0.54, size + Vector3(0.11, 0.31, 0.11), "GardenWall")
	if lit:
		Craft.column(_root, a, 0.34, 2.73, "Lamp")
