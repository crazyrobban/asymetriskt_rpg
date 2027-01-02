extends RefCounted
## Project only authored effects. No actor, simulated target or activation rolls.
const SECTIONS := ["Weapon effects","Skill effects","Disabled effects"]
var entries := []
var issues := 0


func collect(book, weapon: String) -> Array:
	entries = []
	issues = 0
	var traits: Dictionary = book.Entries.resolve(book,weapon,"traits")
	for grant in traits.active + traits.disabled:
		var off: bool = grant in traits.disabled
		var owner: String = grant.id
		var state: Dictionary = book.Entries.resolve(book,owner,"effects")
		for effect in state.active + state.disabled:
			var params: Dictionary = effect.params.duplicate()
			params.merge(book.Weapons.parameters(book,owner,effect.id,grant.params),true)
			_add(book,effect.id,owner,grant.source,"Trait",off or effect in state.disabled,params)
	# Existing library records may have direct links from the earlier editor.
	var old: Dictionary = book.Entries.resolve(book,weapon,"effects")
	for grant in old.active + old.disabled:
		_add(book,grant.id,grant.source,grant.source,"Legacy weapon",grant in old.disabled,grant.params)
	var skills: Dictionary = book.slots(weapon,true)
	for slot in skills:
		var skill: Dictionary = skills[slot]
		var state: Dictionary = book.Entries.resolve(book,skill.skill,"effects")
		for token in skill.fields.effects:
			_add(book,token,skill.skill,skill.source,"Skill",skill.removed,state.settings.get(token,{}),slot)
	var groups := {}
	for entry in entries:
		var item: Dictionary = groups.get_or_add(entry.identity,{"identity":entry.identity,"sources":[],"section":2})
		item.sources.append(entry)
		if not entry.disabled: item.section = mini(item.section,1 if entry.kind=="Skill" else 0)
	return groups.values()


func _add(book, token: String, owner: String, origin: String, kind: String, disabled: bool, params: Dictionary, slot := "") -> void:
	var record: Dictionary = book.record(token)
	var identity: String = record.get("shared","")
	if not identity: identity = token
	var data: Dictionary = book.values(token).merged(params,true)
	var trigger: String = book.values(data.get("trigger","")).get("event","Missing trigger")
	var condition: String = book.title(data.get("condition",""))
	var stat: String = book.title(data.get("stat",""))
	var action: String = data.get("operation","Missing action")
	var severity := ""
	var message := ""
	if not record or trigger == "Missing trigger" or stat=="None":
		severity = "Error"
		message = "Choose a valid trigger and stat before publishing."
	elif data.chance == 0:
		severity = "Warning"
		message = "The activation chance is 0%. Open the source to change it."
	elif disabled:
		severity = "Information"
		message = "This source is disabled."
	if severity in ["Error","Warning"]: issues += 1
	var target: String = "Wielder" if data.get("target")=="Self" else "Enemy"
	var criteria := {"Source":kind,"Trigger":trigger,"Action":action,"Stat":stat,"Target":target,
		"Conditions":"Conditional" if data.get("condition","") else "Unconditional",
		"State":"Disabled" if disabled else "Active","Severity":severity}
	var search := " ".join([book.title(identity),book.title(token),book.title(owner),book.title(origin),
		book.title(data.get("trigger","")),condition,slot] + criteria.values())
	entries.append({"token":token,"identity":identity,"owner":owner,"origin":origin,"kind":kind,
		"disabled":disabled,"params":params,"data":data,"criteria":criteria,"search":search,
		"trigger":trigger,"condition":condition,"chance":str(data.get("chance","?"))+"%",
		"severity":severity,"message":message,"slot":slot})


static func common(items: Array, field: String) -> String:
	var first: String = items.front()[field]
	for item in items:
		if item[field] != first: return "Multiple" if field=="trigger" else "Varies"
	return first


static func action_text(entry: Dictionary) -> String:
	var data: Dictionary = entry.data
	if entry.severity=="Error": return entry.message
	var name: String = entry.criteria.Stat.to_lower()
	var amount: float = data.amount
	if data.operation in ["Add","Subtract","Percent"]:
		if data.operation=="Subtract": amount *= -1
		var verb := "Reduce" if amount < 0 else "Increase"
		if amount > 0 and data.stat in ["health","stamina","mana"]: verb = "Restore"
		return "%s %s by %s%s" % [verb,name,absf(amount),"%" if data.operation=="Percent" else ""]
	return "%s %s · %s" % [data.operation,name,amount]


static func explanation(entry: Dictionary) -> String:
	var data: Dictionary = entry.data
	if entry.severity=="Error": return entry.message
	var condition: String = "" if not data.condition else ", if "+entry.condition
	var duration := " for %s seconds" % data.duration if data.duration else ""
	var repeat := " every %s seconds" % data.interval if data.interval else ""
	var chance: String = "will" if data.chance==100 else "has a "+entry.chance+" chance to"
	return "%s%s, this effect %s %s%s%s. Target: %s." % [
		entry.trigger,condition,chance,action_text(entry).to_lower(),repeat,duration,entry.criteria.Target]
