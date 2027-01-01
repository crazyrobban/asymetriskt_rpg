extends RefCounted
## The flat editor displays ungrouped fields under General. Equipment has dedicated pages.
const Weapon := preload("res://tools/game_lab/weapon_layout.gd")
const Armour := preload("res://tools/game_lab/armour_layout.gd")
# These are display names. Keep the saved keys and the order of control choices intact.
const VALUE_NAMES := {"Base":"Base value", "Persistent":"Without temporary effects", "Effective":"Including temporary effects"}
const SECTIONS := {
	"Stats": {"Definition": ["category", "unit"], "Range": ["base", "minimum", "maximum"],
		"Calculation": ["modifiable", "derived_from", "multiplier"]},
	"Skills": {"Animation": ["animation"], "Damage": ["damage_scale"],
		"Costs": ["cost", "mana_cost", "miss_fee", "cancel_fee"],
		"Impact": ["stagger_scale", "push_scale", "pause_scale"],
		"Rules": ["cooldown", "ai_weight", "requires", "follow_ups"]},
	"Effects": {"Group": ["assignment", "stack_group", "stack_priority"], "Activation": ["trigger", "target", "condition"],
		"Change": ["stat", "operation", "polarity", "force_base", "stage", "amount"], "Timing": ["chance", "duration", "interval"],
		"Stacking": ["stacking", "max_stacks"]},
	"Modifiers": {"Change": ["stat", "operation", "amount", "scale_stat", "scale_owner", "read_value", "formula", "arguments", "stage", "polarity", "force_base"], "Rules": ["condition", "scope"]},
	"Characters": {"Weapon": ["weapon"], "Identity": ["race", "class_id", "subclass", "traits", "perks"],
		"Equipment": ["armour", "accessories"], "Build": ["stat_set", "skills", "consumable"],
		"AI behaviour": ["personality", "behaviour"], "Generation": ["level", "seed"]}
}
const HINTS := {
	"base_damage": "Damage before the skill changes it. Only the axe linked to the game affects the playable Greataxe.",
	"reach": "Distance from grip to tip. Long weapons can connect sooner in the lab.",
	"mass": "Heavier axes push the practice target farther on contact.",
	"attack_speed": "Higher values shorten the four axe swings in the lab.",
	"handling": "Higher values shorten the beginning of each swing.",
	"damage_scale": "Percentage of the weapon’s base damage dealt by this skill. Example: 150% of 100 damage deals 150.",
	"cost": "Stamina paid for this attack. Disable unlimited stamina to test it.",
	"preparation": "Time before the windup. Increase it to give an opponent more warning.",
	"windup": "Time spent drawing back. More time gives you longer to react.",
	"stagger": "Base time the opponent reels after a hit.",
	"effects": "Attach reusable effects. Check the trigger, target and chance on each definition.",
	"modifiers": "Modifiers can change a stat when their conditions are met. Open a modifier to see who or what it affects.",
	"multiplier": "How much each point of the chosen stat adds to this value.",
	"moveset": "Share actions between weapon types. Individual weapons can change any slot.",
	"bound": "This weapon supplies settings for the playable axe. Publish and restart the game to use the changes.",
	"amount": "The operation sets the units. Add changes points. Percent changes the value by a percentage.",
	"minimum": "The lowest allowed base value.",
	"maximum": "The highest allowed base value.",
	"base": "Starting value before derived stats, equipment or bonuses.",
	"unit": "Short label shown beside a value. Changing it does not convert the number.",
	"modifiable": "Turn this off to ignore modifiers from equipment and other sources.",
	"derived_from": "Each point of this stat adds the amount set by the multiplier. Leave empty to use the base alone before modifiers.",
	"duration": "Time in seconds until this effect ends. Zero applies it once immediately.",
	"interval": "Seconds between repeated applications. Set to 0 for an immediate change or a continuous effect.",
	"chance": "How often the effect starts. 20% gives each qualifying event a one-in-five chance.",
	"stacking": "Refresh restarts the timer. Stack adds a copy. Unique ignores repeats while active. Keep strongest ignores weaker repeats.",
	"max_stacks": "With Stack, how many copies of this effect can be active at once? At the limit, a new copy replaces the oldest.",
	"operation": "Add and Subtract change points. Percent changes a share of the value. Multiply scales it. Set base allows later bonuses. Override sets a fixed value. Minimum and Maximum set limits.",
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
	"follow_ups": "Planned next attacks. These links do not change playable combos yet.",
	"tags": "Tags describe this entry. Conditions and selections can use them to find matches.",
	"traits": "Choose traits to give this character or item. Check each trait for its skills, effects and conditions.",
	"grants": "Which skills does this entry give the character?",
	"pool": "The skill pool supplies a set of skills to choose from. Check the pool before creating another.",
	"stat_set": "Choose the starting collection of stats for this character.",
	"seed": "Use the same number to repeat random choices with the same settings.",
	"stack_priority": "Higher numbers count first when a stacking group ranks effects by Highest priority. This does not choose the group.",
	"stage": "Choose when this change applies. Flat points normally apply before percentage changes. Final points apply after multipliers.",
	"polarity": "For competing base values, choose whether this change helps or harms the target. Automatic uses the stat’s preferred direction.",
	"force_base": "Give this base value priority over other values of the same type. Bonuses can still change it.",
	"regeneration": "How much of this resource returns each second?",
	"delay": "How long should the character wait before the resource starts to recover?",
	"first_level": "Experience needed for the first level increase.",
	"growth": "How much should the experience requirement grow with each level?",
	"level_cap": "The highest level a character can reach.",
	"preferred_gap": "How far should the character try to stay from the opponent?",
	"accuracy": "How accurately should this character aim?",
	"parry": "How often should this character try to parry?",
	"buffer_ms": "How long can an early button press wait for the next action?",
	"hitstop": "How long should the action pause when a hit lands?",
	"event": "When this happens, linked effects can check their conditions and chance to apply."
}


# Preset examples may use different numbers from a designer's edited rule.
static func stacking_hint(method: String) -> String:
	const Math := preload("res://game_data/stack_math.gd")
	match method:
		"Remaining percentage": return "Apply each percentage to what remains after the previous change."
		"Boost strongest": return "Use each extra value as a percentage boost to the strongest value."
		"Reduced additional values": return "Keep the strongest at full strength. Choose how much of each additional effect to apply."
	return Math.HELP[Math.METHODS.find(method)]


static func field_name(k: String, category := "") -> String:
	if category == "Resource pools" and k == "maximum": return "Maximum stat"
	return {
		"game_axe": "Linked to the playable axe", "class_id": "Class", "damage_scale": "Damage", "cost": "Stamina cost", "mass": "Weight",
		"pool": "Skill pool", "from": "Source", "parry_stagger": "Parry stagger", "buffer_ms": "Input buffer",
		"hitstop": "Hit pause", "preferred_gap": "Ideal distance", "first_level": "First level cost",
		"level_cap": "Maximum level", "growth": "XP multiplier", "grants": "Skills granted",
		"expose_amount": "Allow weapons to change the amount", "modifiable": "Allow modifiers", "negate": "Reverse check", "stacking": "On repeat", "max_stacks": "Max stacks",
		"trigger": "When?", "target": "Who is affected?", "interval": "Repeat every", "force_base": "Force within type",
		"stage": "Apply during", "polarity": "Bonus or penalty", "scale_owner": "Whose stat?",
		"read_value": "Which value?", "scope": "Required tag", "miss_fee": "Cost on miss", "cancel_fee": "Cost to cancel"
	}.get(k, k.capitalize())


static func groups(kind: String, properties: Dictionary) -> Dictionary:
	var result: Dictionary
	if kind in ["Weapons", "Weapon types"]:
		result = {"Identity": Weapon.GRIPS + Weapon.METHODS, "Property groups": Weapon.FLAGS.values(), "Skills": ["moveset"]}
		result.merge(Weapon.GROUPS)
		result.merge(Weapon.LINKS)
	elif kind in Armour.KINDS:
		result = Armour.groups(kind)
		if kind == "Armour":
			result.Identity = ["slot", "armour_type", "material"]
			for title in Armour.LEGACY: result[title] = [Armour.LEGACY[title]]
		for title in Armour.LINKS: result[title] = [Armour.LINKS[title]]
	else:
		result = SECTIONS.get(kind, {}).duplicate(true)
	var remaining := properties.keys()
	for keys in result.values():
		for key in keys: remaining.erase(key)
	if remaining: result["General"] = remaining
	return result
