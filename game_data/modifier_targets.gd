extends RefCounted
## Rules store stable UUIDs. A move slot is deliberately a key, not a skill ID.
## No editor previews, transient activation or calculated values enter the resource.
const KINDS := ["Skills", "Characters", "Weapons", "Armour", "Effects", "Stacking groups"]
const MODES := ["All", "Specific", "Tags", "Custom"]
const REACH := ["Automatic", "Source only", "Using weapon", "Wielder", "By direction", "While equipped", "Sources", "Source tags"]
const WHEN := ["Automatic", "On item", "Equipped", "Using weapon", "Using skill"]
const DIRECTIONS := ["Automatic", "Outgoing", "Incoming", "Both"]
const LISTS := ["include", "exclude", "sources"]
const TYPES := {"Weapon types": "Weapons", "Armour types": "Armour"}


static func rule(kind: String) -> Dictionary:
	return {"kind": kind, "mode": "All", "include": [], "exclude": [], "sources": [],
		"reach": "Automatic", "activation": "Automatic", "direction": "Automatic"}


static func one(book, id: String, descendants = null) -> Dictionary:
	return {"id": book.rows[id].uuid, "children": book.rows[id].kind in TYPES if descendants == null else descendants}


static func name_for(book, uuid: String) -> String:
	for id in book.rows:
		if book.rows[id].uuid == uuid: return id
	return ""


static func label(book, selector: Dictionary) -> String:
	if selector.has("slot"): return "Slot · " + selector.slot.capitalize()
	if selector.has("tags") or selector.has("groups"):
		var names := PackedStringArray()
		for uuid in selector.get("groups",selector.get("tags",[])):
			var id := name_for(book, uuid)
			names.append(book.title(id) if id else "Missing group or tag")
		return ("ALL " if selector.get("all", false) else "ANY ") + ", ".join(names)
	var id := name_for(book, selector.id)
	return (book.title(id) if id else "Missing definition") + (" + descendants" if selector.children else "")


# Scalar differences and set edits follow the shared definition as it evolves.
static func override_rule(base: Dictionary, value: Dictionary, selected: Array) -> Dictionary:
	if not base or base.kind != value.kind: return value.duplicate(true)
	var patch := {"delta": true}
	for k in value:
		if k in LISTS:
			var changes := {}
			if k in selected: changes.only = value[k].filter(func(v): return v in base[k])
			else:
				var off: Array = base[k].filter(func(v): return v not in value[k])
				if off: changes.off = off
			var added: Array = value[k].filter(func(v): return v not in base[k])
			if added: changes.add = added
			if changes: patch[k] = changes
		elif value[k] != base.get(k): patch[k] = value[k]
	return {} if patch.size() == 1 else patch


static func combine(base: Dictionary, patch: Dictionary) -> Dictionary:
	if not patch.get("delta", false): return patch
	var result := base.duplicate(true)
	if not result:
		# A removed shared rule cannot silently turn a filtered grant into
		# an unrestricted legacy bonus. Keep it incomplete for review.
		result = rule("Skills")
		result.mode = "Specific"
		return result
	for key in patch:
		if key == "delta": continue
		if key not in LISTS:
			result[key] = patch[key]
			continue
		var edit: Dictionary = patch[key]
		var keep := []
		for v in result[key]:
			if v in edit.get("only", result[key]) and v not in edit.get("off", []): keep.append(v)
		for v in edit.get("add", []):
			if v not in keep: keep.append(v)
		result[key] = keep
	return result


static func merge(data: Dictionary, patch: Dictionary) -> Dictionary:
	var updated := data.merged(patch, true)
	if patch.has("targeting"): updated.targeting = combine(data.get("targeting", {}), patch.targeting)
	return updated


static func selectors(cfg: Dictionary, key: String) -> Array:
	var entries = cfg.get(key, [])
	return entries.get("add", []) if entries is Dictionary else entries


static func references(book, cfg: Dictionary) -> Array:
	var result := []
	for key in LISTS:
		for entry in selectors(cfg, key):
			for uuid in entry.get("groups",entry.get("tags", [entry.id] if entry.has("id") else [])):
				var id := name_for(book, uuid)
				if id and id not in result: result.append(id)
	return result


static func valid_list(book, items: Variant) -> bool:
	if not items is Array: return false
	for entry in items:
		if not entry is Dictionary or int(entry.has("id")) + int(entry.has("slot")) + int(entry.has("tags")) + int(entry.has("groups")) != 1: return false
		if entry.has("id"):
			if not book.Ids.valid(entry.id) or not entry.get("children") is bool: return false
		elif entry.has("slot"):
			if not entry.slot is String or not entry.slot: return false
		elif entry.has("tags") or entry.has("groups"):
			var links = entry.get("groups",entry.get("tags",[]))
			if not links is Array or not entry.get("all", false) is bool: return false
			for uuid in links:
				if not book.Ids.valid(uuid): return false
		else: return false
	return true


static func valid(book, cfg: Variant, parked := false) -> bool:
	if not cfg is Dictionary: return false
	if not cfg: return true
	if not cfg.get("delta", false) is bool: return false
	var delta: bool = cfg.get("delta", false)
	for key in cfg:
		if key not in LISTS and key not in ["delta", "parked", "kind", "mode", "reach", "activation", "direction"]: return false
	var choices := {"kind": KINDS, "mode": MODES, "reach": REACH, "activation": WHEN, "direction": DIRECTIONS}
	for key in choices:
		if delta and not cfg.has(key): continue
		if not cfg.get(key) is String or cfg[key] not in choices[key]: return false
	for key in LISTS:
		if delta:
			if not cfg.get(key, {}) is Dictionary: return false
			for field in cfg.get(key, {}):
				if field not in ["add", "off", "only"] or not valid_list(book, cfg[key][field]): return false
		elif not valid_list(book, cfg.get(key)): return false
	if cfg.has("parked"):
		if parked or not cfg.parked is Dictionary: return false
		for kind in cfg.parked:
			var old = cfg.parked[kind]
			if kind not in KINDS or not old is Dictionary or not book.Ids.valid(old.get("stat")): return false
			if not valid(book, old.get("rule"), true) or old.rule.get("kind") != kind: return false
	return true


static func compatible(kind: String, other: String) -> bool:
	return kind == other or TYPES.get(other, "") == kind


static func issue(book, mod: Dictionary) -> String:
	var cfg: Dictionary = mod.get("targeting", {})
	var numeric_problem := preload("res://game_data/modifier_rules.gd").issue(book, mod)
	if numeric_problem: return numeric_problem
	if mod.get("count_condition",""):
		var root: Dictionary = book.Conditions.counted_rule(book,mod.count_condition)
		if not root or root.subject != "Actor" or mod.get("scale_stat",""): return "Choose an equipment count for the wielder."
	var formula_problem: String = book.Formulas.issue(book, mod)
	if formula_problem: return formula_problem
	if mod.get("stage", "Automatic") != "Automatic" and mod.operation not in ["Add", "Subtract"]:
		return "Only point adjustments can move between flat and final stages"
	if mod.get("scale_stat", ""):
		if mod.scale_stat == mod.stat and mod.get("read_value") != "Base" and mod.get("scale_owner") == "Same owner":
			return "Circular formula: "+book.title(mod.stat)+" → "+book.title(mod.stat)+". Choose Base or another stat."
		var kind: String = {"Wielder":"Characters", "Weapon":"Weapons"}.get(mod.scale_owner, cfg.get("kind", ""))
		if kind and book.Owners.mode(book, mod.scale_stat, kind) == "Incompatible": return "Incompatible scaling source"
	if mod.get("timing","Automatic") not in book.Timing.choices(book,mod): return "Incompatible condition timing"
	if mod.get("selection", ""):
		if book.record(mod.selection).get("kind") != "Selections": return "Missing selection"
		var selection_data: Dictionary = book.values(mod.selection)
		var failure: String = book.Selections.issue(book, selection_data)
		if failure: return failure
		if selection_data.targeting.kind != cfg.get("kind"): return "Incompatible selection type"
	if not cfg: return ""
	if not book.rows.has(mod.stat) or book.Owners.mode(book, mod.stat, cfg.kind) == "Incompatible":
		return "Select a compatible stat"
	if cfg.kind == "Stacking groups" and book.Owners.policy(book, mod.stat).field not in book.Groups.Math.SETTINGS:
		return "Choose a group limit or additional strength"
	if not book.values(mod.stat).modifiable: return "Stat does not allow modifiers"
	if cfg.mode != "All" and not cfg.include: return "Select targets or explicitly choose All"
	if cfg.reach in ["Sources", "Source tags"] and not cfg.sources: return "Select a source"
	for key in LISTS:
		for entry in cfg[key]:
			if key == "sources" and cfg.reach == "Sources" and not entry.has("id"): return "Select source definitions"
			if key == "sources" and cfg.reach == "Source tags" and not entry.has("tags"): return "Select source tags"
			if key == "include":
				if cfg.mode == "Specific" and entry.has("tags"): return "Switch to Custom to include tag groups"
				if cfg.mode == "Tags" and not entry.has("tags"): return "Switch to Custom to include definitions"
			if entry.has("groups"):
				var invalid: String = book.Selections.group_issue(book,cfg.kind,entry)
				if invalid: return invalid
			if entry.has("slot") and (cfg.kind != "Skills" or key == "sources"): return "Slots require a skill target"
			if entry.has("id"):
				var id := name_for(book, entry.id)
				if not id: return "Missing target definition"
				if key != "sources" and not compatible(cfg.kind, book.rows[id].kind): return "Incompatible target definition"
			if entry.has("tags"):
				if not entry.tags: return "Empty tag group"
				for uuid in entry.tags:
					var tag := name_for(book, uuid)
					if not tag or book.rows[tag].kind != "Tags": return "Missing target tag"
	return ""


static func problems(book, id: String) -> Array:
	var row: Dictionary = book.rows[id]
	var issues := []
	if row.kind == "Modifiers":
		var problem := issue(book, book.values(id))
		if problem: issues.append(problem)
	if book.properties(row.kind).has("modifiers"):
		for grant in book.Entries.resolve(book, id, "modifiers").active:
			var problem := issue(book, merge(book.values(grant.id), grant.params))
			if problem: issues.append(book.title(grant.id) + " / " + problem)
	return issues


static func selection(book, cfg: Dictionary, id: String, slot := "") -> Dictionary:
	return book.Selections.membership(book, cfg, id, slot)


static func selected(book, mod: Dictionary, id: String, slot := "", ctx := {}) -> Dictionary:
	var verdict := selection(book, mod.targeting, id, slot)
	if verdict.state != "Applied" or not mod.get("selection", ""): return verdict
	return book.Selections.check(book, mod.selection, id, ctx)


## Definition matching does not simulate equipment, events or an actor.
static func overview(book, mod: Dictionary) -> Dictionary:
	var cfg: Dictionary = mod.targeting
	var result := {"Matching":[],"Excluded":[],"Other":[]}
	var settings: Dictionary = book.Owners.policy(book,mod.stat)
	var spec: Dictionary = book.values(mod.stat)
	var ids: Array = book.ids(cfg.kind)
	var selected_ids := {}
	if mod.selection:
		selected_ids = book.Selections.evaluate(book,book.values(mod.selection),ids)
	for id in ids:
		var verdict := selection(book,cfg,id)
		if verdict.state=="Applied" and selected_ids:
			verdict = selected_ids.details.get(id,{"state":"Invalid","reason":selected_ids.problem})
		if verdict.state=="Applied":
			if not spec.get("modifiable",false): verdict = {"state":"Unavailable","reason":"Property is locked"}
			elif not settings.field and not book.Owners.resolve(book,id,mod.stat).active:
				verdict = {"state":"Unavailable","reason":"Missing "+book.title(mod.stat)}
			elif settings.field and not book.values(id).has(settings.field):
				verdict = {"state":"Unavailable","reason":"Missing "+book.title(mod.stat)}
		var key := "Matching" if verdict.state=="Applied" else ("Excluded" if verdict.state=="Excluded" else "Other")
		var reason: String = verdict.reason
		if reason=="Outside selection" and cfg.include:
			reason = "Needs "+", ".join(cfg.include.map(func(e): return label(book,e)))
		result[key].append({"id":id,"reason":reason})
	return result


static func defaults(book, cfg: Dictionary, owner: String) -> Dictionary:
	var source: String = book.record(owner).get("kind", "")
	var reach: String = cfg.reach
	if reach == "Automatic":
		reach = "Wielder"
		if source in ["Weapons", "Weapon types"] and cfg.kind != "Characters": reach = "Using weapon"
		if source == "Skills" or (source == "Armour" and cfg.kind == "Armour"): reach = "Source only"
	var activation: String = cfg.activation
	if activation == "Automatic":
		activation = "Equipped"
		if source == "Skills" or cfg.kind == "Skills": activation = "Using skill"
		elif cfg.kind in ["Armour", "Weapons"] and compatible(cfg.kind, source): activation = "On item"
		elif reach == "Using weapon": activation = "Using weapon"
	return {"reach": reach, "activation": activation, "direction": "Outgoing" if cfg.direction == "Automatic" else cfg.direction}


static func check(book, mod: Dictionary, owner: String, id: String, ctx: Dictionary) -> Dictionary:
	var cfg: Dictionary = mod.targeting
	var problem := issue(book, mod)
	if problem: return {"state": "Invalid", "reason": problem}
	var match_result := selected(book, mod, id, ctx.get("slot", ""), ctx)
	if match_result.state != "Applied": return match_result
	if cfg.kind == "Stacking groups":
		var key: String = book.Owners.policy(book, mod.stat).field
		var reason: String = book.Groups.blocked(book.values(id),key)
		if reason: return {"state":"Inactive","reason":reason}
	var flags := defaults(book, cfg, owner)
	if flags.reach=="By direction":
		var incoming: bool = ctx.get("direction","Outgoing")=="Incoming" or (ctx.get("direction")=="Self" and flags.direction in ["Incoming","Both"])
		flags.reach = "While equipped" if incoming else "Using weapon"
		flags.activation = "Equipped" if incoming else "Using weapon"
	var weapon: String = ctx.get("weapon", "")
	var source: String = ctx.get("source", weapon)
	var tags: Array = book.values(source).get("tags", [])
	var reason := ""
	match flags.reach:
		"While equipped":
			if not ctx.get("equipped",true): reason = "Unequipped"
		"Source only":
			if owner not in [id, source, ctx.get("skill", "")]: reason = "Different source"
		"Using weapon":
			if not weapon or (book.record(owner).get("kind") == "Weapons" and owner != weapon): reason = "Different weapon"
			elif not ctx.get("using", true) and flags.activation != "On item": reason = "Weapon idle"
		"Sources", "Source tags":
			if not cfg.sources.any(func(v): return book.Selections.matches(book, v, source, "", tags)): reason = "Source outside selection"
	match flags.activation:
		"On item":
			if id != owner: reason = "Requires this item"
		"Equipped":
			if not ctx.get("equipped", true): reason = "Unequipped"
		"Using weapon":
			if not weapon or not ctx.get("using", true): reason = "Weapon idle"
		"Using skill":
			if not ctx.get("skill", ""): reason = "No active skill"
	if cfg.kind == "Effects" and flags.direction != "Both" and ctx.get("direction", "Outgoing") not in [flags.direction, "Self"]:
		reason = "Different direction"
	if mod.scope and mod.scope not in ctx.get("tags", tags): reason = "Missing equipment tag"
	if mod.condition and not reason:
		var check_result: Dictionary = book.Timing.evaluate(book,mod,ctx)
		match_result.condition = check_result
		if check_result.state != 1:
			match_result.state = "Inactive"
			match_result.reason = check_result.reason if check_result.reason else ("Condition unavailable" if check_result.state == -1 else "Condition unmet")
	if reason: return {"state": "Inactive", "reason": reason}
	return match_result


static func context(book, actor: String, weapon: String, skill := "", slot := "", inputs := {}) -> Dictionary:
	var unit: Dictionary = book.values(actor)
	var owners := [actor, weapon, skill]
	for field in ["stat_set", "race", "class_id", "subclass"]: owners.append(unit.get(field, ""))
	for field in ["traits", "perks", "armour", "accessories"]: owners.append_array(unit.get(field, []))
	var trait_settings: Dictionary = book.Entries.resolve(book,weapon,"traits").settings if weapon in book.rows else {}
	var tags: Array = book.values(weapon).get("tags", []).duplicate()
	tags.append_array(book.values(skill).get("tags", []))
	for item in [weapon] + unit.get("armour", []):
		var data: Dictionary = book.values(item)
		owners.append_array(data.get("traits", []))
		if item != weapon: tags.append_array(data.get("tags", []))
	var grants := []
	var seen := {}
	for owner in owners:
		if not owner or seen.has(owner) or not book.rows.has(owner): continue
		seen[owner] = true
		if not book.properties(book.rows[owner].kind).has("modifiers"): continue
		for grant in book.Entries.resolve(book, owner, "modifiers").active:
			var token := "%s/%s/%s" % [owner, grant.source, grant.id]
			if seen.has(token): continue
			seen[token] = true
			var mod: Dictionary = book.Weapons.modifier_data(book,grant,trait_settings.get(owner,{}))
			if not mod.get("targeting", {}): continue
			grants.append({"mod": mod, "owner": owner, "id": grant.id, "token": token})
	return {"actor": actor, "weapon": weapon, "skill": skill, "slot": slot, "source": weapon,
		"inputs": inputs, "grants": grants, "tags": tags}


static func collect(book, ctx: Dictionary, id: String, kind: String, trace: Array) -> Dictionary:
	var result := {}
	for grant in ctx.grants:
		var mod: Dictionary = grant.mod
		if mod.targeting.kind != kind or mod.get("damage_mode","None") != "None": continue
		var verdict := check(book, mod, grant.owner, id, ctx)
		if kind == "Characters" and not ctx.inputs.has(mod.stat): verdict = {"state": "Inactive", "reason": "Missing stat"}
		if grant.token in ctx.get("disabled", []): verdict = {"state": "Inactive", "reason": "Preview disabled"}
		var title: String = book.title(grant.owner) + " / " + book.title(grant.id)
		verdict.merge({"source": title, "token": grant.token, "stat": mod.stat, "operation": mod.operation, "amount": mod.amount})
		trace.append(verdict)
		var entry: Dictionary = mod if verdict.state == "Applied" else mod.merged({"unavailable": verdict.reason})
		result.get_or_add(mod.stat, []).append([entry, title, grant.token, grant.id])
	return result


# Apply after the selected slot's own patches. Never mutate the shared skill,
# item, effect, or the actor's permanent stats.
static func prepare(book, ctx: Dictionary, id: String, kind: String, fields: Dictionary, temporary := {}) -> Dictionary:
	var trace := []
	var mods := collect(book, ctx, id, kind, trace)
	for stat in temporary: mods.get_or_add(stat, []).append_array(temporary[stat])
	var graph = ctx.get("graph")
	if not graph:
		graph = book.Graph.new(book, ctx.actor, ctx.weapon, ctx.get("disabled", []))
		if ctx.actor: graph.bind(ctx.actor, ctx.inputs, {})
	var inputs := {}
	var keys := mods.keys()
	if book.rows.has(id):
		for stat in book.stat_ids():
			if stat in keys or not book.rows[stat].has("stat_config"): continue
			var cfg: Dictionary = book.Owners.policy(book, stat)
			if cfg.modes.has(kind) and (cfg.field or book.Owners.contributions(book, id, stat)): keys.append(stat)
	for stat in keys:
		var cfg: Dictionary = book.Owners.policy(book, stat)
		var base = fields.get(cfg.field)
		var local := []
		if book.rows.has(id):
			local = book.Owners.contributions(book, id, stat)
			if not cfg.field or local or kind in ["Weapons", "Armour"]:
				var item: Dictionary = book.Owners.resolve(book, id, stat)
				if item.active: base = item.base
		if base == null:
			for line in trace:
				if line.stat == stat and line.state == "Applied":
					line.state = "Inactive"
					line.reason = "Missing stat"
			continue
		inputs[stat] = base
		mods[stat] = local + mods.get(stat, [])
	graph.bind(id, inputs, mods)
	return {"graph": graph, "inputs": inputs, "trace": trace, "fields": fields.duplicate(), "id": id}


static func annotate(trace: Array, stat: String, value: Dictionary) -> void:
	for line in trace:
		if line.stat != stat: continue
		line.before = value.base
		line.after = value.effective
		for row in value.lines:
			if row.token != line.token: continue
			line.amount = row.amount
			if row.state != "Applied":
				line.state = row.state
				line.reason = row.reason


static func calculate(book, request: Dictionary) -> Dictionary:
	var stats := {}
	for stat in request.inputs:
		var cfg: Dictionary = book.Owners.policy(book, stat)
		var value: Dictionary = request.graph.resolve(request.id, stat)
		stats[stat] = value
		if cfg.field: request.fields[cfg.field] = value.effective
		annotate(request.trace, stat, value)
	return {"fields": request.fields, "trace": request.trace, "stats": stats}


static func evaluate(book, ctx: Dictionary, id: String, kind: String, fields: Dictionary) -> Dictionary:
	return calculate(book, prepare(book, ctx, id, kind, fields))


static func moves(book, actor: String, weapon: String, inputs := {}, disabled := []) -> Dictionary:
	var moveset: Dictionary = book.slots(weapon)
	for slot in moveset:
		var move: Dictionary = moveset[slot]
		var ctx := context(book, actor, weapon, move.skill, slot, inputs)
		ctx.disabled = disabled
		ctx.skill_fields = move.fields
		var preview := evaluate(book, ctx, move.skill, "Skills", move.fields)
		move.fields = preview.fields
		move.trace = preview.trace
	return moveset


# Publication impact compares matching definitions by identity, not display name.
static func matches(book, id: String) -> Dictionary:
	var result := {}
	var row: Dictionary = book.rows[id]
	var rules := []
	if row.kind == "Modifiers": rules.append(book.values(id))
	elif book.properties(row.kind).has("modifiers"):
		for grant in book.Entries.resolve(book, id, "modifiers").active:
			rules.append(merge(book.values(grant.id), grant.params))
	for mod in rules:
		var cfg: Dictionary = mod.get("targeting", {})
		if not cfg or issue(book, mod): continue
		var ids := []
		if cfg.kind == "Skills" and row.kind in ["Weapons", "Weapon types"]:
			var available: Dictionary = book.slots(id)
			for slot in available:
				var target: String = available[slot].skill
				if selected(book, mod, target, slot).state == "Applied": ids.append(book.rows[target].uuid + "/" + slot)
		else:
			for target in book.ids(cfg.kind):
				if selected(book, mod, target).state == "Applied": ids.append(book.rows[target].uuid)
		ids.sort()
		result["Targets " + str(result.size() + 1)] = ids
	return result
