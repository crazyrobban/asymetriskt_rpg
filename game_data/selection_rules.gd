extends RefCounted
## Pure definition selection. Consumers supply candidate IDs. Never retain a
## target list, caller inputs or calculated values on a shared definition.
const P := preload("res://game_data/condition_values.gd")


## Group members and selectors store definition UUIDs. The member list lives
## only in its group, so edits take effect on the next evaluation.
static func groups_for(book, kind: String) -> Array:
	return book.ids("Groups").filter(func(k): return book.values(k).member_type==kind)


static func group_issue(book, kind: String, entry: Dictionary) -> String:
	if not entry.groups: return "Choose at least one group"
	for uuid in entry.groups:
		var id: String = book.Targets.name_for(book,uuid)
		if book.record(id).get("kind")!="Groups": return "Missing group"
		if book.values(id).member_type!=kind: return "Choose a group of "+kind.to_lower()
	return ""


static func set_member(book, group: String, id: String, include: bool) -> bool:
	var data: Dictionary = book.values(group)
	if not data.has("members") or book.record(id).get("kind")!=data.member_type or id.begins_with("@"): return false
	var members: Array = data.members.duplicate()
	var uuid: String = book.rows[id].uuid
	if (uuid in members)==include: return false
	if include: members.append(uuid)
	else: members.erase(uuid)
	book.checkpoint()
	book.rows[group].fields.members = members
	return true


static func matches(book, entry: Dictionary, id: String, slot: String, tags: Array) -> bool:
	if entry.has("groups"):
		if not entry.groups: return false
		var belongs := func(uuid):
			var group: String = book.Targets.name_for(book,uuid)
			return book.record(id).get("uuid") in book.values(group).get("members",[])
		return entry.groups.all(belongs) if entry.get("all",false) else entry.groups.any(belongs)
	if entry.has("slot"): return slot == entry.slot
	if entry.has("tags"):
		if not entry.tags: return false
		var hit := func(uuid): return tags.any(func(k): return book.record(k).get("uuid") == uuid)
		return entry.tags.all(hit) if entry.get("all", false) else entry.tags.any(hit)
	if book.record(id).get("uuid") == entry.id: return true
	if not entry.children or not book.rows.has(id): return false
	var chain: Array = book.lineage(id)
	if book.record(id).get("kind") == "Armour": chain.append_array(book.lineage(book.values(id).armour_type))
	return chain.any(func(k): return book.rows[k].uuid == entry.id)


static func membership(book, cfg: Dictionary, id: String, slot := "") -> Dictionary:
	var tags: Array = book.values(id).get("tags", [])
	for entry in cfg.exclude:
		if matches(book, entry, id, slot, tags): return {"state": "Excluded", "reason": book.Targets.label(book, entry)}
	if cfg.mode == "All": return {"state": "Applied", "reason": "All compatible targets"}
	for entry in cfg.include:
		if matches(book, entry, id, slot, tags): return {"state": "Applied", "reason": book.Targets.label(book, entry)}
	return {"state": "No match", "reason": "Outside selection"}


# A property uses its stable field name. A custom stat uses its definition UUID.
static func stat_links(book, data: Dictionary) -> Array:
	var result := []
	var keys := [data.get("filter_by", "")]
	if data.get("priorities") is Array:
		for rule in data.priorities:
			if rule is Dictionary: keys.append(rule.get("key", ""))
	for key in keys:
		if key is String and key.begins_with("@"):
			var id: String = book.Targets.name_for(book, key.substr(1))
			if id and id not in result: result.append(id)
	return result


static func title(book, key: String) -> String:
	if key.begins_with("@"):
		var id: String = book.Targets.name_for(book, key.substr(1))
		return "Stat · " + (book.title(id) if id else "Missing")
	return key.capitalize()


static func numeric(book, kind: String, key: String) -> bool:
	if key.begins_with("@"):
		var id: String = book.Targets.name_for(book, key.substr(1))
		return book.record(id).get("kind") == "Stats" and book.Owners.mode(book, id, kind) != "Incompatible"
	var spec = book.properties(kind).get(key)
	return spec != null and spec.numeric


static func issue(book, data: Dictionary) -> String:
	var cfg: Dictionary = data.get("targeting", {})
	if not cfg or cfg.has("delta") or not book.Targets.valid(book, cfg): return "Choose a selection type"
	if cfg.mode != "All" and not cfg.include: return "Choose members or explicitly select All"
	if cfg.sources or cfg.reach != "Automatic" or cfg.activation != "Automatic" or cfg.direction != "Automatic" or cfg.has("parked"):
		return "Set activation on the modifier"
	for entry in cfg.include + cfg.exclude:
		if entry.has("slot"): return "Select move slots on the modifier"
		if entry.has("groups"):
			var error := group_issue(book,cfg.kind,entry)
			if error: return error
		elif entry.has("tags"):
			if not entry.tags: return "Empty tag group"
			for uuid in entry.tags:
				if book.record(book.Targets.name_for(book, uuid)).get("kind") != "Tags": return "Missing selection tag"
		else:
			var id: String = book.Targets.name_for(book, entry.id)
			if not id or not book.Targets.compatible(cfg.kind, book.rows[id].kind): return "Missing or incompatible selection member"
	for entry in cfg.include:
		if (cfg.mode == "Tags" and not entry.has("tags")) or (cfg.mode == "Specific" and entry.has("tags")):
			return "Use Custom to mix definitions and tags"
	if data.condition and book.record(data.condition).get("kind") != "Conditions": return "Missing selection condition"
	if data.filter_by and not numeric(book, cfg.kind, data.filter_by): return "Missing or incompatible numeric filter"
	var used := {}
	for rule in data.priorities:
		if not rule is Dictionary or not rule.get("key") is String or not rule.get("descending") is bool:
			return "Invalid priority"
		if used.has(rule.key) or not numeric(book, cfg.kind, rule.key): return "Duplicate or incompatible priority"
		used[rule.key] = true
	return ""


static func validate(book, draft: bool) -> String:
	for id in book.rows:
		var row: Dictionary = book.rows[id]
		if row.kind=="Groups":
			var group: Dictionary = book.values(id)
			if row.parent: return "Groups cannot inherit members"
			var seen := {}
			for uuid in group.members:
				if not uuid is String or seen.has(uuid): return "Invalid or duplicate group member"
				var member: String = book.Targets.name_for(book,uuid)
				if book.record(member).get("kind")!=group.member_type: return "Check members of "+book.title(id)
				seen[uuid] = true
		var ids := [id] if row.kind == "Selections" else []
		for token in row.get("local_entries", {}):
			if row.local_entries[token].kind == "Selections": ids.append(token)
		for key in ids:
			var data: Dictionary = book.values(key)
			# Even unfinished drafts must be safe to inspect and edit.
			for rule in data.priorities:
				if not rule is Dictionary or not rule.get("key") is String or not rule.get("descending") is bool:
					return "Invalid selection priority on " + book.title(id)
			if data.targeting.get("kind") not in book.Targets.KINDS: return "Invalid candidate type"
			if not draft:
				var problem := issue(book, data)
				if problem: return book.title(id) + " / " + problem
	return ""


static func number(book, id: String, key: String) -> Variant:
	# Both Automatic and explicit Base use inherited, pre-modifier inputs.
	# Never call the modifier graph while deciding its own eligibility.
	if key.begins_with("@"):
		var stat: String = book.Targets.name_for(book, key.substr(1))
		var resolved: Dictionary = book.Owners.resolve(book, id, stat)
		if resolved.error or not resolved.active: return null
		return resolved.base
	return book.Owners.effective(book, id).get(key)


static func _inspect(book, data: Dictionary, id: String, ctx: Dictionary) -> Dictionary:
	if not book.rows.has(id): return {"state":"Unavailable", "reason":"Missing candidate"}
	if book.rows[id].kind != data.targeting.kind: return {"state":"No match", "reason":"Different type"}
	var result := membership(book, data.targeting, id)
	if result.state != "Applied": return result
	if data.condition:
		# Source means the candidate. Keep the owner and target independent.
		var inputs := ctx.merged({"source":id}, true)
		var test: Dictionary = book.Conditions.check_id(book, data.condition, inputs)
		result.condition = test
		if test.state != P.YES:
			result.state = "Unavailable" if test.state == P.UNKNOWN else "No match"
			result.reason = book.title(data.condition) + (" · " + test.reason if test.reason else " · " + result.state)
			return result
		result.reason += " · " + book.title(data.condition)
	if data.filter_by:
		var value = number(book, id, data.filter_by)
		if value == null: return {"state":"Unavailable", "reason":"Missing " + title(book, data.filter_by)}
		result.reason += " · %s %s (base) %s %s" % [title(book, data.filter_by), value, data.comparison.to_lower(), data.threshold]
		if not P.compare(value, data.comparison, data.threshold):
			result.state = "No match"
			return result
	result.scores = []
	for rule in data.priorities:
		var score = number(book, id, rule.key)
		if score == null: return {"state":"Unavailable", "reason":"Missing " + title(book, rule.key)}
		result.scores.append(score)
		result.reason += " · %s %s" % [title(book, rule.key), score]
	return result


# Runtime grants can share a definition. The provider chooses the identity.
static func rank(ids: Array, details: Dictionary, priorities: Array, identity: Callable) -> void:
	ids.sort_custom(func(a, b):
		for i in priorities.size():
			var x = details[a].scores[i]
			var y = details[b].scores[i]
			if x != y: return x > y if priorities[i].descending else x < y
		return identity.call(a) < identity.call(b))


static func evaluate(book, data: Dictionary, candidates: Array, ctx := {}) -> Dictionary:
	var out := {"ids":[], "details":{}, "problem":issue(book, data)}
	if out.problem: return out
	var ranked := []
	for id in candidates:
		if out.details.has(id): continue
		var detail := _inspect(book, data, id, ctx)
		out.details[id] = detail
		if detail.state == "Applied": ranked.append(id)
	rank(ranked, out.details, data.priorities, func(k): return book.rows[k].uuid)
	for id in ranked:
		var detail: Dictionary = out.details[id]
		if data.limit > 0 and out.ids.size() >= data.limit:
			detail.state = "Limited"
			detail.reason = "Limit %d reached · " % data.limit + detail.reason
		else:
			out.ids.append(id)
			detail.rank = out.ids.size()
	return out


# A modifier uses the definition library as its selection scope. Ordinary
# activation, source checks and move slots are additional restrictions.
static func check(book, key: String, id: String, ctx: Dictionary) -> Dictionary:
	var data: Dictionary = book.values(key)
	var candidates: Array = book.ids(data.targeting.kind) if data.limit else [id]
	var result := evaluate(book, data, candidates, ctx)
	if result.problem: return {"state":"Invalid", "reason":result.problem}
	return result.details.get(id, {"state":"No match", "reason":"Outside selection"})
