extends RefCounted
## One evaluation context per attack or inspection. Never cache results in the library.
const Calc := preload("res://game_data/stat_calculation.gd")
const Rules := preload("res://game_data/modifier_rules.gd")
var rng: RandomNumberGenerator
var rolls := {}
var book
var actor: String
var weapon: String
var disabled: Array
var bases := {}
var grants := {}
var cache := {}
var visiting := []
var errors := []
var programs := {}


func _init(data, wielder := "", item := "", excluded := []) -> void:
	book = data
	actor = wielder
	weapon = item
	disabled = excluded


func bind(owner: String, inputs: Dictionary, mods: Dictionary) -> void:
	bases[owner] = inputs
	grants[owner] = mods
	cache.clear()


## Resolve the same stat with and without equipment. Omit a candidate's own
## grants for eligibility, including grants from traits provided only by it.
func character_layers(excluded_item := "") -> Dictionary:
	if not actor or actor not in bases: return {}
	var unit: Dictionary = book.values(actor)
	var worn: Array = [weapon]+unit.armour+unit.accessories
	var inherent: Array = unit.traits+unit.perks
	for id in [unit.stat_set,unit.race,unit.class_id,unit.subclass]:
		inherent.append_array(book.values(id).get("traits",[]))
	var by_equipment: Array = worn.duplicate()
	var excluded := [excluded_item] if excluded_item else []
	var keep := inherent.duplicate()
	for id in worn:
		if id and id!=excluded_item: keep.append_array(book.values(id).get("traits",[]))
	for id in worn:
		if not id: continue
		for trait_id in book.values(id).get("traits",[]):
			if trait_id not in inherent: by_equipment.append(trait_id)
			if id==excluded_item and trait_id not in keep: excluded.append(trait_id)
	var result := {"Current":{},"Permanent":{},"Equipped":{},"traces":{}}
	for mode in ["Current","Permanent","Equipped"]:
		var skip: Array = by_equipment if mode=="Permanent" else excluded
		var graph = get_script().new(book, actor, "" if weapon in skip else weapon,disabled)
		var filtered := {}
		for key in grants[actor]:
			filtered[key] = grants[actor][key].filter(func(pair):
				return pair.size()<3 or str(pair[2]).get_slice("/",0) not in skip)
		graph.bind(actor,bases[actor],filtered)
		result.traces[mode] = {}
		for key in bases[actor]:
			if book.record(key).get("kind")!="Stats": continue
			var detail: Dictionary = graph.resolve(actor,key,mode!="Current")
			if detail.has("effective"):
				result[mode][key] = detail.effective
				result.traces[mode][key] = detail.trace
	return result


func _base(owner: String, stat: String):
	if bases.get(owner, {}).has(stat): return bases[owner][stat]
	if not book.rows.has(owner) or not book.rows.has(stat): return null
	var item: Dictionary = book.Owners.resolve(book, owner, stat)
	return item.base if item.active else null


func _formula(mod: Dictionary, x: float) -> Dictionary:
	var id: String = mod.formula
	var result := mod.duplicate()
	if book.record(id).get("kind") != "Formulas":
		result.unavailable = "Missing formula"
		return result
	if not programs.has(id):
		programs[id] = book.Formulas.compile_formula(book, book.values(id), [id])
	var params: Dictionary = book.Formulas.Math.parameters(mod.get("arguments",""))
	for link in mod.get("argument_sources",[]):
		if not link is Dictionary or not link.get("uuid") is String or not link.get("key") is String:
			result.unavailable = "Invalid formula parameter source"
			return result
		var stat: String = book.Targets.name_for(book,link.uuid)
		var input = _base(actor,stat)
		if input==null:
			result.unavailable = "Needs the wielder’s "+book.title(stat)
			return result
		if mod.get("read_value","Effective")!="Base":
			var resolved := resolve(actor,stat,mod.get("read_value")=="Persistent")
			if not resolved or resolved.has("problem"):
				result.unavailable = "Check formula dependency on "+book.title(stat)
				return result
			input = resolved.effective
		params.values[link.key] = input
	var output: Dictionary = params if params.error else book.Formulas.Math.evaluate(programs[id], x, params.values, true)
	if output.error:
		result.unavailable = book.title(id) + " / " + output.error
	else:
		result.amount = output.value
		result.formula_trace = {"id":id,"title":book.title(id),"steps":output.steps,"input":x}
	return result


func scaled(owner: String, mod: Dictionary, persistent := false) -> Dictionary:
	if mod.get("count_condition",""):
		var root: Dictionary = book.Conditions.counted_rule(book,mod.count_condition)
		var count: Dictionary = book.Conditions.evaluate(book,root,{"actor":actor,"weapon":weapon,"inputs":bases.get(actor,{})}) if root else {}
		if not count.has("matches") or count.uncertain:
			return mod.merged({"unavailable":"Needs a complete equipment example"},true)
		var counted: Dictionary = _formula(mod,count.matches) if mod.get("formula","") else mod.duplicate()
		if not mod.get("formula",""): counted.amount = mod.amount * count.matches
		counted.count_report = count
		return counted
	var source: String = mod.get("scale_stat", "")
	if not source: return _formula(mod, mod.amount) if mod.get("formula","") else mod
	var from := owner
	match mod.get("scale_owner", "Same owner"):
		"Wielder": from = actor
		"Weapon": from = weapon
	var mode: String = mod.get("read_value", "Effective")
	if persistent and mode == "Effective": mode = "Persistent"
	var result := mod.duplicate()
	var base = _base(from, source)
	if base == null:
		result.unavailable = "Missing " + book.title(source) + " on " + book.title(from)
		return result
	var n: float = base
	if mode != "Base":
		var other := resolve(from, source, mode == "Persistent")
		if other.is_empty() or other.has("problem"):
			result.unavailable = errors.back() if errors else "Missing dependency"
			return result
		n = other.effective
	if mod.get("formula",""): result = _formula(mod, n)
	else:
		result.amount = n * mod.amount
		if mode != "Base":
			var limit: float = resolve(from, source, mode=="Persistent").get("maximum",n) * mod.amount
			if limit != result.amount:
				result.ranged = true
				result.amount_max = maxf(limit,result.amount)
				result.amount = minf(limit,result.amount)
	result.dependency = {"owner": from, "stat": source, "mode": mode, "value": n, "factor": mod.amount}
	return result


func resolve(owner: String, stat: String, persistent := false) -> Dictionary:
	var key := [owner, stat, persistent]
	if cache.has(key): return cache[key]
	if key in visiting:
		var path := visiting.slice(visiting.find(key)) + [key]
		errors.append("Circular formula: " + " → ".join(path.map(func(k): return book.title(k[0]) + " / " + book.title(k[1]))))
		return {}
	var base = _base(owner, stat)
	if base == null: return {}
	visiting.append(key)
	var before := errors.size()
	var spec: Dictionary = book.values(stat)
	var pairs := []
	var own: Dictionary = grants.get(owner, {})
	var inputs: Array = own.get(stat, [])
	if not own.has(stat) and owner != actor:
		inputs = book.Owners.contributions(book, owner, stat)
	if spec.derived_from and _base(owner, spec.derived_from) != null:
		var derived := scaled(owner, {"operation": "Add", "amount": spec.multiplier, "scale_stat": spec.derived_from}, persistent)
		pairs.append([derived, book.title(spec.derived_from) + " × " + str(spec.multiplier), "derived/" + owner + "/" + stat, spec.derived_from])
	if spec.modifiable:
		for pair in inputs:
			if persistent and pair[0].get("temporary", false): continue
			var copy: Array = pair.duplicate()
			if not pair[0].has("unavailable") and (pair.size() < 3 or pair[2] not in disabled):
				copy[0] = scaled(owner, pair[0], persistent)
			pairs.append(copy)
	var cfg: Dictionary = book.Owners.policy(book,stat)
	var ranges := false
	for pair in pairs:
		if pair[0].get("ranged",false) and not pair[0].has("unavailable") and pair[2] not in disabled:
			if rng:
				if pair[2] not in rolls: rolls[pair[2]] = Rules.roll(pair[0],rng)
				pair[0] = pair[0].merged({"amount":rolls[pair[2]],"ranged":false},true)
			else: ranges = true
	var result := _endpoint(base,cfg,pairs,false)
	result.maximum = result.effective
	if ranges:
		var upper := _endpoint(base,cfg,pairs,true)
		if upper.effective < result.effective:
			upper.upper_lines = result.lines
			upper.maximum = result.effective
			result = upper
		else:
			result.upper_lines = upper.lines
			result.maximum = upper.effective
		result.display += "–"+String.num(result.maximum,cfg.decimals)
	result.stat = stat
	result.owner = owner
	if errors.size() > before: result.problem = errors.back()
	visiting.pop_back()
	cache[key] = result
	return result


func _endpoint(base: float, cfg: Dictionary, pairs: Array, upper: bool) -> Dictionary:
	var endpoint := []
	for original in pairs:
		var pair: Array = original.duplicate()
		if pair[0].get("ranged",false):
			pair[0] = pair[0].merged({"amount":Rules.endpoint(pair[0],upper)},true)
		endpoint.append(pair)
	return Calc.calculate(base,cfg,Rules.grouped(book,endpoint,disabled),disabled)


# Publish only acyclic calculated reads. A raw base is a leaf, including self-reads.
static func validate(book) -> String:
	var edges := {}
	for stat in book.stat_ids():
		var parent: String = book.values(stat).derived_from
		if parent:
			for kind in book.Owners.policy(book, stat).modes:
				edges.get_or_add([kind, stat], []).append([kind, parent])
	for id in book.rows:
		var kind: String = book.rows[id].kind
		var mods := []
		if kind == "Modifiers": mods.append(book.values(id))
		if book.properties(kind).has("modifiers"):
			for grant in book.Entries.resolve(book, id, "modifiers").active:
				mods.append(book.Targets.merge(book.values(grant.id), grant.params))
		for mod in mods:
			if mod.read_value!="Base":
				for stat in book.Formulas.source_ids(book,mod):
					edges.get_or_add([mod.targeting.get("kind",kind),mod.stat],[]).append(["Characters",stat])
			if mod.scale_stat and mod.read_value != "Base":
				var target: String = mod.targeting.get("kind", "")
				if not target: target = "Characters" if mod.recipient == "Wielder" else kind
				var source: String = {"Same owner": target, "Wielder": "Characters", "Weapon": "Weapons"}[mod.scale_owner]
				edges.get_or_add([target, mod.stat], []).append([source, mod.scale_stat])
				# A group's final result can affect the stat a limit reads.
				# Include that edge in the same graph as scaled and derived values.
				if target == book.Groups.KIND:
					for group_id in book.ids(target):
						if book.Targets.selected(book,mod,group_id).state != "Applied": continue
						var field: String = book.values(group_id).stat
						if field: edges.get_or_add(["Characters",field], []).append([target,mod.stat])
	var finished := {}
	for stat in edges:
		var problem := _check(book, edges, stat, [], finished)
		if problem: return problem
	return ""


static func _check(book, edges: Dictionary, stat: Array, path: Array, finished: Dictionary) -> String:
	if finished.has(stat): return ""
	if stat in path:
		var cycle := path.slice(path.find(stat)) + [stat]
		return "Circular formula: " + " → ".join(cycle.map(func(k): return k[0] + " / " + book.title(k[1])))
	for other in edges.get(stat, []):
		var problem := _check(book, edges, other, path + [stat], finished)
		if problem: return problem
	finished[stat] = true
	return ""
