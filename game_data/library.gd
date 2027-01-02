extends Resource
## Authoring data only. Current health, timers and stacks live on each combatant.
const Assignments := preload("res://game_data/weapon_assignments.gd")
const Weapons := preload("res://game_data/weapon_design.gd")
const Tags := preload("res://game_data/tag_library.gd")
const Timing := preload("res://game_data/condition_timing.gd")
const Groups := preload("res://game_data/stacking_groups.gd")
const Selections := preload("res://game_data/selection_rules.gd")
const Conditions := preload("res://game_data/condition_tree.gd")
const Checks := preload("res://game_data/condition_values.gd")
const Work := preload("res://game_data/work_flags.gd")
const Targets := preload("res://game_data/modifier_targets.gd")
const Formulas := preload("res://game_data/formula_library.gd")
const Graph := preload("res://game_data/stat_graph.gd")
const Owners := preload("res://game_data/stat_owners.gd")
const Local := preload("res://game_data/local_entries.gd")
const Entries := preload("res://game_data/inheritance.gd")
const Rewards := preload("res://game_data/proficiency.gd")
const S := preload("res://game_data/schema.gd")
const Defaults := preload("res://game_data/defaults.gd")
const Store := preload("res://game_data/definition_store.gd")
const Ids := Store.Ids
const Project := preload("res://game_data/project_library.gd")
const PROJECT := "res://game_data/published.tres"
const LOCAL := "user://game_lab_profile.json"
var rows: Dictionary
var bound := ""
var npcs := {}
var past := []
var future := []
var error := ""
var _stat_count := -1
var _stats := []
var _schemas := {}
var _properties := {}
var check_npcs: Callable
var store := Store.new()
static var _starter := {}


func _init(load_starter := true) -> void:
	if not load_starter:
		rows = {}
		return
	# Use an independent baseline for recovery and isolated simulations.
	# Game Lab always loads the working directory separately and validates it.
	if _starter.is_empty():
		_starter = Defaults.new().build()
		for key in _starter: _starter[key].uuid = Ids.original(key)
	rows = _starter.duplicate(true)


func data() -> Dictionary:
	return {"version": Ids.VERSION, "rows": rows, "bound": bound, "npcs": npcs}


func snapshot() -> Dictionary:
	return data().duplicate(true)


func install(state: Dictionary) -> void:
	_stat_count = -1
	rows = state.rows
	bound = state.bound
	npcs = state.npcs


func checkpoint() -> void:
	past.append(snapshot())
	if past.size() > 40: past.pop_front()
	future.clear()


func travel(undo: bool) -> void:
	var source := past if undo else future
	if source.is_empty(): return
	var target := future if undo else past
	target.append(snapshot())
	install(source.pop_back())


func schema(kind: String) -> Dictionary:
	if not _schemas.has(kind): _schemas[kind] = S.fields(kind)
	return _schemas[kind]


func properties(kind: String) -> Dictionary:
	if not _properties.has(kind): _properties[kind] = S.properties(kind)
	return _properties[kind]


func ids(kind: String) -> Array:
	return rows.keys().filter(func(k): return rows[k].kind == kind)


func stat_ids() -> Array:
	if _stat_count != rows.size():
		_stats = ids("Stats")
		_stat_count = rows.size()
	return _stats


func weapon_types(exclude := "") -> Array:
	return ids("Weapon types").filter(func(key): return key != exclude)


func type_of(weapon: String) -> String:
	var row: Dictionary = rows.get(weapon,{})
	if row.get("kind") == "Weapon types": return weapon
	return row.parent if row.get("kind") == "Weapons" else ""


func training_for(weapon: String) -> String:
	return rows.get(type_of(weapon),{}).get("fields",{}).get("training","")


func proficiency(actor: String, type_id: String) -> int:
	if rows.get(type_id,{}).get("kind") == "Weapon types": type_id = training_for(type_id)
	var points := 0
	for key in lineage(actor):
		points = int(rows[key].get("scores", {}).get(type_id, points))
	return points


func type_label(id: String) -> String:
	return title(id)


func record(id: String) -> Dictionary:
	return Local.lookup(self, id) if id.begins_with("@") else rows.get(id, {})


func title(id: String) -> String:
	if id.begins_with("@"): return Local.title(self, id)
	return rows[id].title if rows.has(id) else "None"


func lineage(id: String) -> Array:
	var result := []
	while rows.has(id) and not id in result:
		result.push_front(id)
		id = rows[id].parent
	return result


func values(id: String) -> Dictionary:
	if id.begins_with("@"): return Local.values(self, id)
	var result := {}
	if not rows.has(id): return result
	if rows[id].kind == "Armour": return S.Armour.resolve(self, id).data
	var fields := properties(rows[id].kind)
	for key in fields: result[key] = fields[key].default_value
	var edited := {}
	for k in lineage(id):
		if rows[k].fields.has("targeting"): result = Targets.merge(result, rows[k].fields)
		else: result.merge(rows[k].fields, true)
		edited.merge(rows[k].get("entries", {}))
	if rows[id].kind in ["Weapons","Weapon types"] and result.get("material",""):
		edited.tags = {}
		edited.traits = {}
		if rows[id].kind == "Weapons":
			for key in Weapons.SCALED:
				if not rows[id].fields.has(key):
					result[key] = Weapons.automatic(self, id, key, result.material)
	for key in edited: result[key] = Entries.resolve(self, id, key).ids
	return result


func inherited(id: String, key: String) -> Variant:
	var row: Dictionary = rows[id]
	if row.kind == "Armour": return S.Armour.resolve(self, id, key).data[key]
	if row.kind == "Weapons" and key in Weapons.SCALED:
		return Weapons.automatic(self, id, key, values(id).material)
	return values(row.parent).get(key, properties(row.kind)[key].default_value)


func customised(id: String, key: String) -> bool:
	return rows[id].fields.has(key) or rows[id].get("entries", {}).has(key)


func reset_field(id: String, key: String) -> void:
	rows[id].fields.erase(key)
	if rows[id].has("entries"):
		rows[id].entries.erase(key)
		if not rows[id].entries: rows[id].erase("entries")
	Local.prune(self, rows[id])


func edit_field(id: String, key: String, value: Variant) -> void:
	_write_field(id, key, value)
	if rows[id].has("work_flags"): Work.reconcile(self, id)


func _write_field(id: String, key: String, value: Variant) -> void:
	if value is Array and properties(rows[id].kind)[key].multiple:
		Entries.edit_list(self, id, key, value)
		Local.prune(self, rows[id])
		return
	if rows[id].kind == "Stats" and not rows[id].has("stat_config"):
		# Preserve the old effective limits when editing a legacy base range.
		var old := Owners.policy(self, id)
		Owners.configure(self, id, {"floor": old.floor, "ceiling": old.ceiling})
	var base = inherited(id, key)
	if (rows[id].parent or rows[id].kind == "Armour") and Store._equivalent(value, base):
		reset_field(id, key)
	else:
		rows[id].fields[key] = value
		Local.prune(self, rows[id])


func origin(id: String, key: String) -> String:
	var source := ""
	for k in lineage(id):
		if customised(k, key): source = k
	return source


func compatible(kind: String, parent: String) -> bool:
	if kind == "Weapons": return rows.get(parent,{}).get("kind") == "Weapon types"
	if kind in ["Weapon types","Movesets","Weapon proficiencies"]: return parent.is_empty()
	return parent == "" or rows.get(parent,{}).get("kind") == kind


func unique_key(caption: String) -> String:
	var base := ""
	for ch in caption.to_lower():
		if ch in "0123456789abcdefghijklmnopqrstuvwxyz": base += ch
		elif not base.ends_with("_"): base += "_"
	base = base.strip_edges().trim_prefix("_").trim_suffix("_")
	if base.is_empty(): base = "record"
	var id := base
	var i := 1
	while rows.has(id):
		i += 1
		id = base + "_" + str(i)
	return id


func create(kind: String, name_text: String, copy := "", parent := "") -> String:
	var caption := name_text.strip_edges()
	if copy:
		if rows.get(copy,{}).get("kind") != kind: return ""
		parent = rows[copy].parent
	if kind not in S.KINDS or caption.is_empty() or caption.length() > 55 or not compatible(kind, parent): return ""
	if kind == "Tags" and Tags.duplicate_name(self, caption): return ""
	var id := unique_key(caption)
	checkpoint()
	rows[id] = rows[copy].duplicate(true) if rows.has(copy) else {"kind": kind, "parent": parent, "moves": {}, "fields": {}, "note": ""}
	if copy:
		rows[id].erase("work_flags")
		Local.rekey_copy(self, rows[id])
	rows[id].title = caption
	Ids.stamp(rows[id])
	_stat_count = -1
	if kind == "Characters" and not copy and not parent:
		var options := ids("Weapons")
		if options: rows[id].fields.weapon = options.front()
	if kind == "Stats":
		if copy:
			if rows[id].has("stat_config"): rows[id].stat_config.erase("field")
		else:
			Owners.configure(self, id, {"modes": {"Characters": "Universal"}, "floor": null, "ceiling": null})
	if kind == "Proficiency" and not copy: rows[id].levels = Rewards.START.duplicate(true)
	if kind == "Animations" and not copy and not parent: rows[id].fields.clip = "Unassigned"
	return id


func links(id: String, direct_only := false) -> Array:
	var row: Dictionary = rows[id]
	var result := []
	if row.parent: result.append(row.parent)
	# Automatic availability is a publication dependency. Only authored
	# references should prevent deleting an otherwise unused custom stat.
	result.append_array(Owners.links(self, id) if direct_only else row.get("stat_entries", {}).keys())
	if row.kind == "Conditions": Conditions.references(self, values(id).logic, result)
	if row.kind in ["Modifiers", "Selections"]: result.append_array(Targets.references(self, values(id).targeting))
	if row.kind == "Modifiers": result.append_array(Formulas.source_ids(self,values(id)))
	if row.kind == "Groups":
		for uuid in values(id).members:
			if uuid is String:
				var member := Targets.name_for(self,uuid)
				if member: result.append(member)
	if row.kind == "Selections": result.append_array(Selections.stat_links(self, values(id)))
	# Publish the rule selected by an automatic match alongside a new effect.
	# This is an inferred dependency, not an authored link or deletion lock.
	if direct_only and ids(Groups.KIND):
		var effects := [id] if row.kind == "Effects" else []
		for token in row.get("local_entries", {}):
			if row.local_entries[token].kind == "Effects": effects.append(token)
		for key in effects:
			var fx := values(key)
			if fx.assignment != "Automatic": continue
			var membership := Groups.find_group(self,key,fx)
			if membership.id: result.append(membership.id)
	result.append_array(row.get("scores", {}).keys())
	result.append_array(row.get("weights", {}).keys())
	for level in row.get("levels", []):
		result.append_array(level.pools)
		result.append_array(level.always)
	var specs := properties(row.kind)
	for k in specs:
		if not specs[k].target_kind: continue
		# A published parent supplies its own links, even if the draft parent differs.
		var edits := Entries.rule(row, k)
		if edits:
			if direct_only: result.append_array(edits.get("add", []))
			result.append_array(edits.get("patches", {}).keys())
			for overrides in edits.get("patches", {}).values():
				for params in overrides.values():
					result.append_array(Local.field_links(self, specs[k].target_kind, params))
		if direct_only and not row.fields.has(k) and (row.parent or specs[k].multiple): continue
		var value = row.fields[k] if k in row.fields else values(id)[k]
		if value is Array: result.append_array(value)
		elif value != "": result.append(value)
	for m in row.moves.values() + row.get("action_settings",{}).values():
		result.append_array(m.get("variations",[]))
		if m.has("skill"): result.append(m.skill)
		if m.has("motion"): result.append(m.motion)
		if m.has("for_skill"): result.append(m.for_skill)
		for k in m.get("patch", {}):
			var definition: S.Property = properties("Skills").get(k)
			if not definition or not definition.target_kind: continue
			var value = m.patch[k][1]
			if value is Array: result.append_array(value)
			elif value is String and value: result.append(value)
	# Retained inactive slots can still reference shared records.
	for token in row.get("local_entries", {}):
		if token not in result: result.append(token)
	return Local.dependencies(self, result)


func references(id: String) -> Array:
	var result := []
	for k in rows:
		if id in links(k): result.append(k)
		elif k != id and id in lineage(k): result.append(k)
	return result


# A slot can be inherited through a moveset even when the weapon has no parent.
# Fixed values and replacement skills stop inheritance, unlike relative rules.
func affected_weapons(id: String, slot := "", key := "") -> Array:
	var result := []
	for item in ids("Weapons"):
		if item == id: continue
		var chain := Assignments.sources(self,item) if slot else lineage(values(item).moveset) + lineage(item)
		if id not in chain: continue
		if slot and not slots(item).has(slot): continue
		var follows := true
		for child in chain.slice(chain.find(id) + 1):
			var row: Dictionary = rows[child]
			var change_set: Dictionary = row.moves.get(slot, {})
			if slot and (change_set.has("skill") or change_set.get("removed", false)):
				follows = false
			if key and (row.get("action_settings",{}).get(slot,{}).get("patch", {}).get(key, [""])[0] == "Override" if slot else row.fields.has(key)):
				follows = false
		if follows: result.append(item)
	return result


func remove(id: String) -> bool:
	if not rows.has(id) or id == bound or id == "hero" or Owners.builtin(self, id) or not references(id).is_empty(): return false
	checkpoint()
	var old: Dictionary = rows[id]
	rows.erase(id)
	if validate() != "":
		rows[id] = old
		past.pop_back()
		return false
	return true


static func change(base: float, op: String, amount: float) -> float:
	match op:
		"Add": return base + amount
		"Subtract": return base - amount
		"Percent": return base * (1.0 + amount / 100.0)
		"Multiply": return base * amount
		"Minimum": return maxf(base, amount)
		"Maximum": return minf(base, amount)
	return amount


func variants(clip: String) -> Array:
	return ids("Animations").filter(func(id): return values(id).clip == clip and clip != "Unassigned")


func accepts_motion(skill: String, clip: String) -> bool:
	if not S.CLIPS.has(clip): return false
	var record: Dictionary = rows[skill]
	# A fresh skill can choose its first controller. Existing skills keep their
	# action type so a shared defensive skill cannot silently become an attack.
	if not record.parent and not record.fields.has("animation") and skill not in Defaults.SKILLS: return true
	return S.Motions.compatible(values(values(skill).animation).clip, clip)


func assign_motion(owner: String, slot: String, motion: String) -> bool:
	if not rows.has(owner): return false
	var record: Dictionary = rows[owner]
	var skill := owner
	if slot:
		var moves := slots(owner)
		if not moves.has(slot): return false
		skill = moves[slot].skill
	elif record.kind != "Skills": return false
	if motion:
		if not rows.has(motion) or rows[motion].kind != "Animations": return false
		var clip: String = values(motion).clip
		if not accepts_motion(skill, clip): return false
		if slot and not S.Motions.compatible(values(values(skill).animation).clip, clip): return false
	checkpoint()
	if slot:
		var m: Dictionary = record.moves.get_or_add(slot, {})
		m.erase("variations")
		if motion:
			# Compare the chosen clip with the inherited assignment, including
			# the skill's own default when the slot was added on this item.
			m.erase("motion")
			m.erase("for_skill")
			if slots(owner)[slot].fields.animation == motion: motion = ""
		if motion:
			m.motion = motion
			m.for_skill = skill
		else:
			m.erase("motion")
			m.erase("for_skill")
			if m.is_empty(): record.moves.erase(slot)
	elif motion: edit_field(owner, "animation", motion)
	elif not record.parent and skill in Defaults.SKILLS and rows.has(skill + "_motion"):
		record.fields.animation = skill + "_motion"
	else: record.fields.erase("animation")
	return true


func assign_pool(owner: String, slot: String, motions: Array) -> bool:
	var entry: Dictionary = slots(owner).get(slot,{})
	if not entry or not motions or not valid_field([[], "@Animations"],motions): return false
	for motion in motions:
		if not accepts_motion(entry.skill,values(motion).clip): return false
	checkpoint()
	var move: Dictionary = rows[owner].moves.get_or_add(slot,{})
	for key in ["motion","for_skill","variations"]: move.erase(key)
	var inherited_pool: Dictionary = slots(owner)[slot].fields
	if motions!=[inherited_pool.animation]+inherited_pool.variations:
		move.motion = motions.front()
		move.for_skill = entry.skill
		if motions.size()>1: move.variations = motions.slice(1)
	if not move: rows[owner].moves.erase(slot)
	return true


func motion_settings(animation: String) -> Dictionary:
	var settings := {}
	for id in lineage(animation): settings.merge(rows[id].get("tuning", {}), true)
	return settings


func slots(id: String, include_removed := false, skip_patch := "") -> Dictionary:
	# Slot identity survives a replacement. A tombstone also masks later base edits.
	var result := {}
	if not rows.has(id): return result
	var sources := Assignments.sources(self,id)
	for k in sources:
		var moves: Dictionary = rows[k].moves
		for slot in moves:
			var m: Dictionary = moves[slot]
			if m.get("removed", false):
				if result.has(slot):
					result[slot].removed = true
					result[slot].suppressed = true
					result[slot].source = k
				continue
			if m.has("skill"):
				var skill: String = m.skill
				var fields := Owners.effective(self, skill)
				result[slot] = {"skill": skill, "fields": fields, "source": k, "from": {}, "removed": false, "layers": []}
			if not result.has(slot) or result[slot].removed: continue
			var entry: Dictionary = result[slot]
			if m.has("motion") and m.get("for_skill") == entry.skill:
				entry.fields.animation = m.motion
				entry.fields.variations = m.get("variations",[]).duplicate()
				entry.from.animation = k
		for slot in rows[k].get("action_settings",{}):
			if not result.has(slot) or result[slot].removed: continue
			var action: Dictionary = rows[k].action_settings[slot]
			if action.get("for_skill",result[slot].skill)!=result[slot].skill: continue
			if k != id or slot != skip_patch: result[slot].layers.append(k)
	# Resolve the final clip first. Apply all explicit phase and balance changes
	# afterwards, including inherited rules, so a swap never resets the skill.
	for slot in result:
		var entry: Dictionary = result[slot]
		entry.fields.merge(Owners.effective(self, entry.fields.animation))
		entry.tuning = motion_settings(entry.fields.animation)
		var layers: Array = entry.layers
		entry.erase("layers")
		for k in layers:
			var m: Dictionary = rows[k].action_settings[slot]
			entry.tuning.merge(m.get("tuning", {}), true)
			for key in m.get("patch", {}):
				var pair: Array = m.patch[key]
				var v = pair[1]
				if v is Array and pair[0] == "Add":
					var combined: Array = entry.fields[key].duplicate()
					for link in v:
						if not link in combined: combined.append(link)
					v = combined
				elif v is int or v is float:
					v = change(entry.fields[key], pair[0], v)
				entry.fields[key] = v
				entry.from[key] = k
	if rows.get(id, {}).get("kind") in ["Weapons", "Weapon types"]:
		var config := values(id)
		for slot in result:
			result[slot].disabled = config.get("slot_" + slot, "Enabled") == "Disabled"
			result[slot].condition = config.get("unlock_"+slot,"")
			if result[slot].disabled: result[slot].removed = true
	if not include_removed:
		for slot in result.keys():
			if result[slot].removed: result.erase(slot)
	return result


func patch(id: String, slot: String, key: String, op: String, value: Variant) -> void:
	var current: Dictionary = slots(id,true).get(slot,{})
	if not current: return
	var settings: Dictionary = rows[id].get_or_add("action_settings",{})
	var action: Dictionary = settings.get_or_add(slot,{"for_skill":current.skill})
	if action.get("for_skill",current.skill)!=current.skill: return
	if op: action.get_or_add("patch",{})[key] = [op,value]
	elif action.has("patch"):
		action.patch.erase(key)
		if not action.patch: action.erase("patch")
	if not action.has("patch") and not action.has("tuning"): settings.erase(slot)
	if not settings: rows[id].erase("action_settings")


func detach(id: String, slot: String) -> String:
	var entry: Dictionary = slots(id)[slot]
	var copy := create("Skills", (title(id) + " " + title(entry.skill)).left(55), entry.skill)
	rows[copy].parent = ""
	rows[copy].fields = {}
	rows[copy].erase("entries")
	rows[copy].erase("local_entries")
	rows[copy].fields = Local._copy_fields(self, rows[copy], "Skills", entry.fields, {})
	rows[id].moves[slot] = {"skill": copy}
	rows[id].get_or_add("action_settings",{})[slot] = {"for_skill":copy}
	if entry.tuning: rows[id].action_settings[slot].tuning = entry.tuning.duplicate(true)
	for phase in S.PHASES: patch(id, slot, phase, "Override", entry.fields[phase])
	return copy


func valid_field(spec: Array, v: Variant) -> bool:
	return _valid_property(S.Property.new(spec), v)


func _valid_property(definition: S.Property, v: Variant) -> bool:
	if not definition.accepts(v): return false
	if definition.expression: return not v or Conditions.shape(self,v)
	if v is Dictionary: return Targets.valid(self, v)
	if not definition.target_kind: return true
	var links_to_check: Array = v if v is Array else ([] if v == "" else [v])
	var found := {}
	for item in links_to_check:
		if not item is String or found.has(item) or record(item).get("kind") != definition.target_kind: return false
		found[item] = true
	return true


func _valid_tuning(settings: Variant) -> bool:
	if not settings is Dictionary: return false
	for key in settings:
		if not key is String: return false
		var value = settings[key]
		if key in ["hit", "combo"]:
			if not value is Array: return false
			if value.is_empty(): continue
			if value.size() != 2: return false
			for n in value:
				if not (n is int or n is float) or not is_finite(n): return false
			if value[0] < 0 or value[0] >= value[1] or value[1] > (100 if key == "hit" else 1): return false
		elif not (value is int or value is float) or not is_finite(value): return false
	return true


func validate(require_starter := true, draft := false) -> String:
	if check_npcs.is_valid() and not check_npcs.call(npcs): return "Check NPC edits"
	for key in npcs:
		if not (key is String or key is StringName) or not npcs[key] is Dictionary: return "Invalid NPC record"
	var identities := {}
	for id in rows:
		var r = rows[id]
		if not id is String or id.is_empty() or not r is Dictionary or not r.get("kind") in S.KINDS: return "Unknown record"
		if not Ids.valid(r.get("uuid")) or identities.has(r.uuid): return "Missing or duplicate UUID for " + id
		identities[r.uuid] = id
		if not r.get("created", "") is String or not r.get("modified", "") is String: return "Invalid timestamps for " + id
		if not r.get("title") is String or not r.get("note") is String or r.title.strip_edges().is_empty(): return "Invalid title"
		if not r.get("fields") is Dictionary or not r.get("moves") is Dictionary or not r.get("parent") is String: return "Invalid contents of " + id
	for id in rows:
		if not Work.valid(self, rows[id]): return "Invalid work flags on " + id
		var structure := Owners.structure(self, id)
		if structure: return title(id) + " / " + structure
	var local_error := Local.validate(self, identities)
	if local_error: return local_error
	var required_types := {"hero": "Characters", "rules": "Combat rules", "strength": "Stats", "health": "Stats", "heavy_motion": "Animations", "hit": "Triggers"}
	if require_starter:
		for required in required_types:
			if not rows.has(required) or rows[required].kind != required_types[required]: return "Missing " + required
	if bound and (not rows.has(bound) or rows[bound].kind != "Weapons"): return "Missing game weapon"
	var patch_specs := properties("Skills").merged(properties("Animations"))
	for id in rows:
		var r: Dictionary = rows[id]
		if not compatible(r.kind, r.parent) or id in lineage(r.parent): return "Invalid inheritance for " + r.title
		if r.has("tuning") and (r.kind != "Animations" or not _valid_tuning(r.tuning)): return "Invalid animation settings"
		var specs := properties(r.kind)
		for key in r.fields:
			if draft and specs.has(key) and specs[key].requires_link and r.fields[key] == "": continue
			if not specs.has(key) or not _valid_property(specs[key], r.fields[key]): return "Check " + r.title + " / " + str(key)
		if not Local.owned(r, Local.field_links(self, r.kind, r.fields)): return "Foreign local entry on " + id
		if not Entries.valid(self, r): return "Check list edits for " + r.title
		if r.has("scores"):
			if r.kind != "Characters" or not r.scores is Dictionary: return "Invalid proficiency scores"
			for type_id in r.scores:
				if not type_id or not valid_field(["", "@Weapon proficiencies"], type_id) or not valid_field([0, 0, 100, 1, ""], r.scores[type_id]):
					return "Check weapon proficiency for " + r.title
		if r.has("weights"):
			if r.kind != "Skill pools" or not r.weights is Dictionary: return "Invalid pool weights"
			for skill in r.weights:
				if not valid_field(["", "@Skills"], skill) or not skill or not valid_field([0, 0, 100, 1, ""], r.weights[skill]):
					return "Check skill weights in " + r.title
		if r.has("levels") or r.kind == "Proficiency":
			if r.kind not in ["Weapons", "Weapon types", "Proficiency"]: return "Unexpected proficiency rules"
			var issue := Rewards.validate(self, r.get("levels"))
			if issue: return r.title + " / " + issue
		if r.kind == "Weapon types" and not r.fields.get("training",""): return "Choose a proficiency for "+r.title
		if not r.get("action_settings",{}) is Dictionary: return "Invalid action settings"
		if (r.moves or r.has("action_settings")) and not r.kind in S.TYPES: return "Unexpected moves"
		for slot in r.moves:
			var move = r.moves[slot]
			if not move is Dictionary: return "Invalid assignment"
			for field in move:
				if field not in ["skill","removed","motion","for_skill","variations"]: return "Unexpected assignment field "+str(field)
			if move.has("variations") and (not move.has("motion") or not valid_field([[], "@Animations"],move.variations)): return "Invalid animation pool"
		for action in r.get("action_settings",{}).values():
			if not action is Dictionary: return "Invalid action"
			for field in action:
				if field not in ["patch","tuning","for_skill"]: return "Unexpected action field "+str(field)
		for slot in r.moves.keys()+r.get("action_settings",{}).keys():
			if not slot is String or not slot: return "Invalid slot"
		for m in r.moves.values()+r.get("action_settings",{}).values():
			if not m is Dictionary or not m.get("patch", {}) is Dictionary or not m.get("removed", false) is bool: return "Bad move"
			if m.has("for_skill") and (not rows.has(m.for_skill) or rows[m.for_skill].kind != "Skills"): return "Missing skill for animation"
			if m.has("motion") and (not m.get("for_skill") is String or not rows.has(m.motion) or rows[m.motion].kind != "Animations"): return "Missing animation"
			if not _valid_tuning(m.get("tuning", {})): return "Invalid action settings"
			if m.has("skill") and (not rows.has(m.skill) or rows[m.skill].kind != "Skills"): return "Missing skill"
			for key in m.get("patch", {}):
				var p = m.patch[key]
				if not patch_specs.has(key) or not p is Array or p.size() != 2 or not p[0] in S.PATCH_OPS: return "Invalid override"
				if key in ["animation", "variations", "clip", "style"]: return "Use the animation selector"
				if patch_specs[key].numeric:
					if not (p[1] is int or p[1] is float) or not is_finite(p[1]): return "Invalid number"
				elif not _valid_property(patch_specs[key], p[1]) or not (p[0] == "Override" or (p[0] == "Add" and p[1] is Array)): return "Missing override link"
	local_error = Local.validate_conditions(self,draft)
	if local_error: return local_error
	if not require_starter:
		for id in rows:
			var problem := Entries.problem(self, id)
			if problem: return problem
	# Check calculation links only after all referenced records passed structural validation.
	for id in rows:
		var r: Dictionary = rows[id]
		if r.kind == "Stats":
			var stat := values(id)
			if not draft and (stat.minimum > stat.base or stat.maximum < stat.base): return "Check limits for " + r.title
			var seen := {}
			var current: String = id
			while current:
				if seen.has(current): return "Circular formula for " + r.title
				seen[current] = true
				if not rows.has(current) or rows[current].kind != "Stats": return "Missing source stat"
				var source = values(current).derived_from
				if not source is String: return "Invalid source stat"
				current = source
	for id in rows:
		var r: Dictionary = rows[id]
		var definitions := properties(r.kind)
		for key in definitions:
			var spec: S.Property = definitions[key]
			if r.fields.has(key): continue
			if not require_starter and spec.target_kind and origin(id, key): continue
			if not _valid_property(spec, spec.default_value): return "Missing default " + key + " for " + r.title
	for id in rows:
		if not draft and rows[id].kind=="Characters" and not values(id).weapon: return "Choose a weapon for "+title(id)
		if not draft and rows[id].kind in ["Weapons", "Weapon types"]:
			var gear := values(id)
			var problem := Weapons.problem(self,id,gear)
			if problem: return problem
			if not S.Gear.has_mode(gear, S.Gear.GRIPS): return "Choose how to wield " + title(id)
			if not S.Gear.has_mode(gear, S.Gear.METHODS): return "Choose a combat method for " + title(id)
		if rows[id].kind == "Animations":
			var motion := values(id)
			if motion.clip != "Unassigned" and S.Motions.style(motion) >= S.Motions.STYLES[motion.clip].size(): return "Invalid variation for " + title(id)
		if not draft and rows[id].kind == "Skills":
			var skill := values(id)
			if values(skill.animation).clip == "Unassigned": return "Unassigned animation for " + title(id)
			for variant in skill.variations:
				if variant==skill.animation or not accepts_motion(id,values(variant).clip):
					return "Check animation pool for "+title(id)
		if rows[id].kind in S.TYPES:
			if not draft:
				var issues := Assignments.issues(self,id)
				if issues: return title(id)+" / "+issues.front()
			for entry in slots(id).values():
				var original := values(values(entry.skill).animation)
				if draft and (not original.has("clip") or not entry.fields.has("clip")): continue
				if not S.Motions.compatible(original.clip, entry.fields.clip): return "Incompatible animation for " + title(id)
				for key in entry.fields:
					if not _valid_property(patch_specs[key], entry.fields[key]): return "Outside limits: " + title(id) + " / " + key
	var selection_problem := Selections.validate(self, draft)
	if selection_problem: return selection_problem
	var group_problem := Groups.validate(self, draft)
	if group_problem: return group_problem
	if not draft:
		var calculation_problem := Formulas.validate(self)
		if calculation_problem: return calculation_problem
		calculation_problem = Graph.validate(self)
		if calculation_problem: return calculation_problem
		for id in rows:
			var issues := Owners.problems(self, id) + Targets.problems(self, id) + Tags.problems(self, id)
			if issues: return title(id) + " / " + issues[0]
	return ""


func restore_data(state: Variant, require_starter := true, draft := false) -> bool:
	if state is Dictionary and state.has("definitions"):
		var codec := Ids.new()
		state = codec.decode(state)
		if codec.error:
			error = codec.error
			return false
	if not state is Dictionary or state.get("version") != Ids.VERSION:
		error = "Unsupported data version. Convert pre-UUID drafts with the earlier beta."
		return false
	if not state.get("rows") is Dictionary or not state.get("bound") is String or not state.get("npcs") is Dictionary:
		error = "Invalid data file"
		return false
	var original := data()
	install(state)
	rows = rows.duplicate(true)
	Assignments.upgrade(rows)
	var legacy := Weapons.extract_legacy(rows)
	error = validate(require_starter, draft)
	if not error and legacy:
		error = Weapons.migrate_legacy(self,legacy)
		if not error: error = validate(require_starter,draft)
	if error:
		install(original)
		return false
	past.clear()
	future.clear()
	return true


func order_project_rows() -> void:
	# Keep established picker and seeded draw order. Only discovered records
	# participate, so deleting a built-in never brings it back on reload.
	var ordered := {}
	for key in _starter:
		if rows.has(key): ordered[key] = rows[key]
	var names := rows.keys()
	names.sort()
	for key in names:
		if not ordered.has(key): ordered[key] = rows[key]
	rows = ordered


func read_file(path: String) -> bool:
	error = ""
	var incoming: Store = Store.new()
	var index := Store.index_path(path)
	var state
	if path.ends_with(".tres"):
		state = Store._load(path, "library")
		if not state: return false
	elif not path.ends_with(".json"):
		incoming = Project.new()
		state = incoming.read(path)
		if incoming.error:
			error = incoming.error
			return false
	elif FileAccess.file_exists(index):
		state = incoming.read(index)
		if incoming.error:
			error = incoming.error
			return false
	else:
		error = "Missing indexed backup. Convert older JSON profiles with the earlier beta." if FileAccess.file_exists(path) else "Backup not found"
		return false
	if not restore_data(state, true, incoming is Project): return false
	if incoming is Project: order_project_rows()
	store = incoming
	return true


func _write(path: String, target: Store, publish: bool) -> bool:
	var codec := Ids.new()
	var bundle := codec.encode(data())
	error = codec.error
	if error: return false
	if publish:
		if not Store.replace(path, "library", bundle):
			error = "Cannot replace published game data"
			return false
	elif not target.write(path, bundle):
		error = target.error
		return false
	return true


func save_file(path: String) -> bool:
	error = validate(true, not path.ends_with(".tres") and not path.ends_with(".json"))
	if error: return false
	if path.ends_with(".tres"):
		error = validate(false)
		if error: return false
		return _write(path, store, true)
	if path.ends_with(".json"):
		if store is Project: return _write(Store.index_path(path), Store.new(), false)
		return _write(Store.index_path(path), store, false)
	if not store is Project: store = Project.new()
	return _write(path, store, false)
