extends RefCounted
## Fitted layers share a Skin with their lining. The avatar drives body
## shapes on all pieces. Register joint corrections once per character.

const Gear := preload("res://inventory/gear.gd")
# Stable inventory bit -> imported node and lining finish. A headpiece
# needs no lining. Boot finishes occupy four consecutive surface indices.
enum { PANEL, TUNIC, TROUSERS, GLOVE, BOOT, CUFF, TRIM, SOLE }
const LAYERS := {
	Gear.ITEMS.Shirt: ["LeatherVest", TUNIC],
	Gear.ITEMS.Pants: ["LeatherKnees", TROUSERS],
	Gear.ITEMS.Gloves: ["LeatherBracers", GLOVE],
	Gear.ITEMS.Shoes: ["LeatherGaiters", BOOT],
	Gear.ITEMS.LeatherHelm: ["LeatherHelm", PANEL],
	Gear.ITEMS.Hat: ["Hat", PANEL],
}
const CORRECTIONS := ["Clench", "Relax", "Flex", "Reach", "Knee"]
static var _finishes: Array[ShaderMaterial] = []

var _layers: Dictionary[int, MeshInstance3D] = {}
var _linings: Dictionary[String, MeshInstance3D] = {}
var _drivers: Dictionary[StringName, Dictionary] = {}
var _cape: MeshInstance3D
var _mantle: MeshInstance3D
var _cape_layers: int


func _init(rig: Skeleton3D) -> void:
	if _finishes.is_empty():
		for i in SOLE + 1:
			var material := ShaderMaterial.new()
			material.shader = preload("res://player/armor/saddlery.gdshader")
			material.set_shader_parameter("relief", preload("res://player/skin/relief.png"))
			material.set_shader_parameter("lining", i)
			_finishes.append(material)
	_cape = rig.get_node("Cape")
	_cape_layers = _cape.layers
	_mantle = rig.get_node("LeatherMantle")
	_mantle.set_surface_override_material(0, _finishes[PANEL])
	for bit: int in LAYERS:
		var part: MeshInstance3D = rig.get_node(LAYERS[bit][0])
		_layers[bit] = part
		part.set_surface_override_material(0, _finishes[PANEL])
		if LAYERS[bit][1] != PANEL:
			var slot := Gear.slot(Gear.ITEMS.find_key(bit))
			_linings[slot] = rig.get_node(slot)
		for index in part.get_blend_shape_count():
			var key: StringName = part.mesh.get_blend_shape_name(index)
			if String(key).get_slice("_", 0) in CORRECTIONS:
				if not _drivers.has(key):
					_drivers[key] = {}
				_drivers[key][part] = index


func dress(mask: int, complexion: Material) -> void:
	# Keep the original cape node and its simulation child live. Only
	# the shoulder attachment and fabric finish change with the coat.
	_mantle.visible = bool(mask & Gear.ITEMS.Shirt) and bool(mask & Gear.ITEMS.Cape)
	_cape.layers = 0 if _mantle.visible else _cape_layers
	for bit: int in _layers:
		_layers[bit].visible = bool(mask & bit)
	for slot: String in _linings:
		var base := _linings[slot]
		var bit: int = mask & Gear.SLOT_MASKS[slot]
		var original := complexion if slot != "Shoes" else null
		for i in base.mesh.get_surface_count():
			var finish := _finishes[LAYERS[bit][1] + i] if LAYERS.has(bit) else original
			base.set_surface_override_material(i, finish)


func pose(source: MeshInstance3D, key: StringName, amount: float) -> void:
	source.set_blend_shape_value(source.find_blend_shape_by_name(key), amount)
	if not _drivers.has(key):
		return
	var targets := _drivers[key]
	for layer: MeshInstance3D in targets:
		if layer.visible:
			layer.set_blend_shape_value(targets[layer], amount)
