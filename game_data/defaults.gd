extends RefCounted
## Minimal recovery library and stable picker order for axe playtesting.
## Project discovery reads only the definitions present on disk.
const S := preload("res://game_data/schema.gd")
const STATS := {
	"Attributes": "strength endurance",
	"Pools": "health max_health stamina max_stamina stamina_regen",
	"Offence": "attack_speed critical_chance bonus_damage",
	"Defence": "armour poise",
	"Resistance": "magic_resist fire_resist frost_resist lightning_resist poison_resist bleed_resist",
	"Equipment": "weight carry_capacity",
	"Adventure": "movement_speed noise",
}
const INITIAL := {"max_health": 150, "max_stamina": 100, "stamina_regen": 20, "health": 100, "stamina": 100, "movement_speed": 100, "attack_speed": 100, "bonus_damage": 0, "critical_chance": 5}
const SKILLS := ["light", "heavy", "underhand", "overhead", "bash", "kick", "parry", "dodge"]
const TIMES := [[75, 245, 95, 125, 100, 310], [180, 460, 175, 175, 210, 620], [175, 240, 155, 150, 225, 790], [130, 210, 170, 190, 245, 805]]
var rows := {}


func add(id: String, kind: String, title: String, fields := {}, parent := "", moves := {}, note := "") -> void:
	assert(not rows.has(id))
	rows[id] = {"title": title, "kind": kind, "parent": parent, "fields": fields, "moves": moves, "note": note}


func build() -> Dictionary:
	for category in STATS:
		for key in STATS[category].split(" "):
			var percent: bool = key.ends_with("_resist") or key.ends_with("_chance") or key in ["health", "stamina", "attack_speed", "movement_speed", "bonus_damage"]
			var capped: bool = key.ends_with("_resist") or key.ends_with("_chance") or key in ["health", "stamina"]
			var values := {"category": category, "unit": "kg" if key == "weight" else ("%" if percent else "pts"),
				"base": INITIAL.get(key, 10 if category == "Attributes" else 0), "maximum": 100 if capped else 10000}
			if key == "carry_capacity": values.merge({"derived_from": "strength", "multiplier": 3, "base": 20}, true)
			add(key, "Stats", key.capitalize(), values)
	for k in "melee physical axe slashing".split(" "):
		add("tag_" + k, "Tags", k.capitalize())
	for event in S.EVENTS: add("dodge_event" if event == "On dodge" else "parry_event" if event == "On parry" else event.trim_prefix("On ").to_lower().replace(" ", "_"), "Triggers", event, {"event": event})
	add("wounded", "Conditions", "Health below 30%")
	add("tired", "Conditions", "Stamina below 20%", {"stat": "stamina", "threshold": 20})
	add("boost_strength", "Modifiers", "Strength +5", {"stat": "strength"})
	add("fury", "Modifiers", "Berserker speed", {"stat": "attack_speed", "amount": 15, "operation": "Percent", "condition": "wounded", "scope": "tag_melee"})
	add("axe_training", "Modifiers", "Axe damage +10%", {"stat": "bonus_damage", "amount": 10, "scope": "tag_axe"})
	add("stagger_hit", "Effects", "Stagger", {"stat": "poise", "amount": 300, "duration": 0.3})
	add("parry_stun", "Effects", "Parry stagger", {"stat": "poise", "amount": 500, "trigger": "parry_event", "duration": 0.5})
	add("parry_energy", "Effects", "Recover after parry", {"target": "Self", "trigger": "parry_event", "stat": "stamina", "operation": "Add", "amount": 10})
	add("kill_energy", "Effects", "Second wind", {"target": "Self", "trigger": "kill", "stat": "stamina", "operation": "Add", "amount": 10})
	for key in ["bleed", "burn"]:
		add("dot_" + key, "Effects", key.capitalize(), {"duration": 6, "interval": 1, "amount": 3, "chance": 20 if key == "bleed" else 100})
	for stat in ["health", "stamina"]:
		add("restore_" + stat, "Effects", "Restore " + stat,
			{"stat": stat, "target": "Self", "operation": "Add", "amount": 15, "trigger": "use"})
		add("pool_" + stat, "Resource pools", stat.capitalize(), {"maximum": "max_" + stat, "regeneration": INITIAL.get(stat + "_regen", 0)})
	for spec in [["Haste", "attack_speed", 25], ["Freeze", "movement_speed", -100]]:
		var good: bool = spec[2] > 0
		add("fx_" + spec[0].to_lower(), "Effects", spec[0], {"stat": spec[1], "operation": "Add", "amount": spec[2], "duration": 4, "target": "Self" if good else "Enemy", "trigger": "use" if good else "hit"})
	add("rules", "Combat rules", "Axe combat")
	add("warrior", "Stat sets", "Warrior", {"stats": ["strength", "endurance", "carry_capacity", "max_health", "max_stamina", "stamina_regen", "attack_speed", "bonus_damage", "armour", "critical_chance", "movement_speed"]})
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
		if key == "bash": values.fits_thrust = true
		if i == 6: values.effects = ["parry_stun"]
		add(key, "Skills", ["Light attack", "Heavy attack", "Underhand", "Overhead", "Shaft bash", "Front kick", "Parry", "Dodge"][i], values)
		moves[S.Gear.default_slot(key)] = {"skill": key}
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
	add("two_handed", "Weapon types", "Two-handed weapons", {"moveset": "axe_set", "tags": ["tag_melee", "tag_physical"]})
	add("great_axe", "Weapon types", "Great axes", {"profile": "standard_profile", "pool": "mastery", "behaviour": "axe_ai", "tags": ["tag_melee", "tag_physical", "tag_axe", "tag_slashing"]}, "two_handed")
	add("heavy_axe", "Weapon types", "Heavy great axes", {"mass": 9, "profile": "heavy_profile"}, "great_axe")
	add("iron_axe", "Weapons", "Iron great axe", {"base_damage": 80, "mass": 8}, "great_axe")
	add("steel_axe", "Weapons", "Steel great axe", {}, "great_axe")
	add("executioner", "Weapons", "Executioner’s great axe", {"base_damage": 120, "mass": 10, "reach": 125, "effects": ["kill_energy"]}, "heavy_axe",
		{"heavy": {"patch": {"damage_scale": ["Override", 180], "cost": ["Override", 30], "effects": ["Add", ["dot_bleed"]]}}, "thrust": {"removed": true}, "execution": {"skill": "execution"}},
		"A hooked blade that trades the shaft bash for Execution. Its heavy attack can cause bleeding.")
	add("frost", "Weapons", "Frostbite", {}, "great_axe", {"frost_nova": {"skill": "frost_nova"}, "parry": {"patch": {"effects": ["Add", ["fx_freeze"]]}}})
	add("human", "Races", "Human")
	add("orc", "Races", "Orc", {"modifiers": ["boost_strength"]})
	add("knight", "Classes", "Knight", {"behaviour": "axe_ai"})
	add("berserker", "Classes", "Berserker", {"modifiers": ["fury"]})
	add("trained", "Traits", "Axe training", {"modifiers": ["axe_training"]})
	add("strong", "Traits", "Strong", {"modifiers": ["boost_strength"]})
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
