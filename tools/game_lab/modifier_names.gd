extends RefCounted
## Names describe the operation. Only the value column formats its magnitude.
static func property(book, data: Dictionary) -> String:
	return preload("res://game_data/modifier_rules.gd").property(book,data)


static func suggest(book, data: Dictionary) -> String:
	return preload("res://game_data/modifier_rules.gd").suggest(book,data)


static func title(book, key: String) -> String:
	var caption: String = book.title(key)
	var record: Dictionary = book.record(key)
	if record.get("kind")!="Modifiers": return caption
	# Keep authored titles, including numbers in intentional custom names.
	var source: String = record.get("shared","")
	if not source: source = key
	if (source=="boost_strength" and caption=="Strength +5") or (source=="axe_training" and caption=="Axe damage +10%"):
		return suggest(book,book.values(source))
	if key.begins_with("@") and not record.title and not record.shared:
		return suggest(book,book.values(key))
	return caption


static func unit(book, data: Dictionary) -> String:
	if data.formula: return ""
	if data.scale_stat or data.operation=="Multiply": return "×"
	if data.operation=="Percent": return "%"
	var suffix: String = book.values(data.stat).get("unit","")
	if suffix=="%" and data.operation in ["Add","Subtract"]: return "pp"
	return suffix


static func value(book, data: Dictionary, amount: float) -> String:
	if data.formula and data.scale_stat: return "Calculated"
	if data.get("ranged",false):
		var fixed := data.merged({"ranged":false},true)
		var first := value(book,fixed,amount)
		var last := value(book,fixed,data.amount_max)
		var units := unit(book,data)
		if units=="×": return first+"–"+last.trim_prefix("×")
		if units: first = first.trim_suffix(units).strip_edges()
		if first.begins_with("+") and last.begins_with("+"): last = last.trim_prefix("+")
		if first.begins_with("-") and last.begins_with("-"): return first+" to "+last
		return first+"–"+last
	var suffix := unit(book,data)
	if data.formula: return "Input "+str(amount)
	if suffix=="×": return "×"+str(amount)
	var n := -amount if data.operation=="Subtract" else amount
	var sign := "+" if n>0 and data.operation in ["Add","Subtract","Percent"] else ""
	if suffix and suffix!="%": suffix = " "+suffix
	return sign+str(n).trim_suffix(".0")+suffix
