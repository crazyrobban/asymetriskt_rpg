@tool
extends RefCounted
## Surface codes shared by the imported outfits and their rigid leather fittings.
## A single material serves each dye and lining combination across the party.

const Dyes := preload("res://player/armor/livery.gd")
enum { PANEL, TUNIC, TROUSERS, GLOVE, BOOT, CUFF, TRIM, SOLE }

# The low nibble selects the substrate in armory.gdshader.
# The other bits describe the work on the surface of that material.
enum { HIDE, OXBLOOD, BARK, TAN, WELT, BRASS, BRONZE, WOOL, FOLD, LINEN, IRON, VELVET,
		PLATE, EDGE, MAIL, THREAD }
const SEWN := 16
const TOOLED := 32
const CORDED := 64
const ETCHED := 128
# Inlaid stone in these tiny fittings has a separate finish from cloth or dye.
const STONE := THREAD | ETCHED

static var _finishes: Dictionary[int, ShaderMaterial] = {}


static func for_family(family: int, lining := PANEL, treatment := 0) -> ShaderMaterial:
	var key := (family * 32 + treatment) * (SOLE + 1) + lining
	if not _finishes.has(key):
		var material := ShaderMaterial.new()
		material.shader = preload("res://player/armor/armory.gdshader")
		Dyes.dye(material, family, treatment)
		material.set_shader_parameter("lining", lining)
		_finishes[key] = material
	return _finishes[key]
