extends "res://game_data/project_library.gd"
## Editor-only approvals. Compare resolved values, never timestamps or origins.
const Book := preload("res://game_data/library.gd")
const S := Book.S
const RANGE_FIELDS := ["effective_range", "projectile_speed", "capacity_per_load", "reload_time"]
const MAGIC_FIELDS := ["spell_power", "mana_per_cast"]
var cache := {}
var initial := []
var problem := ""


func _scan(root: String) -> Dictionary:
	if not DirAccess.dir_exists_absolute(root): return {}
	return super._scan(root)


func attach(store: Book.Store, drafts: Dictionary) -> void:
	cache.clear()
	if not store is Book.Project: return
	var path := store._path + "_reviews"
	if path == _path: return
	read(path, true)
	problem = error
	if problem: return
	for record in _records.values():
		if record.kind != "Reviews" or not record.get("approved") is Dictionary:
			problem = "Invalid review record for " + record.uuid
			return
	# The retained library has deterministic v5 IDs. Newly created items
	# get v4 IDs, and NPC override records are created separately.
	initial = drafts.keys().filter(func(uuid):
		return drafts[uuid].kind != "NPC settings" and uuid[14] == "5" and not _records.has(uuid))


static func _add(fields: Dictionary, key: String, value: Variant, group: String, source := "Local", suggested := false) -> void:
	fields[key] = {"value": value, "group": group, "source": source, "suggested": suggested}


static func _active(key: String, data: Dictionary) -> bool:
	if key == "assignment" and data[key] == "Automatic": return false
	if key == "stack_group" and data.assignment != "Manual": return false
	if key == "stack_priority" and data[key] == 0: return false
	if key == "selection" and not data.get(key): return false
	if key == "timing" and data.get(key) == "Automatic": return false
	if key == "logic": return not data.get("logic",{}).is_empty()
	if data.get("logic",{}) and key in ["stat","compare","threshold","mode","children","negate"]: return false
	if key == "targeting" and not data.get(key): return false
	if key == "material" and data.has("two_handed") and not data.material: return false
	if data.has("applies_to") and ((key == "category" and data.category == "Custom") or (key == "applies_to" and not data.applies_to)): return false
	if key in S.GROUP_FLAGS: return false
	if data.has("mode") and data.has("children"):
		if key == "children": return data.mode != "Compare"
		if key in ["stat", "compare", "threshold"]: return data.mode == "Compare"
	if key in RANGE_FIELDS: return data.get("ranged", false)
	if key in MAGIC_FIELDS: return data.get("spellcasting", false)
	return true


static func _group(key: String, spec: S.Property) -> String:
	if spec.target_kind: return "Links"
	if key in RANGE_FIELDS: return "Ranged"
	if key in MAGIC_FIELDS: return "Magic"
	if key in S.PHASES: return "Timing"
	if key in S.WEAPON: return "Weapon"
	return "Properties"


static func _link_value(book: Book, value: Variant) -> Variant:
	if value is Array:
		return value.map(func(k): return _link_value(book, k))
	return book.record(value).get("uuid", value) if value else ""


# Keep overrides in the calculation. A change masked by an override should
# neither appear in an impact report nor invalidate an existing approval.
static func _resolved(book: Book, kind: String, data: Dictionary) -> Dictionary:
	if kind == "Formulas": return Book.Formulas.signature(book, data)
	var result := data.duplicate()
	if data.get("logic",{}): result.logic = Book.Conditions.expanded(book,data.logic)
	var specs := book.properties(kind)
	for k in result.keys():
		if not _active(k, data):
			result.erase(k)
			continue
		if not specs.has(k) or not specs[k].target_kind: continue
		var nested = result[k]
		result[k] = _link_value(book, nested)
		if nested and specs[k].target_kind in Book.Local.KINDS:
			var links: Array = nested if nested is Array else [nested]
			var resolved := []
			for link in links:
				resolved.append(_resolved(book, specs[k].target_kind, book.values(link)))
			result[k + " / resolved"] = resolved
	return result


static func describe(book: Book, row: Dictionary) -> Dictionary:
	var fields := {}
	var missing := []
	var id: String = row.internal_name
	var kind: String = row.kind
	var report := {"fields": fields, "missing": missing}
	if kind == "NPC settings":
		_add(fields, "settings", row.settings, "NPC settings")
		return report
	_add(fields, "title", row.title, "Identity")
	_add(fields, "parent", row.parent, "Identity")
	if kind == "Weapons": _add(fields, "game_axe", row.get("game_axe", false), "Identity")
	missing.append_array(Book.Owners.problems(book, id))
	missing.append_array(Book.Targets.problems(book, id))
	missing.append_array(Book.Tags.problems(book, id))
	missing.append_array(Book.Work.blockers(book, id))
	if kind == "Formulas":
		var formula: Dictionary = book.values(id)
		var program := Book.Formulas.compile_formula(book, formula, [id])
		var bad: String = Book.Formulas.Math.evaluate(program, formula.sample).error
		if bad: missing.append(bad)
	if kind == "Stats":
		if row.has("stat_config"): _add(fields, "stat_config", row.stat_config, "Owner rules")
	else:
		for stat in Book.Owners.state(book, id):
			var item := Book.Owners.inspect(book, id, stat)
			if not item.active: continue
			var stat_data := book.values(stat)
			var key := "stat / " + str(book.rows[stat].uuid)
			var rules := Book.Owners.policy(book, stat)
			rules.erase("modes")
			rules.merge({"mode": item.mode, "required": item.required, "unit": stat_data.unit,
				"minimum": stat_data.minimum, "maximum": stat_data.maximum, "modifiable": stat_data.modifiable})
			var value := {"base": item.base, "effective": item.effective, "rules": rules}
			_add(fields, key, value, "Owned stats", book.title(item.origin))
			fields[key].caption = book.title(stat)
	if row.has("stat_entries"): _add(fields, "stat_entries", row.stat_entries, "Configuration")
	var issue := Book.Entries.problem(book, id)
	if issue: missing.append(issue)
	var data := book.values(id)
	if kind == "Stacking groups":
		var issue_text := Book.Groups.issue(book,data)
		if issue_text: missing.append(issue_text)
	if kind == "Effects" and book.ids("Stacking groups"):
		var membership := Book.Groups.find_group(book,id,data)
		if membership.error: missing.append(membership.error)
		if membership.id: _add(fields, "Stacking group", book.rows[membership.id].uuid, "Links")
	if kind == "Selections":
		var selection_issue := Book.Selections.issue(book, data)
		if selection_issue: missing.append(selection_issue)
	var specs := book.properties(kind)
	var armour := S.Armour.resolve(book, id) if kind == "Armour" else {}
	for key in specs:
		if not _active(key, data): continue
		var spec: S.Property = specs[key]
		var value = data[key]
		if key == "logic": value = Book.Conditions.expanded(book,value)
		var owner := book.origin(id, key)
		var source := book.title(owner) if owner else ""
		var parent: String = book.rows[id].parent
		if not owner and parent and book.properties(book.rows[parent].kind).has(key):
			source = book.title(parent)
		if armour and armour.sources.has(key): source = armour.sources[key]
		var inherited := owner != id and not source.is_empty()
		var optional: bool = spec.target_kind != "" and not spec.requires_link
		var suggested := not source and not optional
		if spec.requires_link and not value: missing.append("Select " + key.capitalize())
		if spec.target_kind:
			if value and not spec.multiple and spec.target_kind in Book.Local.KINDS:
				_add(fields, key + " / resolved", _resolved(book, spec.target_kind, book.values(value)), "Calculated", "Calculated")
			if spec.multiple and value:
				var grants := Book.Entries.resolve(book, id, key)
				var resolved := []
				for grant in grants.active:
					var params := book.values(grant.id).merged(grant.params, true)
					resolved.append(_resolved(book, spec.target_kind, params))
				_add(fields, key + " / resolved", resolved, "Calculated", "Calculated")
			value = _link_value(book, value)
		var label := "Inherited · " + source if inherited else ("Default" if suggested else "Local")
		if optional and not value: label = "Optional"
		_add(fields, key, value, _group(key, spec), label, suggested)
		if spec.unit: fields[key].unit = " " + spec.unit
	if kind in ["Weapons", "Weapon types"]:
		if not S.Gear.has_mode(data, S.Gear.GRIPS): missing.append("Choose a grip")
		if not S.Gear.has_mode(data, S.Gear.METHODS): missing.append("Choose a combat method")
	if kind == "Animations" and data.clip == "Unassigned": missing.append("Assign an animation clip")
	if kind == "Skills" and book.values(data.animation).get("clip", "Unassigned") == "Unassigned":
		missing.append("Choose a compatible animation")
	if kind == "Armour":
		for factor in S.Armour.FACTORS:
			_add(fields, "protection / " + factor, S.Armour.protection(data, factor), "Calculated", "Calculated")
	if kind in S.TYPES:
		missing.append_array(Book.Assignments.issues(book,id))
		var slots := book.slots(id)
		if kind == "Weapons":
			if not book.type_of(id): missing.append("Choose a weapon type")
			if slots.is_empty(): missing.append("Choose a basic attack")
		for slot in slots:
			var move: Dictionary = slots[slot]
			var values := _resolved(book, "Skills", move.fields)
			values.skill = book.record(move.skill).uuid
			values.tuning = move.tuning
			_add(fields, "attack / " + slot, values, "Calculated", "Calculated")
	for key in ["scores", "levels", "weights", "tuning", "moves", "action_settings", "slot_order", "local_entries", "entries"]:
		if row.has(key): _add(fields, key, row[key], "Configuration")
	return report


func inspect(book: Book, row: Dictionary) -> Dictionary:
	var uuid: String = row.uuid
	if cache.has(uuid): return cache[uuid]
	var result := describe(book, row)
	var previous: Dictionary = _records.get(uuid, {}).get("approved", {})
	result.pending = []
	result.defaults = []
	for key in previous:
		if not result.fields.has(key):
			_add(result.fields, key, null, "Configuration", "Removed")
	for key in result.fields:
		var item: Dictionary = result.fields[key]
		item.before = previous.get(key)
		if item.source == "Optional" and not previous.has(key): continue
		if previous.has(key) and _equivalent(item.before, item.value): continue
		result.pending.append(key)
		if item.suggested: result.defaults.append(key)
	result.state = "Confirmed"
	if result.pending: result.state = "Needs review" if previous else "Draft"
	if result.missing: result.state = "Incomplete"
	cache[uuid] = result
	return result


# A request is only a preview. Persist just the values explicitly covered.
func request(selection: Dictionary) -> Array:
	var records := _records.duplicate(true)
	for uuid in selection:
		var record: Dictionary = records.get_or_add(uuid, {"uuid": uuid, "internal_name": uuid,
			"kind": "Reviews", "schema_version": Ids.Migrations.CURRENT, "approved": {}})
		for key in selection[uuid]:
			var value = selection[uuid][key]
			if value == null: record.approved.erase(key)
			else: record.approved[key] = value
	return [self, _path, {"definitions": records.values(), "bound": ""}]
