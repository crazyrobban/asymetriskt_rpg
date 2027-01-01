extends RefCounted
## Editor-neutral definition information. Resolve local ownership without
## exposing storage keys and preserve separate paths to shared definitions.
static func describe(book, id: String, host: String) -> Dictionary:
	var record: Dictionary = book.record(id)
	if not record: return {}
	var local := id.begins_with("@")
	var root: String = book.Local.owner_of(book,id) if local else id
	var values: Dictionary = book.values(id)
	var kind: String = record.kind
	var origin: String = "Stored on "+book.title(root) if local else "Shared definition"
	var description: String = values.get("description",record.get("note",""))
	var links := []
	var users := []
	if local:
		links = book.Local.field_links(book,kind,values)
		if record.get("shared",""): links.append(record.shared)
		users = [root]
	else:
		links = book.links(id)
		users = book.references(id)
	match kind:
		"Modifiers":
			description = book.title(root)+" changes "+preload("res://game_data/modifier_rules.gd").property(book,values)+"."
			if root!=host: origin = "From "+book.title(root)
		"Traits":
			if book.properties(book.record(host).kind).has("traits"):
				for grant in book.Entries.resolve(book,host,"traits").active:
					if grant.id==id: origin = "Granted by "+book.title(grant.source)
			if values.damage_rule!="None": description = values.damage_rule+" · "+values.damage_type
		"Groups":
			description += "    "+str(values.members.size())+" manually selected "+values.member_type.to_lower()
		"Stacking groups":
			description = values.method+" for "+book.title(values.stat)
			if values.capped: description += " up to "+str(values.strength_cap)+book.Groups.unit(book,values)
		"Stats":
			description = "Higher values are better." if book.Owners.policy(book,id).higher else "Lower values are better."
		"Formulas": description = values.expression
	var linked := []
	for ref in links:
		if ref and ref!=id and ref not in linked and book.record(ref): linked.append(ref)
	return {"name":book.title(id),"kind":kind,"owner":root,"origin":origin,"description":description.strip_edges(),"links":linked,"users":users}
