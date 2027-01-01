extends RefCounted
## One instance per character. Conditions see the pre-modifier values for this evaluation.
const Library := preload("res://game_data/library.gd")
const S := Library.S
var book: Library
var stats := {}
var details := {}
var gear_details := {}
var graph
var sequence := 0
var revision := 0
var inactive := []
var sources := {}
var active_links := []
var effect_params := {}
var grants := []
var pending := {}
var group_reports := {}
var enemy_group_context := {}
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
	group_reports.clear()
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
	var trait_settings: Dictionary = Library.Entries.resolve(book,weapon,"traits").settings if weapon in book.rows else {}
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
	graph = Library.Graph.new(book, actor, weapon, disabled_grants)
	if event.has("rng"):
		graph.rng = event.rng
		target_context.rng = event.rng
	target_context.graph = graph
	# Temporary weapon bonuses must join local and targeted grants before any rounding.
	var temporary_weapon := {}
	for stack in pending.values():
		for fx in stack:
			if fx.stat in inputs or fx.stat in temporary_weapon: continue
			if Library.Owners.mode(book, fx.stat, "Weapons") == "Incompatible": continue
			temporary_weapon[fx.stat] = buffs("Self", fx.stat)
	var request := Library.Targets.prepare(book, target_context, weapon, "Weapons", equipment, temporary_weapon)
	var armour_requests := []
	var ambiguous := {}
	for id in categories + ["action"]:
		if not id: continue
		var row := extra if id == "action" else Library.Owners.effective(book, id)
		if id in unit.armour:
			armour_requests.append(Library.Targets.prepare(book, target_context, id, "Armour", row))
		for learned in row.get("grants", []) + row.get("skills", []):
			if learned not in grants: grants.append(learned)
		if row.get("effects", []):
			var settings: Dictionary = {} if id == "action" else Library.Entries.resolve(book, id, "effects").settings
			for token in row.effects:
				# Deduplicate by shared identity before rolling. Two independent
				# inline entries retain separate identities even with equal fields.
				var fx: String = token
				var params: Dictionary = settings.get(token, {})
				if trait_settings.has(id):
					params = params.merged(Library.Weapons.parameters(book,id,token,trait_settings[id]),true)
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
			var mod := Library.Weapons.modifier_data(book,grant,trait_settings.get(id,{}))
			if mod.get("targeting", {}) or mod.get("recipient", "Wielder") == "Item": continue
			if mod.stat and not inputs.has(mod.stat):
				inactive.append(book.title(grant.id) + " / missing " + book.title(mod.stat))
				continue
			if not mod.stat: continue
			if mod.scope and not mod.scope in tags: mod.unavailable = "Scope tag missing"
			if mod.condition:
				var decision := Library.Timing.evaluate(book,mod,target_context)
				watched.append_array(decision.dependencies)
				if decision.state != 1: mod.unavailable = "Condition unmet"
			if not modifiers.has(mod.stat): modifiers[mod.stat] = []
			var token := "%s/%s/%s" % [id, grant.get("source", id), grant.id]
			modifiers[mod.stat].append([mod, book.title(id) if id != "action" else "Skill", token, grant.id])
	for key in inputs:
		var temporary := buffs("Self", key)
		if temporary: modifiers.get_or_add(key, []).append_array(temporary)
	graph.bind(actor, inputs, modifiers)
	for armour in armour_requests:
		var piece := Library.Targets.calculate(book, armour)
		target_trace.append_array(piece.trace)
		for field in ["weight", "noise", "base_protection"] + S.Armour.RESISTS:
			if not piece.fields[field]: continue
			var stat: String = "armour" if field == "base_protection" else field
			modifiers.get_or_add(stat, []).append([{"operation": "Add", "amount": piece.fields[field]},
				book.title(armour.id), armour.id + "/" + field, armour.id])
	if armour_requests: graph.bind(actor, inputs, modifiers)
	var item_result := Library.Targets.calculate(book, request)
	gear = item_result.fields
	gear_details = item_result.stats
	target_trace.append_array(item_result.trace)
	for key in inputs:
		if not book.rows.has(key) or book.rows[key].kind != "Stats": continue
		var result: Dictionary = graph.resolve(actor, key)
		Library.Targets.annotate(target_trace, key, result)
		details[key] = result
		var notes: Array = ["Base " + str(result.base)] + result.trace
		if result.excess: notes.append("Limit · " + str(result.excess) + " unused")
		sources[key] = "  ·  ".join(notes)
		stats[key] = result.effective
	for line in target_trace:
		if line.has("condition"): watched.append_array(line.condition.dependencies)
	return stats


func buffs(target: String, stat: String) -> Array:
	var result := []
	for id in pending:
		for fx in pending[id]:
			if fx.target != target or fx.stat != stat or fx.interval != 0: continue
			if stat in ["health", "stamina"]: continue # Pools are changed by the event itself.
			var token := "%s/%s" % [id, fx.get("sequence", 0)]
			result.append([fx.merged({"temporary": true}), book.title(id), token, id])
	var ctx := target_context if target == "Self" else enemy_group_context
	var reports := {}
	var grouped := Library.Groups.group_buffs(book,result,ctx,reports)
	if reports: group_reports[[target,stat]] = reports
	else: group_reports.erase([target,stat])
	return grouped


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
		graph = Library.Graph.new(book, "", weapon, disabled_grants)
		if event.has("rng"):
			graph.rng = event.rng
			target_context.rng = event.rng
		target_context.graph = graph
		var weapon_result := Library.Targets.evaluate(book, target_context, weapon, "Weapons", Library.Owners.effective(book, weapon))
		gear = weapon_result.fields
		gear_details = weapon_result.stats
		target_trace = weapon_result.trace
	target_context.skill_fields = move.fields
	var action := Library.Targets.evaluate(book, target_context, move.skill, "Skills", move.fields)
	var base := {"total":gear.base_damage,"calculation":{}}
	for key in gear_details:
		if Library.Owners.policy(book,key).field=="base_damage": base.calculation = gear_details[key]
	var report := Library.Weapons.damage(book,weapon,base,target_context)
	var physical: float = report.total * (1.0 + bonus / 100.0)
	return {"damage_report":report,"weapon": report.total, "bonus": bonus, "actor_damage": physical,
		"skill": move.skill, "scale": action.fields.damage_scale, "cost": action.fields.cost,
		"trace": target_trace + action.trace, "calculations": action.stats,
		"damage": report.total * clampf(action.fields.damage_scale * (1.0 + bonus / 100.0), 0, 300) / 100.0}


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
		var refreshed: int = stack[0].get("sequence", 0) if stack and fx.stacking == "Refresh" else 0
		if stack.size() > 0:
			if fx.stacking == "Unique": continue
			if fx.stacking == "Keep strongest" and absf(stack[0].amount) > absf(fx.amount): continue
			if fx.stacking != "Stack": stack.clear()
			elif stack.size() >= fx.max_stacks: stack.pop_front()
		if refreshed:
			fx.sequence = refreshed
		else:
			sequence += 1
			fx.sequence = sequence
		fx.id = id
		fx.remaining = fx.duration
		fx.wait = fx.interval
		if fx.duration > 0:
			stack.append(fx)
			pending[id] = stack
			if not fx.interval: revision += 1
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
			if fx.remaining <= 0.00001:
				stack.erase(fx)
				if not fx.interval: revision += 1
		if stack.is_empty(): pending.erase(id)
	return results


# Standalone target without a character sheet (e.g. the enemy in Playtest).
func adjusted(target: String, stat: String, base: float) -> float:
	var mods := buffs(target, stat)
	if target == "Self" and details.has(stat) and is_equal_approx(base, stats[stat]):
		var owner: String = details[stat].owner
		var copy := Library.Graph.new(book, owner, graph.weapon, disabled_grants)
		copy.bases = graph.bases
		copy.grants = graph.grants.duplicate()
		copy.grants[owner] = graph.grants[owner].duplicate()
		var pairs: Array = graph.grants[owner].get(stat, [])
		copy.grants[owner][stat] = pairs.filter(func(pair): return not pair[0].get("temporary", false)) + mods
		return copy.resolve(owner, stat).effective
	if not mods: return base
	return Library.Owners.apply(book, stat, base, mods).effective
