extends RefCounted
## Only assignments travel with a moveset. Slot policy belongs to equipment.
const Gear := preload("res://game_data/weapon_properties.gd")


static func sources(book, id: String) -> Array:
	var row: Dictionary = book.rows[id]
	if row.kind == "Movesets": return [id]
	# An explicit source (including an empty source) replaces type assignments.
	var chain: Array = [id] if row.fields.has("moveset") else book.lineage(id)
	var source: String = book.values(id).get("moveset","")
	if source and book.rows.has(source): chain.push_front(source)
	return chain


static func snapshot(book, id: String) -> Dictionary:
	var result := {}
	var slots: Dictionary = book.slots(id,true)
	for key in slots:
		var entry: Dictionary = slots[key]
		if entry.get("suppressed",false): continue
		var copy := {"skill":entry.skill}
		if entry.from.has("animation"):
			copy.motion = entry.fields.animation
			copy.for_skill = entry.skill
			if entry.fields.variations: copy.variations = entry.fields.variations.duplicate()
		result[key] = copy
	return result


static func detach(book, id: String) -> void:
	var row: Dictionary = book.rows[id]
	if row.kind not in ["Weapons","Weapon types"]: return
	var assignments := snapshot(book,id)
	book.checkpoint()
	row.fields.moveset = ""
	row.moves = assignments


static func follow(book, id: String, source: String, keep_changes := true) -> bool:
	var row: Dictionary = book.rows[id]
	if row.kind not in ["Weapons","Weapon types"]: return false
	if source and book.rows.get(source,{}).get("kind")!="Movesets": return false
	if not source and row.kind!="Weapons": return false
	var candidate := row.duplicate(true)
	book.rows[id] = candidate
	if source: candidate.fields.moveset = source
	else: candidate.fields.erase("moveset")
	if not keep_changes: candidate.moves.clear()
	else:
		var original: Dictionary = candidate.moves
		candidate.moves = {}
		var inherited := snapshot(book,id)
		candidate.moves = original
		for slot in original.keys():
			if inherited.get(slot)==original[slot]: original.erase(slot)
	var problems := issues(book,id)
	book.rows[id] = row
	if problems:
		book.error = problems.front()
		return false
	book.checkpoint()
	row.fields = candidate.fields
	row.moves = candidate.moves
	return true


static func save_as(book, id: String, title: String) -> String:
	if issues(book,id): return ""
	var moves := snapshot(book,id)
	if not moves: return ""
	var key: String = book.create("Movesets",title)
	if key: book.rows[key].moves = moves
	return key


static func issues(book,id: String) -> Array:
	var found := {}
	var problems := []
	var active: Dictionary = book.slots(id)
	for slot in active:
		var entry: Dictionary = active[slot]
		var skill: String = entry.skill
		if found.has(skill):
			problems.append(book.title(skill)+" is assigned to both "+found[skill]+" and "+slot+".")
		found[skill] = slot
		if book.rows[id].kind!="Movesets":
			var reason: String = book.Weapons.skill_issue(book,id,slot,skill)
			if reason: problems.append(Gear.SLOTS.get(slot,slot.capitalize())+" · "+book.title(skill)+" · "+reason)
		for variant in entry.fields.get("variations",[]):
			if variant==entry.fields.animation or not book.accepts_motion(skill,book.values(variant).get("clip","Unassigned")):
				problems.append(book.title(skill)+" has an incompatible animation variation.")
	return problems


# Read old per-action adjustments into the separate Actions layer in memory.
# Leave source files untouched and never guess a replacement for a missing type.
static func upgrade(rows: Dictionary) -> void:
	for key in rows.keys():
		var r = rows[key]
		if not r is Dictionary or not r.get("kind") in ["Weapons","Weapon types","Movesets"]: continue
		if not r.get("moves") is Dictionary or not r.get("fields") is Dictionary: continue
		for slot in Gear.SLOTS:
			if r.fields.get("slot_"+slot)=="Locked" and r.fields.get("unlock_"+slot,""):
				r.fields["slot_"+slot] = "Enabled"
		for slot in r.moves.keys():
			var move = r.moves[slot]
			if not move is Dictionary: continue
			for field in ["patch","tuning"]:
				if not move.has(field): continue
				if not r.get("action_settings",{}) is Dictionary: continue
				var settings = r.get_or_add("action_settings",{}).get_or_add(slot,{})
				if not settings is Dictionary or settings.has(field): continue
				settings[field] = move[field]
				move.erase(field)
			if not move: r.moves.erase(slot)
