extends RefCounted
## The editor can filter this inventory by category, property group or entry.
## All actions operate on the draft. The caller owns Save, Cancel and undo.
const Layout := preload("res://tools/game_lab/editor_layout.gd")
const Entries := preload("res://game_data/inheritance.gd")
const DEFAULT_RESET := ["property", "parameter", "disabled", "disabled_skill", "animation", "move_override"]
const IDENTITY := ["armour_type", "material", "slot"]


# A review baseline is supplied by the caller. Include excluded grants so
# a new entry is detectable in selected mode even when output is unchanged.
static func source_state(book, id: String, key: String) -> Dictionary:
	var state := {}
	for grant in Entries.resolve(book, id, key, true).active:
		var source: String = book.rows[grant.source].uuid
		var target: String = book.record(grant.id).uuid
		state.get_or_add(source, {})[target] = grant.params.duplicate()
	return state


static func source_changes(before: Dictionary, after: Dictionary) -> Array:
	var result := []
	for source in before.merged(after):
		var old: Dictionary = before.get(source, {})
		var current: Dictionary = after.get(source, {})
		for target in old.merged(current):
			if old.get(target) == current.get(target): continue
			var action := "modified"
			if not old.has(target): action = "added"
			elif not current.has(target): action = "removed"
			result.append({"source": source, "target": target, "action": action})
	return result


static func overview(book, id: String) -> Array:
	var row: Dictionary = book.rows[id]
	var changes := []
	var groups := Layout.groups(row.kind, book.properties(row.kind))
	for group in groups:
		for key in groups[group]:
			if key in IDENTITY: continue
			if row.fields.has(key):
				var category := "replacement" if row.fields[key] is Array else "property"
				changes.append({"category": category, "key": key, "group": group,
					"base": book.inherited(id, key), "value": row.fields[key]})
			var edit := Entries.rule(row, key)
			if not edit: continue
			if edit.get("selected", false):
				changes.append({"category": "mode", "group": group, "key": key, "source": "", "selected": true})
			for source in edit.get("filters", {}):
				var filter: Dictionary = edit.filters[source]
				if filter.selected != edit.get("selected", false):
					changes.append({"category": "mode", "group": group, "key": key, "source": source, "selected": filter.selected})
			var state := Entries.resolve(book, id, key)
			for grant in state.disabled:
				changes.append({"category": "disabled", "group": group, "key": key,
					"source": grant.source, "target": grant.id, "selected": edit.get("filters", {}).get(
						book.rows[grant.source].uuid, {}).get("selected", edit.get("selected", false))})
			for target in edit.get("add", []):
				changes.append({"category": "addition", "group": group, "key": key, "target": target})
			for target in edit.get("patches", {}):
				for source in edit.patches[target]:
					var patch: Dictionary = edit.patches[target][source]
					var base: Dictionary = book.values(target)
					for grant in Entries.resolve(book, id, key, true).active:
						if grant.id == target and book.rows[grant.source].uuid == source:
							base.merge(grant.params, true)
					for field in patch:
						changes.append({"category": "parameter", "group": group, "key": key, "source": source,
							"target": target, "field": field, "base": base.get(field), "value": patch[field]})
	for slot in row.moves:
		var move: Dictionary = row.moves[slot]
		if move.has("skill"):
			changes.append({"category": "skill", "group": "Skills", "slot": slot, "value": move.skill})
		if move.get("removed", false):
			changes.append({"category": "disabled_skill", "group": "Skills", "slot": slot})
		if move.has("motion"):
			changes.append({"category": "animation", "group": "Animations", "slot": slot, "value": move.motion})
	for slot in row.get("action_settings",{}):
		var move: Dictionary = row.action_settings[slot]
		for field in move.get("patch", {}):
			changes.append({"category": "move_override", "group": "Skills", "slot": slot,
				"field": field, "value": move.patch[field]})
		if move.has("tuning"):
			changes.append({"category": "tuning", "group": "Animations", "slot": slot, "value": move.tuning})
	for section in ["levels", "scores", "weights", "tuning"]:
		if row.has(section):
			changes.append({"category": "table", "group": "Animations" if section == "tuning" else "Proficiency",
				"key": section, "value": row[section]})
	return changes.duplicate(true)


static func reset(book, id: String, categories := DEFAULT_RESET, group := "") -> void:
	for change in overview(book, id):
		if group and group != change.group: continue
		# Resetting disabled grants should not silently opt into every unselected entry.
		if change.category == "disabled" and change.selected: continue
		if change.category in categories: reset_one(book, id, change)


static func reset_one(book, id: String, change: Dictionary) -> void:
	var row: Dictionary = book.rows[id]
	if change.has("slot"):
		var table: Dictionary = row.get("action_settings",{}) if change.category in ["move_override","tuning"] else row.moves
		var move: Dictionary = table.get(change.slot, {})
		match change.category:
			"skill":
				row.moves.erase(change.slot)
				return
			"disabled_skill": move.erase("removed")
			"animation":
				move.erase("motion")
				move.erase("variations")
				move.erase("for_skill")
			"move_override":
				if not move.has("patch"): return
				move.patch.erase(change.field)
				if not move.patch: move.erase("patch")
			"tuning": move.erase("tuning")
		if not move or move.keys()==["for_skill"]: table.erase(change.slot)
		if not row.get("action_settings",{}): row.erase("action_settings")
		return
	var key: String = change.key
	var edit := Entries.rule(row, key)
	match change.category:
		"property", "replacement":
			book.reset_field(id, key)
			return
		"table":
			if key == "levels" and row.kind == "Proficiency": row.levels = book.Rewards.START.duplicate(true)
			else: row.erase(key)
			return
		"addition":
			edit.get("add", []).erase(change.target)
			Entries._clear_patch(edit, change.target, Entries.LOCAL)
		"mode":
			if change.source: edit.get("filters", {}).erase(change.source)
			else:
				edit.erase("selected")
				edit.erase("filters")
		"disabled":
			Entries.enable(book, id, key, change.source, change.target, true)
			return
		"parameter":
			var patch: Dictionary = edit.get("patches", {}).get(change.target, {}).get(change.source, {})
			patch.erase(change.field)
			if not patch: Entries._clear_patch(edit, change.target, change.source)
	Entries._store(row, key, edit)
	book.Local.prune(book, row)
