extends RefCounted
## Pure calculation over active values for one target and one stat. Each row has
## a stable event/grant token, a positive magnitude and an application order.
const Rules := preload("res://game_data/selection_rules.gd")
const Formulas := preload("res://game_data/formula_library.gd")
const METHODS := ["Strongest wins", "Weakest wins", "Add together", "Remaining percentage",
	"Boost strongest", "Average", "Newest wins", "Oldest wins", "Reduced additional values", "Custom"]
const RANKS := ["Strongest", "Weakest", "Newest", "Oldest", "Highest priority"]
const SINGLE := ["Strongest wins", "Weakest wins", "Newest wins", "Oldest wins"]
const SETTINGS := ["max_count", "strength_cap", "secondary_rate"]
const ACCESS := ["Automatic", "Allowed", "Locked"]
const EXPRESSIONS := ["strongest", "weakest", "total", "remaining", "strongest * (1 + others / 100)",
	"average", "newest", "oldest", "strongest + others * rate / 100", "total"]
const INPUTS := ["strongest", "weakest", "total", "average", "count", "others", "newest", "oldest", "rate", "remaining"]
const HELP := [
	"Use only the largest value. A weaker active value can take over when it ends.",
	"Use only the smallest value when the mildest effect should take priority.",
	"Give every selected value its full strength. Consider a cap.",
	"Apply each reduction to what remains. Two 50% reductions leave 25%.",
	"Increase the strongest by a percentage of itself. 50% boosted by 20% becomes 60%.",
	"Use the mean. Adding a weak effect can lower the result.",
	"Use the last application, even if it is weaker.",
	"Keep the first active application until it ends.",
	"Keep the strongest at full strength. At 25%, another 20% adds 5 points.",
	"Use a local expression or link a formula. Its input x is the total of selected values."
]


static func preset(method: String, slow: bool) -> Dictionary:
	return {"method":method, "preset":method, "max_count":0, "secondary_rate":25.0,
		"capped":slow and method not in SINGLE, "strength_cap":60.0 if slow else 100.0,
		"rank_by":[], "expression":"total", "formula":""}


static func order_for(data: Dictionary) -> Array:
	if data.method in SINGLE: return [data.method.get_slice(" ", 0)]
	return data.rank_by if data.rank_by else ["Strongest"]


static func order_issue(keys: Array) -> String:
	var seen := []
	for key in keys:
		if key not in RANKS or key in seen: return "Choose each priority once."
		if key in ["Strongest","Weakest"] and ("Strongest" in seen or "Weakest" in seen): return "Choose one strength ordering."
		if key in ["Newest","Oldest"] and ("Newest" in seen or "Oldest" in seen): return "Choose one time ordering."
		seen.append(key)
	return ""


static func program(book, data: Dictionary) -> Dictionary:
	if data.formula:
		if book.record(data.formula).get("kind") != "Formulas": return {"error":"Missing formula."}
		var definition: Dictionary = book.values(data.formula)
		return Formulas.compile_formula(book, definition, [data.formula])
	var local := {"expression":data.expression, "parameters":"", "calls":[], "input_unit":"Any", "output_unit":"Any","bounds":""}
	for key in INPUTS: local.parameters += ("," if local.parameters else "") + key + "=0"
	return Formulas.compile_formula(book, local)


static func _summary(rows: Array, rate: float) -> Dictionary:
	var summary := {"total":0.0, "strongest":0.0, "weakest":INF, "count":rows.size(), "rate":rate, "remaining":0.0}
	var first: Dictionary = rows.front()
	var last: Dictionary = first
	for row in rows:
		var n: float = row.amount
		summary.total += n
		summary.strongest = maxf(summary.strongest, n)
		summary.weakest = minf(summary.weakest, n)
		summary.remaining += (100.0 - summary.remaining) * n / 100.0
		if row.sequence < first.sequence: first = row
		if row.sequence > last.sequence: last = row
	summary.oldest = first.amount
	summary.newest = last.amount
	summary.others = summary.total - summary.strongest
	summary.average = summary.total / rows.size()
	return summary


static func combine(book, data: Dictionary, inputs: Array) -> Dictionary:
	var out := {"error":"", "lines":[], "steps":[], "total":0.0, "value":0.0, "excess":0.0, "count":0}
	var keys := order_for(data)
	out.error = order_issue(keys)
	if out.error: return out
	var priorities := []
	for key in keys: priorities.append({"descending":key not in ["Weakest","Oldest"]})
	var limit: int = 1 if data.method in SINGLE else int(data.max_count)
	var eligible := []
	var details := {}
	for item in inputs:
		var id: String = item.token
		if details.has(id): continue
		var amount: float = item.amount
		if not is_finite(amount) or amount < 0: return {"error":"Enter finite, non-negative strengths."}
		var row: Dictionary = item.duplicate(true)
		row.sequence = item.get("sequence", 0)
		row.scores = []
		row.reason = item.get("reason", "") if item.get("enabled",true) else "Disabled in preview"
		for k in keys:
			var score: float = amount
			if k in ["Newest","Oldest"]: score = row.sequence
			if k == "Highest priority": score = row.get("priority", 0)
			row.scores.append(score)
		details[id] = row
		if not row.reason: eligible.append(id)
		else: out.lines.append(row)
	Rules.rank(eligible, details, priorities, func(k): return k)
	var selected := []
	for id in eligible:
		var row: Dictionary = details[id]
		if limit and selected.size() >= limit:
			row.reason = data.method if data.method in SINGLE else "Only the first %d count" % limit
			out.lines.append(row)
		else: selected.append(row)
	if not selected: return out
	out.lines = selected + out.lines
	out.count = selected.size()
	var summary := _summary(selected, data.secondary_rate)
	out.inputs = summary
	var primary := true
	for row in selected:
		var amount: float = row.amount
		var part := amount
		match data.method:
			"Remaining percentage":
				if amount > 100.0: return {"error":"Remaining percentage requires values from 0 to 100%."}
				part = (100.0 - out.total) * amount / 100.0
			"Average": part /= selected.size()
			"Boost strongest", "Reduced additional values":
				if primary and amount == summary.strongest: primary = false
				else: part *= (summary.strongest if data.method == "Boost strongest" else data.secondary_rate) / 100.0
			"Custom": continue
		row.applied = part
		out.total += part
	if data.method == "Custom":
		var compiled := program(book, data)
		if compiled.error: return compiled
		var args := {}
		for key in compiled.defaults:
			if key in summary: args[key] = summary[key]
		var result := Formulas.Math.evaluate(compiled, summary.total, args, true)
		if result.error: return result
		out.steps = result.steps
		out.total = result.value
	if not is_finite(out.total) or out.total < 0: return {"error":"The combined strength must be finite and at least zero."}
	out.value = minf(out.total, data.strength_cap) if data.capped else out.total
	out.excess = out.total - out.value
	return out
