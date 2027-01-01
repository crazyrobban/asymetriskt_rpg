extends RefCounted
## Matching and evaluation are separate from timers, target state and application.
const Math := preload("res://game_data/stack_math.gd")
const KIND := "Stacking groups"


static func signature(fx: Dictionary) -> Dictionary:
	var delta: float = -fx.amount if fx.operation == "Subtract" else fx.amount
	return {"stat":fx.stat, "direction":"Reduction" if delta < 0 else "Increase",
		"basis":"Percent" if fx.operation == "Percent" else "Points"}


static func compatible(group: Dictionary, fx: Dictionary) -> bool:
	if fx.operation not in ["Add","Subtract","Percent"] or fx.get("stage","Automatic") == "Final": return false
	if fx.stat in ["health","stamina"]: return false
	if fx.has("duration") and (fx.duration <= 0 or fx.interval > 0): return false
	var fields := signature(fx)
	return group.stat == fields.stat and group.direction == fields.direction and group.basis == fields.basis


static func is_slow(group: Dictionary) -> bool:
	return group.stat == "movement_speed" and group.direction == "Reduction"


static func unit(book, group: Dictionary) -> String:
	return "%" if group.basis == "Percent" else book.values(group.stat).get("unit", "pts")


static func issue(book, group: Dictionary, check_examples := true) -> String:
	if book.record(group.stat).get("kind") != "Stats": return "Choose a stat."
	if group.stat in ["health","stamina"]: return "Use a continuous stat. Pool changes are immediate."
	if group.selection:
		var selection: Dictionary = book.values(group.selection)
		if selection.get("targeting",{}).get("kind") != "Effects": return "Choose an Effects selection."
		var bad: String = book.Selections.issue(book, selection)
		if bad: return bad
	if group.method in ["Remaining percentage", "Boost strongest"] and unit(book,group) != "%":
		return "Choose percentage values for this method."
	if group.method == "Custom":
		if group.formula:
			var data: Dictionary = book.values(group.formula)
			for key in ["input_unit","output_unit"]:
				if data.get(key) not in ["Any",unit(book,group)]: return "Incompatible formula units."
		if check_examples:
			var program := Math.program(book, group)
			if program.error: return program.error
			# A domain-specific formula may reject one example but accept others.
			# Only probe local expressions during review, never in the live calculation.
			if not group.formula:
				var failure := ""
				for amounts in [[40.0,20.0],[1.0],[0.25,0.15,0.1],[100.0,50.0]]:
					var examples := []
					for i in amounts.size():
						examples.append({"token":str(i),"amount":amounts[i]})
					failure = Math.combine(book,group,examples).error
					if not failure: break
				if failure: return "Local formula failed all review examples · " + failure
	for key in Math.SETTINGS:
		if key == "max_count" and group.max_count_max < 1: return "Allow at least one active value."
		if group[key + "_min"] > group[key + "_max"]: return "Check the safety limits for " + key.capitalize()
	return Math.order_issue(group.rank_by)


static func validate(book, draft: bool) -> String:
	var groups: Array = book.ids(KIND)
	for id in groups:
		var group: Dictionary = book.values(id)
		for key in group.rank_by:
			if key not in Math.RANKS: return "Unknown stacking priority."
		if not draft:
			var failure := issue(book, group)
			if failure: return book.title(id) + " / " + failure
	if draft: return ""
	for id in book.rows:
		var row: Dictionary = book.rows[id]
		var effects := [id] if row.kind == "Effects" else []
		for token in row.get("local_entries", {}):
			if book.record(token).kind == "Effects": effects.append(token)
		for key in effects:
			var result := find_group(book, key, book.values(key))
			if result.error: return book.title(id) + " / " + result.error
	return ""


static func _match(book, group: Dictionary, id: String, fx: Dictionary) -> Dictionary:
	var result := {"weight":0, "why":"Same stat, direction and units"}
	if group.match_tag:
		if group.match_tag not in fx.get("tags",[]): return {}
		result.weight += 1
		result.why += " · " + book.title(group.match_tag)
	if group.selection:
		if not fx.has("duration"): return {}
		var rule: Dictionary = book.values(group.selection)
		if rule.get("targeting",{}).get("kind") != "Effects": return {}
		var ref: String = book.record(id).get("shared","")
		var verdict: Dictionary = book.Selections.check(book, group.selection, ref if ref else id, {})
		if verdict.state != "Applied": return {}
		result.weight += 2
		for entry in rule.targeting.include:
			if entry.has("id") and entry.id == book.record(ref if ref else id).uuid:
				result.weight += 4
				break
		result.why += " · " + book.title(group.selection) + " · " + verdict.reason
	return result


static func find_group(book, id: String, fx: Dictionary) -> Dictionary:
	var out := {"id":"", "error":"", "reason":"No compatible group", "ties":[]}
	if fx.assignment == "Excluded":
		out.reason = "Excluded from stacking groups"
		return out
	if fx.assignment == "Manual":
		if not fx.stack_group or book.record(fx.stack_group).get("kind") != KIND or not compatible(book.values(fx.stack_group),fx):
			out.error = "Choose a compatible stacking group for " + book.title(id)
		else:
			out.id = fx.stack_group
			out.reason = "Manual assignment"
		return out
	var tied := []
	var best := -1
	var priority := 0
	for key in book.ids(KIND):
		var g: Dictionary = book.values(key)
		if not compatible(g,fx): continue
		var candidate := _match(book,g,id,fx)
		if not candidate: continue
		if candidate.weight < best or (candidate.weight == best and g.match_priority < priority): continue
		if candidate.weight > best or g.match_priority > priority:
			tied.clear()
			out.reason = candidate.why
			best = candidate.weight
			priority = g.match_priority
		tied.append(key)
	if tied.size() == 1: out.id = tied.front()
	if tied.size() > 1:
		out.ties = tied
		out.error = "Equal matches for " + book.title(id) + " · " + ", ".join(tied.map(book.title)) + ". Set matching priority or assign manually."
	return out


static func affected(book, group_id: String) -> Array:
	var result := []
	for id in book.ids("Effects"):
		var membership := find_group(book,id,book.values(id))
		if membership.id == group_id or group_id in membership.ties:
			result.append({"id":id, "reason":membership.error if membership.error else membership.reason, "conflict":not membership.error.is_empty()})
	return result


static func blocked(group: Dictionary, key: String) -> String:
	if key not in Math.SETTINGS: return "Incompatible setting"
	if group[key+"_access"] == "Locked": return key.capitalize() + " is locked"
	if key == "max_count" and group.method in Math.SINGLE: return "This method already selects one value"
	if key == "strength_cap" and not group.capped: return "No cap enabled"
	if key == "secondary_rate" and group.method not in ["Reduced additional values","Custom"]: return "This method has no secondary rate"
	return ""


# Context belongs to the affected target. Callers must opt in explicitly to
# team changes. A private settings copy never changes the shared definition.
static func settings(book, id: String, data: Dictionary, context := {}) -> Dictionary:
	var out := {"data":data.duplicate(true), "trace":[], "error":""}
	var graph
	if context.get("grants",[]):
		var mods: Dictionary = book.Targets.collect(book,context,id,KIND,out.trace)
		graph = book.Graph.new(book,context.actor,context.weapon,context.get("disabled",[]))
		if context.actor: graph.bind(context.actor,context.inputs,{})
		var bases := {}
		for stat in mods:
			var key: String = book.Owners.policy(book,stat).field
			if key in Math.SETTINGS: bases[stat] = data[key]
		graph.bind(id,bases,mods)
		for stat in bases:
			var found: Dictionary = graph.resolve(id,stat)
			if graph.errors: return {"error":graph.errors.front()}
			book.Targets.annotate(out.trace,stat,found)
			var key: String = book.Owners.policy(book,stat).field
			if not blocked(data,key): out.data[key] = found.effective
	for key in Math.SETTINGS:
		var value: float = out.data[key]
		if not is_finite(value): return {"error":"Invalid result for " + key.capitalize()}
		var safe := clampf(value,data[key+"_min"],data[key+"_max"])
		if key == "max_count":
			# Zero on the definition means unlimited. A penalty must never
			# accidentally turn a finite count into an unlimited one.
			if data.max_count == 0 and value == 0:
				out.data.max_count = data.max_count_max if data.max_count_max < 10000 else 0
			else:
				out.data.max_count = maxi(1,roundi(safe))
		else: out.data[key] = safe
		if value != out.data[key]:
			out.trace.append({"source":key.capitalize(),"state":"Limited","reason":"Safety limits or rounding","before":value,"after":out.data[key]})
	return out


static func evaluate(book, id: String, data: Dictionary, rows: Array, context := {}) -> Dictionary:
	var problem := issue(book,data,false)
	if problem: return {"error":problem}
	var effective := settings(book,id,data,context)
	if effective.error: return effective
	var outcome := Math.combine(book,effective.data,rows)
	outcome.settings = effective.data
	outcome.trace = effective.trace
	return outcome


# Adapt existing continuous effects only. Immediate and periodic effects
# continue through the event code. The group never advances an expiry clock.
static func group_buffs(book, pairs: Array, context: Dictionary, reports: Dictionary) -> Array:
	if not pairs or not book.ids(KIND): return pairs
	var groups := {}
	var output := []
	for pair in pairs:
		var fx: Dictionary = pair[0]
		var match_info := find_group(book, pair[3], fx)
		if not match_info.id:
			output.append(pair)
			continue
		var by_effect: Dictionary = groups.get_or_add(match_info.id,{})
		var item: Dictionary = by_effect.get_or_add(pair[3],{"token":book.record(pair[3]).uuid,"amount":0.0,
			"name":pair[1],"sequence":fx.get("sequence",0),"priority":fx.stack_priority,"stacks":0})
		item.amount += absf(fx.amount)
		item.sequence = maxi(item.sequence,fx.get("sequence",0))
		item.stacks += 1
	for id in groups:
		var group: Dictionary = book.values(id)
		var result := evaluate(book,id,group,groups[id].values(),context)
		reports[id] = result
		if result.error or not result.count:
			# A broken draft or out-of-domain formula must not silently erase the original effects.
			for pair in pairs:
				if pair[3] in groups[id]: output.append(pair)
			continue
		var sign_value := -1.0 if group.direction == "Reduction" else 1.0
		var mod := {"operation":"Percent" if group.basis == "Percent" else "Add",
			"amount":result.value * sign_value, "temporary":true}
		output.append([mod,book.title(id),"group/"+book.rows[id].uuid,id])
	return output
