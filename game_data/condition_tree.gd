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
	if not n.get("unrestricted",false) is bool or not n.get("title","") is String or not n.get("note","") is String: return false
	if not n.get("subset","") is String or not n.get("calculation","") is String: return false
	match n.get("type"):
		"Test": return n.get("left") is Dictionary and n.get("op") is String
		"Link": return book.Ids.valid(n.get("link")) and valid_patch(book,n.get("edits",{}))
		"Group", "Collection":
			if not n.get("nodes") is Array or n.get("op") not in (COUNTS if n.type == "Group" else GROUPS) or not n.get("only",[]) is Array: return false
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
			if key in ["link","stat","value","calculation","subset"]:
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
	if n.type == "Group" and n.op not in GROUPS:
		var low = n.get("min",0)
		var high = n.get("max",0)
		if not low is int or not high is int or low < 0 or high < 0: return "Use whole, non-negative counts."
		if n.op == "Between" and low > high: return "Minimum count cannot exceed maximum."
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
			if n.get("subset",""):
				var id: String = book.Targets.name_for(book,n.subset)
				if book.record(id).get("kind") not in ["Groups","Selections"]: return "Choose an existing group or selection."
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


static func counted_rule(book, id: String) -> Dictionary:
	var root := expression(book,id)
	if root.get("disabled",false): return {}
	if root.get("type") == "Group" and root.nodes.size() == 1: root = root.nodes[0]
	return root if root.get("type") == "Collection" and not root.get("disabled",false) else {}


static func _items(book, n: Dictionary, ctx: Dictionary, stack: Array) -> Dictionary:
	var actor: String = ctx.get(n.subject.to_lower(),"")
	if book.record(actor).get("kind") != "Characters" and not ctx.get("equipment",{}).has(n.subject): return unknown("Missing " + n.subject)
	var data: Dictionary = book.values(actor)
	var items := []
	if n.collection in ["Equipment","Weapons"]:
		var weapon: String = ctx.get("weapon",data.get("weapon","")) if n.subject == "Actor" else data.get("weapon","")
		if weapon: items.append(weapon)
	if n.collection in ["Equipment","Accessories"]: items.append_array(data.get("accessories",[]))
	if n.collection in ["Equipment","Armour"]: items.append_array(data.get("armour",[]))
	if ctx.get("equipment",{}).has(n.subject):
		items = ctx.equipment[n.subject].filter(func(k): return n.collection == "Equipment" or book.record(k).get("kind") == n.collection)
	var subset: String = book.Targets.name_for(book,n.get("subset",""))
	if n.get("subset","") and not subset: return unknown("Missing equipment filter")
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
		var allowed := true
		if subset:
			if book.record(subset).kind == "Groups":
				allowed = book.Selections.matches(book,{"groups":[n.subset]},id,"",[])
			else:
				if subset in ctx.get("checking_selections",[]): return unknown("Circular equipment selection")
				var next := ctx.merged({"checking_selections":ctx.get("checking_selections",[])+[subset]},true)
				var result: Dictionary = book.Selections.check(book,subset,id,next)
				if result.state in ["Invalid","Unavailable"]: return unknown(result.reason)
				allowed = result.state == "Applied"
		var entry: Dictionary
		if not allowed: entry = {"state":P.NO,"reason":"Outside "+book.title(subset)}
		elif subset and n.nodes.is_empty(): entry = {"state":P.YES,"reason":"Matches "+book.title(subset)}
		else: entry = _group(book,n,ctx.merged({"item":id},true),stack)
		entry.label = book.title(id)
		children.append(entry)
		states.append(entry.state)
	var state := count_result(n,states)
	var reason := "%d of %d match" % [states.count(P.YES),states.size()]
	if missing and n.get("occupied",false):
		state = P.NO
		reason = "Empty slots · " + ", ".join(missing)
	return {"state":state,"reason":reason,"children":children,"matches":states.count(P.YES),"uncertain":states.count(P.UNKNOWN),"total":states.size()}


static func _group(book, n: Dictionary, ctx: Dictionary, stack: Array) -> Dictionary:
	var children := []
	var states := []
	for child in n.nodes:
		if child.get("disabled",false): continue
		var entry := evaluate(book,child,ctx,stack)
		children.append(entry)
		states.append(entry.state)
	if not states:
		if n.get("unrestricted",false): return {"state":P.YES,"children":[],"reason":"No restrictions"}
		return unknown("No active conditions")
	var verdict := count_result(n.merged({"count":n.op},true),states)
	return {"state":verdict,"children":children,"reason":"","matches":states.count(P.YES),"total":states.size()}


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
	if v is float: return str(int(v)) if v==floor(v) and absf(v)<1e15 else String.num(v)
	if book.Ids.valid(v): return book.title(book.Targets.name_for(book,v))
	return str(v)


static func subject_name(key: String) -> String:
	return {"Actor":"Character","Weapon used":"Weapon used","Target":"Target",
		"Source":"Entry being checked","Item":"Each equipped item","Skill":"Skill used"}.get(key,key)


static func relationship(n: Dictionary, key := "op") -> String:
	var name: String = n.get(key,"All")
	if name in GROUPS: return {"All":"All","Any":"At least one","None":"None"}[name]
	var low := str(n.get("min",0))
	return "Between "+low+" and "+str(n.get("max",0)) if name=="Between" else name+" "+low


static func suggested_title(n: Dictionary) -> String:
	if n.type == "Collection": return "Equipped "+("items" if n.collection=="Equipment" else n.collection.to_lower())
	var people := []
	for child in n.nodes:
		if child.get("disabled",false): continue
		var subject: String = child.get("left",{}).get("subject","")
		if subject not in people: people.append(subject)
	if people.size() == 1:
		return {"Actor":"Character requirements","Target":"Requirements for the target","Weapon used":"Weapon requirements",
			"Item":"Requirements for each item","Skill":"Skill requirements"}.get(people[0],"Requirements")
	return "Requirements"


static func caption(book, o: Dictionary) -> String:
	var name: String = display(book,o.stat) if o.has("stat") else o.get("field","").capitalize()
	if o.get("field") == "mass": name = "Weight"
	if o.get("field") == "cost": name = "Stamina cost"
	if o.get("points",false): name += " (points)"
	var mode: String = o.get("read","Automatic")
	if mode != "Automatic": name += " ("+mode.to_lower()+")"
	var who := subject_name(o.get("subject","?"))
	if o.get("path",[]): return name+" of "+who.to_lower()+" / "+" / ".join(o.path)
	if o.get("subject") == "Weapon used": who = "Weapon"
	if o.get("subject") == "Skill": who = "Skill"
	return who+"'s "+name


static func summary(book, n: Dictionary, deep := true) -> String:
	var text := "Choose a requirement"
	match n.get("type"):
		"Test":
			var desc := P.describe(book,n.left)
			var suffix: String = desc.get("unit","")
			if suffix and suffix!="%": suffix = " "+suffix
			var comparison: String = {"Above":"more than","Below":"less than","Equal":"exactly","Exists":"is present","Missing":"is missing"}.get(n.op,n.op.to_lower())
			text = caption(book,n.left)+(" is " if n.op in ["At least","At most","Above","Below","Equal","Between","Outside"] else " ")+comparison
			if n.has("right"):
				var source := caption(book,n.right)
				match n.get("adjust",""):
					"Formula": source = display(book,n.get("calculation",""))+" ("+source+")"
					"Multiply by": source = str(n.factor)+" × "+source
					"Percentage of": source = str(n.factor)+"% of "+source
					"Add","Subtract","Divide by": source += {"Add":" + ","Subtract":" − ","Divide by":" ÷ "}[n.adjust]+str(n.factor)
				text += " "+source
			elif n.op not in P.PRESENT:
				var v := display(book,n.get("value","?"))
				if n.get("value") is bool: v = "Yes" if n.value else "No"
				text += " "+v+suffix
				if n.op in ["Between","Outside"]: text += " and "+str(n.get("until",0))+suffix+" (inclusive range)"
		"Link":
			text = display(book,n.link) + (" (local changes)" if n.get("edits",{}) else "")
		"Group","Collection":
			var active: Array = n.nodes.filter(func(c): return not c.get("disabled",false))
			var title: String = n.get("title",suggested_title(n))
			if n.type == "Group" and not active and n.get("unrestricted",false): return "No active requirements"
			text = title if active.size()==1 and n.op in ["All","Any"] else title+"  ·  "+relationship(n)+" of "+str(active.size())
			if n.type == "Collection":
				text = title+"  ·  "+relationship(n,"count")+"  ·  "+subject_name(n.subject)
				if n.get("subset",""): text += "  ·  "+display(book,n.subset)
				if active.size()>1: text += "  ·  "+relationship(n)+" checks per item"
			if deep and active:
				if active.size()==1 and n.type=="Group" and n.op in ["All","Any"] and not n.get("title",""):
					text = summary(book,active[0])
				else:
					text += " ("+" · ".join(active.map(func(c): return summary(book,c)))+")"
	return ("Reverse ("+text+")") if n.get("negate",false) else text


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


static func blockers(book, n: Dictionary) -> Array:
	if n.get("disabled",false): return []
	return warnings(book,n).filter(func(w): return w.begins_with("Conflicting limits") or w.begins_with("Impossible count"))


static func warnings(book, n: Dictionary, recursive := true) -> Array:
	var result := []
	if n.get("type") not in ["Group","Collection"]: return result
	var labels := []
	var bounds := {}
	for child in n.nodes:
		if child.get("disabled",false): continue
		var text := summary(book,child)
		var identity: Dictionary = child.duplicate(true)
		for key in ["uid","note","title"]: identity.erase(key)
		var signature := JSON.stringify(identity)
		var repeated := signature in labels
		if repeated: result.append("Repeated check · " + text)
		labels.append(signature)
		if repeated: continue
		if recursive: result.append_array(warnings(book,child))
		if n.op != "All" or child.has("right") or child.type != "Test" or child.get("negate",false) or not child.get("value") is float and not child.get("value") is int: continue
		var key := P.input_key(child.left)
		var b: Array = bounds.get_or_add(key,[-INF,INF,false,false])
		if child.op in ["At least","Above"] and b[0] != -INF: result.append("Overlapping lower limits · "+text)
		if child.op in ["At most","Below"] and b[1] != INF: result.append("Overlapping upper limits · "+text)
		if child.op in ["At least","Above","Equal","Between"] and child.value >= b[0]:
			b[2] = child.op == "Above" or (child.value == b[0] and b[2])
			b[0] = child.value
		if child.op in ["At most","Below","Equal","Between"]:
			var v = child.get("until",child.value) if child.op == "Between" else child.value
			if v <= b[1]:
				b[3] = child.op == "Below" or (v == b[1] and b[3])
				b[1] = v
		if b[0] > b[1] or (b[0] == b[1] and (b[2] or b[3])): result.append("Conflicting limits · " + caption(book,child.left))
	if not labels and not n.get("unrestricted",false) and not n.get("subset",""): result.append("Empty group · unavailable until a check is active")
	if n.type == "Collection" and n.count in ["At least","Between","Exactly"]:
		var limit: int = 1 if n.collection == "Weapons" else n.get("slots",[]).size()
		if limit and n.get("min",0)>limit: result.append("Impossible count · %d needed, only %d slots" % [n.min,limit])
	if not labels and n.get("unrestricted",false): return result
	if n.type == "Group" and n.op in ["At least","Between","Exactly"] and n.get("min",0) > labels.size():
		result.append("Impossible count · %d needed, only %d enabled" % [n.min,labels.size()])
	return result
