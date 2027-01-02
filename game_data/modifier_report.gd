extends RefCounted
## Pure inspection of solver output. The same data drives differences, source
## inspection and explanations. Never roll or apply a second modifier here.
static func amount(a: float, b: float, signed := false) -> String:
	var low := ("+" if signed and a>0 else "")+String.num(a,2).trim_suffix(".0")
	var high := ("+" if signed and b>0 else "")+String.num(b,2).trim_suffix(".0")
	return low if is_equal_approx(a,b) else low+"–"+high


static func _entry(out: Dictionary, key: String, id: String, title: String, low: float, high: float, explanation: String, section := "", signed := true) -> void:
	var record := {"id":id,"title":title,"low":low,"high":high,"hint":explanation,
		"value":amount(low,high,signed),"section":section}
	out.items[key] = record
	out.sections.get_or_add(section,[]).append(record)


static func explain(book, result: Dictionary, editing: String) -> Dictionary:
	var out := {"items":{},"sections":{},"math":[],"inactive":[],"suppressed":[],"notice":"","grouped":{}}
	var calc: Dictionary = result.get("calc",{})
	var damage: Dictionary = result.get("damage",{})
	var primary: String = damage.get("primary","")
	if calc:
		_entry(out,"base",calc.stat,"Starting value",calc.base,calc.base,"Before changes","Base" if primary else "",false)
		var upper := {}
		for row in calc.get("upper_lines",[]): upper[row.token] = row
		for row in calc.lines:
			var id: String = row.origin
			var title: String = book.title(id) if book.record(id) else row.source
			var cause: String = row.reason
			if row.group:
				cause += "   "+row.group+" · "+row.usage
				if row.unused and id==editing: out.notice = cause.strip_edges()
			if row.state!="Applied":
				out[row.state.to_lower()].append({"id":id,"title":title,"hint":cause})
				if id==editing: out.notice = row.state+" · "+cause
				continue
			var top: Dictionary = upper.get(row.token,row)
			var hint: String = row.step
			if top.get("step","") and top.step!=row.step: hint += "   /   "+top.step
			if cause: hint += "   "+cause
			if row.dependency: hint += "   ·   "+book.title(row.dependency.stat)+" "+str(row.dependency.value)
			if row.formula_trace: hint += "   ·   "+row.formula_trace.title+" ("+str(row.formula_trace.input)+")"
			out.math.append(title+"    "+hint)
			if row.operation=="Percent": title += "   "+amount(row.amount,top.amount,true)+"%"
			_entry(out,row.token,id,title,row.change,top.get("change",0.0),hint,"Base" if primary else "")
		if calc.rounded!=calc.calculated:
			var rounding := "Gameplay rounding    "+str(calc.calculated)+" → "+str(calc.rounded)
			out.math.append(rounding)
			if not out.notice: out.notice = rounding
		if calc.excess:
			var limit := "Property limit    "+str(calc.rounded)+" → "+str(calc.effective)
			out.math.append(limit)
			out.notice = limit
		if primary:
			_entry(out,"primary",calc.stat,"Weapon base",calc.effective,calc.maximum,"Base before damage transfers",primary,false)
	for rule in damage.get("rules",[]):
		var id: String = rule.id
		var title: String = book.title(id)
		if not rule.matched:
			var missing: String = rule.reason if rule.reason else "No matching "+rule.data.damage_source.to_lower().trim_suffix(" damage")+" damage. Add matching points to activate this change."
			out.inactive.append({"id":id,"title":title,"hint":missing})
			if editing==id: out.notice = "Inactive   ·   "+missing
			continue
		var op: String = rule.data.damage_rule
		var transfer: bool = op=="Convert damage"
		for part in rule.parts:
			var pct := ""
			var kind: String = part.type
			var change: Vector2 = part.delta
			var hint: String = "Bonus" if op=="Increase or decrease" else op
			if op not in ["Points","Add damage"]:
				pct = "   "+amount(rule.value.x,rule.value.y,true)+"%"
				hint += pct+" of "+amount(part.base.x,part.base.y)
			if part.origin!=kind: hint += "   ·   "+part.origin+" → "+kind
			if rule.limited: hint += "   ·   "+("Proportional share of available damage" if transfer else "Damage cannot fall below zero")
			hint += "   →   "+amount(change.x,change.y,true)
			out.math.append(title+"    "+hint)
			var key: String = id+"/"+part.origin+"/"+kind
			_entry(out,key,id,title+pct,change.x,change.y,hint,kind)
			if transfer:
				_entry(out,key+"/moved",id,"Moved to "+kind,-change.x,-change.y,hint,part.origin)
	for kind in damage.get("low",{}):
		out.sections.get_or_add(kind,[])
		out.grouped[kind] = amount(damage.low[kind],damage.high[kind])
		out.math.append(kind+"   →   "+out.grouped[kind])
	if damage.get("conflict",false): out.notice = "Conversion requests exceed 100%. Each receives a proportional share."
	if result.has("low"): out.math.append("Result    "+amount(result.low,result.high))
	return out


static func compare(book, baseline: Dictionary, current: Dictionary, editing: String) -> Dictionary:
	var old := explain(book,baseline,editing)
	var now := explain(book,current,editing)
	# Compare the union so conversion and removal show both sides, even if
	# total damage stays unchanged or a type has disappeared completely.
	now.changed_types = []
	var prior_damage: Dictionary = baseline.get("damage",{})
	var next_damage: Dictionary = current.get("damage",{})
	var types: Dictionary = prior_damage.get("low",{}).merged(next_damage.get("low",{}))
	for kind in types:
		var low: float = prior_damage.get("low",{}).get(kind,0.0)
		var high: float = prior_damage.get("high",{}).get(kind,0.0)
		var next_low: float = next_damage.get("low",{}).get(kind,0.0)
		var next_high: float = next_damage.get("high",{}).get(kind,0.0)
		if is_equal_approx(low,next_low) and is_equal_approx(high,next_high): continue
		now.changed_types.append({"type":kind,"before":amount(low,high),"after":amount(next_low,next_high),
			"delta":amount(next_low-low,next_high-high,true)})
	now.direct = []
	now.other = []
	for key in now.items:
		var entry: Dictionary = now.items[key]
		var prior: Dictionary = old.items.get(key,{"low":0.0,"high":0.0})
		if is_equal_approx(entry.low,prior.low) and is_equal_approx(entry.high,prior.high): continue
		var moved := entry.duplicate()
		moved.value = amount(prior.low,prior.high)+" → "+amount(entry.low,entry.high)+"  ("+amount(entry.low-prior.low,entry.high-prior.high,true)+")"
		moved.low -= prior.low
		moved.high -= prior.high
		if entry.id==editing: now.direct.append(moved)
		elif key!="primary": now.other.append(moved)
	for key in old.items:
		if key in now.items: continue
		var removed: Dictionary = old.items[key].duplicate()
		if not removed.low and not removed.high: continue
		removed.value += " → 0"
		removed.low *= -1
		removed.high *= -1
		if removed.id==editing: now.direct.append(removed)
		else: now.other.append(removed)
	for id in current.get("related",{}):
		var before: Dictionary = baseline.get("related",{}).get(id,{})
		var after: Dictionary = current.related[id]
		if not before or before.effective==after.effective and before.maximum==after.maximum: continue
		var change: String = amount(before.effective,before.maximum)+" → "+amount(after.effective,after.maximum)+" "+book.values(id).unit
		now.other.append({"id":id,"title":book.title(id),"value":change,"hint":after.formula,"low":after.effective-before.effective,"high":after.maximum-before.maximum})
	return now
