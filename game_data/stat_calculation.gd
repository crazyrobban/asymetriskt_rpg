extends RefCounted
## Pure arithmetic shared by static inspection, live grants and temporary effects.
## Input pairs carry [definition, label, stable grant ID, source definition ID].
const READS := ["Effective", "Persistent", "Base"]
const SOURCES := ["Same owner", "Wielder", "Weapon"]
const STAGES := ["Automatic", "Flat", "Final"]
const TYPES := ["Automatic", "Positive", "Negative"]
const ORDER := ["Set base", "Flat", "Percent", "Multiply", "Override", "Final", "Minimum", "Maximum"]


static func stage(mod: Dictionary) -> String:
	if mod.operation in ["Add", "Subtract"]:
		return "Final" if mod.get("stage") == "Final" else "Flat"
	return mod.operation


static func stronger(a: Dictionary, b: Dictionary, higher: bool) -> bool:
	if a.negative != b.negative: return a.negative
	if a.forced != b.forced: return a.forced
	if a.forced and a.sequence != b.sequence: return a.sequence > b.sequence
	if not a.forced and a.amount != b.amount:
		return (a.amount > b.amount) == (higher != a.negative)
	return a.token < b.token


static func describe(row: Dictionary) -> String:
	var amount := str(row.amount)
	match row.stage:
		"Set base": return "Set base to " + amount + (" (forced)" if row.forced else "")
		"Override": return "Set fixed value to " + amount
		"Multiply": return "×" + amount
		"Percent": return ("+" if row.amount >= 0 else "") + amount + "%"
		"Minimum", "Maximum": return row.stage + " " + amount
	var delta: float = -row.amount if row.operation == "Subtract" else row.amount
	return ("+" if delta >= 0 else "") + str(delta) + (" after multipliers" if row.stage == "Final" else " before percentages")


static func calculate(base: float, cfg: Dictionary, mods: Array, disabled := []) -> Dictionary:
	var lines := []
	var winner := {}
	var fixed := ""
	var higher: bool = cfg.get("higher", true)
	for pair in mods:
		var mod: Dictionary = pair[0]
		var token: String = pair[2] if pair.size() > 2 else str(pair[1], "/", lines.size())
		var row := {"source": pair[1], "token": token, "origin": pair[3] if pair.size() > 3 else "",
			"operation": mod.operation, "stage": stage(mod), "amount": mod.amount,
			"requested":mod.get("requested",mod.amount),"group":mod.get("group_name",""),
			"state": "Applied", "reason": "", "temporary": mod.get("temporary", false),
			"formula_trace": mod.get("formula_trace", {}), "dependency": mod.get("dependency", {}), "forced": mod.get("force_base", false),
			"sequence": mod.get("sequence", 0)}
		var unit := "%" if row.operation=="Percent" else " pts"
		var applied: float = 0.0 if mod.get("unavailable","") or token in disabled else row.amount
		row.unused = absf(row.requested-applied)
		row.usage = "%s%s requested, %s%s applied, %s%s unused" % [str(row.requested),unit,str(applied),unit,str(row.unused),unit]
		lines.append(row)
		if token in disabled or mod.get("unavailable", ""):
			row.state = "Inactive"
			row.reason = "Preview disabled" if token in disabled else mod.unavailable
			continue
		if row.stage=="Override" and (not fixed or token<fixed): fixed = token
		if row.stage == "Set base":
			var kind: String = mod.get("polarity", "Automatic")
			row.negative = kind == "Negative" if kind != "Automatic" else (row.amount < base if higher else row.amount > base)
			if not winner or stronger(row, winner, higher): winner = row
	var n := base
	var trace := []
	var formula := str(base)
	var ordered := []
	for phase in ORDER:
		var percent := 0.0
		var start := n
		for row in lines:
			if row.stage != phase: continue
			ordered.append(row)
			if row.state != "Applied": continue
			if phase=="Override" and row.token!=fixed:
				row.state = "Suppressed"
				row.reason = "Conflicting fixed values · stable grant order"
				continue
			if phase == "Set base" and row.token != winner.token:
				row.state = "Suppressed"
				var reason := "Stronger value"
				if winner.negative != row.negative: reason = "Negative takes precedence"
				elif winner.forced: reason = "Forced within type"
				elif winner.amount == row.amount: reason = "Equal value, stable source order"
				row.reason = reason + "   ·   " + winner.source + " (" + str(winner.amount) + ")"
				continue
			row.before = n
			var x: float = row.amount
			match phase:
				"Set base", "Override":
					n = x
					formula = str(x)
				"Flat", "Final":
					if row.operation == "Subtract": x = -x
					n += x
					formula += (" + " if x >= 0 else " − ") + str(absf(x))
				"Percent":
					percent += x
					n = start + start * percent / 100.0
				"Multiply":
					n *= x
					formula = "(" + formula + ") × " + str(x)
				"Minimum", "Maximum":
					n = maxf(n, x) if phase == "Minimum" else minf(n, x)
					formula = ("max(" if phase == "Minimum" else "min(") + formula + ", " + str(x) + ")"
			row.after = n
			row.change = n-row.before
			row.step = str(row.before)+"   ·   "+describe(row)+"   →   "+str(n)
			trace.append(row.source + "   " + describe(row))
		if percent: formula = "(" + formula + ") × " + str(1.0 + percent / 100.0)
	var result := finish(n, cfg)
	result.merge({"base": base, "lines": ordered, "trace": trace, "formula": formula, "winner": winner.get("token", "")})
	return result


static func finish(value: float, cfg: Dictionary) -> Dictionary:
	var rounded := value
	match cfg.rounding:
		"Nearest": rounded = roundf(value)
		"Down": rounded = floorf(value)
		"Up": rounded = ceilf(value)
	var effective := rounded
	if cfg.floor != null: effective = maxf(effective, cfg.floor)
	if cfg.ceiling != null: effective = minf(effective, cfg.ceiling)
	return {"calculated": value, "rounded": rounded, "effective": effective,
		"excess": rounded - effective, "display": String.num(effective, cfg.decimals)}
