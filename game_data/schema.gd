extends RefCounted
## Each field starts with its default. Numbers carry bounds, increment and unit.
## @ references point to stable record IDs. Lists are ordered, unique links.
const GROUPS := {
	"Equipment": ["Weapons", "Weapon types", "Armour", "Accessories", "Consumables"],
	"Abilities": ["Skills", "Movesets", "Animations", "Proficiency", "Skill pools"],
	"Mechanics": ["Effects", "Modifiers", "Conditions", "Triggers", "Combat rules"],
	"General": ["Stats", "Stat sets", "Tags", "Resource pools", "Progression"],
	"Characters": ["Characters", "Races", "Classes", "Subclasses", "Traits", "Perks", "Proficiencies"],
	"Intelligence": ["Behaviour", "Personalities", "Strategies", "Perception"]
}
const Motions := preload("res://game_data/motions.gd")
const CLIPS := ["Light", "Heavy", "Underhand", "Overhead", "Bash", "Kick", "Parry", "Dodge"]
const OPS := ["Add", "Subtract", "Percent", "Multiply", "Override", "Minimum", "Maximum"]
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
	"animation": ["heavy_motion", "@Animations"], "damage_scale": [100, 0, 300, 1, "%"], "cost": [20, 0, 150, 1, "pts"],
	"mana_cost": [0, 0, 500, 1, "pts"], "miss_fee": [5, 0, 100, 1, "pts"], "cancel_fee": [0, 0, 100, 1, "pts"],
	"stagger_scale": [100, 0, 200, 1, "%"], "push_scale": [100, 0, 200, 1, "%"], "pause_scale": [100, 0, 200, 1, "%"],
	"cooldown": [0, 0, 600, 0.1, "s"], "ai_weight": [50, 0, 100, 1, "%"], "requires": ["", "@Conditions"],
	"follow_ups": [[], "@Skills"]
}
const COMMON := {"modifiers": [[], "@Modifiers"], "effects": [[], "@Effects"], "tags": [[], "@Tags"]}
const PHASES := ["preparation", "windup", "acceleration", "strike", "follow_through", "recovery"]
const TRAITS := ["Races", "Classes", "Subclasses", "Traits", "Perks", "Armour", "Accessories", "Consumables"]
const MIND := ["Behaviour", "Strategies", "Personalities", "Perception"]

const HINTS := {
	"proficiency_score": "The equipped weapon’s profile uses this score to select a level when you generate a fighter.",
	"proficiency": "Fallback rank for generating fighters whose weapon has no profile.",
	"base_damage": "Starting damage before skill scaling. The game uses the Greataxe profile on axe contact.",
	"reach": "Distance from grip to tip. Long weapons can connect sooner in the lab.",
	"mass": "Heavier axes push the practice target farther on contact.",
	"attack_speed": "Higher values shorten the four axe swings in the lab.",
	"handling": "Higher values shorten the beginning of each swing.",
	"damage_scale": "Share of the weapon’s base damage. 150% turns 100 into 150.",
	"cost": "Stamina paid for this attack. Disable unlimited stamina to test it.",
	"preparation": "Time before the windup. Increase it to give an opponent more warning.",
	"windup": "Time spent drawing back. More time gives you longer to react.",
	"stagger": "Base time the opponent reels after a hit.",
	"effects": "Attach reusable effects. Check the trigger, target and chance on each definition.",
	"modifiers": "Each link contributes a change to the computed character stats.",
	"multiplier": "Amount contributed per point of the source stat.",
	"moveset": "Share actions between weapon types. Individual weapons can change any slot.",
	"bound": "Only bound profiles are read by gameplay. Publishing applies on the next launch.",
	"amount": "How much to change the value by. Add 10 to gain ten points. Percent 10 makes the current value 10% larger.",
	"minimum": "The lowest result allowed after applying all bonuses and penalties.",
	"maximum": "The highest value allowed. For a resource pool, choose the stat that sets its size.",
	"base": "Starting value before derived stats, equipment or bonuses.",
	"unit": "Short label shown beside a value. Changing it does not convert the number.",
	"modifiable": "Turn this off to ignore modifiers from equipment and other sources.",
	"derived_from": "Add another stat times the multiplier. Try Strength with 3 for carry capacity.",
	"duration": "Time in seconds until this effect ends. Zero applies it once immediately.",
	"interval": "Time between ticks. A six-second burn with a two-second interval deals damage three times. Zero applies once.",
	"chance": "How often the effect starts. 20% gives each qualifying event a one-in-five chance.",
	"stacking": "Refresh restarts time. Stack allows several copies. Unique ignores repeats. Keep strongest compares the amounts.",
	"max_stacks": "The maximum number of copies running at once. A new copy replaces the oldest.",
	"operation": "Add and Subtract change points. Percent changes the current value by a share. Multiply scales it. Override sets a fixed value. Minimum and Maximum set limits.",
	"trigger": "When to try applying the effect, such as a hit or a successful parry.",
	"condition": "A check that must pass before this bonus or effect applies. Leave empty to always allow it.",
	"scope": "Only actions or weapons with this tag can use the modifier.",
	"threshold": "Compare against this number. Health and stamina are measured as percentages.",
	"target": "Self means the character causing the effect. Enemy means the target they hit.",
	"mana_cost": "Planned magic cost. The current axe controller spends stamina only.",
	"cooldown": "Planned wait before reusing this skill. Axe actions still use their animation recovery.",
	"weight": "How heavy the equipment is.",
	"ai_weight": "Higher values make this technique more likely when generating a fighter. Zero excludes it.",
	"miss_fee": "Extra stamina spent when the attack fails to connect.",
	"cancel_fee": "Extra stamina spent if you interrupt the attack.",
	"push_scale": "A percentage of the weapon’s push. Set 200% to push twice as far.",
	"pause_scale": "A percentage of the brief pause on impact. Zero removes the pause.",
	"stagger_scale": "A percentage of the time the target normally reels after a hit.",
	"acceleration": "Increase this time to slow the weapon before contact.",
	"strike": "Increase this time to make the active swing last longer.",
	"follow_through": "Increase this time to extend the movement after the impact.",
	"recovery": "Increase this time to make the fighter wait longer before returning to the ready stance.",
	"reaction": "How long the knight waits before responding. Lower values make the knight react faster.",
	"aggression": "Higher values encourage the knight to keep pressure on the player.",
	"consumable": "Press U during Playtest to try this item’s On use effects. Restart the trial to clear temporary effects.",
	"follow_ups": "Design links for future chains. The current playable chain still uses the axe controller."
}


static func fields(kind: String) -> Dictionary:
	var f := {}
	if kind in ["Weapons", "Weapon types"]:
		f = WEAPON.merged(Gear.EXTRA)
		f.profile = ["", "@Proficiency"]
		for group in Gear.OPTIONAL: f[Gear.flag(group)] = [false]
	elif kind == "Skills": f = SKILL.duplicate()
	elif kind == "Animations":
		f = {"clip": ["Heavy", CLIPS + ["Unassigned"]], "style": [-1, -1, 3, 1, ""]}
		for key in PHASES: f[key] = [200, 40, 1000, 1, "ms"]
	elif kind == "Stats":
		f = {"category": ["Combat", "text"], "unit": ["pts", "text"], "base": [0, -100000, 100000, 0.1, ""],
			"minimum": [0, -100000, 100000, 0.1, ""], "maximum": [10000, -100000, 100000, 0.1, ""],
			"modifiable": [true], "derived_from": ["", "@Stats"], "multiplier": [0, -100, 100, 0.1, ""]}
	elif kind == "Modifiers":
		f = {"stat": ["strength", "@Stats"], "operation": ["Add", OPS], "amount": [5, -10000, 10000, 0.1, ""],
			"condition": ["", "@Conditions"], "scope": ["", "@Tags"]}
	elif kind == "Effects":
		f = {"trigger": ["hit", "@Triggers"], "target": ["Enemy", ["Enemy", "Self"]], "condition": ["", "@Conditions"],
			"stat": ["health", "@Stats"], "operation": ["Subtract", OPS], "amount": [5, -10000, 10000, 0.1, ""],
			"chance": [100, 0, 100, 1, "%"], "duration": [0, 0, 600, 0.1, "s"], "interval": [0, 0, 60, 0.1, "s"],
			"stacking": ["Refresh", STACK], "max_stacks": [1, 1, 100, 1, ""], "tags": [[], "@Tags"]}
	elif kind == "Triggers": f = {"event": ["On hit", EVENTS]}
	elif kind == "Conditions":
		f = {"stat": ["health", "@Stats"], "compare": ["Below", ["Below", "At least", "Equal"]], "threshold": [30, -100000, 100000, 0.1, ""]}
	elif kind == "Characters":
		f = {"weapon": ["iron_axe", "@Weapons"], "race": ["", "@Races"], "class_id": ["", "@Classes"],
			"subclass": ["", "@Subclasses"], "traits": [[], "@Traits"], "perks": [[], "@Perks"],
			"armour": [[], "@Armour"], "accessories": [[], "@Accessories"], "stat_set": ["warrior", "@Stat sets"],
			"skills": [[], "@Skills"], "consumable": ["", "@Consumables"], "proficiency_score": [0, 0, 100, 1, ""], "proficiency": ["", "@Proficiencies"], "personality": ["", "@Personalities"],
			"behaviour": ["", "@Behaviour"], "level": [1, 1, 999, 1, ""], "seed": [42, 1, 999, 1, ""]}
	elif kind == "Stat sets": f = {"stats": [[], "@Stats"]}
	elif kind == "Skill pools": f = {"skills": [[], "@Skills"]}
	elif kind == "Proficiency": f = {"pool": ["", "@Skill pools"]}
	elif kind == "Proficiencies": f = {"tier": [1, 1, 10, 1, ""], "extra_skills": [0, 0, 10, 1, ""], "pool": ["", "@Skill pools"]}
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
	if kind in TRAITS or kind in TYPES or kind in ["Characters", "Skills", "Stat sets", "Proficiencies"]:
		f.merge(COMMON)
	return f


static func accepts(spec: Array, value: Variant) -> bool:
	if value is int or value is float:
		return spec.size() == 5 and is_finite(value) and value >= spec[1] and value <= spec[2] and (spec[3] < 1 or value == roundf(value))
	if typeof(value) != typeof(spec[0]): return false
	if value is String:
		return value.length() <= 240 and (not spec[1] is Array or value in spec[1])
	return value is bool or value is Array
