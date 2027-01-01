extends RefCounted
## Templates are immutable starting points. Only user copies enter project storage.
const Math := preload("res://game_data/formula_math.gd")
const UNITS := ["Any", "pts", "%", "s", "ms", "kg", "m", "factor"]
const CURVE := "maximum * x / (x + rating)"
const TEMPLATES := [
	["Linear scaling","Scaling","Gain the same amount with each point.","Weapon damage, health and carrying capacity","10 Strength adds 20 damage at two damage per point.","x * rate","rate=2",10,"Strength","","Any"],
	["Additive percentage","Percentages","Add a percentage to the original value.","Equipment and ordinary bonuses","100 damage with a 20% bonus becomes 120.","x * (1 + percent / 100)","percent=20",100,"Base","","Any"],
	["Multiplicative scaling","Scaling","Apply a separate multiplier to the whole value.","Skill damage and critical hits","A factor of 1.5 turns 100 damage into 150.","x * factor","factor=1.5",100,"Base","","Any"],
	["Remaining percentage","Percentages","Apply the next reduction to what remains.","Cooldown reduction and resistance","50% and 20% together reduce a cooldown by 60%.","x + (100 - x) * extra / 100","extra=20",50,"First reduction","x:0:100,extra:0:100","%"],
	["Strongest first","Percentages","Increase the strongest contribution by a share of itself.","Effects with a primary bonus","A 40% bonus increased by 20% of itself becomes 48%.","x * (1 + others / 100)","others=20",40,"Strongest","x:0:100","%"],
	["Hard cap","Limits","Stop increasing a benefit at a fixed maximum.","Critical chance and speed limits","115 points with a cap of 100 contribute only 100.","min(x, cap)","cap=100",115,"Input","","Any"],
	["Soft cap","Limits","Give fewer points after a threshold.","Weapon scaling and attributes","60 Strength gives 100 damage for the first 50 and 10 more after that.","min(x, threshold) * first + max(0, x - threshold) * later","threshold=50, first=2, later=1",60,"Strength","threshold:0:100000","Any"],
	["Diminishing returns","Limits","Let each extra point help a little less.","Armour, protection and resistance","100 armour turns a 100 damage hit into 90 damage.",CURVE,"maximum=80, rating=700",100,"Armour","x:0:1000000,maximum:0.000001:100,rating:0.000001:1000000000","%"],
	["Exponential growth","Progression","Increase the result by the same proportion each step.","Level costs and experience","A cost of 100 grows to 121 after two 10% increases.","start * growth ^ x","start=100, growth=1.1",2,"Steps","growth:0:1000","Any"],
	["Logarithmic growth","Progression","Reward early investment more than later points.","Long progression curves","Nine points give about 23 when scale is 10.","scale * log(1 + x)","scale=10",9,"Points","x:0:1000000","Any"],
	["Power scaling","Scaling","Control how quickly gains accelerate or taper.","Damage and rewards","Five points squared give 25.","x ^ exponent","exponent=2",5,"Points","","Any"],
	["Weighted average","Scaling","Choose how much each of two inputs matters.","Material quality and hybrid attributes","Weighting 80 at 75% and 40 at 25% gives 70.","x * weight + other * (1 - weight)","weight=0.75, other=40",80,"First value","weight:0:1","Any"],
	["Interpolation","Scaling","Move smoothly between two values.","Range and strength of benefits","Halfway from 10 to 30 is 20.","lerp(low, high, x)","low=10, high=30",0.5,"Progress","x:0:1","Any"],
	["Conditional bonus","Conditions","Change the result at a specified threshold.","Low health bonuses and conditional benefits","At 20% health a character below 30% gains 15 points.","if(x < threshold, bonus, 0)","threshold=30, bonus=15",20,"Health","x:0:100","Any"]
]


static func preset(index: int) -> Dictionary:
	var p: Array = TEMPLATES[index]
	return {"category":p[1],"purpose":p[2],"uses":p[3],"example":p[4],"expression":p[5],
		"parameters":p[6],"sample":p[7],"input_label":p[8],"bounds":p[9],"output_unit":p[10],
		"input_unit":"%" if index in [3,4,13] else "Any","calls":[],"keywords":""}


static func rating(maximum: float, armour: float, reduction: float) -> Dictionary:
	if armour <= 0 or reduction <= 0 or reduction >= maximum:
		return {"error":"Use a positive input and a benefit between zero and the maximum, excluding both."}
	return {"error":"", "value":armour * (maximum / reduction - 1)}


static func compile_formula(book, data: Dictionary, path := [], cache := {}) -> Dictionary:
	if path.size() > 12: return {"error":"Formula references exceed 12 levels."}
	if data.input_unit not in UNITS or data.output_unit not in UNITS: return {"error":"Choose a valid unit."}
	var args := Math.parameters(data.parameters)
	if args.error: return args
	var program := Math.new().parse(data.expression, args.values, data.calls)
	if program.error: return program
	program.defaults = args.values
	program.bounds = {}
	program.children = {}
	for rule in data.bounds.split(",",false):
		var parts: PackedStringArray = rule.strip_edges().split(":")
		if parts.size() != 3 or (parts[0] != "x" and not args.values.has(parts[0])) or not parts[1].is_valid_float() or not parts[2].is_valid_float():
			return {"error":"Use name:min:max for each range."}
		var lo := parts[1].to_float()
		var hi := parts[2].to_float()
		if not is_finite(lo) or not is_finite(hi) or lo > hi: return {"error":"Invalid range for " + parts[0]}
		program.bounds[parts[0]] = [lo,hi]
	for ref in data.calls:
		if ref in path: return {"error":"Circular formula: " + " → ".join((path + [ref]).map(book.title))}
		if not book.rows.has(ref) or book.rows[ref].kind != "Formulas": return {"error":"Missing formula reference."}
		if ref not in program.calls: return {"error":"Use or unlink " + book.title(ref) + "."}
		if not cache.has(ref):
			var child := compile_formula(book, book.values(ref), path + [ref], cache)
			if child.error: return child
			cache[ref] = child
		program.children[ref] = cache[ref]
	return program


static func source_ids(book, mod: Dictionary) -> Array:
	var ids := []
	for pair in mod.get("argument_sources",[]):
		if not pair is Dictionary or not pair.get("uuid") is String: continue
		var id: String = book.Targets.name_for(book,pair.uuid)
		if id and id not in ids: ids.append(id)
	return ids


static func issue(book, mod: Dictionary) -> String:
	var id: String = mod.get("formula", "")
	if not id: return "Choose a formula for the parameter sources" if mod.get("argument_sources",[]) else ""
	if book.record(id).get("kind") != "Formulas": return "Missing formula"
	var data: Dictionary = book.values(id)
	var defaults := Math.parameters(data.parameters)
	var used := {}
	for link in mod.get("argument_sources",[]):
		if not link is Dictionary or not link.get("key") is String or not link.get("uuid") is String: return "Invalid formula input"
		var key: String = link.key
		if used.has(key) or defaults.error or key not in defaults.values: return "Check formula parameter "+key
		var stat: String = book.Targets.name_for(book,link.uuid)
		if book.record(stat).get("kind")!="Stats" or book.Owners.mode(book,stat,"Characters")=="Incompatible": return "Missing wielder stat for "+key
		used[key] = true
	var args := Math.parameters(mod.get("arguments",""))
	if args.error: return args.error
	if mod.get("scale_stat","") and data.input_unit != "Any" and book.values(mod.scale_stat).get("unit") != data.input_unit:
		return "Expected input in " + data.input_unit
	var unit: String = book.values(mod.stat).get("unit","")
	if mod.operation == "Percent": unit = "%"
	if mod.operation == "Multiply": unit = "factor"
	if data.output_unit != "Any" and data.output_unit != unit: return "Expected result in " + unit
	var x: float = data.sample if mod.get("scale_stat","") else mod.amount
	return Math.evaluate(compile_formula(book,data),x,args.values).error


static func validate(book) -> String:
	for id in book.rows:
		var row: Dictionary = book.rows[id]
		var all: Array = [id] + row.get("local_entries",{}).keys()
		for token in all:
			if book.record(token).kind != "Formulas": continue
			var data: Dictionary = book.values(token)
			var program := compile_formula(book,data,[token])
			var result := Math.evaluate(program, data.sample)
			if result.error: return book.title(token) + " / " + result.error
	return ""


static func indirect(book, id: String) -> Array:
	var direct: Array = book.references(id)
	var seen := [id] + direct
	var queue := direct.duplicate()
	var result := []
	while queue:
		var via: String = queue.pop_front()
		for target in book.references(via):
			if target in seen: continue
			seen.append(target)
			queue.append(target)
			result.append({"id":target, "via":via})
	return result


# A flat snapshot keeps change review finite even while editing cyclic drafts.
static func signature(book, data: Dictionary) -> Dictionary:
	var result := {}
	var queue: Array = data.calls.duplicate()
	while queue:
		var ref: String = queue.pop_front()
		if result.has(ref) or not book.rows.has(ref): continue
		var nested: Dictionary = book.values(ref)
		result[ref] = nested
		queue.append_array(nested.calls)
	return {"definition":data, "references":result}
