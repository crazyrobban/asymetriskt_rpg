extends "res://game_data/weapon_properties.gd"
## Property pages and guidance for the existing weapon and weapon type editors.
const LINKS := {"Proficiency": ["profile", "pool"], "AI behaviour": ["behaviour"],
	"Traits": ["traits"], "Effects": ["effects"], "Modifiers": ["modifiers"], "Tags": ["tags"]}
const LABELS := {
	"one_handed": "One-handed", "two_handed": "Two-handed", "melee": "Melee",
	"ranged": "Ranged", "spellcasting": "Spellcasting", "mass": "Weight",
	"push": "Push distance", "stagger": "Stagger time", "pool": "Skill pool",
	"behaviour": "AI behaviour", "min_strength": "Required strength", "min_level": "Required level"
}
const GROUPS := {
	"Physical": ["mass", "reach", "length"],
	"Damage": ["base_damage", "armour_penetration", "critical_chance"],
	"Handling": ["handling", "attack_speed"],
	"Impact": ["push", "stagger"],
	"Defence": ["block_efficiency", "parry_efficiency"],
	"Durability": ["durability", "wear_per_hit"],
	"Requirements": ["min_level", "min_strength"],
	"Ranged combat": ["effective_range", "projectile_speed"],
	"Ammunition": ["capacity_per_load", "reload_time"],
	"Magic": ["spell_power", "mana_per_cast"]
}
# Optional groups follow combat methods until explicitly shown or hidden.
const FLAGS := {"Defence": "show_defence", "Ranged combat": "show_ranged_combat", "Ammunition": "show_ammunition", "Magic": "show_magic"}
const OPTIONAL := {"Defence": "melee", "Ranged combat": "ranged", "Ammunition": "ranged", "Magic": "spellcasting"}
const HELP := {
	"mass": "The weight of the weapon itself. A heavier axe pushes the practice target farther when it hits.",
	"reach": "How far the weapon reaches from the grip. Increase this to make contact from farther away.",
	"length": "The total length, including the handle. Use reach to set the distance at which a hit can land.",
	"base_damage": "Damage before the skill changes it. With 40 base damage, an attack set to 150% deals 60 damage before other bonuses.",
	"armour_penetration": "The share of armour a hit could ignore. Set this higher for a weapon designed to pierce armour.",
	"critical_chance": "How often a hit could be critical. A value of 10% means roughly one hit in ten.",
	"handling": "Increase this to bring the weapon into a swing sooner. It affects the early phases of a swing.",
	"attack_speed": "Increase this to shorten the swing. Check the hit and cancellation windows in Actions after changing it.",
	"push": "How far the target moves away on a normal hit. Increase it to create more space after an attack.",
	"stagger": "How long the target reels after a normal hit. More time gives the attacker a longer opening for a follow-up.",
	"block_efficiency": "The share of damage a successful block could absorb. Higher values let less damage through.",
	"parry_efficiency": "The strength of a successful parry relative to its usual result. 100% keeps the normal result.",
	"durability": "How much wear a new weapon could take before needing repairs.",
	"wear_per_hit": "How much durability a hit could cost. Lower values let a weapon last longer between repairs.",
	"min_level": "The earliest character level at which this weapon could be equipped.",
	"min_strength": "The strength a character would need to equip this weapon. Zero means no strength requirement.",
	"effective_range": "The distance at which a shot should still be reliable. Increase it for long-range weapons.",
	"projectile_speed": "How many metres a projectile would travel in one second. A faster shot takes less time to reach the target.",
	"capacity_per_load": "How many shots the weapon could fire before reloading.",
	"reload_time": "How long the next load would take. Increase it to leave a longer opening between shots.",
	"spell_power": "The starting strength of a spell cast through this weapon.",
	"mana_per_cast": "How much mana a single spell would use. Lower values would let the character cast more often."
}


static func flag(group: String) -> String:
	return FLAGS[group]


static func active(book, id: String, group: String) -> bool:
	if not OPTIONAL.has(group): return true
	var field := flag(group)
	var key: String = field if book.origin(id, field) else OPTIONAL[group]
	return book.values(id)[key]


static func summary(values: Dictionary, keys: Array) -> String:
	var names := []
	for key in keys:
		if values.get(key, false): names.append(LABELS[key])
	return " + ".join(names)


static func caption(key: String) -> String:
	return LABELS.get(key, key.capitalize())

static func matches(values: Dictionary, grip: int, method: int) -> bool:
	return (grip <= 0 or values[GRIPS[grip - 1]]) and (method <= 0 or values[METHODS[method - 1]])


static func filter_names(keys: Array) -> Array:
	return ["All wielding" if keys == GRIPS else "All combat methods"] + keys.map(caption)
