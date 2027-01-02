extends RefCounted
## Pure reads. Persist reference operands as UUIDs, never translated names.
const ROOTS := {"Actor":"Characters", "Target":"Characters", "Weapon used":"Weapons", "Skill":"Skills"}
const NUMBERS := ["Below", "At most", "Equal", "Not equal", "At least", "Above", "Between", "Outside"]
const PRESENT := ["Exists", "Missing"]
const UNKNOWN := -1
const NO := 0
const YES := 1


static func operand(subject: String, field: String, path := []) -> Dictionary:
	return {"subject":subject, "field":field, "path":path}


static func stat(book, subject: String, key: String, points := false) -> Dictionary:
	var o := operand(subject, "stat")
	o.stat = book.rows[key].uuid
	o.points = points
	return o


static func relations(book, kind: String) -> Dictionary:
	var result := {}
	for key in book.properties(kind):
		var def = book.properties(kind)[key]
		if def.target_kind and not def.multiple: result[key] = def.target_kind
	if kind == "Weapons": result.weapon_type = "Weapon types"
	if kind == "Characters":
		for slot in book.S.Armour.SLOTS:
			if slot: result["Armour / " + slot] = "Armour"
	return result


static func kind_for(book, o: Dictionary, item := "") -> String:
	var kind: String = ROOTS.get(o.get("subject"), "")
	if o.get("subject") == "Source":
		if not o.get("kind") is String: return ""
		kind = o.kind
	if o.get("subject") == "Item": kind = item
	if kind == "Equipment" and o.get("field") == "tags" and o.get("path") == []: return kind
	if kind not in book.S.KINDS or not o.get("path") is Array: return ""
	for field in o.get("path", []):
		if not field is String: return ""
		kind = relations(book, kind).get(field, "")
		if not kind: return ""
	return kind


static func describe(book, o: Dictionary, item := "") -> Dictionary:
	var kind := kind_for(book, o, item)
	if not kind or not o.get("field") is String: return {}
	var key: String = o.field
	var d := {"kind":kind, "type":"", "unit":"", "ref":"", "choices":[], "ops":[], "name":key.capitalize()}
	if kind == "Equipment":
		d.type = "list"
		d.ref = "Tags"
	elif key == "stat":
		if not book.Ids.valid(o.get("stat")) or not o.get("points", false) is bool: return {}
		var id: String = book.Targets.name_for(book, o.stat)
		if book.record(id).get("kind") != "Stats" or book.Owners.mode(book, id, kind) == "Incompatible": return {}
		d.id = id
		d.name = book.title(id)
		d.type = "number"
		d.unit = book.values(id).unit
		if o.get("points", false):
			if id not in ["health", "stamina"] or not book.rows.has("max_" + id): return {}
			d.unit = "pts"
	elif key == "definition" or key in relations(book, kind):
		d.type = "reference"
		d.ref = kind if key == "definition" else relations(book, kind)[key]
	else:
		var spec = book.properties(kind).get(key)
		if not spec: return {}
		if spec.multiple:
			d.type = "list"
			d.ref = spec.target_kind
		elif spec.numeric:
			d.type = "number"
			d.unit = spec.unit
		elif spec.default_value is bool: d.type = "bool"
		elif spec.choices:
			d.type = "choice"
			d.choices = spec.choices
		else: return {}
	match d.type:
		"number": d.ops = NUMBERS.duplicate()
		"list": d.ops = ["Has", "Does not have", "Has any", "Has all", "Has none"]
		"bool": d.ops = ["Is", "Is not"]
		_: d.ops = ["Is", "Is not", "Is one of", "Is none of"]
	if d.type != "list": d.ops.append_array(PRESENT)
	return d


static func compatible(a: Dictionary, b: Dictionary) -> bool:
	return a and b and a.type != "list" and a.type == b.type and a.unit == b.unit and a.ref == b.ref and a.choices == b.choices


static func multiple(op: String) -> bool:
	return op in ["Is one of", "Is none of", "Has any", "Has all", "Has none"]


static func valid_value(book, d: Dictionary, v: Variant) -> bool:
	if d.ref:
		if not book.Ids.valid(v): return false
		var id: String = book.Targets.name_for(book,v)
		if book.record(id).get("kind") != d.ref: return false
		return d.ref != "Tags" or d.kind == "Equipment" or book.Tags.permits(book,id,d.kind)
	match d.type:
		"bool": return v is bool
		"choice": return v in d.choices
		"number": return (v is float or v is int) and is_finite(v)
	return false


const READS := ["Automatic","Base","Permanent","Equipped","Current"]
const ADJUST := ["Unchanged","Add","Subtract","Multiply by","Divide by","Percentage of","Formula"]


static func adjust(book, node: Dictionary, x: float) -> Dictionary:
	var by: float = node.get("factor",1.0)
	var amount := x
	match node.get("adjust","Unchanged"):
		"Add": amount += by
		"Subtract": amount -= by
		"Multiply by": amount *= by
		"Divide by":
			if is_zero_approx(by): return {"error":"Choose a divisor other than zero."}
			amount /= by
		"Percentage of": amount *= by / 100.0
		"Formula":
			var key: String = book.Targets.name_for(book,node.get("calculation",""))
			if book.record(key).get("kind") != "Formulas": return {"error":"Choose a comparison formula."}
			var program: Dictionary = book.Formulas.compile_formula(book,book.values(key),[key])
			if program.error: return program
			return book.Formulas.Math.evaluate(program,x,{},true)
	if not is_finite(amount): return {"error":"The comparison value is outside the supported range."}
	return {"value":amount,"error":""}


static func problem(book, node: Dictionary, item := "") -> String:
	if not node.get("left") is Dictionary: return "Select a property"
	var d := describe(book, node.left, item)
	if not d: return "Missing or incompatible property"
	for k in ["left","right"]:
		if node.get(k) is Dictionary and node[k].get("read","Automatic") not in READS: return "Choose which value to check."
	var op = node.get("op")
	if op not in d.ops: return "Incompatible comparison"
	if op in PRESENT: return ""
	if node.has("right"):
		if not node.right is Dictionary or multiple(op) or op in ["Between", "Outside"] or not compatible(d, describe(book, node.right, item)):
			return "Compare properties of the same type and unit"
		if node.get("adjust","Unchanged") != "Unchanged":
			if d.type != "number" or node.adjust not in ADJUST: return "Choose a numerical comparison."
			if not valid_value(book,d,node.get("factor",1.0)): return "Enter a finite adjustment."
			if node.adjust == "Formula":
				var key: String = book.Targets.name_for(book,node.get("calculation",""))
				if book.record(key).get("kind") != "Formulas": return "Choose a comparison formula."
				var f: Dictionary = book.values(key)
				if f.input_unit not in ["Any",d.unit] or f.output_unit not in ["Any",d.unit]:
					return "Select a formula with compatible units."
				return book.Formulas.compile_formula(book,f,[key]).error
			return adjust(book,node,1.0).error
		return ""
	var v = node.get("value")
	if multiple(op):
		if not v is Array or not v: return "Select at least one value"
		for option in v:
			if not valid_value(book, d, option): return "Missing selection"
	elif not valid_value(book, d, v): return "Missing or incompatible value"
	if op in ["Between", "Outside"]:
		if not valid_value(book, d, node.get("until")) or v > node.until: return "Invalid range"
	return ""


static func follow(book, id: String, key: String, ctx: Dictionary) -> String:
	if key == "weapon_type": return book.type_of(id)
	if key == "weapon" and id == ctx.get("actor") and ctx.has("weapon"): return ctx.weapon
	var data: Dictionary = book.values(id)
	if key.begins_with("Armour / "):
		for piece in data.get("armour", []):
			if book.values(piece).slot == key.trim_prefix("Armour / "): return piece
		return ""
	return data.get(key, "")


static func input_key(o: Dictionary) -> String:
	return JSON.stringify(o)


static func read(book, o: Dictionary, ctx: Dictionary) -> Dictionary:
	var root: String = {"Actor":"actor", "Target":"target", "Weapon used":"weapon", "Source":"source", "Skill":"skill", "Item":"item"}.get(o.subject, "")
	var id: String = ctx.get(root, "")
	var d := describe(book, o, book.record(ctx.get("item", "")).get("kind", ""))
	var result := {"known":false, "exists":false, "value":null, "source":"", "reason":"No " + o.subject.to_lower(), "unit":d.get("unit", "")}
	if not d: return result
	var example: Dictionary = ctx.get("examples",{}).get(input_key(o),{})
	if example:
		return result.merged({"known":true,"exists":true,"value":example.value,"source":"Temporary example","reason":""},true)
	if not id or not book.rows.has(id): return result
	for field in o.get("path", []):
		id = follow(book, id, field, ctx)
		if not book.rows.has(id):
			result.reason = "Missing " + field.capitalize()
			return result
	if book.rows[id].kind != d.kind: return result
	var key: String = o.field
	result.source = book.title(id)
	result.reason = "No " + d.name + " on " + result.source
	result.known = true
	if key == "stat":
		var inputs: Dictionary = ctx.get("inputs" if root == "actor" else "target_inputs", {}) if root in ["actor","target"] and not o.path else {}
		var resolved: Dictionary = book.Owners.resolve(book, id, d.id)
		if resolved.error:
			result.reason = resolved.error
			result.known = false
			return result
		if not resolved.active: return result
		result.source += " / " + book.title(resolved.origin)
		var mode: String = o.get("read","Automatic")
		if mode == "Automatic": mode = ctx.get("default_read","Current")
		var layers: Dictionary = ctx.get("layers",{}).get(id,{})
		if mode == "Base":
			inputs = {}
		elif layers.has(mode):
			inputs = layers[mode]
		elif mode in ["Permanent","Equipped"]:
			result.known = false
			result.reason = "Supply "+mode.to_lower()+" values for "+book.title(id)
			return result
		result.mode = mode
		result.value = inputs.get(d.id, resolved.base)
		if o.get("points", false):
			var maximum := "max_" + str(d.id)
			var cap: Dictionary = book.Owners.resolve(book, id, maximum)
			if not cap.active or cap.error:
				result.known = false
				result.reason = "Missing maximum"
				return result
			result.value *= inputs.get(maximum, cap.base) / 100.0
	elif key == "definition": result.value = book.rows[id].uuid
	elif d.type == "reference":
		var ref := follow(book, id, key, ctx)
		if not ref: return result
		if not book.record(ref):
			result.known = false
			return result
		result.value = book.record(ref).uuid
		result.source += " / " + book.title(ref)
	elif d.type == "list":
		result.value = []
		var sources := []
		for grant in book.Entries.resolve(book, id, key).active:
			var uuid: String = book.record(grant.id).uuid
			if uuid not in result.value: result.value.append(uuid)
			sources.append(book.title(grant.id) + " via " + book.title(grant.source))
		if sources: result.source = ", ".join(sources)
	else:
		var data: Dictionary = book.Owners.effective(book, id)
		var origin: String = book.origin(id, key)
		if origin: result.source = book.title(origin)
		if d.kind == "Armour": result.source = book.S.Armour.resolve(book, id).sources.get(key, result.source)
		if root == "skill" and not o.path and key in ctx.get("skill_fields", {}):
			if data[key] != ctx.skill_fields[key]: result.source += " / move override"
			data[key] = ctx.skill_fields[key]
		result.value = data[key]
	result.exists = true
	result.reason = ""
	return result


static func compare(a: Variant, op: String, b: Variant, upper = null) -> bool:
	match op:
		"At least": return a >= b
		"Below": return a < b
		"At most": return a <= b
		"Above": return a > b
		"Equal": return is_equal_approx(a, b)
		"Not equal": return not is_equal_approx(a, b)
		"Between": return a >= b and a <= upper
		"Outside": return a < b or a > upper
		"Is": return a == b
		"Is not": return a != b
		"Is one of": return a in b
		"Is none of": return a not in b
		"Has": return b in a
		"Does not have": return b not in a
		"Has any": return b.any(func(v): return v in a)
		"Has all": return b.all(func(v): return v in a)
		"Has none": return not b.any(func(v): return v in a)
	return false


static func check(book, node: Dictionary, ctx: Dictionary) -> Dictionary:
	var error := problem(book, node, book.record(ctx.get("item", "")).get("kind", ""))
	var out := {"state":UNKNOWN, "reason":error}
	if error: return out
	var a := read(book, node.left, ctx)
	out.left = a
	out.reason = a.reason
	if not a.known: return out
	if node.op in PRESENT:
		out.state = int(a.exists == (node.op == "Exists"))
		return out
	if not a.exists: return out
	var b = node.get("value")
	if node.has("right"):
		var other := read(book, node.right, ctx)
		out.right = other
		if not other.exists:
			out.reason = other.reason
			return out
		b = other.value
		if node.get("adjust","Unchanged") != "Unchanged":
			var calculated := adjust(book,node,b)
			if calculated.error:
				out.reason = calculated.error
				return out
			b = calculated.value
			out.calculation = calculated
	out.required = b
	if b is float or b is int:
		if node.op in ["At least","At most","Equal"]:
			out.difference = absf(b - a.value)
	out.state = int(compare(a.value, node.op, b, node.get("until")))
	return out
