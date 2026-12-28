extends RefCounted
## Highhaven's two vendor sites. Keep their stable names and markers for RPG-94.

const Craft := preload("res://levels/world/architecture.gd")
const Trees := preload("res://levels/world/trees.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Person := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const BEAM := Craft.OAK
const WOOD := Craft.PINE
const LINEN := Color("fff0cb")
const FRUIT: Array[Color] = [
	Color("bd281c", 0.97), Color("929425", 0.97), Color("f39921", 0.97), Color("712540", 0.97),
]
const CLOTH := [Color("8b3831"), Color("235362"), Color("d98c2a"), Color("5b4566")]


# Cosmetic only. Keep the vendor markers free for the trading system.
class Keeper extends Person:
	@onready var visitor: Node3D = get_tree().get_first_node_in_group("local_player")
	var _phase := 0.0
	var _look := 0.0
	var _greeted := false
	var _nod := 1.0
	var _elapsed := 0.0
	var _clock := 0.0

	func _process(delta: float) -> void:
		if not visitor:
			return
		_clock += delta
		var offset := to_local(visitor.global_position)
		var distance := offset.length()
		if distance > 28.0:
			_greeted = false
			_elapsed = 0.0
			return
		# Skinning both full character rigs every render frame is costly.
		# Keep greetings at full rate. Stagger the two stalls across frames
		# on the street and keep only a slow idle beyond the market square.
		_elapsed += delta
		if distance >= 5.5:
			var rate := 24.0 if distance < 12.0 else 10.0
			var tick := _clock * rate + (0.5 if base_class == "Warrior" else 0.0)
			if floori(tick) == floori(tick - delta * rate):
				return
		delta = _elapsed
		_elapsed = 0.0
		_phase += delta * (1.55 if base_class == "Warrior" else 1.84)
		var facing := smoothstep(0.25, 1.8, -offset.z)
		var interest := facing * (1.0 - smoothstep(5.5, 10.0, distance))
		if not _greeted and distance < 4.7 and facing > 0.78:
			_greeted = true
			_nod = 0.0
		elif distance > 8:
			_greeted = false
		_nod = minf(1, _nod + delta * 1.21)
		var yaw := clampf(atan2(-offset.x, -offset.z), -0.91, 0.91)
		var aim := lerpf(sin(_phase * 0.54) * 0.17, yaw, interest)
		_look = lerpf(_look, aim, 1.0 - exp(-5.4 * delta))
		torso.rotation.y = 0.27 * _look
		head.rotation.y = 0.73 * _look
		head.rotation.x = -0.21 * sin(PI * _nod) + 0.024 * sin(_phase)
		human.blink(delta)
		human.apply_pose(0.007 * sin(_phase))


var _rng: RandomNumberGenerator


func build(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	_rng = rng
	var side := 1 if _rng.randi() % 2 else -1
	for direction: int in [-1, 1]:
		var service := "Outfitter" if direction == side else "Provisions"
		var pos := p + Vector3(direction * _rng.randf_range(5.83, 6.43), 0, _rng.randf_range(18.6, 19.65))
		_stall(root, pos, service)
		var goods := Craft.new()
		barrel(goods, Vector3.ZERO, 1.0)
		barrel(goods, Vector3(0, 0, -0.75), 0.81)
		goods.place(root, "Barrels", pos + Vector3(direction * 2.45, 0, 1.18))
		Craft.solid(root, pos + Vector3(direction * 2.45, 0.5, 0.82), Vector3(0.73, 1, 1.47), "Casks")


func _stall(root: Node3D, p: Vector3, service: String) -> void:
	var outfit := service == "Outfitter"
	var color := Color("992e24") if outfit else Color("145d55")
	var stall := Craft.new()
	for side: int in [-1, 1]:
		for z in [-1.12, 1.22]:
			var support := Vector3(side * 1.91, 1.42, z)
			stall.box(support, Vector3(0.15, 2.99, 0.15), BEAM)
			stall.box(support - Vector3.UP * 1.23, Vector3(0.24, 0.38, 0.24), Craft.IRON)
		stall.beam(Vector3(side * 1.91, 2.34, 1.22), Vector3(side * 1.32, 2.91, 1.22), 0.118, BEAM)
		stall.box(Vector3(side * 1.91, 2.83, 0), Vector3(0.14, 0.13, 3.36), BEAM)
		stall.lantern(Vector3(side * 1.88, 2.06, 1.69), 0.84)
		stall.box(Vector3(side * 1.88, 2.54, 1.47), Vector3(0.095, 0.09, 0.56), Craft.IRON)
	# Sagging striped canvas, with scallops below its leading edge.
	for i in range(-5, 6):
		var stripe := color if i % 2 else LINEN
		var x := i * 0.415
		for j in 9:
			var u := (float(j) + 0.5) / 9
			var height := 3.56 - 0.76 * u - 0.21 * sin(PI * u)
			var pitch := atan((0.76 + 0.21 * PI * cos(PI * u)) / 3.42)
			stall.box(Vector3(x, height, -1.71 + u * 3.42), Vector3(0.415, 0.053, 0.384 / cos(pitch)),
					stripe, Basis(Vector3.RIGHT, pitch))
		stall.box(Vector3(x, 2.676, 1.71), Vector3(0.415, 0.274, 0.055), stripe)
		var edge := Vector3(x, 2.544, 1.74)
		stall.triangle(edge - Vector3.RIGHT * 0.207, edge - Vector3.UP * 0.17, edge + Vector3.RIGHT * 0.207, stripe)
	stall.box(Vector3(0, 2.85, 1.25), Vector3(4.31, 0.15, 0.1), BEAM)
	stall.box(Vector3(0, 3.47, -1.47), Vector3(4.35, 0.15, 0.13), BEAM)
	for i in 7:
		stall.box(Vector3(0, 0.51 + i * 0.285, -1.13), Vector3(3.84, 0.26, 0.08), WOOD.darkened(0.23))
	# Dyed linen behind the shopkeeper separates their silhouette from the timber.
	stall.box(Vector3(0, 1.53, -1.06), Vector3(1.37, 1.84, 0.044), color.darkened(0.21))
	for side: int in [-1, 1]:
		stall.box(Vector3(side * 0.62, 1.53, -1.03), Vector3(0.042, 1.84, 0.029), Craft.BRASS)
	stall.box(Vector3(0, 0.49, 1), Vector3(3.81, 0.99, 0.86), WOOD)
	for h in [0.12, 0.97]:
		stall.box(Vector3(0, h, 1), Vector3(3.94, 0.12, 1.02), BEAM)
	for i in range(-4, 5):
		stall.box(Vector3(i * 0.41, 0.54, 1.44), Vector3(0.38, 0.72, 0.09), WOOD.darkened(_rng.randf() * 0.22))
	stall.box(Vector3(0, 0.57, 1.51), Vector3(2.74, 0.54, 0.1), BEAM)
	for y in [0.33, 0.81]:
		stall.box(Vector3(0, y, 1.57), Vector3(2.7, 0.025, 0.02), Craft.BRASS)
	if outfit:
		_outfit(stall)
	else:
		_produce(stall)
	var shop := stall.place(root, service, p)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.39, 1.04)
	light.light_color = Color("ffcb88")
	light.light_energy = 1.12
	light.omni_range = 4.1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 44
	shop.add_child(light)
	Heraldry.inscription(shop, service, Vector3(0, 0.57, 1.58), 2.4, 0.51, 0)
	Craft.solid(shop, Vector3(0, 0.5, 1), Vector3(3.91, 1.03, 0.98), "Counter")
	Craft.solid(shop, Vector3(0, 1.18, -1.11), Vector3(3.93, 2.41, 0.15), "Back")
	var vendor := Marker3D.new()
	vendor.name = "Vendor"
	shop.add_child(vendor)
	vendor.add_to_group("vendor_sites")
	var merchant := Keeper.new("Warrior", {
		"hair_color": 5, "eyes": 0, "beard": "FullBeard", "skin": 3,
		"fit": 68, "fat": 54, "nose": 74, "jaw": 74, "scar": "LeftCheek",
	}) if outfit else Keeper.new("Rogue", {
		"gender": "Female", "hair": "Bun", "hair_color": 2, "skin": 1, "eyes": 2,
		"cheeks": 72, "freckles": 75, "nose": 34, "brow_height": 52,
	})
	merchant.rotation.y = PI
	vendor.add_child(merchant)
	var clothes: int = Gear.ITEMS.Shirt | Gear.ITEMS.Pants | Gear.ITEMS.Shoes
	merchant.human.wear(clothes | Gear.ITEMS.Hat if outfit else clothes)
	merchant.animate_motion(0, 0.0 if outfit else 0.37, false, false)
	Craft.solid(shop, Vector3.UP, Vector3(0.8, 2, 0.8), "Shopkeeper")


func _produce(stall: Craft) -> void:
	for bin in 4:
		var offset := Vector3((bin - 1.5) * 0.86, 1.04, 1)
		for edge: int in [-1, 1]:
			stall.box(offset + Vector3(0.396 * edge, 0.068, 0), Vector3(0.043, 0.17, 0.76), WOOD)
			stall.box(offset + Vector3(0, 0.068, 0.369 * edge), Vector3(0.834, 0.17, 0.041), WOOD)
		for layer in 2:
			for i in 4 - layer:
				for j in 3 - layer:
					var item := offset + Vector3(i * 0.188 - 0.28 + layer * 0.094,
							0.124 + layer * 0.117, (j - 1 + layer * 0.5) * 0.203)
					var variation := _rng.randf()
					var dir := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * (j + i * 4 + bin))
					var radius := 0.091 + variation * 0.014
					item += dir * 0.022 + Vector3.UP * (variation - 0.5) * 0.025
					var peel := FRUIT[bin].lerp(Color("f0b734", 0.97), 0.24 * variation)
					Trees.fruit(stall, item, radius, peel, bin == 1)
					if layer:
						var tip := item + Vector3.UP * radius * (1.64 if bin == 1 else 1.16)
						stall.beam(tip, tip + dir * 0.024 - Vector3.UP * 0.062, 0.009, BEAM)
						if variation < 0.37:
							var mid := tip + dir * 0.058
							var cross := dir.cross(Vector3.UP) * 0.033
							stall.quad(tip, mid + cross, mid + dir * 0.064, mid - cross, Color("607828", 0.97))
	# Braids of garlic and onions hang on the back rail.
	stall.box(Vector3(0, 2.45, -1.02), Vector3(3.79, 0.12, 0.12), BEAM)
	for i in 4:
		var cord := Vector3(1.58 - i * 0.31, 2.4, -0.93)
		var skin := Color("bd6429", 0.97) if i < 2 else Color("f7dfb4", 0.97)
		stall.beam(cord, cord - Vector3.UP * 0.73, 0.044, WOOD)
		for j in 8 - i % 3:
			var bulb := cord + Vector3(sin(2.4 * j) * 0.076, -0.099 * j - 0.15, 0.084 * cos(2.4 * j))
			var start := stall.vertex_count()
			stall.taper(bulb - Vector3.UP * 0.072, 0.051, 0.088, 0.061, skin.darkened(0.1), 7)
			stall.taper(bulb - Vector3.UP * 0.011, 0.088, 0.066, 0.059, skin, 7)
			stall.taper(bulb + Vector3.UP * 0.048, 0.066, 0.015, 0.069, skin.lightened(0.09), 7)
			stall.round_since(start, bulb, 0.78)
			stall.beam(bulb, cord - Vector3.UP * (0.099 * j + 0.02), 0.02, WOOD)
	# A suspended balance, with two brass pans on short chains.
	var pivot := Vector3(-1.04, 2.16, -0.53)
	stall.beam(pivot, pivot + Vector3.UP * 1.23, 0.037, Craft.IRON)
	stall.crown(pivot, Vector3.ONE * 0.072, Craft.BRASS)
	for side: int in [-1, 1]:
		var tip := pivot + Vector3(0.43, 0.03, 0) * side
		stall.beam(pivot, tip, 0.043, Craft.BRASS)
		var pan := tip - Vector3.UP * 0.46
		for j in 3:
			stall.beam(tip, pan + Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 3) * 0.221, 0.012, Craft.IRON)
		stall.taper(pan - Vector3.UP * 0.089, 0.104, 0.224, 0.092, Craft.BRASS)


func _outfit(stall: Craft) -> void:
	for i in 4:
		var bundle := Vector3(0.93 - i * 0.52, 1.16, 1.01)
		for side: int in [-1, 1]:
			_roll(stall, bundle + Vector3.RIGHT * 0.124 * side, CLOTH[(i + side + 4) % 4])
		if i == 0 or i == 3:
			_roll(stall, bundle + Vector3.UP * 0.212, CLOTH[i])
		var mantle := Vector3(-1.61 + i * 0.28, 1.91, -0.91)
		stall.box(mantle, Vector3(0.26, 1.31, 0.23), CLOTH[i])
		stall.box(mantle + Vector3(0.02, 0, 0.11), Vector3(0.076, 1.31, 0.072), CLOTH[i].lightened(0.08))
		stall.box(mantle - Vector3.UP * 0.54, Vector3(0.27, 0.04, 0.3), Craft.BRASS)
	stall.box(Vector3(-1.17, 2.57, -0.92), Vector3(1.44, 0.078, 0.081), WOOD)
	for x in [-1.47, 1.57]:
		var helm := Vector3(x, 1.03, 1.02)
		stall.taper(helm, 0.207, 0.185, 0.18, Craft.IRON)
		stall.taper(helm + Vector3.UP * 0.17, 0.185, 0.063, 0.125, Color("889096"))
		stall.taper(helm + Vector3.UP * 0.098, 0.215, 0.212, 0.042, Craft.BRASS)
	var hub := Vector3(1.07, 1.84, -0.913)
	for j in 12:
		var a := Vector3.UP.rotated(Vector3.BACK, j * TAU / 12) * 0.61
		var b := a.rotated(Vector3.BACK, TAU / 12)
		stall.triangle(hub, hub + a, hub + b, Heraldry.HAVEN.lightened((j % 2) * 0.08))
		stall.beam(hub + a, hub + b, 0.056, Craft.BRASS)
		var center := hub + Vector3.BACK * 0.014
		stall.triangle(center, center + a * 0.76, center + b * 0.36, Craft.BRASS)
		stall.crown(center + a * 0.93, Vector3.ONE * 0.033, Craft.IRON, false, 5)
	stall.crown(hub, Vector3(0.18, 0.18, 0.11), Craft.BRASS)


func _roll(stall: Craft, p: Vector3, color: Color) -> void:
	# Only the exposed end needs the spiral of folded linen.
	var end := p + Vector3.BACK * 0.343
	var back := end + Vector3.FORWARD * 0.67
	for i in 10:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 10) * 0.125
		var b := a.rotated(Vector3.BACK, TAU / 10)
		stall.quad(end + a, back + a, back + b, end + b, color)
		stall.triangle(end, end + a, end + b, color.lightened(0.1))
		stall.triangle(back, back + b, back + a, color)
	var center := end + Vector3.BACK * 0.005
	var previous := center
	for i in range(1, 23):
		var point := center + Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 10) * (0.0056 * i)
		stall.beam(previous, point, 0.009, color.darkened(0.31))
		previous = point


static func barrel(model: Craft, p: Vector3, scale: float) -> void:
	var center := p + Vector3.UP * 0.48 * scale
	model.taper(p, 0.31 * scale, 0.372 * scale, 0.48 * scale, WOOD, 12)
	model.taper(center, 0.372 * scale, 0.309 * scale, 0.49 * scale, WOOD, 12)
	for i in [-2, -1, 1, 2]:
		var radius := (0.398 - 0.03 * absf(i)) * scale
		model.taper(center + Vector3.UP * i * 0.204 * scale, radius, radius, 0.046 * scale, Craft.IRON, 12)
