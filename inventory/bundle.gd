extends Node3D
## Only the pouch selected by Interact gets a full name. Use small marks for
## nearby alternatives so a pile of drops cannot obscure the fight.

const Gear := preload("res://inventory/gear.gd")
const Livery := preload("res://player/armor/livery.gd")
const Pouch := preload("res://inventory/tied_pouch.gd")
# Use a lozenge present in the shipped font. A system fallback for a filled
# diamond can leave Label3D without a glyph on a minimal Windows install.
const MARKER_FONT := preload("res://assets/menu/cinzel.ttf")
const MARKER := "◊"
const BANDS := {"Light": 1, "Medium": 2, "Heavy": 3}
static var _shapes: Dictionary[int, ArrayMesh] = {}
var label := Label3D.new()


func _init(item: String) -> void:
	name = item
	var piece := MeshInstance3D.new()
	var bands := 0
	var dye := Livery.PLAIN
	if Gear.ARMOR.has(item):
		var armor: Dictionary = Gear.ARMOR[item]
		bands = BANDS[armor.tier]
		dye = Livery.OUTFITS[armor.style]
	elif item == "Hat":
		dye = Livery.RANGER
	if not _shapes.has(bands):
		_shapes[bands] = Pouch.new().tie(bands)
	piece.mesh = _shapes[bands]
	piece.material_override = Pouch.for_family(dye)
	piece.rotation.y = TAU * fposmod(item.hash() * 0.618034, 1.0)
	add_child(piece)
	highlight(false)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 10
	add_child(label)


func highlight(selected: bool) -> void:
	label.font = null if selected else MARKER_FONT
	label.text = Gear.item_name(name) if selected else MARKER
	label.position.y = 0.80 if selected else 0.39
	label.font_size = 30 if selected else 23
	label.modulate = Color("ffe4af") if selected else Color("f5c376")
	if String(name) in Gear.RELIC_ITEMS:
		label.modulate = Color("ecd9ff") if selected else Color("cea0ff")
	label.outline_size = 8 if selected else 4
