extends "res://game_data/armour.gd"
## Equipment pages for armour, armour types and materials.
const SINGULAR := {"Armour": "armour", "Armour types": "armour type", "Materials": "material"}
const LINKS := {"Traits": "traits", "Effects": "effects", "Modifiers": "modifiers", "Tags": "tags"}
const LEGACY := {"Granted skills": "grants", "Skill pool": "pool", "AI behaviour": "behaviour"}
const NAMES := {"weight": "Weight", "base_protection": "Base protection", "slash_factor": "Slashing protection",
	"pierce_factor": "Piercing protection", "blunt_factor": "Blunt protection", "restriction": "Mobility restriction",
	"noise": "Movement noise", "durability": "Durability", "min_level": "Required level", "min_strength": "Required strength"}
const HELP := {
	"weight": "Enter the actual weight of this piece in kilograms. Changing the material leaves this number alone.",
	"base_protection": "The starting protection of this piece. The three percentages below determine its protection against each kind of hit.",
	"restriction": "How much this construction limits bending and turning. A light breastplate can still be rigid. Raise this to represent less freedom of movement.",
	"noise": "How much sound the piece makes as you move. Raise this for rattling metal or lower it for padded fabric.",
	"durability": "How much wear a new piece can take. A higher number means it should last longer before it needs repairs.",
	"min_level": "The lowest character level intended for this piece. Use 1 for starting gear.",
	"min_strength": "The intended strength requirement. Use zero if anyone should be able to wear this piece."
}


static func groups(kind: String) -> Dictionary:
	var result := {}
	if kind == "Armour": result["Physical"] = ["weight"]
	if kind != "Materials":
		result["Protection"] = (["base_protection"] if kind == "Armour" else []) + FACTORS
		result["Movement"] = ["restriction"]
		result["Stealth"] = ["noise"]
	if kind == "Armour":
		result["Durability"] = ["durability"]
		result["Requirements"] = ["min_level", "min_strength"]
	if kind == "Materials": result["Weapon properties"] = ["weight_factor","damage_factor","weapon_durability","material_value"]
	if kind != "Armour types": result["Resistances"] = RESISTS
	return result


static func caption(key: String) -> String:
	return NAMES.get(key, key.replace("_resist", "_resistance").capitalize())
