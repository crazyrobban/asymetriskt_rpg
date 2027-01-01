extends RefCounted
## Embedded nodes have stable IDs within a definition. A link owns only its
## changes. Library rows continue to carry permanent definition UUIDs.
const P := preload("res://game_data/condition_values.gd")
const GROUPS := ["All", "Any", "None"]
const SETS := {"Weapons":"Weapons", "Armour":"Armour", "Accessories":"Accessories", "Equipment":"Equipment", "Inventory":""}
const COUNTS := ["Any", "All", "None", "At least", "At most", "Exactly", "Between"]
const LABELS := {-1:"Unavailable", 0:"Not satisfied", 1:"Satisfied"}


static func node(book, type: String, data := {}) -> Dictionary:
	return {"uid":book.Ids.fresh(), "type":type}.merged(data)


static func group(book, nodes := [], op := "All") -> Dictionary:
	return node(book,"Group",{"op":op,"nodes":nodes})


static func link(book, id: String) -> Dictionary:
	return node(book,"Link",{"link":book.rows[id].uuid})


static func fresh(book, root: Dictionary) -> Dictionary:
	var copy := root.duplicate(true)
	copy.uid = book.Ids.fresh()
	if root.has("nodes"): copy.nodes = root.nodes.map(func(n): return fresh(book,n))
	return copy


# Read old Compare / All / Any records without rewriting their resources.
static func expression(book, id: String) -> Dictionary:
	var data: Dictionary = book.values(id)
	if not data: return {}
	if data.get("logic", {}): return data.logic
	var root := {"uid":book.record(id).uuid,"negate":data.negate}
	if data.mode == "Compare":
		if not book.rows.has(data.stat): return {}
		root.merge({"type":"Test","left":P.stat(book,"Actor",data.stat),"op":data.compare,"value":data.threshold})
	else:
		root.merge({"type":"Group","op":data.mode,"nodes":[]})
		for child in data.children:
			if child.begins_with("@"): root.nodes.append(expression(book, child))
			elif book.rows.has(child):
				var uuid: String = book.rows[child].uuid
				root.nodes.append({"uid":uuid,"type":"Link","link":uuid})
	return root


static func find(root: Dictionary, uid: String) -> Dictionary:
	if root.get("uid") == uid: return root
	for n in root.get("nodes", []):
		var found := find(n,uid)
		if found: return found
	return {}


static func child_ids(root: Dictionary) -> Array:
	return root.get("nodes", []).map(func(n): return n.uid)


# Store scalar changes and explicit list choices only. Omitted children remain
# inherited. Disabling a child never destroys its identity or its changes.
static func delta(base: Dictionary, edited: Dictionary) -> Dictionary:
	var result := {}
	for key in edited:
		if key != "nodes" and base.get(key) != edited[key]: result.get_or_add("set", {})[key] = edited[key]
	for key in base:
		if key != "nodes" and key not in edited: result.get_or_add("erase", []).append(key)
	var old := child_ids(base)
	for child in edited.get("nodes", []):
		if child.uid not in old: result.get_or_add("add", []).append(child)
		else:
			var change := delta(find(base,child.uid),child)
			if change: result.get_or_add("children", {})[child.uid] = change
	if child_ids(edited) != old + child_ids({"nodes":result.get("add",[])}): result.order = child_ids(edited)
	return result


static func apply(base: Dictionary, patch: Dictionary) -> Dictionary:
	var result := base.duplicate(true)
	if not patch: return result
	for key in patch.get("erase", []): result.erase(key)
	result.merge(patch.get("set",{}),true)
	if not base.has("nodes"): return result
	var by_id := {}
	for n in base.nodes:
		if result.has("only") and n.uid not in result.only: continue
		by_id[n.uid] = apply(n,patch.get("children",{}).get(n.uid,{}))
	for n in patch.get("add",[]): by_id[n.uid] = n.duplicate(true)
	result.nodes = []
	for uid in patch.get("order",[]) + by_id.keys():
		if by_id.has(uid):
			result.nodes.append(by_id[uid])
			by_id.erase(uid)
	return result


static func resolve(book, use: Dictionary) -> Dictionary:
	var id: String = book.Targets.name_for(book,use.link)
	if book.record(id).get("kind") != "Conditions": return {}
	return apply(expression(book,id), use.get("edits",{}))


static func valid_patch(book, patch: Variant) -> bool:
	if not patch is Dictionary: return false
	for key in patch:
		match key:
			"erase", "order":
				if not patch[key] is Array: return false
				for v in patch[key]:
					if not v is String or v in ["type","uid","nodes"]: return false
			"set":
				if not patch[key] is Dictionary or patch[key].keys().any(func(k): return k in ["type","uid","nodes"]): return false
				if patch[key].has("only") and not patch[key].only is Array: return false
			"add":
				if not patch.add is Array: return false
				for n in patch.add:
					if not shape(book,n): return false
			"children":
				if not patch.children is Dictionary: return false
				for uid in patch.children:
					if not book.Ids.valid(uid) or not valid_patch(book,patch.children[uid]): return false
			_: return false
	return true


static func shape(book, n: Variant) -> bool:
	if not n is Dictionary or not book.Ids.valid(n.get("uid")): return false
	if not n.get("disabled",false) is bool or not n.get("negate",false) is bool: return false
	match n.get("type"):
		"Test": return n.get("left") is Dictionary and n.get("op") is String
		"Link": return book.Ids.valid(n.get("link")) and valid_patch(book,n.get("edits",{}))
		"Group", "Collection":
			if not n.get("nodes") is Array or n.get("op") not in GROUPS or not n.get("only",[]) is Array: return false
			var seen := {}
			for child in n.nodes:
				if not shape(book,child) or seen.has(child.uid): return false
				seen[child.uid] = true
			return true
	return false


static func references(book, data: Variant, result: Array) -> void:
	if data is Array:
		for v in data: references(book,v,result)
	elif data is Dictionary:
		for key in data:
			if key in ["link","stat","value"]:
				var values: Array = data[key] if data[key] is Array else [data[key]]
				for uuid in values:
					if not book.Ids.valid(uuid): continue
					var id: String = book.Targets.name_for(book,uuid)
					if id and id not in result: result.append(id)
			elif key == "points" and data[key] and data.get("stat") is String:
				var max_id := "max_" + str(book.Targets.name_for(book,data.stat))
				if book.rows.has(max_id): result.append(max_id)
			else: references(book,data[key],result)


static func problem(book, n: Dictionary, item := "", stack := []) -> String:
	if not shape(book,n): return "Malformed condition"
	match n.type:
		"Test": return P.problem(book,n,item)
		"Link":
			if n.link in stack: return "Circular condition link"
			var next := resolve(book,n)
			if not next: return "Missing linked condition"
			for uid in n.get("edits",{}).get("children",{}):
				if not find(next,uid): return "Review overrides on a removed condition"
			return problem(book,next,item,stack + [n.link])
		"Collection":
			if n.get("subject") not in ["Actor","Target"] or n.get("collection") not in SETS or n.get("count") not in COUNTS: return "Choose a collection and requirement"
			if n.get("collection") == "Inventory": return "Inventory is not supported yet"
			if not n.get("slots",[]) is Array or not n.get("occupied",false) is bool: return "Invalid slots"
			for slot in n.get("slots",[]):
				if slot not in book.S.Armour.SLOTS or not slot or n.collection != "Armour": return "Invalid equipment slot"
			for k in ["min","max"]:
				if not n.get(k,0) is int or n.get(k,0) < 0: return "Use a whole item count"
			if n.count == "Between" and n.get("min",0) > n.get("max",0): return "Invalid count range"
			item = SETS[n.collection]
	for child in n.nodes:
		var message := problem(book,child,item,stack)
		if message: return message
	return ""


static func combine(states: Array, op: String) -> int:
	if not states: return P.UNKNOWN
	if op == "All":
		if P.NO in states: return P.NO
		return P.UNKNOWN if P.UNKNOWN in states else P.YES
	if P.YES in states: return int(op == "Any")
	return P.UNKNOWN if P.UNKNOWN in states else int(op == "None")


static func count_result(n: Dictionary, states: Array) -> int:
	if not states and n.count == "All": return P.NO
	if n.count in GROUPS: return combine(states,n.count) if states else int(n.count == "None")
	var lo := states.count(P.YES)
	var hi := lo + states.count(P.UNKNOWN)
	var minimum: int = n.get("min",0)
	var maximum: int = n.get("max",0) if n.count == "Between" else minimum
	if n.count == "At least": maximum = maxi(hi,minimum)
	if n.count == "At most": minimum = 0
	if lo >= minimum and hi <= maximum: return P.YES
	if hi < minimum or lo > maximum: return P.NO
	return P.UNKNOWN


static func _items(book, n: Dictionary, ctx: Dictionary, stack: Array) -> Dictionary:
	var actor: String = ctx.get(n.subject.to_lower(),"")
	if book.record(actor).get("kind") != "Characters": return unknown("Missing " + n.subject)
	var data: Dictionary = book.values(actor)
	var items := []
	if n.collection in ["Equipment","Weapons"]:
		var weapon: String = ctx.get("weapon",data.weapon) if n.subject == "Actor" else data.weapon
		if weapon: items.append(weapon)
	if n.collection in ["Equipment","Accessories"]: items.append_array(data.accessories)
	if n.collection in ["Equipment","Armour"]: items.append_array(data.armour)
	var slots: Array = n.get("slots",[])
	var missing := slots.duplicate()
	var seen := {}
	var children := []
	var states := []
	for id in items:
		if seen.has(id): continue
		seen[id] = true
		if slots:
			var slot: String = book.values(id).get("slot","")
			if slot not in slots: continue
			missing.erase(slot)
		var entry := _group(book,n,ctx.merged({"item":id},true),stack)
		entry.label = book.title(id)
		children.append(entry)
		states.append(entry.state)
	var state := count_result(n,states)
	var reason := "%d of %d match" % [states.count(P.YES),states.size()]
	if missing and n.get("occupied",false):
		state = P.NO
		reason = "Empty slots · " + ", ".join(missing)
	return {"state":state,"reason":reason,"children":children}


static func _group(book, n: Dictionary, ctx: Dictionary, stack: Array) -> Dictionary:
	var children := []
	var states := []
	for child in n.nodes:
		if child.get("disabled",false): continue
		var entry := evaluate(book,child,ctx,stack)
		children.append(entry)
		states.append(entry.state)
	return {"state":combine(states,n.op),"children":children,"reason":"" if states else "No active conditions"}


static func unknown(reason: String) -> Dictionary:
	return {"state":P.UNKNOWN,"reason":reason}


static func evaluate(book, n: Dictionary, ctx: Dictionary, stack := []) -> Dictionary:
	var out: Dictionary
	if n.get("disabled",false): return unknown("Disabled")
	match n.get("type"):
		"Test": out = P.check(book,n,ctx)
		"Group": out = _group(book,n,ctx,stack)
		"Collection": out = _items(book,n,ctx,stack)
		"Link":
			if n.link in stack: return unknown("Circular condition")
			var nested := evaluate(book,resolve(book,n),ctx,stack + [n.link])
			out = {"state":nested.state,"reason":nested.reason,"children":[nested]}
		_: return unknown("Missing condition")
	if n.get("negate",false) and out.state != P.UNKNOWN: out.state = 1 - out.state
	out.uid = n.uid
	out.label = summary(book,n,false)
	return out


static func display(book, v: Variant) -> String:
	if v is Array: return ", ".join(v.map(func(x): return display(book,x)))
	if book.Ids.valid(v): return book.title(book.Targets.name_for(book,v))
	return str(v)


static func caption(book, o: Dictionary) -> String:
	var name: String = display(book,o.stat) if o.has("stat") else o.get("field","").capitalize()
	if o.get("field") == "mass": name = "Weight"
	if o.get("points",false): name += " (pts)"
	return " → ".join([o.get("subject","?")] + o.get("path",[]) + [name])


static func summary(book, n: Dictionary, deep := true) -> String:
	var text := "Choose a condition"
	match n.get("type"):
		"Test":
			text = caption(book,n.left) + " " + n.op.to_lower()
			if n.op not in P.PRESENT:
				text += " " + (caption(book,n.right) if n.has("right") else display(book,n.get("value","?")))
			if n.op in ["Between","Outside"]: text += " – " + str(n.get("until",0))
			if not n.has("right") and n.op not in P.PRESENT:
				var desc := P.describe(book,n.left)
				if desc.get("unit",""): text += (" " if desc.unit != "%" else "") + desc.unit
		"Link": text = display(book,n.link) + (" (modified)" if n.get("edits",{}) else "")
		"Group", "Collection":
			var active: Array = n.nodes.filter(func(c): return not c.get("disabled",false))
			text = n.op + " (%d)" % active.size()
			if n.type == "Collection":
				var amount := "" if n.count in GROUPS else " " + str(n.get("min",0))
				if n.count == "Between": amount += "–" + str(n.get("max",0))
				text = n.subject + " · " + n.count + amount + " " + n.collection + " · " + text
			if deep: text += " · " + " / ".join(active.map(func(c): return summary(book,c)))
	return ("NOT " if n.get("negate",false) else "") + text


static func check_id(book, id: String, ctx: Dictionary) -> Dictionary:
	if not id: return {"state":P.YES,"reason":""}
	var data: Dictionary = book.values(id)
	if not data: return unknown("Missing condition")
	if data.logic: return evaluate(book,data.logic,ctx)
	var out: Dictionary
	if data.mode == "Compare":
		var inputs: Dictionary = ctx.get("inputs",{})
		if not inputs.has(data.stat): return unknown("Missing " + book.title(data.stat))
		out = {"state":int(P.compare(inputs[data.stat],data.compare,data.threshold)),"reason":""}
	else:
		var states: Array = data.children.map(func(child): return check_id(book,child,ctx).state)
		out = {"state":combine(states,data.mode),"reason":""}
	if data.negate and out.state != P.UNKNOWN: out.state = 1 - out.state
	return out

# Review snapshots include the resolved behaviour of linked conditions so an
# upstream edit masked by a local override keeps the old approval.
static func expanded(book, n: Dictionary, stack := []) -> Dictionary:
	if n.get("type") == "Link":
		if n.link in stack: return {}
		var result := expanded(book,resolve(book,n),stack + [n.link])
		if n.get("negate",false): result.negate = not result.get("negate",false)
		if n.get("disabled",false): result.disabled = true
		return result
	var result := n.duplicate(true)
	if n.has("nodes"): result.nodes = n.nodes.map(func(child): return expanded(book,child,stack))
	return result


static func warnings(book, n: Dictionary) -> Array:
	var result := []
	if n.get("type") not in ["Group","Collection"]: return result
	var labels := []
	var bounds := {}
	for child in n.nodes:
		if child.get("disabled",false): continue
		var text := summary(book,child)
		if text in labels: result.append("Repeated check · " + text)
		labels.append(text)
		result.append_array(warnings(book,child))
		if n.op != "All" or child.type != "Test" or child.get("negate",false) or not child.get("value") is float and not child.get("value") is int: continue
		var key := caption(book,child.left)
		var b: Array = bounds.get_or_add(key,[-INF,INF,false,false])
		if child.op in ["At least","Above","Equal","Between"] and child.value >= b[0]:
			b[2] = child.op == "Above" or (child.value == b[0] and b[2])
			b[0] = child.value
		if child.op in ["At most","Below","Equal","Between"]:
			var v = child.get("until",child.value) if child.op == "Between" else child.value
			if v <= b[1]:
				b[3] = child.op == "Below" or (v == b[1] and b[3])
				b[1] = v
		if b[0] > b[1] or (b[0] == b[1] and (b[2] or b[3])): result.append("Conflicting limits · " + key)
	if not labels: result.append("Empty group · unavailable until a check is active")
	return result
