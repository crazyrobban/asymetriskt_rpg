extends RefCounted
## Property descriptors are generated from the schema. Opening the picker
## never materialises a field binding or requires a saved modifier.
const Gear := preload("res://game_data/weapon_properties.gd")


static func property(book, data: Dictionary) -> String:
	if data.get("damage_mode","None")=="None": return book.title(data.stat)
	return data.damage_source if data.damage_source.ends_with(" damage") else data.damage_source+" damage"


static func suggest(book, data: Dictionary) -> String:
	var stat: String = property(book,data).to_lower()
	if data.get("damage_mode")=="Convert damage": return "Convert "+stat+" to "+data.damage_type.to_lower()
	if data.get("damage_mode")=="Gain additional damage": return "Gain "+data.damage_type.to_lower()+" from "+stat
	if data.get("scope","") and data.stat=="bonus_damage":
		stat = book.title(data.scope).to_lower()+" damage"
	if data.get("formula","") or data.get("scale_stat",""): return (stat+" adjustment").capitalize()
	match data.operation:
		"Add","Subtract","Percent":
			var amount: float = -data.amount if data.operation=="Subtract" else data.amount
			return ("Reduced " if amount<0 or (amount==0 and data.operation=="Subtract") else "Increased ")+stat
		"Multiply": return (stat+" multiplier").capitalize()
		"Set base": return "Base "+stat
		"Minimum","Maximum": return data.operation+" "+stat
	return "Fixed "+stat


static func choices(book, owner: String, kind: String) -> Array:
	var result := []
	var linked := {}
	var here: bool = book.Targets.compatible(kind,book.record(owner).get("kind",""))
	var available := []
	var starting := []
	if here and kind=="Weapons":
		var report: Dictionary = book.Weapons.damage(book,owner)
		available = report.bonus_types
		starting = report.starting_types
	for id in book.stat_ids():
		if book.Owners.mode(book,id,kind)=="Incompatible": continue
		var field: String = book.Owners.policy(book,id).field
		if field: linked[field] = id
		if kind=="Weapons" and field in ["critical_chance","critical_damage","attack_speed"]: continue
		if not book.values(id).modifiable: continue
		if kind=="Stacking groups" and field not in book.Groups.Math.SETTINGS: continue
		var missing: bool = here and not field and not book.Owners.resolve(book,owner,id).active
		result.append({"title":book.title(id),"id":id,"field":field,"damage":"","missing":missing})
	var specs: Dictionary = book.properties(kind)
	for field in specs:
		if field in linked or not specs[field].numeric: continue
		if kind=="Weapons" and field in ["critical_chance","critical_damage","attack_speed"]: continue
		if kind=="Stacking groups" and field not in book.Groups.Math.SETTINGS: continue
		result.append({"title":field.capitalize(),"id":"","field":field,"damage":"","missing":false})
	if kind=="Weapons":
		var stat: String = linked.get("base_damage","")
		if not stat or book.values(stat).modifiable:
			for damage in Gear.SOURCES:
				var present := available.any(func(t): return book.Weapons.matches_damage(damage,t))
				var source := starting.any(func(t): return book.Weapons.matches_damage(damage,t))
				var title: String = damage if damage.ends_with(" damage") else damage+" damage"
				result.append({"title":title,"id":stat,"field":"base_damage","damage":damage,"missing":here and not present and damage not in Gear.DAMAGE,
					"missing_source":here and not source,"missing_bonus":here and not present})
	result.sort_custom(func(a,b): return a.title.naturalnocasecmp_to(b.title)<0)
	return result


## A flat addition starts a new type. Percentages also match converted
## portions. Conversions, gains and subtractions need a starting amount.
static func inactive(item: Dictionary, operation: String) -> bool:
	if not item.damage or not operation: return item.missing
	if operation=="Add" and item.damage in Gear.DAMAGE: return false
	if operation=="Percent": return item.missing_bonus
	return item.missing_source


static func issue(book, mod: Dictionary) -> String:
	if mod.get("input_mode")=="Formula" and not mod.formula: return "Choose a formula."
	if mod.get("input_mode")=="Scaled" and not mod.scale_stat and not mod.get("count_condition",""): return "Choose a scaling stat."
	if mod.get("numeric_only",false):
		if mod.condition or mod.scope or mod.timing!="Automatic" or mod.targeting.get("activation","Automatic")!="Automatic":
			return "Use a trait to control when this bonus is active."
		if mod.selection and book.values(mod.selection).get("condition",""):
			return "Choose a selection without an activation condition."
	if mod.get("ranged",false):
		if mod.amount_max < mod.amount: return "Maximum must be at least the minimum."
		if mod.get("formula","") or mod.get("scale_stat",""): return "Choose a range or a calculated value."
	if mod.get("damage_mode","None")!="None":
		if mod.targeting.get("kind")!="Weapons" or not book.rows.has(mod.stat) or book.Owners.policy(book,mod.stat).field!="base_damage":
			return "Choose a weapon damage type."
		if mod.damage_mode!="Adjust":
			if mod.operation!="Percent" or mod.amount<0: return "Choose a non-negative percentage."
			if mod.damage_source==mod.damage_type: return "Choose a different destination type."
		elif mod.operation not in ["Percent","Add","Subtract"]: return "Adjust damage by points or percentage."
	if mod.get("assignment","Excluded")!="Excluded" and mod.get("damage_mode","None")=="None":
		var match_info: Dictionary = book.Groups.find_group(book,"",mod)
		if match_info.error: return match_info.error
	return ""


## Only the consumer supplies a random stream. Never advance it for a preview.
static func roll(mod: Dictionary, rng: RandomNumberGenerator) -> float:
	if not mod.get("ranged",false): return mod.amount
	if mod.amount==floorf(mod.amount) and mod.amount_max==floorf(mod.amount_max):
		return rng.randi_range(int(mod.amount),int(mod.amount_max))
	return rng.randf_range(mod.amount,mod.amount_max)


static func endpoint(mod: Dictionary, upper: bool) -> float:
	if mod.get("ranged",false) and (upper != (mod.operation=="Subtract")): return mod.amount_max
	return mod.amount


## Preserve the original identity even when a group limits or ignores a grant.
static func grouped(book, pairs: Array, disabled: Array) -> Array:
	if not book.ids("Stacking groups"): return pairs
	var groups := {}
	var output := []
	for pair in pairs:
		var mod: Dictionary = pair[0]
		if not mod.has("assignment") or mod.has("duration") or pair.size()<4 or pair[2] in disabled or mod.has("unavailable"):
			output.append(pair)
			continue
		var chosen: Dictionary = book.Groups.find_group(book,pair[3],mod)
		if not chosen.id:
			output.append(pair)
			continue
		groups.get_or_add(chosen.id,[]).append({"amount":absf(mod.amount),"token":pair[2],"pair":pair})
	for id in groups:
		var group: Dictionary = book.values(id)
		var combined: Dictionary = book.Groups.evaluate(book,id,group,groups[id])
		if combined.error:
			for item in groups[id]: output.append(item.pair)
			continue
		var left: float = combined.value
		for row in combined.lines:
			var pair: Array = row.pair.duplicate()
			var mod: Dictionary = pair[0].duplicate()
			var used := minf(left,row.get("applied",left)) if not row.reason else 0.0
			left -= used
			mod.requested = mod.amount
			mod.amount = used * signf(mod.amount)
			mod.group_name = book.title(id)
			if row.reason: mod.unavailable = mod.group_name+" · "+row.reason
			output.append([mod,pair[1],pair[2],pair[3]])
	return output
