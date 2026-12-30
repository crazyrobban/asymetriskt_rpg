extends RefCounted
## Rules live on Stats. Owners store only explicit additions, exceptions and
## source choices. Nothing here writes a preview or a runtime value to a row.
const S := preload("res://game_data/schema.gd")
const MODES := ["Incompatible", "Universal", "Optional", "Granted"]
const ROUNDING := ["None", "Nearest", "Down", "Up"]
const OWNERS := ["Characters", "Weapon types", "Weapons", "Armour types", "Armour", "Materials",
	"Accessories", "Consumables", "Skills", "Effects", "Traits", "Perks", "Races", "Classes",
	"Subclasses", "Conditions", "Animations", "Combat rules", "Resource pools", "Progression",
	"Behaviour", "Strategies", "Personalities", "Perception", "Stat sets", "Movesets", "Skill pools",
	"Proficiency", "Modifiers", "Triggers", "Tags"]
const TYPES := ["Weapons", "Weapon types"]


static func policy(book, stat: String) -> Dictionary:
	var data: Dictionary = book.values(stat)
	# Legacy character stat limits were also effective limits. Preserve them.
	var result := {"modes": {"Characters": "Universal"}, "field": "", "inherit": true,
		"overrides": true, "whole": false, "increment": 0.1, "decimals": 2, "rounding": "None",
		"floor": data.minimum, "ceiling": data.maximum}
	for key in book.lineage(stat):
		result.merge(book.rows[key].get("stat_config", {}), true)
	# A derived definition has its own identity and cannot steal a field binding.
	result.field = book.rows[stat].get("stat_config", {}).get("field", "")
	return result


static func configure(book, stat: String, changes: Dictionary) -> void:
	var cfg: Dictionary = book.rows[stat].get_or_add("stat_config", {})
	cfg.merge(changes.duplicate(true), true)


static func mode(book, stat: String, kind: String) -> String:
	return policy(book, stat).modes.get(kind, "Incompatible")


static func builtin(book, stat: String) -> bool:
	var row: Dictionary = book.rows[stat]
	return row.kind == "Stats" and (row.uuid == book.Ids.original(stat) or row.get("stat_config", {}).get("field", "") != "")


# Existing numeric fields remain authoritative. Materialise a shared editor
# definition on demand, leaving old libraries and version 7 backups intact.
static func register_field(book, kind: String, key: String) -> String:
	if kind not in OWNERS: return ""
	var spec = book.properties(kind).get(key)
	if not spec or not spec.numeric: return ""
	for id in book.stat_ids():
		var cfg := policy(book, id)
		if cfg.field == key and cfg.modes.has(kind): return id
	var kinds := TYPES if kind in TYPES else [kind]
	var modes := {}
	for owner in kinds: modes[owner] = "Universal"
	var title := key.capitalize() if key != "mass" else "Weight"
	var stat: String = book.create("Stats", title)
	if not stat: return ""
	book.rows[stat].fields = {"base": spec.default_value, "minimum": spec.minimum, "maximum": spec.maximum,
		"category": kind, "unit": spec.unit}
	configure(book, stat, {"modes": modes, "field": key, "increment": spec.step,
		"floor": null, "ceiling": null, "decimals": 0 if spec.step >= 1 else 2})
	return stat


static func _number(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(x)


static func structure(book, id: String) -> String:
	var row: Dictionary = book.rows[id]
	if row.has("stat_config"):
		if row.kind != "Stats" or not row.stat_config is Dictionary: return "Invalid stat configuration"
		var cfg: Dictionary = row.stat_config
		for k in cfg:
			var value = cfg[k]
			match k:
				"modes":
					if not value is Dictionary: return "Invalid stat owners"
					for owner in value:
						if owner not in OWNERS or value[owner] not in MODES: return "Unknown stat owner or mode"
				"whole", "inherit", "overrides":
					if not value is bool: return "Invalid stat permission"
				"field":
					if not value is String: return "Invalid field binding"
				"decimals":
					if not value is int or value < 0 or value > 8: return "Invalid display precision"
				"increment":
					if not _number(value) or value <= 0: return "Invalid editing increment"
				"rounding":
					if value not in ROUNDING: return "Invalid rounding"
				"floor", "ceiling":
					if value != null and not _number(value): return "Invalid effective limit"
				_: return "Unknown stat setting " + str(k)
	if not row.get("stat_entries", {}) is Dictionary: return "Invalid stat entries"
	for stat in row.get("stat_entries", {}):
		if not book.rows.has(stat) or book.rows[stat].kind != "Stats" or row.kind not in OWNERS: return "Unknown owned stat"
		var entry = row.stat_entries[stat]
		if not entry is Dictionary: return "Invalid stat assignment"
		for k in entry:
			match k:
				"value":
					if not _number(entry[k]): return "Invalid stat value"
				"source":
					if not book.Ids.valid(entry[k]): return "Invalid stat source"
				"add", "required", "disabled", "grant":
					if not entry[k] is bool: return "Invalid stat flag"
				_: return "Unknown stat flag"
		if entry.get("grant", false) and row.kind not in ["Traits", "Perks"]: return "Only traits and perks supply stat grants"
		if entry.has("source") and entry.has("value"): return "Choose a source or a local value"
		if entry.get("required", false) and not entry.get("grant", false) and row.kind != "Weapon types": return "Only weapon types can require extra stats"
	return ""


static func rule_error(book, stat: String) -> String:
	var cfg := policy(book, stat)
	var data: Dictionary = book.values(stat)
	if data.minimum > data.maximum: return "Base minimum exceeds maximum"
	if cfg.floor != null and cfg.ceiling != null and cfg.floor > cfg.ceiling: return "Effective minimum exceeds maximum"
	if cfg.whole and cfg.rounding == "None": return "Choose how to round whole numbers"
	if cfg.whole:
		for value in [cfg.floor, cfg.ceiling, data.minimum, data.maximum]:
			if value != null and value != roundf(value): return "Use whole number limits"
	if not valid_base(data.base, data, cfg): return "Default is outside the permitted base values"
	if cfg.field:
		if not cfg.modes: return "Missing built-in owner"
		for kind in cfg.modes:
			var spec = book.properties(kind).get(cfg.field)
			if not spec or not spec.numeric or cfg.modes[kind] != "Universal": return "Invalid built-in field"
			if data.minimum < spec.minimum or data.maximum > spec.maximum: return "Outside the supported field range"
			for other in book.stat_ids():
				if other == stat: continue
				var peer := policy(book, other)
				if peer.field == cfg.field and peer.modes.has(kind): return "Duplicate field binding"
	if builtin(book, stat) and not cfg.field and cfg.modes.get("Characters") != "Universal":
		return "Built-in character stats must remain universal"
	return ""


static func valid_base(value: float, data: Dictionary, cfg: Dictionary) -> bool:
	return value >= data.minimum and value <= data.maximum and (not cfg.whole or value == roundf(value))


static func finish(value: float, cfg: Dictionary) -> Dictionary:
	var rounded := value
	match cfg.rounding:
		"Nearest": rounded = roundf(value)
		"Down": rounded = floorf(value)
		"Up": rounded = ceilf(value)
	var effective := rounded
	if cfg.floor != null: effective = maxf(effective, cfg.floor)
	if cfg.ceiling != null: effective = minf(effective, cfg.ceiling)
	return {"calculated": value, "rounded": rounded, "effective": effective,
		"excess": rounded - effective, "display": String.num(effective, cfg.decimals)}


static func assign(book, id: String, stat: String, changes: Dictionary) -> void:
	var row: Dictionary = book.rows[id]
	var entries: Dictionary = row.get_or_add("stat_entries", {})
	var entry: Dictionary = entries.get_or_add(stat, {})
	for k in changes:
		if changes[k] == null or (changes[k] is bool and not changes[k]): entry.erase(k)
		else: entry[k] = changes[k]
	if not entry: entries.erase(stat)
	if not entries: row.erase("stat_entries")


static func edit(book, id: String, stat: String, value: float) -> void:
	var cfg := policy(book, stat)
	if cfg.field:
		var spec = book.properties(book.rows[id].kind).get(cfg.field)
		if spec and spec.step >= 1: value = roundf(value)
		var inherited := resolve(book, id, stat, true)
		if is_equal_approx(value, inherited.base): book.reset_field(id, cfg.field)
		else: book.rows[id].fields[cfg.field] = value
		return
	var base := resolve(book, id, stat, true)
	assign(book, id, stat, {"value": null if base.error == "" and is_equal_approx(base.base, value) else value, "source": null})


static func _grants(book, id: String, stat: String) -> Dictionary:
	var sources := {}
	if not book.properties(book.rows[id].kind).has("traits"): return sources
	var data: Dictionary = book.values(id)
	for trait_id in data.get("traits", []) + data.get("perks", []):
		for owner in book.lineage(trait_id):
			var entry: Dictionary = book.rows[owner].get("stat_entries", {}).get(stat, {})
			if entry.get("grant", false): sources[trait_id] = entry
	return sources

# A grant without a value supplies availability only. Equal bases agree,
# conflicting bases need an explicit source or a local override.
static func resolve(book, id: String, stat: String, skip_local := false) -> Dictionary:
	var row: Dictionary = book.rows[id]
	var cfg := policy(book, stat)
	var data: Dictionary = book.values(stat)
	var availability: String = cfg.modes.get(row.kind, "Incompatible")
	var own: Dictionary = row.get("stat_entries", {}).get(stat, {})
	var result := {"active": false, "required": availability == "Universal", "base": data.base, "origin": stat,
		"error": "", "sources": {}, "inactive": false, "local": false, "mode": availability, "disabled": false}
	if availability == "Incompatible":
		if own and not own.get("grant", false): result.error = "Incompatible owner"
		return result
	var active: bool = result.required
	var base = data.base
	var origin := stat
	var chain: Array = book.lineage(id) if cfg.inherit else [id]
	var chosen := ""
	for owner in chain:
		var parent: Dictionary = book.rows[owner]
		var entry: Dictionary = parent.get("stat_entries", {}).get(stat, {})
		if entry.get("grant", false): continue
		var adding: bool = entry.get("add", false) or entry.get("required", false)
		if adding:
			if availability == "Granted" and owner == id: result.error = "Requires a granting source"
			active = true
			result.disabled = false
		if entry.get("required", false): result.required = true
		if entry.get("disabled", false):
			if result.required: result.error = "A required stat cannot be disabled"
			else:
				active = false
				result.disabled = true
		if skip_local and owner == id: continue
		if entry.has("source"): chosen = entry.source
		var stored = parent.fields.get(cfg.field) if cfg.field else entry.get("value")
		if stored != null:
			if owner == id:
				result.local = true
				if not cfg.overrides and (owner != chain[0] or not adding): result.error = "Local overrides are disabled"
				continue
			base = stored
			origin = owner
	if cfg.field and row.kind == "Armour" and cfg.inherit:
		var inherited := S.Armour.resolve(book, id, cfg.field)
		if inherited.sources.has(cfg.field): base = inherited.data[cfg.field]
	if origin != stat: result.sources[origin] = base
	var grants := _grants(book, id, stat)
	result.grants = grants.keys()
	for grant in grants:
		var source: Dictionary = grants[grant]
		active = true
		if source.get("required", false): result.required = true
		if source.has("value"): result.sources[grant] = source.value
	if result.required and result.disabled: result.error = "A required stat cannot be disabled"
	if result.disabled and not result.required: active = false
	result.active = active
	result.inactive = not active and (own.has("value") or own.has("source"))
	if not active:
		if own.has("value"): result.base = own.value
		return result
	if result.local:
		base = row.fields[cfg.field] if cfg.field else own.value
		origin = id
	elif chosen:
		var found := false
		for source in result.sources:
			if book.rows[source].uuid == chosen:
				origin = source
				base = result.sources[source]
				found = true
		if not found: result.error = "Choose an available base source"
	elif result.sources:
		origin = result.sources.keys()[0]
		base = result.sources[origin]
		for value in result.sources.values():
			if not is_equal_approx(base, value): result.error = "Conflicting base values"
	if not valid_base(base, data, cfg): result.error = "Base value outside permitted limits"
	result.base = base
	result.origin = origin
	return result


static func state(book, id: String) -> Dictionary:
	var result := {}
	var row: Dictionary = book.rows[id]
	for stat in book.stat_ids():
		if not book.rows[stat].has("stat_config") and not row.get("stat_entries", {}).has(stat): continue
		var item := resolve(book, id, stat)
		if item.active or item.inactive or item.disabled or item.error: result[stat] = item
	return result


static func contributions(book, id: String, stat: String) -> Array:
	var result := []
	if not book.properties(book.rows[id].kind).has("modifiers"): return result
	for grant in book.Entries.resolve(book, id, "modifiers").active:
		var mod: Dictionary = book.values(grant.id).merged(grant.params, true)
		if mod.get("targeting", {}) or mod.stat != stat or mod.get("recipient", "Wielder") != "Item": continue
		var data: Dictionary = book.values(id)
		if mod.scope and mod.scope not in data.get("tags", []): continue
		if mod.condition and not book.Local.allowed(book, mod.condition, data): continue
		result.append([mod, book.title(grant.id)])
	return result


static func apply(book, stat: String, base: float, mods: Array) -> Dictionary:
	var cfg := policy(book, stat)
	var n := base
	var trace := []
	if book.values(stat).modifiable:
		for op in S.OPS:
			var pct := 0.0
			for pair in mods:
				var m: Dictionary = pair[0]
				if m.operation != op: continue
				trace.append("%s   %s %s" % [pair[1], op, str(m.amount)])
				if op == "Percent": pct += m.amount
				else: n = book.change(n, op, m.amount)
			if op == "Percent": n *= 1.0 + pct / 100.0
	var result := finish(n, cfg)
	result.trace = trace
	return result


static func inspect(book, id: String, stat: String) -> Dictionary:
	var item := resolve(book, id, stat)
	if not item.active: return item
	var mods := contributions(book, id, stat)
	if mods and not book.values(stat).modifiable: item.error = "Modifiers are disabled"
	item.merge(apply(book, stat, item.base, mods))
	return item


static func effective(book, id: String) -> Dictionary:
	var result: Dictionary = book.values(id)
	if not book.rows.has(id): return result
	for stat in book.stat_ids():
		if not book.rows[stat].has("stat_config"): continue
		var cfg := policy(book, stat)
		if not cfg.field or not result.has(cfg.field) or not cfg.modes.has(book.rows[id].kind): continue
		var item := inspect(book, id, stat)
		if item.active and not item.error: result[cfg.field] = item.effective
	return result


static func problems(book, id: String) -> Array:
	var result := []
	var row: Dictionary = book.rows[id]
	if row.kind == "Stats":
		var issue := rule_error(book, id)
		if issue: result.append(issue)
		return result
	for token in row.get("local_entries", {}):
		if row.local_entries[token].kind != "Modifiers": continue
		var mod: Dictionary = book.values(token)
		if mod.stat and book.rows.has(mod.stat) and not book.values(mod.stat).modifiable:
			result.append("Modifiers disabled on " + book.title(mod.stat))
	for stat in state(book, id):
		var item := inspect(book, id, stat)
		if item.error: result.append(book.title(stat) + " / " + item.error)
	for stat in row.get("stat_entries", {}):
		var entry: Dictionary = row.stat_entries[stat]
		if entry.get("grant", false) and entry.has("value") and not valid_base(entry.value, book.values(stat), policy(book, stat)):
			result.append(book.title(stat) + " / grant outside limits")
	if row.kind == "Modifiers":
		var mod: Dictionary = book.values(id)
		if mod.stat and book.rows.has(mod.stat) and not book.values(mod.stat).modifiable: result.append("Modifiers disabled on " + book.title(mod.stat))
	return result


static func links(book, id: String) -> Array:
	var row: Dictionary = book.rows[id]
	var result: Array = row.get("stat_entries", {}).keys()
	if row.kind not in OWNERS: return result
	for stat in book.stat_ids():
		if not book.rows[stat].has("stat_config"): continue
		if mode(book, stat, row.kind) == "Universal" and stat not in result: result.append(stat)
	return result


static func impact(book, stat: String) -> Array:
	var users := []
	for id in book.rows:
		if book.rows[id].kind not in OWNERS: continue
		var item := resolve(book, id, stat)
		if item.active or item.error: users.append({"id": id, "item": item})
	return users


static func correction(book, stat: String, value: float, scale: float) -> float:
	var data: Dictionary = book.values(stat)
	var next := clampf(value * scale, data.minimum, data.maximum)
	return roundf(next) if policy(book, stat).whole else next


static func correct(book, stat: String, users: Array, scale := 1.0) -> void:
	for user in users:
		var id: String = user.id
		var item: Dictionary = user.item
		if item.error != "Base value outside permitted limits" or not item.local: continue
		edit(book, id, stat, correction(book, stat, item.base, scale))
