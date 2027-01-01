@tool
extends EditorScenePostImport
## Flatten the material groups of each rigid weapon into one draw. Keep the
## artist's vertex positions, normals and swatches. The shader works in grip
## space so the imported models need no hand-painted UV atlas.

const EdgeWear := preload("res://tools/weapons/edge_wear.gd")
const Finish := preload("res://player/weapon_finish.gd")
const FORMS := ["sword", "greatsword", "dagger", "axe", "greataxe", "mace", "staff", "shield", "round_shield"]
enum { STEEL, EDGE, IRON, GOLD, LEATHER, WRAP, WOOD, STONE, ENAMEL }
const STOCK := {
	"Steel": STEEL, "Blue steel": STEEL, "Honed steel": STEEL,
	"Edge": EDGE, "Honed silver": EDGE, "Bright bevel": EDGE,
	"Iron": IRON, "Blued iron": IRON, "Fuller": IRON, "Midnight": IRON,
	"Gold": GOLD, "Brass": GOLD, "Polished brass": GOLD, "Antique bronze": GOLD, "Antique gold": GOLD,
	"Dark leather": LEATHER, "Oxblood": LEATHER, "Straps": LEATHER,
	"Wrap": WRAP, "Raised stitching": WRAP, "Oxblood grip": WRAP,
	"Ash": WOOD, "Walnut": WOOD,
	"Forged iron": IRON, "Burnished iron": STEEL, "Hammered brass": GOLD, "Enamel": ENAMEL,
	"Oak 0": WOOD, "Oak 1": WOOD, "Oak 2": WOOD, "Oak 3": WOOD, "Oak 4": WOOD, "Oak 5": WOOD, "Oak 6": WOOD,
	"Leather": LEATHER, "Oxblood leather": LEATHER, "Heartwood": WOOD, "Sapwood": WOOD,
	"Glass": STONE, "GlassDark": STONE, "Teal glass": STONE, "Malachite": STONE,
}


func _post_import(scene: Node) -> Object:
	var form := FORMS.find(get_source_file().get_file().get_basename())
	var piece := scene.get_child(0) as MeshInstance3D
	var source := piece.mesh
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var codes := PackedVector2Array()
	var indices := PackedInt32Array()
	for surface in source.get_surface_count():
		var material := source.surface_get_material(surface) as StandardMaterial3D
		var stock: int = STOCK[material.resource_name]
		var arrays := source.surface_get_arrays(surface)
		var offset := vertices.size()
		vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			colors.append(material.albedo_color)
			codes.append(Vector2(stock, form))
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(offset + i)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = codes
	data[Mesh.ARRAY_INDEX] = indices
	var damage := EdgeWear.new().build(data, FORMS[form])
	var forged := ArrayMesh.new()
	forged.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	forged.add_blend_shape("Wear")
	forged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [damage])
	forged.surface_set_material(0, Finish.material(Finish.Cloth.NORMAL))
	piece.mesh = forged
	return scene
