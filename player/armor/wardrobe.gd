extends RefCounted
## Each equipped slot has its own layer and lining. Only the materials
## and the imported meshes are shared between characters.

const Gear := preload("res://inventory/gear.gd")
const Livery := preload("res://player/armor/livery.gd")
const Finish := preload("res://player/armor/finish.gd")
const LININGS := {"Hat": Finish.PANEL, "Shirt": Finish.TUNIC, "Pants": Finish.TROUSERS,
		"Gloves": Finish.GLOVE, "Shoes": Finish.BOOT}
# These four old IDs also name the bare lining on the skeleton.
const RANGER := {"Shirt": "LeatherVest", "Pants": "LeatherKnees",
		"Gloves": "LeatherBracers", "Shoes": "LeatherGaiters"}
const CORRECTIONS := ["Clench", "Relax", "Flex", "Reach", "Knee"]


class Layer:
	var node_name: String
	var family: int
	var slot: String

	func _init(mesh: String, outfit: int) -> void:
		node_name = mesh
		family = outfit


static var LAYERS := _catalog()

var _layers: Dictionary[int, MeshInstance3D] = {}
var _linings: Dictionary[String, MeshInstance3D] = {}
var _drivers: Dictionary[StringName, Dictionary] = {}
var _cape: MeshInstance3D
var _mantle: MeshInstance3D
var _cape_layers: int


static func _catalog() -> Dictionary[int, Layer]:
	var parts: Dictionary[int, Layer] = {Gear.ITEMS.Hat: Layer.new("Hat", Livery.RANGER)}
	for style: String in Livery.OUTFITS:
		var pieces: Array = Gear.SETS.get(style, [style])
		for item: String in pieces:
			parts[Gear.ITEMS[item]] = Layer.new(RANGER.get(item, item), Livery.OUTFITS[style])
	for bit in parts:
		parts[bit].slot = Gear.slot(Gear.ITEMS.find_key(bit))
	return parts


# Front and back clearances for braids and curls on a raised collar.
static func hair_clearance(chest: int, look: Dictionary) -> Vector2:
	if not chest or chest == Gear.ITEMS.Shirt:
		return Vector2.ZERO
	var fit: float = look.fit / 100.0
	var bulk: float = look.fat / 100.0
	var shell := Vector2(0.178, 0.138) + Vector2(0.035, 0.020) * fit + Vector2(0.025, 0.01) * bulk
	if look.gender == "Female":
		shell.x += look.breast_size * 0.00042 - 0.012
	if LAYERS[chest].family in [Livery.IRON, Livery.STEEL, Livery.CELESTIAL, Livery.INFERNAL, Livery.DEATH]:
		shell += Vector2(0.012, 0.008)
	return shell * 1.08


func _init(rig: Skeleton3D) -> void:
	_cape = rig.get_node("Cape")
	_cape.set_surface_override_material(0, Finish.for_family(Livery.PLAIN))
	_cape_layers = _cape.layers
	_mantle = rig.get_node("CloakYoke")
	for slot: String in Gear.COVERED:
		_linings[slot] = rig.get_node(slot)
	for bit: int in LAYERS:
		var layer := LAYERS[bit]
		var part: MeshInstance3D = rig.get_node(layer.node_name)
		_layers[bit] = part
		part.set_surface_override_material(0, Finish.for_family(layer.family))
		for index in part.get_blend_shape_count():
			var key: StringName = part.mesh.get_blend_shape_name(index)
			if String(key).get_slice("_", 0) in CORRECTIONS:
				if not _drivers.has(key):
					_drivers[key] = {}
				_drivers[key][part] = index


func dress(mask: int, complexion: Material, cloth := 0) -> void:
	var cape := Gear.Tailoring.read(cloth, "Cape")
	_cape.set_surface_override_material(0, Finish.for_family(Livery.PLAIN, Finish.PANEL, cape))
	var chest: int = mask & Gear.SLOT_MASKS.Shirt
	_mantle.visible = bool(chest) and bool(mask & Gear.ITEMS.Cape)
	_cape.layers = 0 if _mantle.visible else _cape_layers
	if _mantle.visible:
		_mantle.set_surface_override_material(0, Finish.for_family(LAYERS[chest].family, Finish.PANEL, cape))
	for bit: int in _layers:
		_layers[bit].visible = Gear.equipped(mask, bit)
		if _layers[bit].visible:
			var layer := LAYERS[bit]
			var treatment := Gear.Tailoring.read(cloth, layer.slot)
			_layers[bit].set_surface_override_material(0, Finish.for_family(layer.family, Finish.PANEL, treatment))
	var hands: int = mask & Gear.SLOT_MASKS.Gloves
	if hands:
		var guards := _layers[hands]
		guards.set_blend_shape_value(guards.find_blend_shape_by_name("Cinch"), float(chest == 0))
	if chest == Gear.ITEMS.Robes:
		var robe := _layers[chest]
		robe.set_blend_shape_value(robe.find_blend_shape_by_name("Tuck"), float(hands != 0))
	for slot: String in _linings:
		var base := _linings[slot]
		var bit: int = mask & Gear.SLOT_MASKS[slot]
		# The robe carries its own underlayer beneath the split skirts.
		if slot == "Pants" and chest == Gear.ITEMS.Robes:
			bit = chest
		base.visible = bool(bit)
		base.get_parent().get_node(Gear.COVERED[slot]).visible = not base.visible
		var original := complexion if slot != "Shoes" else null
		var treatment := Gear.Tailoring.read(cloth, LAYERS[bit].slot) if bit else 0
		for i in base.mesh.get_surface_count():
			var finish := Finish.for_family(LAYERS[bit].family, LININGS[slot] + i, treatment) if bit else original
			base.set_surface_override_material(i, finish)


func wet(amount: float, wade: Vector2) -> void:
	for part in [_cape, _mantle]:
		if part.visible:
			_film(part, amount, wade)
	for bit in _layers:
		if _layers[bit].visible:
			_film(_layers[bit], amount, wade)
	for part in _linings.values():
		if part.visible:
			_film(part, amount, wade)


func _film(part: MeshInstance3D, rain: float, wade: Vector2) -> void:
	part.set_instance_shader_parameter(&"rain_wetness", rain)
	part.set_instance_shader_parameter(&"wading", wade)


func pose(source: MeshInstance3D, key: StringName, amount: float) -> void:
	source.set_blend_shape_value(source.find_blend_shape_by_name(key), amount)
	if not _drivers.has(key):
		return
	var targets := _drivers[key]
	for layer: MeshInstance3D in targets:
		if layer.visible:
			layer.set_blend_shape_value(targets[layer], amount)
