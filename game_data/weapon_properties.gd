extends RefCounted
## Stored weapon properties and valid usage modes.
const GRIPS := ["one_handed", "two_handed"]
const METHODS := ["melee", "ranged", "spellcasting"]
const EXTRA := {
	"one_handed": [false], "two_handed": [true], "melee": [true], "ranged": [false], "spellcasting": [false],
	"length": [100, 1, 1000, 0.1, "cm"], "armour_penetration": [0, 0, 100, 1, "%"],
	"critical_chance": [0, 0, 100, 1, "%"], "block_efficiency": [50, 0, 100, 1, "%"],
	"parry_efficiency": [100, 0, 200, 1, "%"], "durability": [100, 1, 10000, 1, "pts"],
	"wear_per_hit": [1, 0, 100, 0.1, "pts"], "min_level": [1, 1, 999, 1, ""],
	"min_strength": [0, 0, 999, 1, "pts"], "effective_range": [30, 0, 1000, 1, "m"],
	"projectile_speed": [40, 1, 500, 1, "m/s"], "capacity_per_load": [1, 1, 500, 1, ""],
	"reload_time": [1, 0, 30, 0.1, "s"], "spell_power": [10, 0, 1000, 1, "pts"],
	"mana_per_cast": [5, 0, 500, 1, "pts"]
}


static func has_mode(values: Dictionary, keys: Array) -> bool:
	return keys.any(func(key): return values.get(key, false))
