extends RefCounted
## The flat editor displays ungrouped fields under General. Equipment has dedicated pages.
const Weapon := preload("res://tools/game_lab/weapon_layout.gd")
const Armour := preload("res://tools/game_lab/armour_layout.gd")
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
	"operation": "Add and Subtract change points. Percent changes the current value by a share. Multiply scales it. Set base allows later bonuses. Override retains the legacy fixed value. Minimum and Maximum set limits.",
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
