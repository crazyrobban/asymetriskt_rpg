@tool
extends RefCounted
## One dye lot per outfit, shared by its guards, lining, yoke and cloak.
## Family numbers also select patterns in armory.gdshader and cloak.gdshader.

const Tailoring := preload("res://inventory/tailoring.gd")

enum { PLAIN, RANGER, CHAIN, SCALE, SAMURAI, IRON, STEEL, ROBE, BRIGANDINE, CUTTHROAT, NIGHTJAR,
		CELESTIAL, INFERNAL, DEATH }
const OUTFITS := {
	"Shirt": RANGER, "IronChain": CHAIN, "IronScale": SCALE, "Oriental": SAMURAI,
	"IronPlate": IRON, "SteelPlate": STEEL, "Robes": ROBE, "Brigandine": BRIGANDINE,
	"Cutthroat": CUTTHROAT, "Nightjar": NIGHTJAR,
	"Celestial": CELESTIAL, "Infernal": INFERNAL, "Death": DEATH,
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
	["414141", "a5815f", "29534e", "182a2c", "a38657"], # Pine and copper
	["b5bbc0", "cfab68", "375575", "202d42", "d1b278"], # Argent, gilt and lapis
	["393132", "a35f39", "792e22", "2d1f20", "a77144"], # Forge scale, copper and madder
	["353d4b", "b6a588", "40354c", "211f2a", "96867e"], # Gunmetal, bone and mulberry
]


static func dye(material: ShaderMaterial, family: int, treatment := 0) -> void:
	var colors: Array = SWATCHES[family]
	material.set_shader_parameter("family", family)
	material.set_shader_parameter("patina", preload("res://player/armor/patina.png"))
	material.set_shader_parameter("relief", preload("res://player/skin/relief.png"))
	var dye_id := treatment % Tailoring.DYES.size()
	var pigment: Color = Tailoring.COLORS[dye_id]
	material.set_shader_parameter("custom_dye", dye_id != 0)
	material.set_shader_parameter("wear_grade", treatment / Tailoring.DYES.size())
	var lacquer := pigment.darkened(0.18) if dye_id and family == SAMURAI else Color(colors[0])
	material.set_shader_parameter("plate", lacquer)
	material.set_shader_parameter("edging", Color(colors[1]))
	material.set_shader_parameter("wool", pigment if dye_id else Color(colors[2]))
	material.set_shader_parameter("lining_dye", pigment.darkened(0.43) if dye_id else Color(colors[3]))
	material.set_shader_parameter("thread_dye", pigment.lightened(0.35) if dye_id else Color(colors[4]))
