extends RefCounted
## Version 6 recovery data and legacy migration fixture. The starter catalogue
## now lives in game_data/definitions. Keep legacy timings for animation resets.
const S := preload("res://game_data/schema.gd")
const STATS := {
	"Attributes": "strength dexterity endurance agility intelligence wisdom willpower charisma luck perception vitality spirit",
	"Pools": "health max_health health_regen mana max_mana mana_regen stamina max_stamina stamina_regen energy rage focus shield barrier",
	"Offence": "attack_power spell_power weapon_damage attack_speed accuracy critical_chance critical_damage penetration stagger_strength lifesteal spell_steal range bonus_damage armour_piercing block_break knockback",
	"Defence": "armour defence evasion block_chance block_strength parry_chance parry_window dodge_distance damage_reduction stagger_resist poise stability thorns tenacity healing_received",
	"Resistance": "physical_resist slash_resist blunt_resist pierce_resist magic_resist fire_resist frost_resist lightning_resist earth_resist water_resist holy_resist shadow_resist poison_resist bleed_resist disease_resist fear_resist stun_resist curse_resist",
	"Elements": "fire_damage frost_damage lightning_damage earth_damage water_damage holy_damage shadow_damage poison_damage bleed_damage",
	"Equipment": "weight reach handling durability max_durability balance carry_capacity weapon_speed",
	"Adventure": "movement_speed sprint_speed jump_height stealth visibility noise detection dark_vision persuasion barter reputation crafting gathering experience_rate gold_find magic_find lockpicking swimming climbing",
	"Abilities": "cast_speed cooldown_reduction area_radius duration projectile_speed mana_efficiency stamina_efficiency healing_power summon_limit",
	"Behaviour": "aggression courage patience reaction_time aim_accuracy parry_preference preferred_distance risk_tolerance morale loyalty curiosity awareness"
}
const INITIAL := {"max_health": 150, "max_mana": 80, "max_stamina": 100, "stamina_regen": 20, "health": 100, "stamina": 100, "mana": 100, "movement_speed": 100, "attack_speed": 100, "bonus_damage": 0, "max_durability": 100, "critical_damage": 150, "critical_chance": 5}
const SKILLS := ["light", "heavy", "underhand", "overhead", "bash", "kick", "parry", "dodge"]
const TIMES := [[75, 245, 95, 125, 100, 310], [180, 460, 175, 175, 210, 620], [175, 240, 155, 150, 225, 790], [130, 210, 170, 190, 245, 805]]
var rows := {}


func add(id: String, kind: String, title: String, fields := {}, parent := "", moves := {}, note := "") -> void:
	assert(not rows.has(id))
	rows[id] = {"title": title, "kind": kind, "parent": parent, "fields": fields, "moves": moves, "note": note}


func build() -> Dictionary:
	for category in STATS:
		for key in STATS[category].split(" "):
			var percent: bool = key.ends_with("_resist") or key.ends_with("_chance") or key in ["health", "stamina", "mana", "attack_speed", "movement_speed", "bonus_damage", "critical_damage"]
			var capped: bool = key.ends_with("_resist") or key.ends_with("_chance") or key in ["health", "mana", "stamina"]
			var values := {"category": category, "unit": "kg" if key == "weight" else ("%" if percent else "pts"),
				"base": INITIAL.get(key, 10 if category == "Attributes" else 0), "maximum": 100 if capped else 10000}
			if key == "carry_capacity": values.merge({"derived_from": "strength", "multiplier": 3, "base": 20}, true)
			add(key, "Stats", key.capitalize(), values)
	for k in "melee physical axe sword heavy_attack slashing magic fire ice projectile armoured undead demon bleeding".split(" "):
		add("tag_" + k, "Tags", k.capitalize())
	for event in S.EVENTS: add("dodge_event" if event == "On dodge" else "parry_event" if event == "On parry" else event.trim_prefix("On ").to_lower().replace(" ", "_"), "Triggers", event, {"event": event})
	add("wounded", "Conditions", "Health below 30%")
	add("tired", "Conditions", "Stamina below 20%", {"stat": "stamina", "threshold": 20})
	add("charged", "Conditions", "Full mana", {"stat": "mana", "compare": "At least", "threshold": 100})
	for stat in ["strength", "max_health", "max_mana", "max_stamina", "armour", "fire_resist", "frost_resist", "attack_speed", "movement_speed", "aggression", "critical_chance", "bonus_damage", "health_regen", "stamina_regen", "carry_capacity", "luck"]:
		add("boost_" + stat, "Modifiers", stat.capitalize() + " +5", {"stat": stat})
	add("fury", "Modifiers", "Berserker speed", {"stat": "attack_speed", "amount": 15, "operation": "Percent", "condition": "wounded", "scope": "tag_melee"})
	add("axe_training", "Modifiers", "Axe damage +10%", {"stat": "bonus_damage", "amount": 10, "scope": "tag_axe"})
	add("stagger_hit", "Effects", "Stagger", {"stat": "poise", "amount": 300, "duration": 0.3})
	add("parry_stun", "Effects", "Parry stagger", {"stat": "poise", "amount": 500, "trigger": "parry_event", "duration": 0.5})
	add("parry_energy", "Effects", "Recover after parry", {"target": "Self", "trigger": "parry_event", "stat": "stamina", "operation": "Add", "amount": 10})
	add("kill_energy", "Effects", "Second wind", {"target": "Self", "trigger": "kill", "stat": "stamina", "operation": "Add", "amount": 10})
	for key in ["bleed", "burn", "poison", "corrosion", "frostbite", "shock", "curse"]:
		add("dot_" + key, "Effects", key.capitalize(), {"duration": 6, "interval": 1, "amount": 3, "chance": 20 if key == "bleed" else 100})
	for stat in ["health", "mana", "stamina"]:
		for restore in [true, false]:
			add(("restore_" if restore else "drain_") + stat, "Effects", ("Restore " if restore else "Drain ") + stat,
				{"stat": stat, "target": "Self" if restore else "Enemy", "operation": "Add" if restore else "Subtract", "amount": 15, "trigger": "use" if restore else "hit"})
		add("pool_" + stat, "Resource pools", stat.capitalize(), {"maximum": "max_" + stat, "regeneration": INITIAL.get(stat + "_regen", 0)})
	for spec in [["Haste", "attack_speed", 25], ["Slow", "movement_speed", -30], ["Weakness", "bonus_damage", -20], ["Stun", "poise", -100], ["Fortify", "armour", 12], ["Fear", "courage", -30], ["Blind", "accuracy", -40], ["Silence", "cast_speed", -100], ["Rage", "aggression", 30], ["Root", "movement_speed", -100], ["Ward", "magic_resist", 15], ["Frenzy", "attack_speed", 20], ["Freeze", "movement_speed", -100], ["Lifesteal", "lifesteal", 10], ["Reflect", "thorns", 15], ["Blessing", "luck", 10]]:
		var good: bool = spec[2] > 0
		add("fx_" + spec[0].to_lower(), "Effects", spec[0], {"stat": spec[1], "operation": "Add", "amount": spec[2], "duration": 4, "target": "Self" if good else "Enemy", "trigger": "use" if good else "hit"})
	for group in ["fire", "frost", "poison", "bleed", "magic", "physical"]:
		add("resist_" + group, "Modifiers", group.capitalize() + " resistance +15", {"stat": group + "_resist", "amount": 15})
	for key in ["max_health", "max_mana", "max_stamina", "movement_speed", "attack_speed", "armour", "critical_damage", "experience_rate", "gold_find", "spell_power", "carry_capacity", "healing_received"]:
		add("improve_" + key, "Modifiers", key.capitalize() + " +10%", {"stat": key, "amount": 10, "operation": "Percent"})
	for key in ["critical_chance", "dodge_distance", "parry_window", "block_chance", "cooldown_reduction", "lifesteal", "stealth", "perception", "magic_find", "lockpicking", "crafting", "gathering", "healing_power", "spell_power", "thorns", "fire_damage", "frost_damage", "penetration", "stamina_efficiency", "mana_efficiency"]:
		add("bonus_" + key, "Modifiers", key.capitalize() + " +10", {"stat": key, "amount": 10})
	add("burden", "Modifiers", "Encumbered", {"stat": "movement_speed", "amount": 20, "operation": "Subtract"})
	add("fragile", "Modifiers", "Glass cannon", {"stat": "max_health", "amount": 0.5, "operation": "Multiply"})
	add("frail", "Modifiers", "Health cap", {"stat": "max_health", "amount": 80, "operation": "Maximum"})
	add("iron_skin", "Modifiers", "Armour floor", {"stat": "armour", "amount": 25, "operation": "Minimum"})
	add("unerring", "Modifiers", "Perfect aim", {"stat": "accuracy", "amount": 100, "operation": "Override"})
	for stat in ["health", "mana", "stamina"]:
		add("regen_" + stat, "Effects", stat.capitalize() + " over time", {"trigger": "use", "target": "Self", "stat": stat, "operation": "Add", "duration": 5, "interval": 1, "amount": 5})
	for pair in [["Barrier", "barrier"], ["Invisibility", "stealth"], ["Taunt", "aggression"], ["Inspire", "morale"], ["Evasion", "evasion"], ["Regrowth", "health_regen"], ["Focus", "focus"], ["Empower", "spell_power"]]:
		add("fx_" + pair[1], "Effects", pair[0], {"trigger": "use", "target": "Self", "stat": pair[1], "operation": "Add", "amount": 20, "duration": 8})
	add("xp", "Progression", "Adventurer")
	add("rules", "Combat rules", "Axe combat")
	add("warrior", "Stat sets", "Warrior", {"stats": ["strength", "endurance", "carry_capacity", "max_health", "max_stamina", "stamina_regen", "attack_speed", "bonus_damage", "armour", "critical_chance", "movement_speed"]})
	add("mage", "Stat sets", "Mage", {"stats": ["intelligence", "willpower", "max_health", "max_mana", "mana_regen", "spell_power", "cast_speed"]})
	add("door", "Stat sets", "Wooden door", {"stats": ["max_health", "physical_resist", "fire_resist"]})
	var moves := {}
	for i in SKILLS.size():
		var key: String = SKILLS[i]
		var motion := {"clip": S.CLIPS[i]}
		if i < 4:
			for j in 6: motion[S.PHASES[j]] = TIMES[i][j]
		var clip: String = S.CLIPS[i]
		var main: int = S.Motions.DEFAULTS.get(clip, 0)
		var styles: Array = S.Motions.STYLES[clip]
		add(key + "_motion", "Animations", styles[main], motion)
		for index in styles.size():
			if index == main: continue
			var variant := motion.duplicate()
			variant.style = index
			var times := style_times(clip, index)
			for j in times.size(): variant[S.PHASES[j]] = times[j]
			add("greataxe_%s_%d" % [key, index], "Animations", styles[index], variant)
		var values := {"animation": key + "_motion", "damage_scale": [60, 100, 70, 120, 25, 15, 0, 0][i], "cost": [10, 24, 16, 28, 12, 10, 0, 0][i], "push_scale": 150 if i in [4, 5] else 100, "stagger_scale": 50 if i == 0 else 100}
		if i == 1: values.follow_ups = ["underhand"]
		if i == 2: values.follow_ups = ["overhead"]
		if i == 6: values.effects = ["parry_stun"]
		add(key, "Skills", ["Light attack", "Heavy attack", "Underhand", "Overhead", "Shaft bash", "Front kick", "Parry", "Dodge"][i], values)
		moves[key] = {"skill": key}
	add("axe_set", "Movesets", "Great axe", {}, "", moves)
	for special in ["Execution", "Horizontal cleave", "Flaming strike", "Crushing strike", "Hook and pull", "Whirlwind", "Frost nova", "False commitment"]:
		var id: String = special.to_lower().replace(" ", "_")
		var values := {"damage_scale": 150, "cost": 25}
		if id == "flaming_strike": values.merge({"damage_scale": 120, "cost": 30, "effects": ["dot_burn"], "mana_cost": 15}, true)
		if id == "crushing_strike": values.merge({"damage_scale": 130, "cost": 35, "effects": ["stagger_hit"]}, true)
		if id == "frost_nova": values.effects = ["fx_freeze"]
		add(id, "Skills", special, values, "heavy")
	add("mastery", "Skill pools", "Great axe mastery", {"skills": ["execution", "hook_and_pull", "whirlwind", "false_commitment"]})
	add("standard_profile", "Proficiency", "Standard weapons", {"pool": "mastery"})
	add("heavy_profile", "Proficiency", "Heavy weapons", {"pool": "mastery"})
	for key in ["standard_profile", "heavy_profile"]:
		rows[key].levels = preload("res://game_data/proficiency.gd").START.duplicate(true)
	rows.heavy_profile.levels[3].always = ["crushing_strike"]
	rows.heavy_profile.levels[4].always = ["crushing_strike"]
	add("axe_ai", "Behaviour", "Great axe fighter")
	add("cautious", "Personalities", "Cautious", {"aggression": 40, "parry": 80})
	add("reckless", "Personalities", "Reckless", {"aggression": 85, "parry": 25})
	add("counter", "Strategies", "Counterattack", {"parry": 85})
	add("veteran", "Perception", "Veteran", {"accuracy": 95, "reaction": 250})
	add("two_handed", "Weapon types", "Two-handed weapons", {"moveset": "axe_set", "tags": ["tag_melee", "tag_physical"]})
	add("great_axe", "Weapon types", "Great axes", {"profile": "standard_profile", "pool": "mastery", "behaviour": "axe_ai", "tags": ["tag_melee", "tag_physical", "tag_axe", "tag_slashing"]}, "two_handed")
	add("heavy_axe", "Weapon types", "Heavy great axes", {"mass": 9, "profile": "heavy_profile"}, "great_axe")
	add("iron_axe", "Weapons", "Iron great axe", {"base_damage": 80, "mass": 8}, "great_axe")
	add("steel_axe", "Weapons", "Steel great axe", {}, "great_axe")
	add("executioner", "Weapons", "Executioner’s great axe", {"base_damage": 120, "mass": 10, "reach": 125, "effects": ["kill_energy"]}, "heavy_axe",
		{"heavy": {"patch": {"damage_scale": ["Override", 180], "cost": ["Override", 30], "effects": ["Add", ["dot_bleed"]]}}, "bash": {"removed": true}, "execution": {"skill": "execution"}},
		"A hooked blade that trades the shaft bash for Execution. Its heavy attack can cause bleeding.")
	add("frost", "Weapons", "Frostbite", {}, "great_axe", {"frost_nova": {"skill": "frost_nova"}, "parry": {"patch": {"effects": ["Add", ["fx_freeze"]]}}})
	add("human", "Races", "Human")
	add("orc", "Races", "Orc", {"modifiers": ["boost_strength"]})
	add("knight", "Classes", "Knight", {"behaviour": "axe_ai"})
	add("berserker", "Classes", "Berserker", {"modifiers": ["fury"]})
	add("paladin", "Subclasses", "Paladin", {"modifiers": ["boost_max_health"]})
	add("trained", "Traits", "Axe training", {"modifiers": ["axe_training"]})
	add("strong", "Traits", "Strong", {"modifiers": ["boost_strength"]})
	add("riposte", "Perks", "Riposte", {"effects": ["parry_energy"]})
	S.Armour.seed(rows)
	add("mail", "Armour", "Iron mail", {"modifiers": ["boost_armour"], "armour_type": "construction_chainmail",
		"slot": "Chest", "material": "material_iron", "weight": 12, "base_protection": 100})
	add("ring", "Accessories", "Ring of Endurance", {"effects": ["parry_energy"]})
	add("potion", "Consumables", "Health potion", {"effects": ["restore_health"]})
	add("haste_potion", "Consumables", "Potion of haste", {"effects": ["fx_haste"]})
	add("stamina_potion", "Consumables", "Stamina potion", {"effects": ["restore_stamina"]})
	add("hero", "Characters", "Practice warrior", {"consumable": "potion", "race": "human", "class_id": "knight", "weapon": "executioner", "accessories": ["ring"]})
	add("erik", "Characters", "Erik", {"race": "human", "class_id": "knight", "personality": "cautious", "weapon": "steel_axe", "skills": ["false_commitment"]})
	rows.erik["scores"] = {"great_axe": 90}
	add("gruk", "Characters", "Gruk", {"race": "orc", "class_id": "berserker", "weapon": "iron_axe", "traits": ["strong", "trained"], "personality": "reckless", "skills": ["whirlwind"]})
	return rows


# Stock durations of the existing controllers, independent of the lab scene.
static func style_times(clip: String, style: int) -> Array:
	match clip:
		"Light":
			if style == 0: return [75, 155, 110, 150, 100, 310]
			if style == 1: return [75, 205, 110, 150, 100, 310]
			return TIMES[0]
		"Heavy": return [180, 400, 195, 215, 210, 620] if style == 0 else TIMES[1]
		"Underhand": return [160, 195, 180, 185, 225, 790] if style == 0 else TIMES[2]
		"Overhead": return TIMES[3]
	return []
