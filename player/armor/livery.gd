@tool
extends RefCounted
## One dye lot per outfit, shared by its guards, lining, yoke and cloak.
## Family numbers also select patterns in armory.gdshader and cloak.gdshader.

enum { PLAIN, RANGER, CHAIN, SCALE, SAMURAI, IRON, STEEL, ROBE, BRIGANDINE }
const OUTFITS := {
	"Shirt": RANGER, "IronChain": CHAIN, "IronScale": SCALE, "Oriental": SAMURAI,
	"IronPlate": IRON, "SteelPlate": STEEL, "Robes": ROBE, "Brigandine": BRIGANDINE,
}
# Body of plate, metal edging, facing cloth, shadow cloth, enamel or stone.
const SWATCHES := [
	["646970", "c38c46", "76402c", "38211c", "cda361"],
	["69321b", "e0a351", "193e3a", "10252a", "218c76"],
	["6f767d", "bfc8cb", "822537", "341c27", "b92e31"],
	["467082", "d59851", "155060", "0e2234", "47e3d4"],
	["941d16", "edb75d", "232036", "100f21", "da3921"],
	["454e5e", "9ea7aa", "6e2121", "261d22", "a72d1e"],
	["aec6d9", "e7af52", "244983", "101e3e", "388bfc"],
	["8c6656", "dca655", "51316e", "221937", "55dee7"],
	["75746d", "ac986e", "895033", "39332b", "b19d75"],
]


static func dye(material: ShaderMaterial, family: int) -> void:
	var colors: Array = SWATCHES[family]
	material.set_shader_parameter("family", family)
	material.set_shader_parameter("plate", Color(colors[0]))
	material.set_shader_parameter("edging", Color(colors[1]))
	material.set_shader_parameter("wool", Color(colors[2]))
	material.set_shader_parameter("lining_dye", Color(colors[3]))
	material.set_shader_parameter("jewel", Color(colors[4]))
