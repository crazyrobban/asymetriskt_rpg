extends RefCounted
## Stable identifiers are saved to disk and sent over the network. Never accept resource paths.

const COLORS := {"Warrior": "c82e39", "Rogue": "128257", "Mage": "8540c9"}
const BUILDS := {
	"Warrior": {"height": 190, "fat": 30, "fit": 88, "width": 1.08, "hair": "Crop", "beard": "ShortBeard"},
	"Rogue": {"height": 180, "fat": 18, "fit": 53, "width": 1.0, "hair": "Sweep", "beard": "None"},
	"Mage": {"height": 175, "fat": 12, "fit": 12, "width": 0.94, "hair": "Bun", "beard": "FullBeard"},
}
# Slider percentages at the model's resting pose. Save absolute values.
const FACE_REST := {
	"jaw": 35, "chin": 48, "cheeks": 40, "nose": 40, "nose_width": 34, "ears": 42,
	"eye_size": 46, "eye_spacing": 42, "eye_tilt": 48, "brow_height": 38, "brow_angle": 40,
	"mouth": 42, "lips": 42,
}
const LIMITS := {
	"height": [160, 205], "fat": [0, 100], "fit": [0, 100], "breast_size": [0, 100],
	"jaw": [0, 100], "chin": [0, 100], "cheeks": [0, 100], "nose": [0, 100],
	"nose_width": [0, 100], "ears": [0, 100], "eye_size": [0, 100],
	"eye_spacing": [0, 100], "eye_tilt": [0, 100], "brow_height": [0, 100],
	"brow_angle": [0, 100], "mouth": [0, 100], "lips": [0, 100],
	"lip_tint": [0, 100], "freckles": [0, 100], "flush": [0, 100],
}
const OPTIONS := {
	"gender": ["Male", "Female"],
	"face_shape": ["Oval", "Heart", "Round", "Angular"],
	"scar": ["None", "LeftCheek", "RightCheek", "NoseBridge"],
	"hair": [
		"Bald", "Crop", "Sweep", "Bob", "Bun", "Ponytail",
		"LongBraid", "TwinBraids", "CrownBraid", "LooseWaves", "Ringlets",
	],
	"beard": ["None", "Mustache", "Goatee", "ShortBeard", "FullBeard"],
}
const PALETTES := {
	"skin": ["f6d5bd", "eab28c", "cc8c62", "a46a4c", "754332", "4f2e25"],
	"hair_color": ["251e23", "523228", "91452a", "bf884f", "e7c796", "867773", "e8e4da"],
	"eyes": ["573726", "935525", "617434", "327974", "4277ac", "777380"],
}


static func normalize(base_class: String, data: Variant = {}) -> Dictionary:
	var build: Dictionary = BUILDS[base_class]
	var result := {
		"height": build.height, "fat": build.fat, "fit": build.fit, "breast_size": 40,
		"gender": "Male", "hair": build.hair, "beard": build.beard,
		"face_shape": "Oval",
		"lip_tint": 40, "freckles": 0, "flush": 36, "scar": "None",
		"hair_color": 6 if base_class == "Mage" else 1, "skin": 2, "eyes": 3,
	}
	result.merge(FACE_REST)
	if data is Dictionary:
		for key in result:
			var value: Variant = data.get(key)
			if OPTIONS.has(key):
				if value is String and value in OPTIONS[key]:
					result[key] = value
			elif (value is int or value is float) and is_finite(value):
				var bounds: Array = LIMITS[key] if LIMITS.has(key) else [0, PALETTES[key].size() - 1]
				result[key] = int(clampf(value, bounds[0], bounds[1]))
	if result.gender == "Female":
		result.beard = "None"
	return result
