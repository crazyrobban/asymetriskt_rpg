extends RefCounted
## One instance per character. Conditions see the pre-modifier values for this evaluation.
const Library := preload("res://game_data/library.gd")
const S := Library.S
var book: Library
var stats := {}
var sources := {}
var active_links := []
var effect_params := {}
var grants := []
var pending := {}
var rng := RandomNumberGenerator.new()


func _init(data: Library) -> void:
	book = data


func allowed(condition: String, context: Dictionary) -> bool:
	return Library.Local.allowed(book, condition, context)


func compute(actor: String, weapon: String, context: Dictionary = {}, extra: Dictionary = {}) -> Dictionary:
	var unit := book.values(actor)
	var equipment := book.values(weapon)
	stats.clear()
	sources.clear()
	grants.clear()
	active_links.clear()
	effect_params.clear()
	var categories: Array = [actor, weapon, unit.stat_set, unit.race, unit.class_id, unit.subclass]
	categories.append_array(unit.traits + unit.perks + unit.armour + unit.accessories)
	for trait_id in equipment.get("traits", []):
		if trait_id not in categories: categories.append(trait_id)
	var tags: Array = equipment.get("tags", []).duplicate()
	tags.append_array(extra.get("tags", []))
	for piece in unit.armour:
		var gear := book.values(piece)
		tags.append_array(gear.tags)
		for trait_id in gear.traits:
			if trait_id not in categories: categories.append(trait_id)
	var inputs: Dictionary = context.duplicate()
	for k in book.ids("Stats"):
		if not inputs.has(k): inputs[k] = book.values(k).base
	var modifiers: Dictionary = {}
	var ambiguous := {}
	for id in categories + ["action"]:
		if not id: continue
		var row := extra if id == "action" else book.values(id)
		if id in unit.armour:
			for field in ["weight", "noise", "base_protection"] + S.Armour.RESISTS:
				if not row[field]: continue
				var stat: String = "armour" if field == "base_protection" else field
				if not modifiers.has(stat): modifiers[stat] = []
				modifiers[stat].append([{"operation": "Add", "amount": row[field]}, book.title(id)])
		for skill in row.get("grants", []) + row.get("skills", []):
			if skill not in grants: grants.append(skill)
		if row.get("effects", []):
			var settings: Dictionary = {} if id == "action" else Library.Entries.resolve(book, id, "effects").settings
			for token in row.effects:
				# Deduplicate by shared identity before rolling. Two independent
				# inline entries retain separate identities even with equal fields.
				var fx: String = token
				var params: Dictionary = settings.get(token, {})
				if token.begins_with("@"):
					var use := book.record(token)
					if use.shared:
						fx = use.shared
						params = use.fields.merged(params, true)
				if fx not in active_links: active_links.append(fx)
				Library.Entries.combine(effect_params, ambiguous, fx, params)
		if not row.get("modifiers", []): continue
		var grants_here := []
		if id == "action":
			for target in row.modifiers: grants_here.append({"id": target, "params": {}})
		else:
			grants_here = Library.Entries.resolve(book, id, "modifiers").active
		for grant in grants_here:
			var mod := book.values(grant.id)
			mod.merge(grant.params, true)
			if not mod.stat or (mod.scope and not mod.scope in tags) or not allowed(mod.condition, inputs): continue
			if not modifiers.has(mod.stat): modifiers[mod.stat] = []
			modifiers[mod.stat].append([mod, book.title(id) if id != "action" else "Skill"])
	for key in inputs:
		if book.rows.has(key) and book.rows[key].kind == "Stats": _stat(key, inputs, modifiers)
	return stats


func _stat(key: String, base: Dictionary, mods: Dictionary) -> float:
	if stats.has(key): return stats[key]
	var spec := book.values(key)
	var n: float = base[key]
	var notes := PackedStringArray(["Base " + str(n)])
	if spec.derived_from:
		n += _stat(spec.derived_from, base, mods) * spec.multiplier
		notes.append(book.title(spec.derived_from) + " × " + str(spec.multiplier))
	if spec.modifiable and mods.has(key):
		var pct := 0.0
		for op in S.OPS:
			for pair in mods[key]:
				var m: Dictionary = pair[0]
				if m.operation != op: continue
				notes.append("%s   %s %s" % [pair[1], op, str(m.amount)])
				if op == "Percent": pct += m.amount
				else: n = Library.change(n, op, m.amount)
			if op == "Percent": n *= 1.0 + pct / 100.0
	sources[key] = "  ·  ".join(notes)
	stats[key] = clampf(n, spec.minimum, spec.maximum)
	return stats[key]


func trigger(event: String, context: Dictionary) -> Array:
	var results: Array = []
	for id in active_links:
		var fx := book.values(id)
		fx.merge(effect_params.get(id, {}), true)
		if not fx.trigger or book.values(fx.trigger).event != event or not allowed(fx.condition, context): continue
		if fx.chance <= 0 or (fx.chance < 100 and rng.randf() * 100 >= fx.chance): continue
		var stack: Array = pending.get(id, [])
		if stack.size() > 0:
			if fx.stacking == "Unique": continue
			if fx.stacking == "Keep strongest" and absf(stack[0].amount) > absf(fx.amount): continue
			if fx.stacking != "Stack": stack.clear()
			elif stack.size() >= fx.max_stacks: stack.pop_front()
		fx.id = id
		fx.remaining = fx.duration
		fx.wait = fx.interval
		if fx.duration > 0:
			stack.append(fx)
			pending[id] = stack
		if fx.interval == 0 or fx.duration == 0: results.append(fx)
	return results


func advance(seconds: float) -> Array:
	var results: Array = []
	for id in pending.keys():
		var stack: Array = pending[id]
		for fx in stack.duplicate():
			fx.wait -= minf(seconds, fx.remaining)
			fx.remaining -= seconds
			if fx.interval > 0:
				while fx.wait <= 0.00001:
					results.append(fx)
					fx.wait += fx.interval
			if fx.remaining <= 0.00001: stack.erase(fx)
		if stack.is_empty(): pending.erase(id)
	return results


# Temporary buffs are evaluated over the current value and disappear cleanly
# on expiry. Interval effects instead deliver individual ticks in advance().
func adjusted(target: String, stat: String, base: float) -> float:
	var result := base
	for stack in pending.values():
		for fx in stack:
			if fx.target == target and fx.stat == stat and fx.interval == 0:
				result = Library.change(result, fx.operation, fx.amount)
	return result
