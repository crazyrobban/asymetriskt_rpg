extends RefCounted
## One instance per character. Conditions see the pre-modifier values for this evaluation.
const Library := preload("res://game_data/library.gd")
const S := Library.S
var book: Library
var stats := {}
var details := {}
var inactive := []
var sources := {}
var active_links := []
var effect_params := {}
var grants := []
var pending := {}
var effect_sources := {}
var target_context := {}
var target_trace := []
var disabled_grants := []
var watched := []
var gear := {}
var rng := RandomNumberGenerator.new()


func _init(data: Library) -> void:
	book = data


func allowed(condition: String, context: Dictionary) -> bool:
	return Library.Local.allowed(book, condition, context)


func compute(actor: String, weapon: String, context: Dictionary = {}, extra: Dictionary = {}, skill := "", slot := "", event := {}) -> Dictionary:
	var unit := book.values(actor)
	var equipment := Library.Owners.effective(book, weapon)
	stats.clear()
	details.clear()
	inactive.clear()
	sources.clear()
	grants.clear()
	active_links.clear()
	effect_params.clear()
	effect_sources.clear()
	var categories: Array = [actor, weapon, unit.stat_set, unit.race, unit.class_id, unit.subclass]
	categories.append_array(unit.traits + unit.perks + unit.armour + unit.accessories)
	for trait_id in equipment.get("traits", []):
		if trait_id not in categories: categories.append(trait_id)
	var tags: Array = equipment.get("tags", []).duplicate()
	tags.append_array(extra.get("tags", []))
	for piece in unit.armour:
		var armour := Library.Owners.effective(book, piece)
		tags.append_array(armour.tags)
		for trait_id in armour.traits:
			if trait_id not in categories: categories.append(trait_id)
	var inputs: Dictionary = context.duplicate()
	for k in book.stat_ids():
		var resolved := Library.Owners.resolve(book, actor, k)
		if not resolved.active:
			inputs.erase(k)
			continue
		if not inputs.has(k): inputs[k] = resolved.base
	target_context = Library.Targets.context(book, actor, weapon, skill, slot, inputs)
	target_context.disabled = disabled_grants
	target_context.skill_fields = extra
	for key in ["target","target_inputs","start","direction"]:
		if event.has(key): target_context[key] = event[key]
	target_trace.clear()
	watched.clear()
	var modifiers := Library.Targets.collect(book, target_context, actor, "Characters", target_trace)
	var item_result := Library.Targets.evaluate(book, target_context, weapon, "Weapons", equipment)
	gear = item_result.fields
	target_trace.append_array(item_result.trace)
	var ambiguous := {}
	for id in categories + ["action"]:
		if not id: continue
		var row := extra if id == "action" else Library.Owners.effective(book, id)
		if id in unit.armour:
			row = Library.Targets.evaluate(book, target_context, id, "Armour", row).fields
			for field in ["weight", "noise", "base_protection"] + S.Armour.RESISTS:
				if not row[field]: continue
				var stat: String = "armour" if field == "base_protection" else field
				if not modifiers.has(stat): modifiers[stat] = []
				modifiers[stat].append([{"operation": "Add", "amount": row[field]}, book.title(id)])
		for learned in row.get("grants", []) + row.get("skills", []):
			if learned not in grants: grants.append(learned)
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
				if fx not in active_links:
					active_links.append(fx)
					effect_sources[fx] = skill if id == "action" else id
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
			if mod.get("targeting", {}) or mod.get("recipient", "Wielder") == "Item": continue
			if mod.stat and not inputs.has(mod.stat):
				inactive.append(book.title(grant.id) + " / missing " + book.title(mod.stat))
				continue
			if not mod.stat or (mod.scope and not mod.scope in tags): continue
			if mod.condition:
				var decision := Library.Timing.evaluate(book,mod,target_context)
				watched.append_array(decision.dependencies)
				if decision.state != 1: continue
			if not modifiers.has(mod.stat): modifiers[mod.stat] = []
			modifiers[mod.stat].append([mod, book.title(id) if id != "action" else "Skill"])
	for key in inputs:
		if book.rows.has(key) and book.rows[key].kind == "Stats": _stat(key, inputs, modifiers)
	for line in target_trace:
		if line.has("condition"): watched.append_array(line.condition.dependencies)
	return stats


func _stat(key: String, base: Dictionary, mods: Dictionary) -> float:
	if stats.has(key): return stats[key]
	var spec := book.values(key)
	var n: float = base[key]
	var notes := PackedStringArray(["Base " + str(n)])
	if spec.derived_from and base.has(spec.derived_from):
		n += _stat(spec.derived_from, base, mods) * spec.multiplier
		notes.append(book.title(spec.derived_from) + " × " + str(spec.multiplier))
	var result := Library.Owners.apply(book, key, n, mods.get(key, []))
	details[key] = result
	notes.append_array(PackedStringArray(result.trace))
	if result.excess: notes.append("Limit · " + str(result.excess) + " unused")
	sources[key] = "  ·  ".join(notes)
	stats[key] = result.effective
	return stats[key]


# Contextual preview. Do not assign the weapon, edit a skill or save the result.
func begin_attack(actor: String, weapon: String, slot: String, inputs := {}, target := "", target_inputs := {}) -> Dictionary:
	var move: Dictionary = book.slots(weapon).get(slot,{})
	if not move: return {}
	var ctx := Library.Targets.context(book,actor,weapon,move.skill,slot,inputs)
	ctx.target = target
	ctx.target_inputs = target_inputs
	ctx.skill_fields = move.fields
	return ctx.duplicate(true)


func attack(actor: String, weapon: String, slot: String, event := {}) -> Dictionary:
	# A projectile keeps its original owner, source and slot after a weapon swap.
	if event.has("start"):
		actor = event.start.actor
		weapon = event.start.weapon
		slot = event.start.slot
	var move: Dictionary = book.slots(weapon).get(slot, {})
	if not move: return {}
	var bonus := 0.0
	if actor:
		compute(actor, weapon, event.get("inputs",{}), move.fields, move.skill, slot, event)
		bonus = stats.get("bonus_damage", 0.0)
	else:
		target_context = Library.Targets.context(book, "", weapon, move.skill, slot)
		target_context.disabled = disabled_grants
		var weapon_result := Library.Targets.evaluate(book, target_context, weapon, "Weapons", Library.Owners.effective(book, weapon))
		gear = weapon_result.fields
		target_trace = weapon_result.trace
	target_context.skill_fields = move.fields
	var action := Library.Targets.evaluate(book, target_context, move.skill, "Skills", move.fields)
	var physical: float = gear.base_damage * (1.0 + bonus / 100.0)
	return {"weapon": gear.base_damage, "bonus": bonus, "actor_damage": physical,
		"skill": move.skill, "scale": action.fields.damage_scale, "cost": action.fields.cost,
		"trace": target_trace + action.trace,
		"damage": gear.base_damage * clampf(action.fields.damage_scale * (1.0 + bonus / 100.0), 0, 300) / 100.0}


func trigger(event: String, context: Dictionary) -> Array:
	var results: Array = []
	for id in active_links:
		var fx := Library.Owners.effective(book, id)
		fx.merge(effect_params.get(id, {}), true)
		var ctx := {"inputs":context}
		if target_context:
			ctx = target_context.merged({"direction": "Self" if fx.target == "Self" else "Outgoing", "inputs": context, "source": effect_sources.get(id, target_context.weapon)}, true)
			fx = Library.Targets.evaluate(book, ctx, id, "Effects", fx).fields
		if not fx.trigger or book.values(fx.trigger).event != event or Library.Conditions.check_id(book,fx.condition,ctx).state != 1: continue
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
