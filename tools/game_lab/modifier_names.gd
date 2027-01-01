extends RefCounted
## Names describe the operation. Only the value column formats its magnitude.
static func suggest(book, data: Dictionary) -> String:
	var stat: String = book.title(data.stat).to_lower()
	if data.get("scope","") and data.stat=="bonus_damage":
		stat = book.title(data.scope).to_lower()+" damage"
	if data.get("formula","") or data.get("scale_stat",""): return (stat+" adjustment").capitalize()
	match data.operation:
		"Add","Subtract","Percent":
			var amount: float = -data.amount if data.operation=="Subtract" else data.amount
			return ("Reduced " if amount<0 else "Increased ")+stat
		"Multiply": return (stat+" multiplier").capitalize()
		"Set base": return "Base "+stat
		"Minimum","Maximum": return data.operation+" "+stat
	return "Fixed "+stat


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
	var suffix := unit(book,data)
	if data.formula: return "Input "+str(amount)
	if suffix=="×": return "×"+str(amount)
	var n := -amount if data.operation=="Subtract" else amount
	var sign := "+" if n>0 and data.operation in ["Add","Subtract","Percent"] else ""
	if suffix and suffix!="%": suffix = " "+suffix
	return sign+str(n).trim_suffix(".0")+suffix
