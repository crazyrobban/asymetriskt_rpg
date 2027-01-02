extends RefCounted
## The library groups recurring residents by their actual shift job and keeps
## named NPCs separate. Read exported defaults without spawning world actors.
const Patron := preload("res://levels/world/tavern/patron.gd")
const ENEMIES := {
	"raider": preload("res://enemies/raider.tscn"),
	"imp": preload("res://enemies/demon_imp.tscn")
}
const JOBS := {
	"guard": "Town guard", "patrol": "Patrolling guard", "smith": "Blacksmith",
	"herbalist": "Herbalist", "wounded": "Wounded resident", "sexton": "Sexton",
	"bearer": "Pallbearer", "cook": "Cook", "sawyer": "Sawyer", "cobbler": "Cobbler",
	"sweep": "Street sweeper", "basket": "Basket carrier", "porter": "Wood porter",
	"water": "Water carrier", "draw": "Well worker", "mend": "Mender",
	"reap": "Reaper", "rake": "Field worker", "sheaf": "Sheaf carrier", "flax": "Flax worker",
	"walk": "Pedestrian", "limp": "Limping resident", "talk": "Chatting neighbour",
	"supper": "Diner", "warm": "Fireside resident"
}
const TYPES := ["Humanoid", "Demon", "Wildlife", "Undead", "Creature", "Construct"]
const DISPOSITIONS := ["Neutral", "Friendly", "Hostile"]
const GENERAL := ["title", "combat", "kind", "faction", "attitude"]
const STATS := ["max_health", "damage", "attack_distance", "reach", "windup", "recovery", "xp_reward"]
const SENSES := ["chase_speed", "sight_range", "sneak_multiplier"]
const FIELDS := {
	"max_health": ["Health", 1, 2000, 1, "pts", "How much damage this character can take. Increase it to make the fight last longer."],
	"damage": ["Damage", 0, 500, 1, "pts", "How hard a normal hit lands. Higher values leave the player less room for mistakes."],
	"attack_distance": ["Start attack at", 0.1, 10, 0.01, "m", "How close the enemy gets before starting a swing. If this exceeds reach, the player may be too far away to hit."],
	"reach": ["Hit reach", 0.1, 10, 0.01, "m", "How far a strike can connect. A longer reach makes backing away less effective."],
	"windup": ["Windup", 0.05, 6, 0.001, "s", "Time between starting a swing and trying to hit. Raise this to give the player more time to react."],
	"recovery": ["Recovery", 0.05, 8, 0.01, "s", "How long the attacker waits after swinging. Increase it to give the player more time to counter."],
	"xp_reward": ["Experience", 0, 5000, 1, "XP", "How much experience defeating this enemy awards. This does not change the fight itself."],
	"chase_speed": ["Chase speed", 0, 15, 0.1, "m/s", "How fast the enemy runs after the player. Increase it to make escaping harder."],
	"sight_range": ["Detection range", 0, 100, 0.1, "m", "How close the player must come to be noticed. Increase it to let this enemy notice players from farther away."],
	"sneak_multiplier": ["Sneak factor", 0, 1, 0.01, "×", "The share of detection range used while sneaking. At 0.5×, a 10 metre range becomes 5 metres."]
}
static var records := {}


static func _add(id: String, title: String, role: String, source: String, unique := false) -> void:
	var enemy := ENEMIES.has(id)
	records[id] = {"role": role, "source": source, "unique": unique, "stock": {
		"title": title, "combat": enemy, "kind": "Demon" if id == "imp" else ("Wildlife" if id == "crow" else "Humanoid"),
		"faction": "Unassigned", "attitude": "Hostile" if enemy else "Neutral"}}


static func _exported(state: SceneState, index: int, field: String):
	var script: Script
	for j in state.get_node_property_count(index):
		var property := state.get_node_property_name(index, j)
		if property == field:
			return state.get_node_property_value(index, j)
		if property == "script":
			script = state.get_node_property_value(index, j)
	return script.get_property_default_value(field)


static func catalog() -> Dictionary:
	if not records.is_empty():
		return records
	for id in ENEMIES:
		var scene: PackedScene = ENEMIES[id]
		var state := scene.get_state()
		# A derived scene can inherit Detection without listing it in its own state.
		var sensors := state
		var sensor := -1
		while sensors:
			for i in sensors.get_node_count():
				if sensors.get_node_name(i) == &"Detection":
					sensor = i
					break
			if sensor >= 0: break
			var base := sensors.get_node_instance(0)
			sensors = base.get_state() if base else null
		_add(id, _exported(state, 0, "display_name"), "Melee enemy", scene.resource_path)
		for field in STATS + SENSES:
			if field in ["sight_range", "sneak_multiplier"]:
				records[id].stock[field] = _exported(sensors, sensor, field)
			else:
				records[id].stock[field] = _exported(state, 0, field)
	_add("astrid", "Astrid", "Tavern keeper", "Amber Hart", true)
	for seat in Patron.REGULARS:
		var title: String = Patron.REGULARS[seat][0]
		_add("patron_" + title.to_lower(), title, "Tavern regular", "Amber Hart", true)
	_add("mourner", "Maren", "Mourner", "North Road churchyard", true)
	for job in JOBS:
		_add(job, JOBS[job], "Resident", "North Road   /   " + job)
	_add("crow", "Crow", "Ambient wildlife", "North Road")
	return records


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for id in data:
		if not catalog().has(id) or not data[id] is Dictionary:
			return false
		for field in data[id]:
			var v = data[id][field]
			if not records[id].stock.has(field):
				return false
			if field in FIELDS:
				var spec: Array = FIELDS[field]
				if not (v is float or v is int) or not is_finite(v) or v < spec[1] or v > spec[2]:
					return false
			elif field == "combat":
				if not v is bool: return false
			elif not v is String or v.strip_edges().is_empty() or v.length() > 36:
				return false
			elif (field == "kind" and v not in TYPES) or (field == "attitude" and v not in DISPOSITIONS):
				return false
	return true


static func value(edits: Dictionary, id: String, field: String):
	return edits.get(id, {}).get(field, records[id].stock[field])


static func set_field(edits: Dictionary, id: String, field: String, v: Variant) -> void:
	var stock = records[id].stock[field]
	if v == stock:
		if edits.has(id):
			edits[id].erase(field)
			if edits[id].is_empty():
				edits.erase(id)
	else:
		if not edits.has(id):
			edits[id] = {}
		edits[id][field] = v
