extends RefCounted
## Gameplay loads published resources only. No fallback to editor defaults or drafts.
const Library := preload("res://game_data/library.gd")
const Published := preload("res://game_data/published_library.gd")
static var loaded := false
static var book: Library
static var mapped := {}


static func load_once() -> void:
	if loaded: return
	_load_publication(Library.PROJECT)


static func _load_publication(snapshot: String) -> void:
	loaded = true
	var publication := Published.new()
	book = null
	if publication.open(snapshot):
		book = publication.library
	else:
		push_warning("Ignoring invalid published game data. " + publication.error)
	mapped.clear()
	if not book or not book.bound: return
	var base := Library.Owners.effective(book, book.bound)
	var moves := Library.Targets.moves(book, "", book.bound)
	# Gameplay uses three authored directions. Keep its original timing for
	# unbound directions, old attacks and every other item in the inventory.
	for i in 3:
		var slot: String = ["light", "heavy", "overhead"][i]
		if not moves.has(slot): continue
		var m: Dictionary = moves[slot].fields
		var ctx := Library.Targets.context(book,"",book.bound,moves[slot].skill,slot)
		ctx.skill_fields = book.slots(book.bound)[slot].fields
		var weapon: Dictionary = Library.Targets.evaluate(book,ctx,book.bound,"Weapons",base).fields
		var times: Array = []
		for phase in Library.S.PHASES:
			var rate: float = weapon.attack_speed * 0.01
			if times.size() < 2: rate *= weapon.handling * 0.01
			times.append(maxi(1, roundi(m[phase] / rate)))
		mapped[i] = {"times": times, "damage": roundi(weapon.base_damage * m.damage_scale * 0.01)}


static func timing(move: int) -> Array:
	load_once()
	return mapped.get(move, {}).get("times", [])


static func damage(move: int, fallback: int) -> int:
	load_once()
	return mapped.get(move, {}).get("damage", fallback)


static func apply_npc(body: CharacterBody3D, id: String) -> void:
	load_once()
	if not book or not book.npcs.has(id): return
	# Lab and preview scenes supply their own draft. Only bind world actors.
	if body.get_viewport() != body.get_tree().root: return
	var data: Dictionary = book.npcs[id]
	for key in ["max_health", "damage", "attack_distance", "reach", "windup", "recovery", "xp_reward", "chase_speed"]:
		if data.has(key) and (data[key] is int or data[key] is float): body.set(key, data[key])
	for key in ["sight_range", "sneak_multiplier"]:
		if data.has(key) and (data[key] is int or data[key] is float): body.get_node("Detection").set(key, data[key])
	if data.has("max_health"): body.set("health", body.get("max_health"))
