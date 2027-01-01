@tool
extends RefCounted
## One dye lot per outfit, shared by its guards, lining, yoke and cloak.
## Family numbers also select patterns in armory.gdshader and cloak.gdshader.

enum { PLAIN, RANGER, CHAIN, SCALE, SAMURAI, IRON, STEEL, ROBE, BRIGANDINE, CUTTHROAT }
const OUTFITS := {
	"Shirt": RANGER, "IronChain": CHAIN, "IronScale": SCALE, "Oriental": SAMURAI,
	"IronPlate": IRON, "SteelPlate": STEEL, "Robes": ROBE, "Brigandine": BRIGANDINE,
	"Cutthroat": CUTTHROAT,
}
# Body of plate, metal edging, facing cloth, shadow cloth, repair thread.
const SWATCHES := [
	["646970", "92724b", "5a392b", "31251d", "a48558"], # Undyed brown wool
	["633b26", "a28a62", "314033", "272921", "797856"], # Beeswax and moss
	["656563", "a89f81", "6e2d29", "372424", "8a4c33"], # Madder and mail
	["505854", "96957d", "494b36", "222e2b", "69796b"], # Smoked scales
	["562625", "907550", "302d32", "1f1d21", "6d3731"], # Lacquer and cord
	["383a3d", "79776d", "473127", "282724", "6a4940"], # Blackened iron
	["7c8284", "aba084", "374659", "252932", "5a7887"], # Burnished steel
	["777269", "ae9369", "413548", "282632", "71776a"], # Faded logwood
	["74736c", "a5906c", "703823", "37332b", "a68a62"], # Russet canvas
	["3a3b3b", "8f8776", "333e49", "1f232a", "725949"], # Woad and soot
]


static func dye(material: ShaderMaterial, family: int) -> void:
	var colors: Array = SWATCHES[family]
	material.set_shader_parameter("family", family)
	material.set_shader_parameter("patina", preload("res://player/armor/patina.png"))
	material.set_shader_parameter("relief", preload("res://player/skin/relief.png"))
	material.set_shader_parameter("plate", Color(colors[0]))
	material.set_shader_parameter("edging", Color(colors[1]))
	material.set_shader_parameter("wool", Color(colors[2]))
	material.set_shader_parameter("lining_dye", Color(colors[3]))
	material.set_shader_parameter("thread_dye", Color(colors[4]))
