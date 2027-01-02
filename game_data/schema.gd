extends RefCounted
## Each field starts with its default. Numbers carry bounds, increment and unit.
## @ references point to stable record IDs. Lists are ordered, unique links.
const Armour := preload("res://game_data/armour.gd")
const Property := preload("res://game_data/property_definition.gd")
# Persistent kind names. UI labels, order and visibility belong to Game Lab.
const KINDS := [
	"Weapons", "Weapon types", "Armour", "Armour types", "Materials", "Accessories", "Consumables",
	"Skills", "Movesets", "Animations", "Weapon proficiencies", "Proficiency", "Skill pools",
	"Effects", "Modifiers", "Selections", "Groups", "Stacking groups", "Formulas", "Conditions", "Triggers", "Combat rules",
	"Stats", "Stat sets", "Tags", "Resource pools", "Progression",
	"Characters", "Races", "Classes", "Subclasses", "Traits", "Perks",
	"Behaviour", "Personalities", "Strategies", "Perception"
]
const Motions := preload("res://game_data/motions.gd")
const CLIPS := ["Light", "Heavy", "Underhand", "Overhead", "Bash", "Kick", "Parry", "Dodge"]
const PATCH_OPS := ["Add", "Subtract", "Percent", "Multiply", "Override", "Minimum", "Maximum"]
const Calc := preload("res://game_data/stat_calculation.gd")
const OPS := PATCH_OPS + ["Set base"]
const EVENTS := ["On hit", "On attack", "On parry", "On dodge", "On miss", "On kill", "On use", "While equipped"]
const STACK := ["Refresh", "Stack", "Keep strongest", "Unique"]
const TYPES := ["Weapons", "Weapon types", "Movesets"]
const Gear := preload("res://game_data/weapon_properties.gd")
const WEAPON := {
	"base_damage": [100, 0, 500, 1, "pts"], "reach": [121.6, 85, 165, 0.1, "cm"], "mass": [8.5, 1, 20, 0.1, "kg"],
	"attack_speed": [100, 60, 160, 1, "%"], "handling": [100, 60, 160, 1, "%"], "push": [20, 0, 80, 1, "cm"],
	"stagger": [300, 0, 600, 10, "ms"], "moveset": ["", "@Movesets"], "pool": ["", "@Skill pools"],
	"behaviour": ["", "@Behaviour"]
}
const SKILL := {
	"animation": ["heavy_motion", "@Animations"], "variations": [[], "@Animations"], "damage_scale": [100, 0, 300, 1, "%"], "cost": [20, 0, 150, 1, "pts"],
	"mana_cost": [0, 0, 500, 1, "pts"], "miss_fee": [5, 0, 100, 1, "pts"], "cancel_fee": [0, 0, 100, 1, "pts"],
	"stagger_scale": [100, 0, 200, 1, "%"], "push_scale": [100, 0, 200, 1, "%"], "pause_scale": [100, 0, 200, 1, "%"],
	"cooldown": [0, 0, 600, 0.1, "s"], "ai_weight": [50, 0, 100, 1, "%"], "requires": ["", "@Conditions"],
	"follow_ups": [[], "@Skills"]
}
const COMMON := {"modifiers": [[], "@Modifiers"], "effects": [[], "@Effects"], "tags": [[], "@Tags"]}
const PHASES := ["preparation", "windup", "acceleration", "strike", "follow_through", "recovery"]
const TRAITS := ["Races", "Classes", "Subclasses", "Traits", "Perks", "Armour", "Accessories", "Consumables"]
const MIND := ["Behaviour", "Strategies", "Personalities", "Perception"]

# These are saved field keys, independent of optional group captions.
const GROUP_FLAGS := ["show_defence", "show_ranged_combat", "show_ammunition", "show_magic"]


static func fields(kind: String) -> Dictionary:
	var f := {}
	if kind in ["Weapons", "Weapon types"]:
		f = WEAPON.merged(Gear.EXTRA)
		f.material = ["", "@Materials"]
		f.traits = [[], "@Traits"]
		f.profile = ["", "@Proficiency"]
		if kind == "Weapon types": f.training = ["", "@Weapon proficiencies"]
		for flag in GROUP_FLAGS: f[flag] = [false]
	elif kind == "Skills": f = SKILL.duplicate()
	elif kind == "Animations":
		f = {"clip": ["Heavy", CLIPS + ["Unassigned"]], "style": [-1, -1, 3, 1, ""]}
		for key in PHASES: f[key] = [200, 40, 1000, 1, "ms"]
	elif kind == "Tags":
		f = {"category":["Custom","text"], "applies_to":["","text"]}
	elif kind == "Stats":
		f = {"category": ["Combat", "text"], "unit": ["pts", "text"], "base": [0, -100000, 100000, 0.1, ""],
			"minimum": [0, -100000, 100000, 0.1, ""], "maximum": [10000, -100000, 100000, 0.1, ""],
			"modifiable": [true], "derived_from": ["", "@Stats"], "multiplier": [0, -100, 100, 0.1, ""]}
	elif kind == "Formulas":
		var units := preload("res://game_data/formula_library.gd").UNITS
		f = {"category":["Custom","text"], "purpose":["","text"], "uses":["","text"], "example":["","text"], "keywords":["","text"],
			"input_label":["Input","text"], "input_unit":["Any", units], "output_unit":["Any", units],
			"sample":[10,-1000000,1000000,0.001,""], "expression":["x * rate","text"], "parameters":["rate=2","text"],
			"bounds":["","text"], "calls":[[], "@Formulas"]}
	elif kind == "Stacking groups":
		var stack := preload("res://game_data/stack_math.gd")
		f = {"stat":["","@Stats"], "direction":["Reduction",["Reduction","Increase"]],
			"basis":["Points",["Points","Percent"]], "selection":["","@Selections"], "match_tag":["","@Tags"],
			"match_priority":[0,-10000,10000,1,""], "preset":["Strongest wins",stack.METHODS],
			"method":["Strongest wins",stack.METHODS], "max_count":[0,0,10000,1,""],
			"capped":[false], "strength_cap":[100,0,100000,0.01,""], "secondary_rate":[25,0,100,0.1,"%"],
			"rank_by":[[]], "formula":["","@Formulas"], "expression":["total","text"]}
		for key in stack.SETTINGS:
			f[key + "_access"] = ["Automatic",stack.ACCESS]
			for suffix in ["_min","_max"]:
				var bounds: Array = f[key].duplicate()
				bounds[0] = bounds[1 if suffix == "_min" else 2]
				f[key + suffix] = bounds
	elif kind == "Groups":
		var kinds := KINDS.filter(func(k): return k not in ["Groups","Modifiers"])
		f = {"member_type":["Skills",kinds],"members":[[]],"description":["","text"]}
	elif kind == "Selections":
		f = {"targeting": [preload("res://game_data/modifier_targets.gd").rule("Skills")],
			"condition": ["", "@Conditions"], "filter_by": ["", "text"],
			"comparison": ["At least", ["At least", "Above", "Equal", "Not equal", "Below", "At most"]],
			"threshold": [0.0, -1e12, 1e12, 0.001, ""], "priorities": [[]],
			"limit": [0, 0, 1000000, 1, ""], "value_source": ["Automatic", ["Automatic", "Base"]]}
	elif kind == "Modifiers":
		f = {"stat": ["strength", "@Stats"], "operation": ["Add", OPS], "amount": [5, -10000, 10000, 0.1, ""],
			"input_mode":["",["","Fixed","Range","Scaled","Formula"]], "numeric_only":[false], "ranged":[false], "amount_max":[0,-10000,10000,0.1,""],
			"damage_mode":["None",["None","Adjust","Convert damage","Gain additional damage"]],
			"damage_source":["Slashing",Gear.SOURCES], "damage_type":["Frost",Gear.DAMAGE],
			"assignment":["Automatic",["Automatic","Manual","Excluded"]], "stack_group":["","@Stacking groups"],
			"scale_stat": ["", "@Stats"], "scale_owner": ["Same owner", Calc.SOURCES], "read_value": ["Effective", Calc.READS],
			"formula": ["", "@Formulas"], "arguments": ["","text"], "argument_sources":[[]], "count_condition":["","@Conditions"],
			"stage": ["Automatic", Calc.STAGES], "polarity": ["Automatic", Calc.TYPES], "force_base": [false],
			"condition": ["", "@Conditions"], "scope": ["", "@Tags"], "timing":["Automatic", ["Automatic","On attack start","On hit"]], "recipient": ["Wielder", ["Wielder", "Item"]], "targeting": [{}], "selection": ["", "@Selections"]}
	elif kind == "Effects":
		f = {"assignment":["Automatic",["Automatic","Manual","Excluded"]], "stack_group":["","@Stacking groups"],
			"stack_priority":[0,-10000,10000,1,""], "trigger": ["hit", "@Triggers"], "target": ["Enemy", ["Enemy", "Self"]], "condition": ["", "@Conditions"],
			"stat": ["health", "@Stats"], "operation": ["Subtract", OPS], "polarity": ["Automatic", Calc.TYPES], "force_base": [false], "stage": ["Automatic", Calc.STAGES], "amount": [5, -10000, 10000, 0.1, ""],
			"chance": [100, 0, 100, 1, "%"], "duration": [0, 0, 600, 0.1, "s"], "interval": [0, 0, 60, 0.1, "s"],
			"stacking": ["Refresh", STACK], "max_stacks": [1, 1, 100, 1, ""], "tags": [[], "@Tags"]}
	elif kind == "Triggers": f = {"event": ["On hit", EVENTS]}
	elif kind == "Conditions":
		f = {"logic":[{}, "logic"], "mode": ["Compare", ["Compare", "All", "Any"]], "negate": [false], "children": [[], "@Conditions"],
			"stat": ["health", "@Stats"], "compare": ["Below", ["Below", "At least", "Equal"]], "threshold": [30, -100000, 100000, 0.1, ""]}
	elif kind == "Characters":
		f = {"weapon": ["", "@Weapons"], "race": ["", "@Races"], "class_id": ["", "@Classes"],
			"subclass": ["", "@Subclasses"], "traits": [[], "@Traits"], "perks": [[], "@Perks"],
			"armour": [[], "@Armour"], "accessories": [[], "@Accessories"], "stat_set": ["warrior", "@Stat sets"],
			"skills": [[], "@Skills"], "consumable": ["", "@Consumables"], "personality": ["", "@Personalities"],
			"behaviour": ["", "@Behaviour"], "level": [1, 1, 999, 1, ""], "seed": [42, 1, 999, 1, ""]}
	elif kind == "Stat sets": f = {"stats": [[], "@Stats"]}
	elif kind == "Skill pools": f = {"skills": [[], "@Skills"]}
	elif kind == "Proficiency": f = {"pool": ["", "@Skill pools"]}
	elif kind == "Resource pools":
		f = {"maximum": ["max_health", "@Stats"], "regeneration": [0, 0, 1000, 0.1, "/s"], "delay": [1, 0, 60, 0.1, "s"]}
	elif kind == "Progression":
		f = {"first_level": [100, 1, 100000, 1, "XP"], "growth": [1.25, 1, 5, 0.01, "×"], "level_cap": [100, 1, 999, 1, ""]}
	elif kind == "Combat rules":
		f = {"parry_stagger": [30, 0, 90, 1, "frames"], "buffer_ms": [175, 0, 350, 5, "ms"], "hitstop": [15, 0, 200, 5, "ms"]}
	elif kind in MIND:
		f = {"aggression": [60, 0, 100, 1, "%"], "reaction": [350, 0, 1000, 5, "ms"], "accuracy": [85, 0, 100, 1, "%"],
			"parry": [60, 0, 100, 1, "%"], "preferred_gap": [2, 1, 2.6, 0.05, "m"], "strategy": ["", "@Strategies"], "perception": ["", "@Perception"]}
	elif kind in TRAITS: f = {"grants": [[], "@Skills"], "pool": ["", "@Skill pools"], "behaviour": ["", "@Behaviour"]}
	if kind in TRAITS or kind in TYPES or kind in ["Characters", "Skills", "Stat sets"]:
		f.merge(COMMON)
	if kind in Armour.KINDS:
		f.merge(Armour.fields(kind))
		f.merge(COMMON)
	Gear.extend(kind, f)
	return f


static func properties(kind: String) -> Dictionary:
	var specs := fields(kind)
	var definitions := {}
	for key in specs:
		# Dot assignments create StringName keys. Group arrays use Strings.
		definitions[str(key)] = Property.new(specs[key])
	return definitions
