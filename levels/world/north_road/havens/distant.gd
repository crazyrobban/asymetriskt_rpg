extends RefCounted
## Use a single body draw across the street. Both representations follow
## the same skeleton, equipment, dyed outerwear and tools throughout.

const Library := preload("res://assets/havens/crowd.res")
const Tailor := preload("res://levels/world/north_road/havens/tailor.gd")
const Palettes := preload("res://characters/appearance.gd").PALETTES
const REVEAL := 13.0
const REDUCE := 15.0

var reduced := false
var _human: Node3D
var _close: Array[MeshInstance3D] = []
var _far: Array[MeshInstance3D] = []


func _init(actor, original: Array[Node]) -> void:
	_human = actor.human
	for part in original:
		if part is MeshInstance3D and part.visible:
			# The same animated silhouette serves every sun cascade. Keep
			# the close face, hands and hair out of the depth-only passes.
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_close.append(part)
	var look: Dictionary = actor.appearance
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/havens/crowd.gdshader")
	material.set_shader_parameter("skin", Color(Palettes.skin[look.skin]))
	material.set_shader_parameter("hair", Color(Palettes.hair_color[look.hair_color]))
	var rig: Skeleton3D = actor.human.skeleton
	var body: String = look.gender
	if actor.job == &"mourner":
		body = "Grief"
	elif actor.job in Tailor.SOLDIERS:
		body = "IronChain" if actor.dye % 2 == 0 else "IronScale"
		body += "Watch" if rig.get_node("ChainHelm").visible else "Wounded"
	else:
		var clothes: ShaderMaterial = rig.get_node("Livery").material_override
		var tint: Color = clothes.get_shader_parameter("dye")
		material.set_shader_parameter("sleeves", tint.darkened(0.135 * clothes.get_shader_parameter("worn")))
	_add(actor, body, material)
	actor.human.rain_layers.append(_far[0])
	if look.hair != "Bald" and not rig.get_node("ChainHelm").visible:
		_add(actor, look.hair if rig.get_node(look.hair).visible else "Tucked", material)
	if look.beard != "None":
		_add(actor, look.beard, material)


func _add(actor, id: String, material: ShaderMaterial) -> void:
	var mesh := Library.get_item_mesh(Library.find_item_by_name(id))
	var part := Tailor.layer(actor, "Far" + id, mesh, material)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_far.append(part)


func update(distance_squared: float) -> void:
	var limit := REVEAL if reduced else REDUCE
	if reduced == (distance_squared > limit * limit):
		return
	reduced = not reduced
	for part in _close:
		part.visible = not reduced
	if not reduced:
		_human._wet_gear()
	for part in _far:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if reduced \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
