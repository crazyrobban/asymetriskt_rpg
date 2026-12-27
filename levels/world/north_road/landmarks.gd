extends RefCounted

const Person := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Village := preload("res://levels/world/settlement.gd")
const Geo := preload("res://levels/world/geometry.gd")
const BEAM := Color("593829")
const WOOD := Color("a96e3e")
const STRAW := Color("d9a64a")
const LINEN := Color("f6dfae")

var _root: Node3D
var sails: Array[Node3D] = []


func build(root: Node3D, plan: Route, zone: int) -> void:
	_root = root
	var buildings := Village.new()
	buildings.prepare(root, plan.seed_value)
	var entrance := plan.route_point(-zone * Route.LENGTH if zone else -Route.START - 9)
	buildings.sign_at(entrance + Vector3.RIGHT * 4)
	if zone > 0:
		buildings.sign_at(entrance + Vector3.LEFT * 4)
	for site in plan.sites:
		if Route.zone_at(site.point.y) != zone:
			continue
		var p := plan.route_point(site.point.y)
		for field in site.fields:
			buildings.fence_at(field)
		match site.kind:
			"shelter":
				_shelter(p + Vector3.RIGHT * site.side * 10, site.side)
			"cairn":
				for side in [-1, 1]:
					_cairn(p + Vector3.RIGHT * side * 5)
			"gate":
				_summit(p)
			"barn":
				_barn(p + Vector3.RIGHT * site.side * 14)
			"wagon":
				_cart(p + Vector3.RIGHT * site.side * 6)
			"camp":
				_camp(p + Vector3.RIGHT * site.side * 10)
			"river":
				buildings.bridge_at(site.point)
			"market":
				buildings.cottages(p)
				sails.append(buildings.mill_at(p + Vector3(site.side * 19, 0, 7)))
				_stall(p + Vector3(-6, 0, 19), Color("a03527"), "Outfitter")
				_stall(p + Vector3(6, 0, 19), Color("22645c"), "Provisions")
			"pasture":
				_hay(p + Vector3.RIGHT * site.side * 9)


func _hay(p: Vector3) -> void:
	var hay := Geo.new()
	for i in 3:
		var center := Vector3(i - 1, 0.53, 0) if i < 2 else Vector3(-0.5, 1.53, 0)
		hay.box(center, Vector3(0.98, 1, 1.8), STRAW.lightened(i * 0.06))
		for z in [-0.5, 0.5]:
			hay.box(center + Vector3(0, 0, z), Vector3(1, 1.02, 0.06), WOOD)
	hay.place(_root, "Hay", p)
	Geo.solid(_root, p + Vector3(-0.5, 0.9, 0), Vector3(2, 1.8, 1.8), "Bales")


func _barn(p: Vector3) -> void:
	var barn := Geo.new()
	var red := Color("a04b35")
	barn.box(Vector3.UP * 1.9, Vector3(10, 4, 13), red)
	for side in [-1, 1]:
		var z: float = side * 6.54
		barn.triangle(Vector3(-5 * side, 3.9, z), Vector3(5 * side, 3.9, z), Vector3(0, 7, z), red)
		barn.box(Vector3(side * 2.7, 5.41, 0), Vector3(6.6, 0.32, 14), Color("42454a"),
				Basis(Vector3.BACK, -side * 0.57))
		barn.box(Vector3(0, 1.74, z), Vector3(4, 3.5, 0.22), BEAM)
		for x in [-1.8, 1.8]:
			barn.beam(Vector3(x, 0.2, z * 1.02), Vector3(-x, 3.3, z * 1.02), 0.16, WOOD)
		for i in range(-3, 4):
			barn.box(Vector3(side * 5, 2, i * 2.1), Vector3(0.24, 4.1, 0.24), BEAM)
	barn.place(_root, "Barn", p)
	Geo.solid(_root, p + Vector3.UP * 2, Vector3(10, 4, 13), "BarnWalls")
	_hay(p + Vector3(1, 0, 9))


func _cart(p: Vector3) -> void:
	var cart := Geo.new()
	cart.box(Vector3.UP * 0.86, Vector3(1.7, 0.18, 3.2), WOOD)
	for side in [-1, 1]:
		for i in 3:
			cart.box(Vector3(side * 0.83, 1.02 + i * 0.23, 0), Vector3(0.09, 0.19, 3.2), WOOD)
		cart.box(Vector3(side * 0.51, 0.72, 1.4), Vector3(0.13, 0.16, 4.5), BEAM)
		for z in [-1, 1]:
			var hub := Vector3(side, 0.67, z)
			for i in 12:
				var spoke := Vector3.UP.rotated(Vector3.RIGHT, i * TAU / 12)
				cart.beam(hub, hub + spoke * 0.63, 0.056, WOOD)
				cart.beam(hub + spoke * 0.63, hub + spoke.rotated(Vector3.RIGHT, TAU / 12) * 0.63, 0.11, BEAM)
	cart.place(_root, "Wagon", p)
	Geo.solid(_root, p + Vector3.UP * 0.8, Vector3(2, 1.6, 3.2), "Cart")


func _camp(p: Vector3) -> void:
	var camp := Geo.new()
	var flames := Geo.new()
	for i in 10:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 10) * 0.79
		camp.crown(offset, Vector3(0.26, 0.28, 0.26), Color("76716a"))
	for i in 5:
		var log_end := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5) * 0.55
		camp.beam(log_end, Vector3.UP * 0.73, 0.16, BEAM)
		flames.crown(log_end * 0.45 + Vector3.UP * 0.5, Vector3(0.19, 0.6, 0.19), Color("ff7920"))
	flames.crown(Vector3.UP * 0.67, Vector3(0.24, 0.78, 0.24), Color("ffdd61"))
	for side in [-1, 1]:
		camp.box(Vector3(side * 0.72, 1, -3.2), Vector3(2.6, 0.12, 3.3), LINEN,
				Basis(Vector3.BACK, -side * 0.96))
		camp.box(Vector3(side * 2, 0.2, 0), Vector3(0.42, 0.4, 2.1), WOOD)
	var fire := camp.place(_root, "Campfire", p)
	Geo.solid(_root, p + Vector3(0, 0.8, -3.2), Vector3(2.8, 1.6, 3.3), "Tent")
	var flame := flames.place(fire, "Flames")
	var ember := ShaderMaterial.new()
	ember.shader = preload("res://levels/world/north_road/fire.gdshader")
	flame.material_override = ember
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = Color("ff932e")
	light.omni_range = 4
	light.position.y = 1.1
	fire.add_child(light)
	var marker := Marker3D.new()
	marker.name = "Encounter"
	marker.position.z = 2.5
	fire.add_child(marker)
	marker.add_to_group("encounter_sites")


func _stall(p: Vector3, color: Color, service: String) -> void:
	var stall := Geo.new()
	for x in [-1.8, 1.8]:
		for z in [-1, 1]:
			stall.box(Vector3(x, 1.4, z), Vector3(0.14, 2.8, 0.14), BEAM)
	for i in range(-4, 5):
		var stripe := color if i % 2 == 0 else LINEN
		stall.box(Vector3(i * 0.5, 2.85, 0), Vector3(0.5, 0.12, 3.1), stripe, Basis(Vector3.RIGHT, 0.15))
		stall.box(Vector3(i * 0.5, 2.43, 1.49), Vector3(0.5, 0.36, 0.08), stripe)
	stall.box(Vector3(0, 0.5, 1), Vector3(3.8, 1, 0.84), WOOD)
	for h in [0.14, 0.92]:
		stall.box(Vector3(0, h, 1), Vector3(3.91, 0.14, 0.96), BEAM)
	for i in range(-4, 5):
		stall.box(Vector3(i * 0.4, 0.54, 1.43), Vector3(0.37, 0.66, 0.05), WOOD.lightened(absf(i) * 0.03))
	for i in range(-3, 4):
		stall.crown(Vector3(i * 0.47, 1.18, 1), Vector3(0.21, 0.26, 0.22), STRAW if i % 2 else color)
	var shop := stall.place(_root, service, p)
	Geo.solid(_root, p + Vector3(0, 0.5, 1), Vector3(3.8, 1, 0.84), "Counter")
	var vendor := Marker3D.new()
	vendor.name = "Vendor"
	shop.add_child(vendor)
	vendor.add_to_group("vendor_sites")
	# Placeholders for RPG-94. They have no combat, dialogue or trading logic.
	var merchant := Person.new("Warrior") if service == "Outfitter" else Person.new("Rogue", {
		"gender": "Female", "hair": "Bun", "hair_color": 2})
	merchant.rotation.y = PI
	vendor.add_child(merchant)
	var clothes: int = Gear.ITEMS.Shirt | Gear.ITEMS.Pants | Gear.ITEMS.Shoes
	merchant.human.wear(clothes | Gear.ITEMS.Hat if service == "Outfitter" else clothes)
	merchant.animate_motion(0, 0, false, false)
	Geo.solid(_root, p + Vector3.UP, Vector3(0.8, 2, 0.8), "Shopkeeper")


func _shelter(p: Vector3, side: int) -> void:
	# An open-fronted timber shelter faces the track. Only the walls block travel.
	var hut := Geo.new()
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
			hut.box(center, Vector3(5.5, 0.16, 0.43), Color("4a3831").lightened(0.03 * (i % 3)), tilt)
		hut.beam(Vector3(-2, 4.14, 0), Vector3(-2, 2.85, face * 2.1), 0.2, BEAM)
		hut.beam(Vector3(2, 4.14, 0), Vector3(2, 2.85, face * 2.1), 0.2, BEAM)
		Geo.solid(_root, p + Vector3(0, 1.4, face * 2), Vector3(4.2, 2.8, 0.28), "SideWall")
	Geo.solid(_root, p + Vector3(side * 2, 1.4, 0), Vector3(0.28, 2.8, 4.2), "BackWall")
	Geo.solid(_root, p + Vector3.UP * 3.15, Vector3(5.3, 0.25, 4.6), "Roof")
	for i in 3:
		for j in 4 - i:
			var log_pos := Vector3(j * 0.48 - 0.72 + i * 0.24, 0.22 + i * 0.4, 3.4)
			hut.box(log_pos, Vector3(0.42, 0.42, 2.2), BEAM, Basis(Vector3.BACK, PI / 4))
			hut.box(log_pos + Vector3.BACK * 1.11, Vector3(0.33, 0.33, 0.03), STRAW, Basis(Vector3.BACK, PI / 4))
	Geo.solid(_root, p + Vector3(0, 0.54, 3.4), Vector3(1.95, 1.08, 2.2), "Woodpile")
	hut.place(_root, "TrailShelter", p)


func _cairn(p: Vector3) -> void:
	var cairn := Geo.new()
	for i in 6:
		var width := 1.06 - i * 0.14
		cairn.crown(Vector3(0, i * 0.32, 0), Vector3(width, 0.44, width * 0.79),
				Color("666672").lightened(0.07 * (i % 3)))
	cairn.box(Vector3.UP * 2.5, Vector3(0.09, 2.3, 0.09), BEAM)
	cairn.box(Vector3(0.35, 3.28, 0), Vector3(0.72, 0.49, 0.04), Color("be452b"))
	cairn.place(_root, "Cairn", p)
	Geo.solid(_root, p + Vector3.UP * 0.84, Vector3(1.25, 1.8, 1.25), "CairnBase")


func _summit(p: Vector3) -> void:
	var gate := Geo.new()
	for side in [-1, 1]:
		var x: float = 5.0 * side
		var stone := Color("555463")
		for i in 13:
			var width := 2.9 if i in [0, 1, 8, 12] else 2.4
			gate.box(Vector3(x, i * 0.64 + 0.28, 0), Vector3(width, 0.63, width), stone.lightened((i % 3) * 0.06))
		for dx in [-0.95, 0.95]:
			for z in [-0.95, 0.95]:
				gate.box(Vector3(x + dx, 8.86, z), Vector3(0.84, 1.16, 0.84), stone)
				gate.box(Vector3(x + dx, 9.5, z), Vector3(0.94, 0.16, 0.94), Color("dbe4e9"))
		for face in [-1, 1]:
			var front := Vector3(x, 4.3, face * 1.51)
			gate.box(front + Vector3.UP * 2.5, Vector3(2.15, 0.13, 0.19), STRAW)
			gate.box(front, Vector3(1.55, 4.92, 0.07), Color("86292d"))
			gate.box(front + Vector3.BACK * face * 0.06, Vector3(0.84, 0.84, 0.08), STRAW, Basis(Vector3.BACK, PI / 4))
		Geo.solid(_root, p + Vector3(x, 4.6, 0), Vector3(2.9, 9.3, 2.9), "GateTower")
	gate.place(_root, "SummitGate", p)
