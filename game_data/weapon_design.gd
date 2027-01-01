extends RefCounted
## Editor projections use the same definitions, grants and slot patches as Playtest.
const Gear := preload("res://game_data/weapon_properties.gd")
const SCALED := {"mass":"weight_factor", "base_damage":"damage_factor", "durability":"weapon_durability"}


static func automatic(book, id: String, key: String, material: String):
	var spec = book.properties("Weapons")[key]
	var base = book.values(book.rows[id].parent).get(key, spec.default_value)
	if book.rows.get(material, {}).get("kind") != "Materials": return base
	var factor = book.values(material)[SCALED[key]]
	return factor if key == "durability" else snappedf(base * factor, spec.step)


static func compatibility(book, traits: Array, target: String) -> Dictionary:
	var data: Dictionary = book.values(target)
	var errors := []
	if target in data.incompatible_traits or target in data.required_traits: errors.append("A trait cannot require or exclude itself")
	var warnings := []
	for need in data.required_traits:
		if need not in traits: errors.append("Requires " + book.title(need))
	for other in traits:
		if other == target: continue
		var also: Dictionary = book.values(other)
		if other in data.incompatible_traits or target in also.incompatible_traits:
			errors.append("Incompatible with " + book.title(other))
		if other in data.warn_traits:
			warnings.append(data.compatibility_note if data.compatibility_note else "Review with " + book.title(other))
	return {"errors":errors,"warnings":warnings}


static func skill_issue(book, weapon: String, slot: String, skill: String) -> String:
	var data: Dictionary = book.values(skill)
	var clip: String = book.values(data.animation).get("clip", "Unassigned")
	if clip == "Unassigned": return "Missing animation"
	if weapon in data.exclude_weapons: return "Excluded for this weapon"
	if weapon not in data.always_include and data.weapon_selection:
		var result: Dictionary = book.Selections.check(book, data.weapon_selection, weapon, {})
		if result.state != "Applied": return result.reason
	if Gear.SLOTS.keys().any(func(k): return data["fits_" + k]):
		if not data.get("fits_" + slot, false): return "Incompatible attack slot"
	elif slot != "special" and clip.to_lower() != slot:
		return "Choose this slot under Skills to allow it"
	return ""


static func problem(book, weapon: String, data: Dictionary) -> String:
	for key in data.traits:
		var check := compatibility(book, data.traits, key)
		var item := trait_data(book,weapon,key)
		if item.damage_rule=="Convert damage" and (item.damage_amount < 0 or item.damage_amount > 100):
			return book.title(key)+" · Conversion must be between 0% and 100%."
		if item.damage_rule=="Add damage" and (item.damage_amount < 0 or (item.damage_max and item.damage_max < item.damage_amount)):
			return book.title(key)+" · Check the damage range."
		if check.errors: return book.title(key) + " · " + check.errors.front()
	for key in Gear.SLOTS:
		if data["slot_" + key] == "Locked" and not data["unlock_" + key]:
			return book.title(weapon) + " · Choose an unlock condition for " + Gear.SLOTS[key]
	return ""


static func trait_data(book, weapon: String, key: String) -> Dictionary:
	var state: Dictionary = book.Entries.resolve(book, weapon, "traits")
	return book.values(key).merged(state.settings.get(key, {}), true)


static func damage(book, weapon: String) -> Dictionary:
	var data: Dictionary = book.values(weapon)
	var primary: String = data.get("primary_damage","Slashing")
	var original := {primary:float(data.base_damage)}
	var low := original.duplicate()
	var high := low.duplicate()
	var sources := {}
	var changes := {}
	var inactive := []
	var penetration := {}
	var converted := 0.0
	for key in data.traits:
		var item := trait_data(book,weapon,key)
		var dest: String = item.damage_type
		if item.penetration: penetration[key] = [dest, item.penetration]
		var op: String = item.damage_rule
		if op == "None": continue
		var amount: float = item.damage_amount
		if op == "Increase or decrease":
			changes[key] = [item.damage_source, amount]
			continue
		var upper: float = maxf(amount,item.damage_max)
		if op != "Add damage":
			if not matches_damage(item.damage_source, primary):
				inactive.append(key)
				continue
			amount = original[primary] * amount / 100.0
			upper = amount
			if op == "Convert damage":
				converted += amount
				low[primary] -= amount
				high[primary] -= amount
		low[dest] = low.get(dest,0.0) + amount
		high[dest] = high.get(dest,0.0) + upper
		sources.get_or_add(dest, []).append(key)
	var rates := {}
	for key in changes:
		var found := false
		for dest in low:
			if high[dest] <= 0 or not matches_damage(changes[key][0],dest): continue
			found = true
			rates[dest] = rates.get(dest,0.0) + changes[key][1]
			sources.get_or_add(dest, []).append(key)
		if not found: inactive.append(key)
	for dest in rates:
		for totals in [low, high]:
			totals[dest] = maxf(0,book.change(totals[dest],"Percent",rates[dest]))
	return {"low":low,"high":high,"sources":sources,"inactive":inactive,"penetration":penetration,
		"conflict":converted > original[primary]}


static func matches_damage(category: String, kind: String) -> bool:
	return category in [kind, "All damage", "All physical damage" if kind in Gear.PHYSICAL else "All elemental damage"]


# Parameter keys use the effect UUID so renaming or reordering effects cannot redirect overrides.
static func param(book, token: String, key: String) -> String:
	return "fx:" + book.record(token).uuid + ":" + key


static func parameters(book, _target: String, token: String, patches: Dictionary) -> Dictionary:
	var data: Dictionary = book.values(token)
	var result := {}
	for key in ["amount","chance","duration"]:
		if data.get("expose_" + key, false):
			var field := param(book, token, key)
			if patches.has(field): result[key] = patches[field]
	return result


static func apply_variant(book, weapon: String, original: String, copy: String) -> void:
	var cfg := trait_data(book,weapon,original)
	for k in ["damage_amount","damage_max","penetration"]:
		book.edit_field(copy,k,cfg[k])
	var current: Array = book.values(original).effects
	var copied: Array = book.values(copy).effects
	for i in current.size():
		var changes := parameters(book,original,current[i],cfg)
		for field in changes:
			book.Entries.override_value(book,copy,"effects",copy,copied[i],field,changes[field])


static func replace(book, weapon: String, original: String, other: String) -> void:
	var before: Dictionary = book.Entries.resolve(book,weapon,"traits")
	var next: Array = before.ids.duplicate()
	next.erase(original)
	if other and other not in next: next.append(other)
	book.edit_field(weapon,"traits",next)
	for grant in book.Entries.resolve(book,weapon,"traits").active:
		if grant.id == original and grant.source != weapon:
			book.Entries.enable(book,weapon,"traits",grant.source,original,false)
	var row: Dictionary = book.rows[weapon]
	var uuid: String = book.rows[original].uuid
	var links: Dictionary = row.get("trait_variants",{})
	for source in links.keys():
		if links[source] != uuid: continue
		if other: links[source] = book.rows[other].uuid
		else: links.erase(source)
	if other and before.active.any(func(g): return g.id == original and g.source != weapon):
		links[uuid] = book.rows[other].uuid
	if links: row.trait_variants = links
	else: row.erase("trait_variants")


static func restore(book, weapon: String, original: String) -> void:
	var row: Dictionary = book.rows[weapon]
	var next: Array = book.values(weapon).traits.duplicate()
	var uuid: String = book.rows[original].uuid
	var links: Dictionary = row.get("trait_variants",{})
	var previous: String = links.get(uuid,"")
	for key in next.duplicate():
		if book.rows[key].uuid == previous: next.erase(key)
	links.erase(uuid)
	if not links: row.erase("trait_variants")
	if original not in next: next.append(original)
	book.edit_field(weapon,"traits",next)
