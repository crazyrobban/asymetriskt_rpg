extends RefCounted
## Timing belongs to a use, so two modifiers can share a condition while
## checking it at different events. Never store combat state on a definition.
const START := "On attack start"
const HIT := "On hit"
const CHANGE := "On change"
const COST := "Before cost"


static func automatic(book, mod: Dictionary) -> String:
	if not book.rows.has(mod.stat): return CHANGE
	var field: String = book.Owners.policy(book, mod.stat).field
	if not field: field = mod.stat
	if field in ["cost","mana_cost","miss_fee","cancel_fee"]: return COST
	if field in ["attack_speed","handling","cooldown"]: return START
	if mod.get("targeting",{}).get("kind") == "Effects": return "On application"
	if field in ["damage_scale","base_damage","bonus_damage","critical_chance","stagger_scale","push_scale"]: return HIT
	return CHANGE


static func choices(book, mod: Dictionary) -> Array:
	return ["Automatic",START,HIT] if automatic(book,mod) == HIT else ["Automatic"]


static func dependencies(book, n: Dictionary, result: Array) -> void:
	for key in ["left","right"]:
		if not n.has(key): continue
		var o: Dictionary = n[key]
		var field: String = book.Targets.name_for(book,o.stat) if o.has("stat") else o.field
		for k in [field] + o.path:
			if k not in result: result.append(k)
		if o.get("points",false): result.append("max_" + field)
	if n.type == "Collection": result.append("equipment")
	for child in n.get("nodes",[]):
		if not child.get("disabled",false): dependencies(book,child,result)


static func inputs(book, id: String) -> Array:
	var result := []
	var tree = book.Conditions
	dependencies(book,tree.expanded(book,tree.expression(book,id)),result)
	return result


static func evaluate(book, mod: Dictionary, ctx: Dictionary) -> Dictionary:
	var when: String = mod.get("timing","Automatic")
	if when == "Automatic": when = automatic(book,mod)
	var at := ctx
	if when in [START,COST] and ctx.has("start"): at = ctx.start
	var out: Dictionary = book.Conditions.check_id(book,mod.condition,at)
	out.timing = when
	out.dependencies = inputs(book,mod.condition)
	var key: String = book.Owners.policy(book,mod.stat).field if book.rows.has(mod.stat) else ""
	if mod.stat in out.dependencies or key in out.dependencies:
		out.warning = "Condition reads the value before this modifier applies"
	out.source = ctx.get("source","")
	return out
