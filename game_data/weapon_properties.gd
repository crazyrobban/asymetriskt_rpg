extends RefCounted
## Stored weapon properties and valid usage modes.
const SLOTS := {"light":"Light basic", "heavy":"Heavy basic", "horizontal":"Horizontal", "underhand":"Underhand", "overhead":"Overhead", "thrust":"Thrust", "special":"Special"}
const PHYSICAL := ["Slashing", "Piercing", "Blunt"]
const DAMAGE := PHYSICAL + ["Frost", "Fire", "Lightning", "Poison"]
const SOURCES := DAMAGE + ["All physical damage", "All elemental damage", "All damage"]
const OPERATIONS := ["None", "Increase or decrease", "Add damage", "Gain additional damage", "Convert damage"]
const REQUIREMENTS := ["Required", "Recommended", "Informational"]
const GRIPS := ["one_handed", "two_handed"]
const METHODS := ["melee", "ranged", "spellcasting"]
const EXTRA := {
	"one_handed": [false], "two_handed": [true], "melee": [true], "ranged": [false], "spellcasting": [false],
	"length": [100, 1, 1000, 0.1, "cm"],
	"critical_chance": [0, 0, 100, 1, "%"], "block_efficiency": [50, 0, 100, 1, "%"],
	"parry_efficiency": [100, 0, 200, 1, "%"], "durability": [100, 1, 10000, 1, "pts"],
	"wear_per_hit": [1, 0, 100, 0.1, "pts"], "min_level": [1, 1, 999, 1, ""],
	"min_strength": [0, 0, 999, 1, "pts"], "effective_range": [30, 0, 1000, 1, "m"],
	"projectile_speed": [40, 1, 500, 1, "m/s"], "capacity_per_load": [1, 1, 500, 1, ""],
	"reload_time": [1, 0, 30, 0.1, "s"], "spell_power": [10, 0, 1000, 1, "pts"],
	"mana_per_cast": [5, 0, 500, 1, "pts"]
}


# The combat action and animation stay Bash. The loadout slot is Thrust.
static func default_slot(skill: String) -> String:
	return "thrust" if skill == "bash" else skill


static func extend(kind: String, fields: Dictionary) -> void:
	match kind:
		"Weapons", "Weapon types":
			if kind == "Weapon types": fields.primary_damage = ["Slashing", PHYSICAL]
			fields.merge({
				"max_effectiveness":[100, 1, 1000, 1, "%"], "effectiveness_loss":[0, 0, 100, 0.1, "pts"],
				"critical_damage":[150, 0, 1000, 1, "%"], "icon_path":["","text"], "model_path":["","text"],
				"rarity":["Common",["Common","Uncommon","Rare","Epic","Legendary"]],
				"value_bonus":[0,0,10000000,1,"gold"],
				"grants":[[], "@Skills"], "requirements":[[], "@Conditions"], "ammunition":["","@Selections"]
			})
			for slot in SLOTS:
				fields["slot_" + slot] = ["Enabled", ["Enabled","Disabled","Locked"]]
				fields["unlock_" + slot] = ["","@Conditions"]
		"Materials":
			fields.weight_factor = [1.0,0.01,100,0.01,"×"]
			fields.damage_factor = [1.0,0.01,100,0.01,"×"]
			fields.weapon_durability = [100,1,10000,1,"pts"]
			fields.material_value = [0,0,10000000,1,"gold"]
		"Skills":
			fields.attack_type = ["Use weapon", ["Use weapon"] + PHYSICAL]
			fields.weapon_selection = ["", "@Selections"]
			fields.always_include = [[], "@Weapons"]
			fields.exclude_weapons = [[], "@Weapons"]
			for slot in SLOTS: fields["fits_" + slot] = [false]
		"Conditions":
			fields.requirement_behaviour = ["Required", REQUIREMENTS]
		"Modifiers":
			# Existing modifier assignments already support overriding their amount.
			fields.expose_amount = [true]
			fields.weapon_label = ["","text"]
		"Effects":
			for key in ["amount","chance","duration"]: fields["expose_" + key] = [false]
		"Traits":
			fields.merge({"required_traits":[[], "@Traits"], "incompatible_traits":[[], "@Traits"],
				"warn_traits":[[], "@Traits"], "compatibility_note":["","text"], "trait_value":[0,0,10000000,1,"gold"],
				"damage_rule":["None", OPERATIONS], "damage_source":["All physical damage", SOURCES],
				"damage_type":["Frost", DAMAGE], "damage_amount":[0,-100,10000,0.1,""],
				"damage_max":[0,0,10000,0.1,"pts"],
				"penetration_target":["Damage type",["Damage type","Armour"] + DAMAGE],
				"penetration":[0,0,100,0.1,"%"], "flat_penetration":[0,0,10000,1,"pts"],
				"allow_damage_override":[false], "allow_penetration_override":[false]})


static func has_mode(values: Dictionary, keys: Array) -> bool:
	return keys.any(func(key): return values.get(key, false))
