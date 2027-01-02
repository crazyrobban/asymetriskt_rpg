extends RefCounted

const Budget := preload("res://levels/world/build_budget.gd")
const Inn := preload("res://levels/world/tavern/inn.gd")
const Roosts := preload("res://levels/world/north_road/havens/roosts.gd")
const Highhaven := preload("res://levels/world/north_road/highhaven.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Village := preload("res://levels/world/settlement.gd")
const Geometry := preload("res://levels/world/geometry.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Market := preload("res://levels/world/north_road/market.gd")
const Passages := preload("res://levels/world/north_road/passages.gd")
const Wayside := preload("res://levels/world/north_road/wayside.gd")
const BEAM := Craft.OAK
const WOOD := Craft.PINE
const LINEN := Color("f6dfae")

var _root: Node3D
var sails: Array[Node3D] = []


func build(root: Node3D, plan: Route, zone: int, tavern: Inn, budget := Budget.new()) -> void:
	_root = root
	var buildings := Village.new()
	buildings.prepare(root, plan.seed_value)
	await Passages.new().build(root, plan, zone, budget)
	if Route.ZONES[zone].type == "Sanctuary":
		await budget.pause()
		Highhaven.lamps(root, plan, zone)
	for trail in plan.byways:
		for sight in trail.sights:
			if Route.zone_at(sight.point.y) == zone:
				await budget.pause()
				Wayside.new().build(root, sight)
	for site in plan.sites:
		if Route.zone_at(site.point.y) != zone:
			continue
		await budget.pause()
		var p := plan.route_point(site.point.y)
		if site.kind in ["river", "market", "wagon", "gate"] or site == plan.sites.front():
			var height := 31 if site.kind in ["market", "gate"] else 19
			_flock(p + Vector3.UP * height, plan.random_stream("rooks", int(p.z)))
		for field in site.fields:
			await budget.pause()
			buildings.fence_at(field)
		match site.kind:
			"shelter":
				_shelter(p + Vector3.RIGHT * site.side * 10, site.side)
			"cairn":
				for side in [-1, 1]:
					_cairn(p + Vector3.RIGHT * side * 5)
			"gate":
				_summit(p)
				Passages.curtain(_root, plan, p, 6.63, 6.48)
			"barn":
				_barn(p + Vector3.RIGHT * site.side * 14)
			"wagon":
				_cart(p + Vector3.RIGHT * site.side * 6)
			"camp":
				_camp(p + Vector3.RIGHT * site.side * 10)
			"river":
				buildings.bridge_at(site.point)
			"market":
				var town := Highhaven.new()
				sails.append(await town.build(root, buildings, p, site.side,
						plan.random_stream("market", zone), tavern, budget))
			"well", "guardhouse", "orchard":
				await Highhaven.new().outskirts(root, buildings, site, p,
						plan.random_stream(site.kind, zone), budget)
			"pasture":
				_hay(p + Vector3.RIGHT * site.side * 9)
	if Route.ZONES[zone].id == &"highhaven":
		await budget.pause()
		Roosts.highhaven(root, buildings.ridges, plan.random_stream("rooftops", zone))


func _flock(p: Vector3, rng: RandomNumberGenerator) -> void:
	# All birds in the flock share one draw. Four per-bird flight parameters
	# travel in the vertex colour, keeping the animation off the scene thread.
	var birds := Geometry.new()
	var heading := rng.randf()
	for i in rng.randi_range(3, 6):
		var flight := Color(rng.randf(), rng.randf(), fposmod(heading + i * 0.077, 1.0), rng.randf())
		var head := Vector3(0, 0.04, -0.39)
		var tail := Vector3(0, 0.02, 0.4)
		for side: int in [-1, 1]:
			var shoulder := Vector3(side * 0.065, 0, -0.15)
			var hip := shoulder + Vector3.BACK * 0.3
			var elbow := Vector3(side * 0.47, 0, -0.18)
			birds.quad(head, shoulder, hip, tail, flight)
			birds.triangle(hip, tail, tail + Vector3.RIGHT * side * 0.137, flight)
			birds.quad(shoulder, elbow, elbow + Vector3.BACK * 0.33, hip, flight)
			birds.triangle(elbow, Vector3(side * 0.98, 0, 0.083), elbow + Vector3.BACK * 0.33, flight)
	var flock := birds.place(_root, "Rooks", p)
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/world/north_road/rooks.gdshader")
	flock.material_override = material
	flock.custom_aabb = AABB(Vector3(-28, -6, -28), Vector3(56, 12, 56))
	flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.visibility_range_end = 225


func _hay(p: Vector3) -> void:
	var hay := Craft.new()
	hay.keep_at_distance = true
	hay.detail_size = 0.039
	var straw := Color("c59349", 0.48)
	hay.taper(Vector3.DOWN * 0.1, 1.396, 1.501, 0.83, straw.darkened(0.071), 18)
	hay.taper(Vector3.UP * 1.89, 0.086, 0.077, 0.66, BEAM)
	for i in 5:
		var w := 1.644 - i * 0.278
		var h := 0.573 + i * 0.257
		var shade := straw.lightened(0.04 * (i % 3))
		hay.keep_at_distance = true
		hay.taper(Vector3.UP * h, w, maxf(0.05, w - 0.512), 0.48, shade, 18)
		hay.keep_at_distance = false
		for j in 59:
			var dir := Vector3.BACK.rotated(Vector3.UP, j * TAU / 59 + 0.051 * i)
			var tip := dir * (w + 0.057 + sin(j * 17.1) * 0.04) + Vector3.UP * (h - 0.091 + 0.066 * cos(j * 2.7))
			var root := dir * (w - 0.18) + Vector3.UP * (h + 0.14)
			var side := Vector3.UP.cross(dir) * minf(w * 0.09, 0.065)
			hay.triangle(root + side, root - side, tip, shade.darkened(0.14 * sin(j * 0.79)))
	hay.keep_at_distance = true
	for i in 6:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6)
		var shoulder := dir * 1.734 + Vector3.UP * 0.565
		hay.beam(dir * 1.48 - Vector3.UP * 0.06, shoulder, 0.041, BEAM)
		hay.beam(shoulder, Vector3.UP * 2.24, 0.041, BEAM)
	hay.taper(Vector3.UP * 2.26, 0.121, 0.113, 0.093, Craft.IRON)
	hay.place(_root, "Hay", p)
	Craft.column(_root, p, 1.37, 1.75, "Haystack")


func _barn(p: Vector3) -> void:
	var barn := Craft.new()
	var red := Color("913825", 0.55)
	var rim := Color("d6bc8e", 0.6)
	barn.box(Vector3.UP * 1.9, Vector3(10, 4, 13), red)
	barn.box(Vector3.UP * 0.14, Vector3(10.43, 0.61, 13.41), Craft.ASHLAR)
	barn.box(Vector3.UP * 7.13, Vector3(0.26, 0.31, 14.68), BEAM)
	Craft.roof(_root, p + Vector3.UP * 3.75, 5.57, 3.55, 14.33, false, 0.33)
	for side: int in [-1, 1]:
		var z := side * 6.54
		barn.box(Vector3(side * 5.538, 3.565, 0), Vector3(0.17, 0.21, 14.54), BEAM)
		barn.triangle(Vector3(-5 * side, 3.9, z), Vector3(5 * side, 3.9, z), Vector3(0, 7, z), red)
		barn.box(Vector3(side * 2.7, 5.41, 0), Vector3(6.88, 0.33, 14.33), Craft.SLATE,
				Basis(Vector3.BACK, -side * 0.57))
		barn.box(Vector3(0, 3.86, z), Vector3(10.72, 0.29, 0.42), rim)
		barn.box(Vector3(0, 4.93, z), Vector3(1.86, 1.92, 0.24), BEAM)
		for slat in range(-3, 4):
			barn.box(Vector3(slat * 0.22, 4.89, z * 1.022), Vector3(0.165, 1.56, 0.09), WOOD)
		for half: int in [-1, 1]:
			barn.beam(Vector3(0, 7.1, z * 1.11), Vector3(half * 5.51, 3.61, z * 1.11), 0.21, rim)
			barn.box(Vector3(half * 2.08, 1.92, z), Vector3(0.26, 3.82, 0.38), rim)
			barn.box(Vector3(half * 1.01, 1.82, z * 1.022), Vector3(1.93, 3.72, 0.26), Color(BEAM, 0.55))
			barn.beam(Vector3(0, 0.12, z * 1.045), Vector3(half * 1.94, 3.64, z * 1.045), 0.159, WOOD)
			for y in [0.26, 3.48]:
				barn.box(Vector3(half * 1.01, y, z * 1.045), Vector3(1.92, 0.16, 0.14), WOOD)
			barn.lantern(Vector3(half * 2.5, 2.82, z * 1.045))
		barn.box(Vector3(0, 6.28, z + side * 0.31), Vector3(0.219, 0.19, 1.42), BEAM)
		barn.box(Vector3(0, 6.28, z + side * 0.877), Vector3(0.25, 0.24, 0.101), Craft.IRON)
		barn.ring(Vector3(0, 6.104, z + side * 0.88), Basis(Vector3.UP, PI if side < 0 else 0.0),
				0.15, 0.037, Craft.IRON)
		for half: int in [-1, 1]:
			barn.box(Vector3(half * 2.5, 3.25, z + side * 0.167), Vector3(0.107, 0.096, 0.57), Craft.IRON)
			barn.box(Vector3(half * 4.92, 1.99, z), Vector3(0.225, 3.97, 0.217), BEAM)
			barn.beam(Vector3(half * 2.11, 0.38, z), Vector3(half * 4.97, 3.84, z), 0.143, BEAM)
			for y in [0.71, 3.12]:
				barn.box(Vector3(half * 1.84, y, z + side * 0.327), Vector3(0.74, 0.121, 0.109), Craft.IRON)
				barn.box(Vector3(half * 1.978, y, z + side * 0.381), Vector3(0.097, 0.31, 0.11), Craft.IRON)
			barn.box(Vector3(half * 0.206, 1.62, z + side * 0.319), Vector3(0.211, 0.299, 0.09), Craft.IRON)
			barn.ring(Vector3(half * 0.204, 1.573, z + side * 0.408),
					Basis(Vector3.UP, PI if side < 0 else 0.0), 0.123, 0.025, Craft.BRASS)
		for i in range(-3, 4):
			barn.box(Vector3(side * 5, 2, i * 2.13), Vector3(0.24, 4.1, 0.24), BEAM)
			if i < 3:
				barn.beam(Vector3(side * 5, 0.46, i * 2.13), Vector3(side * 5, 3.78, (i + 1) * 2.13), 0.16, BEAM)
				barn.box(Vector3(side * 5.07, 2.79, i * 2.13 + 1.07), Vector3(0.17, 0.87, 0.81), BEAM)
				for gap in [-0.18, 0.18]:
					barn.pane(Vector3(side * 5.175, 2.79, i * 2.13 + 1.07 + gap),
							Vector2(0.261, 0.635), Basis(Vector3.UP, side * PI * 0.5), Craft.AMBER)
	barn.place(_root, "Barn", p)
	Craft.solid(_root, p + Vector3.UP * 2, Vector3(10.4, 4, 13.51), "BarnWalls")
	_hay(p + Vector3(3.54, 0, 8.82))


func _cart(p: Vector3) -> void:
	var cart := Craft.new()
	cart.box(Vector3.UP * 0.86, Vector3(1.7, 0.18, 3.2), WOOD)
	for side: int in [-1, 1]:
		for i in 3:
			cart.box(Vector3(side * 0.83, 1.02 + i * 0.23, 0), Vector3(0.09, 0.19, 3.2), WOOD)
		cart.box(Vector3(side * 0.51, 0.72, 1.4), Vector3(0.13, 0.16, 4.5), BEAM)
		for z in [-1, 1]:
			var hub := Vector3(side, 0.67, z)
			cart.box(hub, Vector3(0.21, 0.23, 0.23), Craft.IRON)
			cart.box(Vector3(0.87 * side, 1.49, z), Vector3(0.12, 1.44, 0.11), BEAM)
			for i in 12:
				var spoke := Vector3.UP.rotated(Vector3.RIGHT, i * TAU / 12)
				cart.beam(hub, hub + spoke * 0.63, 0.056, WOOD)
				cart.beam(hub + spoke * 0.63, hub + spoke.rotated(Vector3.RIGHT, TAU / 12) * 0.63, 0.11, BEAM)
	# Hoops and an open-backed canvas hood leave a view of the cargo.
	for i in 11:
		var pitch := (i - 5) * PI / 11
		var point := Vector3(sin(pitch) * 0.95, 1.59 + cos(pitch) * 0.95, 0)
		var orientation := Basis(Vector3.BACK, -pitch)
		cart.box(point, Vector3(0.29, 0.078, 3.35), LINEN.darkened(0.042 * (i % 3)), orientation)
		for z in [-1.65, 0, 1.65]:
			cart.box(point + Vector3.BACK * z, Vector3(0.32, 0.13, 0.089), BEAM, orientation)
	cart.lantern(Vector3(0.77, 1.65, 1.82), 0.74)
	Market.barrel(cart, Vector3(-0.31, 0.94, 0.28), 1.03)
	Market.barrel(cart, Vector3(0.31, 0.94, -0.5), 1.0)
	cart.place(_root, "Wagon", p)
	Craft.solid(_root, p + Vector3.UP * 1.19, Vector3(2, 2.38, 3.34), "Cart")
	Craft.solid(_root, p + Vector3(0, 0.73, 2.61), Vector3(1.23, 0.17, 2.1), "Shafts")


func _camp(p: Vector3) -> void:
	var camp := Craft.new()
	for i in 10:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 10) * 0.79
		camp.crown(offset, Vector3(0.26, 0.28, 0.26), Color("76716a"))
	for i in 5:
		var log_end := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5) * 0.55
		camp.beam(log_end, Vector3.UP * 0.73, 0.16, BEAM)
	camp.box(Vector3(0, 2.5, -3.2), Vector3(0.14, 0.17, 4.14), BEAM)
	camp.box(Vector3(0, 0.04, -3.2), Vector3(2.69, 0.093, 3.14), Color("974437"))
	var canvas := Color("ad633d")
	for side: int in [-1, 1]:
		var tilt := Basis(Vector3.BACK, -side * 1.04)
		camp.box(Vector3(side * 0.754, 1.22, -3.2), Vector3(2.95, 0.079, 3.39), canvas, tilt)
		for z in [-4.84, -1.56]:
			camp.beam(Vector3(1.42 * side, 0, z), Vector3(-0.22 * side, 2.81, z), 0.14, BEAM)
			camp.beam(Vector3(0.55 * side, 1.69, z), Vector3(2.13 * side, 0, z), 0.035, LINEN)
			camp.box(Vector3(2.13 * side, 0.06, z), Vector3(0.12, 0.26, 0.12), BEAM)
		for z in [-4.55, -1.80]:
			camp.box(Vector3(side * 0.754, 1.24, z), Vector3(2.99, 0.098, 0.14), LINEN, tilt)
		camp.triangle(Vector3(side * 1.38, 0, -1.49), Vector3(0, 2.31, -1.49),
				Vector3(side * 0.95, 0, -1.49), LINEN)
		for z in [-0.81, 0.81]:
			camp.box(Vector3(side * 2.12, 0.21, z), Vector3(0.46, 0.43, 0.17), BEAM)
		camp.box(Vector3(side * 2.12, 0.46, 0), Vector3(0.42, 0.15, 2.16), WOOD)
		Craft.solid(_root, p + Vector3(side * 2.12, 0.26, 0), Vector3(0.43, 0.55, 2.12), "CampBench")
	camp.triangle(Vector3(-1.39, 0, -4.78), Vector3(1.39, 0, -4.78), Vector3(0, 2.32, -4.78), canvas)
	camp.lantern(Vector3(0, 2.04, -1.23), 0.77)
	Market.barrel(camp, Vector3(-2.01, 0, -2.78), 1.21)
	Craft.column(_root, p + Vector3(-2.01, 0, -2.78), 0.43, 1.19, "Supplies")
	var fire := camp.place(_root, "Campfire", p)
	Craft.solid(_root, p + Vector3(0, 0.8, -3.2), Vector3(2.8, 1.6, 3.3), "Tent")
	Wayside.light_fire(fire, Vector3.ZERO, 0.83)
	var marker := Marker3D.new()
	marker.name = "Encounter"
	marker.position.z = 2.5
	fire.add_child(marker)
	marker.add_to_group("encounter_sites")


func _shelter(p: Vector3, side: int) -> void:
	# An open-fronted timber shelter faces the track. Only the walls block travel.
	var hut := Craft.new()
	for x in [-2, 2]:
		for z in [-2, 2]:
			hut.box(Vector3(x, 1.6, z), Vector3(0.26, 3.4, 0.26), BEAM)
	for i in 10:
		var y := 0.13 + i * 0.27
		var plank := WOOD.darkened(0.11 * (i % 3))
		hut.box(Vector3(side * 2, y, 0), Vector3(0.18, 0.25, 4), plank)
		for z in [-2, 2]:
			hut.box(Vector3(0, y, z), Vector3(4, 0.25, 0.18), plank)
	for face in [-1, 1]:
		var tilt := Basis(Vector3.RIGHT, 0.55 * face)
		for i in 8:
			var center := Vector3(0, 4.12 - 0.19 * i, face * (0.15 + i * 0.31))
			hut.box(center, Vector3(5.5, 0.16, 0.43), Color("4a3831", 0.4).lightened(0.03 * (i % 3)), tilt)
		hut.beam(Vector3(-2, 4.14, 0), Vector3(-2, 2.85, face * 2.1), 0.2, BEAM)
		hut.beam(Vector3(2, 4.14, 0), Vector3(2, 2.85, face * 2.1), 0.2, BEAM)
		Craft.solid(_root, p + Vector3(0, 1.4, face * 2), Vector3(4.2, 2.8, 0.28), "SideWall")
	Craft.solid(_root, p + Vector3(side * 2, 1.4, 0), Vector3(0.28, 2.8, 4.2), "BackWall")
	Craft.roof(_root, p + Vector3.UP * 2.77, 2.49, 1.53, 5.5, true)
	for i in 3:
		for j in 4 - i:
			var log_pos := Vector3(j * 0.48 - 0.72 + i * 0.24, 0.22 + i * 0.4, 3.4)
			hut.firewood(log_pos, 2.2)
	Craft.solid(_root, p + Vector3(0, 0.54, 3.4), Vector3(1.95, 1.08, 2.2), "Woodpile")
	hut.lantern(Vector3(-2.17 * side, 2.37, -1.76))
	hut.lantern(Vector3(-2.17 * side, 2.37, 1.76))
	hut.place(_root, "TrailShelter", p)


func _cairn(p: Vector3) -> void:
	var cairn := Craft.new()
	for i in 6:
		var width := 1.06 - i * 0.14
		cairn.crown(Vector3(0, i * 0.32, 0), Vector3(width, 0.44, width * 0.79),
				Color("666672").lightened(0.07 * (i % 3)))
	cairn.box(Vector3.UP * 2.5, Vector3(0.09, 2.3, 0.09), BEAM)
	cairn.box(Vector3(0.35, 3.28, 0), Vector3(0.72, 0.49, 0.04), Color("be452b"))
	cairn.place(_root, "Cairn", p)
	Craft.solid(_root, p + Vector3.UP * 0.84, Vector3(1.25, 1.8, 1.25), "CairnBase")


func _summit(p: Vector3) -> void:
	var gate := Craft.new()
	var stone := Color("555766", 0.2)
	var snow := Color("dbe4e9")
	var rim := Color("8f9099")
	gate.arch(Vector3.UP * 3.67, 3.56, 0.77, 2.49, rim, 19, 5.19)
	gate.box(Vector3.UP * 8.86, Vector3(9.84, 0.52, 2.69), stone)
	gate.box(Vector3.UP * 9.18, Vector3(9.84, 0.27, 2.81), snow)
	Craft.solid(_root, p + Vector3.UP * 8.03, Vector3(8.15, 2.43, 2.65), "Lintel")
	for side: int in [-1, 1]:
		var x := 5.16 * side
		var footing := Vector3.RIGHT * x
		gate.box(footing + Vector3.UP * 5.19, Vector3(3.21, 10.97, 3.24), stone)
		for y in [0.57, 2.0, 7.82, 9.88, 10.49]:
			var width := 3.96 if y > 9 else 3.56
			gate.box(footing + Vector3.UP * y, Vector3(width, 0.42, width), rim)
			gate.box(footing + Vector3.UP * (y + 0.24), Vector3(width + 0.15, 0.11, width + 0.14), snow)
		for dx in [-1.4, 1.4]:
			for z in [-1.4, 1.4]:
				gate.box(Vector3(x + dx, 5.31, z), Vector3(0.65, 10.89, 0.65), stone.lightened(0.12))
				gate.box(Vector3(x + dx, 11.18, z), Vector3(0.91, 1.22, 0.91), stone)
				gate.box(Vector3(x + dx, 11.88, z), Vector3(1.02, 0.22, 1.05), snow)
		for face: int in [-1, 1]:
			var bar := Vector3(x, 8.86, face * 2.08)
			gate.box(bar, Vector3(2.62, 0.15, 0.26), Craft.BRASS)
			gate.box(bar - Vector3.BACK * face * 0.27, Vector3(0.21, 0.24, 0.81), BEAM)
			Heraldry.banner(_root, p + bar, Vector2(1.89, 5.39), Color("832832"), PI if face < 0 else 0)
			gate.lantern(Vector3(x, 2.7, face * 1.89), 1.48)
			for j in 9:
				var base := Vector3(side * (0.25 + 0.36 * j), 9.09, face * 1.39)
				var h := 0.43 + 0.37 * sin(1.34 * j + side)
				gate.taper(base - Vector3.UP * h, 0.011, 0.091, h, Color("b7d1db"), 5)
		gate.taper(footing + Vector3.UP * 10.61, 0.59, 1.14, 0.89, Craft.IRON)
		gate.taper(footing + Vector3.UP * 11.43, 1.22, 1.25, 0.19, Craft.BRASS)
		Wayside.light_fire(_root, p + footing + Vector3.UP * 11.56, 1.91)
		Craft.solid(_root, p + footing + Vector3.UP * 5.45, Vector3(3.57, 11.1, 3.62), "GateTower")
	gate.place(_root, "SummitGate", p)
