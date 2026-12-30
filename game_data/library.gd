extends Resource
## Authoring data only. Current health, timers and stacks live on each combatant.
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
var _schemas := {}
var _properties := {}
var check_npcs: Callable
var store := Store.new()
static var _starter := {}


func _init(load_starter := true) -> void:
	if not load_starter:
		rows = {}
		return
	# Frozen starter values support legacy imports and isolated simulations.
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


func weapon_types(exclude := "") -> Array:
	var result := []
	var types := ids("Weapon types")
	_append_types(result, types, "", exclude)
	return result


func _append_types(result: Array, types: Array, parent: String, exclude: String) -> void:
	for id in types:
		if id == exclude or rows[id].parent != parent: continue
		result.append(id)
		_append_types(result, types, id, exclude)


func type_of(weapon: String) -> String:
	# A type may inherit properties from another type, but never its training.
	var chain := lineage(weapon)
	chain.reverse()
	for key in chain:
		if rows[key].kind == "Weapon types": return key
	return ""


func proficiency(actor: String, type_id: String) -> int:
	var points := 0
	for key in lineage(actor):
		points = int(rows[key].get("scores", {}).get(type_id, points))
	return points


func type_label(id: String) -> String:
	return "    ".repeat(maxi(0, lineage(id).size() - 1)) + title(id)


func title(id: String) -> String:
	return rows[id].title if rows.has(id) else "None"


func lineage(id: String) -> Array:
	var result := []
	while rows.has(id) and not id in result:
		result.push_front(id)
		id = rows[id].parent
	return result


func values(id: String) -> Dictionary:
	var result := {}
	if not rows.has(id): return result
	if rows[id].kind == "Armour": return S.Armour.resolve(self, id).data
	var fields := properties(rows[id].kind)
	for key in fields: result[key] = fields[key].default_value
	for k in lineage(id): result.merge(rows[k].fields, true)
	return result


func origin(id: String, key: String) -> String:
	var source := ""
	for k in lineage(id):
		if rows[k].fields.has(key): source = k
	return source


func compatible(kind: String, parent: String) -> bool:
	if parent == "": return true
	return rows.has(parent) and (rows[parent].kind == kind or (kind == "Weapons" and rows[parent].kind == "Weapon types"))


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
	if kind not in S.KINDS or caption.is_empty() or caption.length() > 55 or not compatible(kind, parent): return ""
	var id := unique_key(caption)
	checkpoint()
	rows[id] = rows[copy].duplicate(true) if rows.has(copy) else {"kind": kind, "parent": parent, "moves": {}, "fields": {}, "note": ""}
	rows[id].title = caption
	Ids.stamp(rows[id])
	if kind == "Proficiency" and not copy: rows[id].levels = Rewards.START.duplicate(true)
	if kind == "Animations" and not copy and not parent: rows[id].fields.clip = "Unassigned"
	return id


func links(id: String) -> Array:
	var row: Dictionary = rows[id]
	var result := []
	if row.parent: result.append(row.parent)
	result.append_array(row.get("scores", {}).keys())
	result.append_array(row.get("weights", {}).keys())
	for level in row.get("levels", []):
		result.append_array(level.pools)
		result.append_array(level.always)
	var specs := properties(row.kind)
	for k in specs:
		if not specs[k].target_kind: continue
		var value = row.fields[k] if k in row.fields else values(id)[k]
		if value is Array: result.append_array(value)
		elif value != "": result.append(value)
	for slot in row.moves:
		var m: Dictionary = row.moves[slot]
		if m.has("skill"): result.append(m.skill)
		if m.has("motion"): result.append(m.motion)
		if m.has("for_skill"): result.append(m.for_skill)
		for k in m.get("patch", {}):
			var definition: S.Property = properties("Skills").get(k)
			if not definition or not definition.target_kind: continue
			var value = m.patch[k][1]
			if value is Array: result.append_array(value)
			elif value is String and value: result.append(value)
	return result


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
		var chain := lineage(values(item).moveset) + lineage(item)
		if id not in chain: continue
		if slot and not slots(item).has(slot): continue
		var follows := true
		for child in chain.slice(chain.find(id) + 1):
			var row: Dictionary = rows[child]
			var change_set: Dictionary = row.moves.get(slot, {})
			if slot and (change_set.has("skill") or change_set.get("removed", false)):
				follows = false
			if key and (change_set.get("patch", {}).get(key, [""])[0] == "Override" if slot else row.fields.has(key)):
				follows = false
		if follows: result.append(item)
	return result


func remove(id: String) -> bool:
	if not rows.has(id) or id == bound or not references(id).is_empty() or id == "hero": return false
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
		if motion:
			m.motion = motion
			m.for_skill = skill
		else:
			m.erase("motion")
			m.erase("for_skill")
			if m.is_empty(): record.moves.erase(slot)
	elif motion: record.fields.animation = motion
	elif not record.parent and skill in Defaults.SKILLS and rows.has(skill + "_motion"):
		record.fields.animation = skill + "_motion"
	else: record.fields.erase("animation")
	return true


func motion_settings(animation: String) -> Dictionary:
	var settings := {}
	for id in lineage(animation): settings.merge(rows[id].get("tuning", {}), true)
	return settings


func slots(id: String, include_removed := false, skip_patch := "") -> Dictionary:
	# Slot identity survives a replacement. A tombstone also masks later base edits.
	var result := {}
	var sources := lineage(id)
	var set_id: String = values(id).get("moveset", "")
	if set_id: sources = lineage(set_id) + sources
	for k in sources:
		var moves: Dictionary = rows[k].moves
		for slot in moves:
			var m: Dictionary = moves[slot]
			if m.get("removed", false):
				if result.has(slot):
					result[slot].removed = true
					result[slot].source = k
				continue
			if m.has("skill"):
				var skill: String = m.skill
				var fields := values(skill)
				result[slot] = {"skill": skill, "fields": fields, "source": k, "from": {}, "removed": false, "layers": []}
			if not result.has(slot) or result[slot].removed: continue
			var entry: Dictionary = result[slot]
			if m.has("motion") and m.get("for_skill") == entry.skill:
				entry.fields.animation = m.motion
				entry.from.animation = k
			if k != id or slot != skip_patch: entry.layers.append(k)
	# Resolve the final clip first. Apply all explicit phase and balance changes
	# afterwards, including inherited rules, so a swap never resets the skill.
	for slot in result:
		var entry: Dictionary = result[slot]
		entry.fields.merge(values(entry.fields.animation))
		entry.tuning = motion_settings(entry.fields.animation)
		var layers: Array = entry.layers
		entry.erase("layers")
		for k in layers:
			var m: Dictionary = rows[k].moves[slot]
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
	if not include_removed:
		for slot in result.keys():
			if result[slot].removed: result.erase(slot)
	return result


func patch(id: String, slot: String, key: String, op: String, value: Variant) -> void:
	var moves: Dictionary = rows[id].moves
	if not moves.has(slot): moves[slot] = {}
	if not moves[slot].has("patch"): moves[slot].patch = {}
	if op:
		moves[slot].patch[key] = [op, value]
	else:
		moves[slot].patch.erase(key)
		if moves[slot].patch.is_empty(): moves[slot].erase("patch")
		if moves[slot].is_empty(): moves.erase(slot)


func detach(id: String, slot: String) -> String:
	var entry: Dictionary = slots(id)[slot]
	var copy := create("Skills", (title(id) + " " + title(entry.skill)).left(55), entry.skill)
	rows[copy].parent = ""
	rows[copy].fields = {}
	for key in properties("Skills"): rows[copy].fields[key] = entry.fields[key]
	rows[id].moves[slot] = {"skill": copy}
	if entry.tuning: rows[id].moves[slot].tuning = entry.tuning.duplicate(true)
	for phase in S.PHASES: patch(id, slot, phase, "Override", entry.fields[phase])
	return copy


func valid_field(spec: Array, v: Variant) -> bool:
	return _valid_property(S.Property.new(spec), v)


func _valid_property(definition: S.Property, v: Variant) -> bool:
	if not definition.accepts(v): return false
	if not definition.target_kind: return true
	var links_to_check: Array = v if v is Array else ([] if v == "" else [v])
	var found := {}
	for item in links_to_check:
		if not item is String or found.has(item) or not rows.has(item) or rows[item].kind != definition.target_kind: return false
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


func validate() -> String:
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
	var required_types := {"hero": "Characters", "rules": "Combat rules", "strength": "Stats", "health": "Stats", "heavy_motion": "Animations", "hit": "Triggers"}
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
			if not specs.has(key) or not _valid_property(specs[key], r.fields[key]): return "Check " + r.title + " / " + str(key)
		if r.has("scores"):
			if r.kind != "Characters" or not r.scores is Dictionary: return "Invalid proficiency scores"
			for type_id in r.scores:
				if not type_id or not valid_field(["", "@Weapon types"], type_id) or not valid_field([0, 0, 100, 1, ""], r.scores[type_id]):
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
		if not r.moves.is_empty() and not r.kind in S.TYPES: return "Unexpected moves"
		for slot in r.moves:
			var m = r.moves[slot]
			if not slot is String or not slot or not m is Dictionary or not m.get("patch", {}) is Dictionary or not m.get("removed", false) is bool: return "Bad move"
			if m.has("for_skill") and (not rows.has(m.for_skill) or rows[m.for_skill].kind != "Skills"): return "Missing skill for animation"
			if m.has("motion") and (not m.get("for_skill") is String or not rows.has(m.motion) or rows[m.motion].kind != "Animations"): return "Missing animation"
			if not _valid_tuning(m.get("tuning", {})): return "Invalid action settings"
			if m.has("skill") and (not rows.has(m.skill) or rows[m.skill].kind != "Skills"): return "Missing skill"
			for key in m.get("patch", {}):
				var p = m.patch[key]
				if not patch_specs.has(key) or not p is Array or p.size() != 2 or not p[0] in S.OPS: return "Invalid override"
				if key in ["animation", "clip", "style"]: return "Use the animation selector"
				if patch_specs[key].numeric:
					if not (p[1] is int or p[1] is float) or not is_finite(p[1]): return "Invalid number"
				elif not _valid_property(patch_specs[key], p[1]) or not (p[0] == "Override" or (p[0] == "Add" and p[1] is Array)): return "Missing override link"
	# Check calculation links only after all referenced records passed structural validation.
	for id in rows:
		var r: Dictionary = rows[id]
		if r.kind == "Stats":
			var stat := values(id)
			if stat.minimum > stat.base or stat.maximum < stat.base: return "Check limits for " + r.title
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
			if not r.fields.has(key) and not _valid_property(spec, spec.default_value): return "Missing default " + key
	for id in rows:
		if rows[id].kind in ["Weapons", "Weapon types"]:
			var gear := values(id)
			if not S.Gear.has_mode(gear, S.Gear.GRIPS): return "Choose how to wield " + title(id)
			if not S.Gear.has_mode(gear, S.Gear.METHODS): return "Choose a combat method for " + title(id)
		if rows[id].kind == "Animations":
			var motion := values(id)
			if motion.clip != "Unassigned" and S.Motions.style(motion) >= S.Motions.STYLES[motion.clip].size(): return "Invalid variation for " + title(id)
		if rows[id].kind == "Skills" and values(values(id).animation).clip == "Unassigned": return "Unassigned animation for " + title(id)
		if rows[id].kind in S.TYPES:
			for entry in slots(id).values():
				var original := values(values(entry.skill).animation)
				if not S.Motions.compatible(original.clip, entry.fields.clip): return "Incompatible animation for " + title(id)
				for key in entry.fields:
					if not _valid_property(patch_specs[key], entry.fields[key]): return "Outside limits: " + title(id) + " / " + key
	return ""


func _upgrade_scores() -> String:
	for row in rows.values():
		if not row is Dictionary or not row.get("kind") is String or not row.get("fields") is Dictionary or not row.get("parent") is String:
			return "Invalid legacy record"
	var actors := ids("Characters")
	for actor in actors:
		var unit := values(actor)
		if not unit.has("proficiency_score"): continue
		var points = unit.proficiency_score
		if not valid_field([0, 0, 100, 1, ""], points) or not unit.weapon is String: return "Invalid legacy proficiency"
		var type_id := type_of(unit.weapon)
		if type_id: rows[actor]["scores"] = {type_id: points}
	for actor in actors: rows[actor].fields.erase("proficiency_score")
	return ""


func restore_data(state: Variant) -> bool:
	if state is Dictionary and state.has("definitions"):
		var codec := Ids.new()
		state = codec.decode(state)
		if codec.error:
			error = codec.error
			return false
	# JSON numbers arrive as floats. Match exact integral versions only.
	var version = state.get("version") if state is Dictionary else null
	if not (version is int or version is float) or not is_finite(version) or version < 1 or version > Ids.VERSION or version != int(version):
		error = "Unsupported data version"
		return false
	if not state.get("rows") is Dictionary or not state.get("bound") is String or not state.get("npcs") is Dictionary:
		error = "Invalid data file"
		return false
	var original := data()
	install(state.duplicate(true) if state.version < Ids.VERSION else state)
	if state.version == 1:
		# Older drafts contain only the original eight motions. Keep custom names and timings.
		var stock := Defaults.new().build()
		for id in stock:
			if stock[id].kind != "Animations": continue
			if not rows.has(id) and stock[id].fields.has("style"): rows[id] = stock[id]
			elif rows.get(id) is Dictionary and rows[id].get("kind") == "Animations" and rows[id].get("title") == stock[id].fields.clip + " · axe":
				rows[id].title = stock[id].title
	if state.version < 3 and not rows.has("standard_profile"):
		# Provide a starter profile in drafts that predate editable levels.
		var profile: Dictionary = Defaults.new().build().standard_profile
		if not rows.get("mastery") is Dictionary or rows.mastery.get("kind") != "Skill pools": profile.fields.clear()
		rows["standard_profile"] = profile
	error = preload("res://game_data/rank_migration.gd").upgrade(self) if state.version < 4 else ""
	if not error and state.version < 5: error = _upgrade_scores()
	if not error and state.version < 6:
		S.Armour.seed(rows)
		# A legacy mail record may have been customised. Preserve its fields.
		var mail = rows.get("mail")
		if mail is Dictionary and mail.get("kind") == "Armour" and mail.get("title") == "Iron mail" and mail.get("fields") is Dictionary:
			var chain = rows.get("construction_chainmail")
			var iron = rows.get("material_iron")
			if chain is Dictionary and chain.get("kind") == "Armour types" and iron is Dictionary and iron.get("kind") == "Materials":
				mail.fields.merge({"slot": "Chest", "armour_type": "construction_chainmail", "material": "material_iron"})
	if not error and state.version < Ids.VERSION:
		# Built-ins keep the catalogue ID even when edited. For unidentified
		# custom copies require an exact legacy match before sharing an ID.
		for key in rows:
			var row = rows[key]
			if not row is Dictionary or row.has("uuid"): continue
			if _starter.has(key) and _starter[key].kind == row.get("kind"):
				row.uuid = _starter[key].uuid
			else:
				row.uuid = Ids.imported(key, row)
	if not error: error = validate()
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


func read_file(path: String, migrate_legacy := true) -> bool:
	error = ""
	var incoming: Store = Store.new()
	var index := Store.index_path(path)
	var state
	var legacy := false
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
	elif FileAccess.file_exists(path):
		legacy = true
		state = JSON.parse_string(FileAccess.get_file_as_string(path))
	else: return false
	var previous := data()
	var history := past.duplicate()
	var redo := future.duplicate()
	if not restore_data(state): return false
	if incoming is Project: order_project_rows()
	if legacy and migrate_legacy and not _write(index, incoming, false):
		install(previous)
		past = history
		future = redo
		return false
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
	error = validate()
	if error: return false
	if path.ends_with(".tres"): return _write(path, store, true)
	if path.ends_with(".json"):
		if store is Project: return _write(Store.index_path(path), Store.new(), false)
		return _write(Store.index_path(path), store, false)
	if not store is Project: store = Project.new()
	return _write(path, store, false)
