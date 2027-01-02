extends RefCounted
## Highhaven's two vendor sites. Keep their stable names and markers for RPG-94.

const Budget := preload("res://levels/world/build_budget.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Keeper := preload("res://levels/world/north_road/shopkeeper.gd")
const COUNTER := preload("res://assets/market/counter.res")
const CASKS := preload("res://assets/market/casks.res")
const BOOTS := preload("res://assets/market/boots.res")
const GRAIN := preload("res://assets/market/grain.res")
const GREEN := preload("res://assets/market/green_canvas.res")
const RED := preload("res://assets/market/red_canvas.res")
const FABRICS := preload("res://assets/market/fabrics.res")
const PROVISIONS := preload("res://assets/market/provisions.res")

# Roadside carts and camp barrels still use the small shared geometry batch.
const WOOD := Craft.PINE
const FRUIT: Array[Color] = [
	Color("bd281c", 0.97), Color("929425", 0.97), Color("f39921", 0.97), Color("712540", 0.97),
]


func build(root: Node3D, p: Vector3, rng: RandomNumberGenerator, budget := Budget.new()) -> void:
	var side := 1 if rng.randi() % 2 else -1
	for direction: int in [-1, 1]:
		await budget.pause()
		var outfit := direction == side
		var pos := p + Vector3(direction * rng.randf_range(5.83, 6.43), 0, rng.randf_range(18.6, 19.65))
		_stall(root, pos, outfit)
		# Older seeds drew a tint for nine boards and each of 72 fruits.
		# Keep the second stall and the rest of the town at their saved positions.
		for i in (9 if outfit else 81):
			rng.randf()
		var barrels := _piece(root, "Barrels", CASKS)
		barrels.position = pos + Vector3(direction * 2.45, 0, 1.4)
		_piece(barrels, "Display", BOOTS if outfit else GRAIN)
		Craft.column(barrels, Vector3.ZERO, 0.365, 1.36, "Cask")
		Craft.column(barrels, Vector3.FORWARD * 0.75, 0.30, 0.88, "Cask")


func _piece(root: Node3D, label: String, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	# Tiny weave and fasteners fall below a pixel well before the silhouette.
	part.lod_bias = 0.21
	part.material_override = Keeper.FINISH
	root.add_child(part, true)
	return part


func _stall(root: Node3D, p: Vector3, outfit: bool) -> void:
	var service := "Outfitter" if outfit else "Provisions"
	var shop := _piece(root, service, COUNTER)
	shop.position = p
	var cloth := _piece(shop, "Canvas", RED if outfit else GREEN)
	cloth.lod_bias = 0.42
	cloth.extra_cull_margin = 0.08
	_piece(shop, "Goods", FABRICS if outfit else PROVISIONS)
	# Soft bounce under the awning keeps the merchant's eyes visible in shade.
	_light(shop, Vector3(-0.28, 1.99, 0.91), Color("ffecdd"), 0.82, 2.46)
	for side: int in [-1, 1]:
		_light(shop, Vector3(side * 1.86, 2.04, 1.67), Color("ffb965"), 0.32, 2.92)
	Heraldry.inscription(shop, service, Vector3(0, 0.552, 1.598), 2.44, 0.46, 0)
	_collisions(shop)
	var vendor := Marker3D.new()
	vendor.name = "Vendor"
	shop.add_child(vendor)
	vendor.add_to_group("vendor_sites")
	vendor.add_child(Keeper.new(outfit))


func _collisions(shop: Node3D) -> void:
	# Match the sag of the rain fly in tools/market/canvas.py. The
	# decorative fringe stays soft and the side aisles remain open.
	for i in 4:
		var u := i / 4.0
		var v := (i + 1) / 4.0
		var a := lerpf(3.621, 2.907, u) - 0.181 * sin(PI * u)
		var b := lerpf(3.621, 2.907, v) - 0.181 * sin(PI * v)
		var center := Vector3(0, (a + b) * 0.5 - 0.04, (u + v - 1.0) * 1.71)
		var panel := Craft.solid(shop, center, Vector3(4.565, 0.08, Vector2(0.855, a - b).length() + 0.012), "Awning")
		panel.rotation.x = atan2(a - b, 0.855)
		panel.set_meta(&"footstep_surface", &"wood")
	# Leave the side aisles open. Simple boxes stop the player and shoulder
	# camera at the wares without simulating every board, plate and brass fitting.
	Craft.solid(shop, Vector3(0, 0.71, 1.03), Vector3(4, 1.42, 1.20), "Counter")
	Craft.solid(shop, Vector3(0, 1.25, -1.19), Vector3(4, 2.50, 0.32), "Back")
	Craft.solid(shop, Vector3.UP, Vector3(0.90, 2, 0.8), "Shopkeeper")
	for side: int in [-1, 1]:
		Craft.solid(shop, Vector3(side * 1.91, 2.05, 1.37), Vector3(0.26, 1.51, 0.61), "Post")
		Craft.solid(shop, Vector3(side * 1.23, 1.56, -0.73), Vector3(1.29, 1.32, 0.6), "Shelf")


func _light(shop: Node3D, p: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24
	shop.add_child(light)


static func barrel(model: Craft, p: Vector3, scale: float) -> void:
	var center := p + Vector3.UP * 0.48 * scale
	model.taper(p, 0.31 * scale, 0.372 * scale, 0.48 * scale, WOOD, 12)
	model.taper(center, 0.372 * scale, 0.309 * scale, 0.49 * scale, WOOD, 12)
	for i in [-2, -1, 1, 2]:
		var radius := (0.398 - 0.03 * absf(i)) * scale
		model.taper(center + Vector3.UP * i * 0.204 * scale, radius, radius, 0.046 * scale, Craft.IRON, 12)
