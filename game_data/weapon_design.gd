extends RefCounted
## Editor projections use the same definitions, grants and slot patches as Playtest.
const Gear := preload("res://game_data/weapon_properties.gd")
const SCALED := {"mass":"weight_factor", "base_damage":"damage_factor", "durability":"weapon_durability"}


# Older drafts stored two independently inherited values on weapons and types.
# Copy only affected rows so a rejected load never edits the caller's snapshot.
const LEGACY := {"armour_penetration":"penetration", "flat_penetration":"flat_penetration"}


static func extract_legacy(rows: Dictionary) -> Dictionary:
	var legacy := {}
	for id in rows:
		var row = rows[id]
		if not row is Dictionary: continue
		# Field-backed stats may have been registered even when no weapon
		# changed the default. Keep the stat ID and its modifiable setting.
		if row.get("kind") == "Stats" and row.get("stat_config") is Dictionary:
			var cfg: Dictionary = row.stat_config
			if cfg.get("field") in LEGACY and cfg.get("modes") is Dictionary and cfg.modes.has("Weapons"):
				rows[id] = row.duplicate(true)
				rows[id].stat_config.field = LEGACY[cfg.field]
				rows[id].stat_config.modes = {"Traits":"Universal"}
		if row.get("kind") not in ["Weapons","Weapon types"]: continue
		if not row.get("fields") is Dictionary: continue
		for field in LEGACY:
			if not row.fields.has(field): continue
			if not legacy.has(id):
				rows[id] = row.duplicate(true)
				legacy[id] = {}
			legacy[id][field] = row.fields[field]
			rows[id].fields.erase(field)
	return legacy


static func migrate_legacy(book, legacy: Dictionary) -> String:
	# Validate and resolve parent chains before adding grants. Stable IDs let
	# project drafts and independently read published snapshots agree.
	var created := {}
	for id in legacy:
		for field in legacy[id]:
			var amount = legacy[id][field]
			var key: String = LEGACY[field]
			if not book._valid_property(book.properties("Traits")[key],amount):
				return "Invalid penetration on "+book.title(id)
			if not amount: continue
			var uuid: String = book.Ids.original(field+"/"+book.rows[id].uuid)
			var link: String = book.unique_key("armour_piercing_"+uuid)
			var caption: String = "Armour piercing " + ("%" if key=="penetration" else "points") + " · " + book.title(id)
			book.rows[link] = {"kind":"Traits","title":caption.left(55),"uuid":uuid,"parent":"","note":"","moves":{},
				"fields":{"penetration_target":"Armour",key:amount,"allow_penetration_override":true}}
			created.get_or_add(id,{})[field] = link
	var items: Array = book.ids("Weapon types")+book.ids("Weapons")
	items.sort_custom(func(a,b): return book.lineage(a).size() < book.lineage(b).size())
	for id in items:
		var desired := {}
		var generated := []
		for owner in book.lineage(id):
			for field in legacy.get(owner,{}):
				var link: String = created.get(owner,{}).get(field,"")
				desired[field] = link
				if link: generated.append(link)
		if not generated: continue
		var active: Array = book.Entries.resolve(book,id,"traits").ids
		var next := active.duplicate()
		for link in generated:
			if link not in desired.values(): next.erase(link)
			elif link not in next: next.append(link)
		if active != next:
			book.rows[id] = book.rows[id].duplicate(true)
			book.Entries.edit_list(book,id,"traits",next)
	return ""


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


static func penetration(data: Dictionary) -> Dictionary:
	var target: String = data.damage_type if data.penetration_target == "Damage type" else data.penetration_target
	return {"target":target, "percent":data.penetration, "points":data.flat_penetration}


# Use assigned amounts as the bases for registered trait stats. The shared
# graph handles scaling, limits and locked stats without a simulated wielder.
static func effective_penetration(book, weapon: String, key: String, data: Dictionary) -> Dictionary:
	var inputs := {}
	var fields := {}
	for stat in book.stat_ids():
		var cfg: Dictionary = book.rows[stat].get("stat_config",{})
		if cfg.get("field") not in ["penetration","flat_penetration"]: continue
		if not cfg.get("modes",{}).has("Traits"): continue
		inputs[stat] = data[cfg.field]
		fields[stat] = cfg.field
	if not inputs: return penetration(data)
	var graph = book.Graph.new(book,"",weapon)
	graph.bind(key,inputs,{})
	var result := data.duplicate()
	for stat in inputs:
		var field: String = fields[stat]
		var item: Dictionary = graph.resolve(key,stat)
		if not item.has("effective") or item.has("problem"): continue
		var spec = book.properties("Traits")[field]
		result[field] = clampf(item.effective,spec.minimum,spec.maximum)
	return penetration(result)


# Use the same stat graph as Playtest with only the weapon and its own
# traits in scope. No character, attack, target or temporary effects.
static func overview(book, weapon: String, keys: Array, owned := {}) -> Dictionary:
	var data: Dictionary = book.values(weapon)
	var context: Dictionary = book.Targets.context(book,"",weapon)
	# A draft may have a modifier whose required stat has not been chosen yet.
	context.grants = context.grants.filter(func(grant): return book.record(grant.mod.stat).get("kind") == "Stats")
	var request: Dictionary = book.Targets.prepare(book,context,weapon,"Weapons",data)
	var result: Dictionary = book.Targets.calculate(book,request)
	var owners := {}
	for grant in context.grants:
		owners[grant.token] = grant.owner
	var rows := {}
	for key in keys:
		rows[key] = {"base":data[key],"total":data[key],"source":book.origin(weapon,key),
			"unit":book.properties(book.rows[weapon].kind)[key].unit,"changes":[],"calculation":{}}
	# Additional stats may have no field or modifiers. Resolve them on the
	# same graph so derived values and dependencies use the same inputs.
	for stat in owned:
		if not owned[stat].active or book.Owners.policy(book,stat).field: continue
		rows["stat/"+stat] = {"unit":book.values(stat).unit,"changes":[]}
		if not result.stats.has(stat):
			result.stats[stat] = request.graph.resolve(weapon,stat)
	for stat in result.stats:
		var key: String = book.Owners.policy(book,stat).field
		if not key: key = "stat/"+stat
		if not rows.has(key): continue
		var value: Dictionary = result.stats[stat]
		var row: Dictionary = rows[key]
		var base: Dictionary = book.Owners.resolve(book,weapon,stat)
		if base.active: row.source = base.origin
		row.base = value.base
		row.total = value.effective
		row.calculation = value
		for line in value.lines:
			if line.state != "Applied" or is_equal_approx(line.before,line.after): continue
			var owner: String = owners.get(line.token,"")
			var source: String = owner if owner in data.traits else line.origin
			row.changes.append({"source":source,"modifier":line.origin,"before":line.before,"after":line.after})
	return rows


# Apply the weapon stat graph once, then split the resulting damage by type.
# Both editors use this report. Stats can supply its already calculated row.
static func damage(book, weapon: String, base_row := {}, context := {}) -> Dictionary:
	if not base_row: base_row = overview(book,weapon,["base_damage"]).base_damage
	var primary: String = book.values(weapon).get("primary_damage","Slashing")
	var traits: Dictionary = book.Entries.resolve(book,weapon,"traits")
	var report := {"base_row":base_row,"low":{},"high":{},"sources":{},"inactive":[],
		"rules":[],"total":0.0,"maximum":0.0,"penetration":{},"conflict":false,"portions":[]}
	for key in traits.ids:
		var item: Dictionary = book.values(key).merged(traits.settings.get(key,{}),true)
		var entry := effective_penetration(book,weapon,key,item)
		if entry.percent or entry.points: report.penetration[key] = entry
		if item.damage_rule=="None": continue
		var line := _line(key,item)
		line.grants = traits.active.filter(func(g): return g.id==key)
		report.rules.append(line)
	var ctx: Dictionary = context if context else book.Targets.context(book,"",weapon)
	var graph = ctx.get("graph")
	if not graph:
		var request: Dictionary = book.Targets.prepare(book,ctx,weapon,"Weapons",book.values(weapon))
		graph = request.graph
	var supported := [primary]
	for rule in report.rules:
		if rule.data.damage_rule in ["Add damage","Convert damage","Gain additional damage"]:
			supported.append(rule.data.damage_type)
	for grant in ctx.grants:
		if book.record(grant.owner).get("kind")=="Traits" and grant.mod.get("damage_mode") in ["Convert damage","Gain additional damage"]:
			if book.Targets.check(book,grant.mod,grant.owner,weapon,ctx).state=="Applied": supported.append(grant.mod.damage_type)
	for grant in ctx.grants:
		var mod: Dictionary = grant.mod
		if mod.get("damage_mode","None")=="None": continue
		var check: Dictionary = book.Targets.check(book,mod,grant.owner,weapon,ctx)
		var calculated: Dictionary = graph.scaled(weapon,mod)
		var operation: String = mod.damage_mode
		if operation=="Adjust": operation = "Increase or decrease" if mod.operation=="Percent" else "Points"
		var item := {"damage_rule":operation,"damage_type":mod.damage_type,"damage_source":mod.damage_source,
			"damage_amount":calculated.amount,"damage_max":calculated.get("amount_max",0),"allow_damage_override":false}
		var line := _line(grant.id,item)
		line.modifier = grant
		line.calculated = calculated
		if operation in ["Convert damage","Gain additional damage"] and mod.damage_type not in supported:
			line.reason = "Add a trait that supplies "+mod.damage_type.to_lower()+" damage or define the transfer on a trait."
		if check.state!="Applied": line.reason = check.reason
		if grant.token in ctx.get("disabled",[]): line.reason = "Disabled"
		if calculated.has("unavailable"): line.reason = calculated.unavailable
		if operation=="Convert damage" and grant.get("friendly",false) and not grant.get("accepted",false):
			line.reason = "Waiting for permission to convert damage"
		report.rules.append(line)
	preload("res://game_data/damage_parts.gd").resolve(report,primary,ctx.get("rng"))
	return report


static func _line(key: String, item: Dictionary) -> Dictionary:
	return {"id":key,"data":item,"low":0.0,"high":0.0,"basis_low":0.0,"basis_high":0.0,
		"limited":false,"grants":[],"matched":false,"reason":"","shares":{}}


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


# A trait can inherit and add distinct uses of the same modifier. Both
# identities survive renames. The outer trait patch identifies the weapon.
static func modifier_key(book, grant: Dictionary) -> String:
	return "mod:%s:%s" % [book.rows[grant.source].uuid,book.record(grant.id).uuid]


static func modifier_data(book, grant: Dictionary, trait_settings := {}) -> Dictionary:
	var data: Dictionary = book.Targets.merge(book.values(grant.id),grant.params)
	if trait_settings:
		var key := modifier_key(book,grant)
		data.amount = trait_settings.get(key,data.amount)
		data.weapon_label = trait_settings.get(key+":name",data.weapon_label)
	return data


static func apply_variant(book, weapon: String, original: String, copy: String) -> void:
	var mods: Array = book.Entries.resolve(book,original,"modifiers").active
	var copies: Array = book.Entries.resolve(book,copy,"modifiers").active
	var settings: Dictionary = book.Entries.resolve(book,weapon,"traits").settings.get(original,{})
	for i in mods.size():
		var key := modifier_key(book,mods[i])
		var grant: Dictionary = copies[i]
		if settings.has(key):
			book.Entries.override_value(book,copy,"modifiers",grant.source,grant.id,"amount",settings[key])
		if settings.has(key+":name"):
			book.Entries.name_modifier(book,copy,grant,{},settings[key+":name"])
	var cfg := trait_data(book,weapon,original)
	for k in ["damage_amount","damage_max","penetration","flat_penetration"]:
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
