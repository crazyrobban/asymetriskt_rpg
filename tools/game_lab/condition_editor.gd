extends "res://tools/combat_lab_beta/chrome.gd"
## One editor for condition definitions, skill requirements and modifier uses.
## Navigation and previews only touch the private working copy.
const B := preload("res://game_data/library.gd")
const C := B.Conditions
const P := B.Checks
const RED := Color("ffac8f")
var d
var book: B
var host := ""
var field := ""
var grant := {}
var original := ""
var root := {}
var selected := {}
var base := {}
var parents := []
var folded := {}
var show_disabled := false
var advanced := false
var preview := false
var planned := false
var context := {}
var left := Control.new()
var right := Control.new()
var heading: Label
var scope_note := ""
var scope_shared := false
var message: Label
var summary: Label
var apply_button: Button
var left_scroll := ScrollContainer.new()
var right_scroll := ScrollContainer.new()
var y := 0
var line := 0
var query := ""
var confirm := ConfirmationDialog.new()
var promotion := ConfirmationDialog.new()
var title_field := LineEdit.new()
var action: Callable
var disabled := []
var show_changes := false
var error := ""


func _ready() -> void:
	hide()
	surface(Rect2(0,0,1280,720),Color("09141e"))
	surface(Rect2(0,0,1280,66))
	label(self,Rect2(24,0,220,65),"Condition editor",23)
	heading = label(self,Rect2(254,0,720,65),"",16,MINT)
	button(self,Rect2(1000,15,254,36),"Preview  /  Edit", func():
		preview = not preview
		draw()).name = "PreviewCondition"
	surface(Rect2(16,80,541,515))
	surface(Rect2(570,80,694,515))
	for pair in [[left_scroll,left,16,541],[right_scroll,right,570,694]]:
		put(self,pair[0],Rect2(pair[2],80,pair[3],512))
		pair[0].horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		pair[0].add_child(pair[1])
	summary = label(self,Rect2(24,598,1226,49),"",15,INK)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	surface(Rect2(0,651,1280,69))
	message = label(self,Rect2(22,652,870,66),"",14,GOLD)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(self,Rect2(902,667,125,37),"Cancel",close)
	apply_button = button(self,Rect2(1039,667,218,37),"Apply to draft",commit)
	apply_button.name = "ApplyCondition"
	tint(apply_button,true)
	add_child(confirm)
	confirm.confirmed.connect(func(): action.call())
	add_child(promotion)
	promotion.title = "Create reusable condition"
	promotion.add_child(title_field)
	title_field.custom_minimum_size = Vector2(400,38)
	title_field.max_length = 55
	title_field.placeholder_text = "Condition name"
	promotion.confirmed.connect(promote)


func start(desk, key := "", use := {}) -> void:
	d = desk
	host = d.selected
	book = B.new(false)
	book.install(d.book.snapshot())
	field = key
	grant = use
	parents.clear()
	show_changes = false
	folded.clear()
	base = {}
	original = host
	if key:
		original = book.values(host)[key] if not grant else B.Targets.merge(book.values(grant.id),grant.params)[key]
	if not original: root = C.group(book)
	elif key and book.rows.has(original): root = C.link(book,original)
	else: root = C.expression(book,original).duplicate(true)
	if not root: root = C.group(book)
	selected = root
	preview = false
	show_disabled = false
	advanced = false
	planned = false
	query = ""
	context = {"actor":host if d.category == "Characters" else d.actor, "weapon":host if d.category == "Weapons" else d.weapon,
		"skill":host if d.category == "Skills" else "", "target":""}
	if not context.skill: context.skill = book.slots(context.weapon).get(d.move,{}).get("skill","")
	move_to_front()
	show()
	draw()


func close() -> void:
	hide()
	book = null
	d.refresh_status()


func _ask(title_text: String, prompt: String, callback: Callable) -> void:
	action = callback
	confirm.title = title_text
	confirm.dialog_text = prompt
	confirm.popup_centered(Vector2i(565,170))


func _assign(id: String) -> bool:
	if not grant:
		book.edit_field(host,field,id)
		return true
	if grant.source == host and grant.id.begins_with("@"): return B.Local.edit(book,grant.id,field,id)
	return B.Entries.override_value(book,host,"modifiers",grant.source,grant.id,field,id)


func commit() -> void:
	get_viewport().gui_release_focus()
	if parents:
		finish_local()
		return
	error = C.problem(book,root)
	if error:
		message.text = error
		return
	if not field and not host.begins_with("@"):
		var refs := book.references(host)
		if refs:
			_ask("Edit shared condition?", "Review changes to " + ", ".join(refs.map(book.title)) + " when saving.", _store)
			return
	_store()


func _store() -> void:
	var before := book.snapshot()
	if not field and host.begins_with("@"):
		var record := book.record(host)
		var behaviour = record.fields.get("requirement_behaviour","Required")
		record.fields = {"logic":root.duplicate(true),"requirement_behaviour":behaviour}
		record.shared = ""
		B.Local.prune(book,book.rows[B.Local.owner_of(book,host)])
	elif not field:
		book.edit_field(host,"logic",root.duplicate(true))
		# Old comparison fields are superseded, including inactive child links.
		for k in ["negate","mode","children","compare","threshold","stat"]:
			book.reset_field(host,k)
	elif root.type == "Link" and not root.get("edits",{}) and not root.get("negate",false):
		if not _assign(B.Targets.name_for(book,root.link)): error = "Cannot link condition"
	else:
		var token := original
		if not token.begins_with("@") or B.Local.owner_of(book,token) != host:
			token = B.Local._new(book,book.rows[host],"Conditions",{},"","")
		var record := book.record(token)
		record.shared = ""
		record.fields = {"logic":root.duplicate(true)}
		if not _assign(token): error = "Cannot assign local condition"
	if not host.begins_with("@"):
		B.Local.prune(book,book.rows[host])
		B.Work.reconcile(book,host)
	if not error: error = book.validate(false,true)
	if error:
		book.install(before)
		message.text = error
		return
	d.book.checkpoint()
	d.book.install(book.snapshot())
	close()
	d.redraw_all()


func promote() -> void:
	if not title_field.text.strip_edges() or C.problem(book,selected): return
	var id := book.create("Conditions",title_field.text)
	if not id: return
	book.edit_field(id,"logic",selected.duplicate(true))
	var replacement := C.link(book,id)
	replacement.uid = selected.uid
	_replace(selected,replacement)
	draw()


func edit_local() -> void:
	var next := C.resolve(book,selected)
	if not next: return
	parents.append({"root":root,"base":base,"link":selected})
	base = C.expression(book,B.Targets.name_for(book,selected.link)).duplicate(true)
	root = next
	_select(root)


func finish_local() -> void:
	var issue := C.problem(book,root)
	if issue:
		message.text = issue
		return
	var diff := C.delta(base,root)
	var back: Dictionary = parents.pop_back()
	if diff: back.link.edits = diff
	else: back.link.erase("edits")
	root = back.root
	base = back.base
	_select(back.link)


func _replace(n: Dictionary, other: Dictionary) -> void:
	var copy := other.duplicate(true)
	n.clear()
	n.merge(copy)


func _parent(tree: Dictionary, n: Dictionary) -> Dictionary:
	for child in tree.get("nodes",[]):
		if child.uid == n.uid: return tree
		var found := _parent(child,n)
		if found: return found
	return {}


func _select(n: Dictionary) -> void:
	selected = n
	query = ""
	preview = false
	advanced = false
	right_scroll.scroll_vertical = 0
	draw()


func _new_test() -> Dictionary:
	return C.node(book,"Test",{"left":P.operand("Actor","level"),"op":"At least","value":1})


func add(n: Dictionary, child: Dictionary) -> void:
	n.nodes.append(child)
	folded.erase(n.uid)
	_select(child)


func _can_move(_pos: Vector2, data: Variant, target: Dictionary) -> bool:
	if not data is String: return false
	var n := C.find(root,data)
	if not n or n.uid == root.uid or C.find(n,target.uid): return false
	if C.find(base,data) and _parent(root,n).uid != (target.uid if target.has("nodes") else _parent(root,target).uid): return false
	return true


func _move(_pos: Vector2, data: Variant, target: Dictionary) -> void:
	var n := C.find(root,data)
	_parent(root,n).nodes.erase(n)
	if target.has("nodes"): target.nodes.append(n)
	else:
		var items: Array = _parent(root,target).nodes
		items.insert(items.find(target),n)
	_select(n)


func _button(panel, rect: Rect2, text: String, callback: Callable) -> Button:
	var btn := button(panel,rect,text,callback)
	btn.clip_text = true
	btn.tooltip_text = text
	return btn


func _row(n: Dictionary, depth: int) -> void:
	if n.get("disabled",false):
		disabled.append(n)
		return
	var offset := 12 + mini(depth,5)*18
	var start_x := offset
	if n.has("nodes"):
		_button(left,Rect2(offset,line,34,35),"+" if folded.get(n.uid,false) else "−",func():
			folded[n.uid] = not folded.get(n.uid,false)
			draw())
		start_x += 39
	var title := C.summary(book,n,false)
	var inherited := C.find(base,n.uid)
	if inherited and n != inherited: title = "Modified · " + title
	elif base and not inherited: title = "Added · " + title
	var item := _button(left,Rect2(start_x,line,513-start_x,35),title,_select.bind(n))
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tint(item,n.uid == selected.uid and not preview)
	item.set_drag_forwarding(func(_pos): return n.uid,_can_move.bind(n),_move.bind(n))
	line += 41
	if folded.get(n.uid,false):
		_collect_disabled(n)
		return
	for child in n.get("nodes",[]): _row(child,depth+1)


func _collect_disabled(n: Dictionary) -> void:
	for child in n.get("nodes",[]):
		if child.get("disabled",false): disabled.append(child)
		else: _collect_disabled(child)


func _changes(n: Dictionary, result: Array) -> void:
	var inherited := C.find(base,n.uid)
	if not inherited:
		result.append("Added · " + C.summary(book,n,false))
		return
	var diff := C.delta(inherited,n)
	for k in diff.get("set",{}):
		result.append(C.summary(book,n,false) + " · " + str(k).capitalize())
	for k in diff.get("erase",[]): result.append("Removed " + str(k).capitalize())
	if diff.has("order"): result.append("Changed order · " + C.summary(book,n,false))
	for child in n.get("nodes",[]): _changes(child,result)


func _action(text: String, callback: Callable, width := 0, offset := 18) -> Button:
	var btn := _button(right,Rect2(offset,y,width if width else 636,35),text,callback)
	if not width: y += 42
	return btn


func _label(words: String, colour := DIM, height := 35) -> void:
	var item := label(right,Rect2(18,y,640,height),words,15,colour)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.tooltip_text = words
	y += height + 5


func _choose(title: String, choices: Array, current: Variant, setter: Callable, names := []) -> void:
	label(right,Rect2(18,y,155,35),title,14,DIM)
	var labels: Array = names if names else choices.map(func(v): return str(v))
	var picker := options(right,Rect2(176,y,480,35),labels,choices.find(current),func(i):
		setter.call(choices[i])
		draw())
	picker.tooltip_text = {
		"What to check":"Actor is the character taking action. Target is the one affected. Source is the entry being tested or providing the effect.",
		"Which must pass?":"All requires every check. Any requires at least one. None requires every check to fail. Missing information can leave the result unknown.",
		"Follow a link":"Check a property of a linked entry, such as the weapon a character has equipped.",
		"New checks":"Inherit all includes new checks added to the shared condition. Selected only keeps your current choices."
	}.get(title,title)
	y += 42


func _spin(title: String, data: Dictionary, key: String, unit := "", whole := false) -> void:
	label(right,Rect2(18,y,155,35),title,14,DIM)
	var spin := SpinBox.new()
	spin.min_value = 0 if whole else -10000000
	spin.max_value = 10000000
	spin.step = 1 if whole else 0.001
	spin.suffix = unit
	spin.value = data.get(key,0)
	spin.get_line_edit().select_all_on_focus = true
	put(right,spin,Rect2(176,y,311,35))
	spin.value_changed.connect(func(v):
		data[key] = int(v) if whole else v
		_update())
	y += 42


func _update() -> void:
	error = C.problem(book,root)
	var warnings := C.warnings(book,root)
	summary.text = C.summary(book,root)
	summary.tooltip_text = summary.text
	message.text = error if error else (" · ".join(warnings) if warnings else "Drag a check to reorder it or move it into a group. Apply changes the draft only.")
	message.tooltip_text = message.text
	apply_button.disabled = not error.is_empty()
	apply_button.text = "Keep local changes" if parents else "Apply to draft"


func draw() -> void:
	for panel in [left,right]:
		for child in panel.get_children():
			panel.remove_child(child)
			child.queue_free()
	line = 14
	y = 14
	disabled = []
	heading.text = book.title(host) + ("   /   Local changes" if parents else ("   /   Shared condition" if not field else "   /   " + field.capitalize()))
	if scope_note:
		heading.text = scope_note+"    /    "+book.title(host)
		heading.add_theme_color_override("font_color",GOLD if scope_shared else MINT)
		heading.tooltip_text = heading.text
		heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label(left,Rect2(15,line,477,32),"CONDITION TREE" if not base else "LOCAL CHANGES   ·   " + book.title(B.Targets.name_for(book,parents.back().link.link)),14,MINT)
	line += 40
	_row(root,0)
	line += 8
	if disabled:
		_button(left,Rect2(14,line,498,34),("Hide" if show_disabled else "Show") + " disabled (%d)" % disabled.size(),func():
			show_disabled = not show_disabled
			draw())
		line += 40
		if show_disabled:
			for n in disabled:
				_button(left,Rect2(14,line,498,34),"Restore · " + C.summary(book,n,false),func():
					n.erase("disabled")
					_select(n))
				line += 40
	if base:
		var changes := []
		_changes(root,changes)
		_button(left,Rect2(14,line,498,34),("Hide" if show_changes else "View") + " changes (%d)" % changes.size(),func():
			show_changes = not show_changes
			draw())
		line += 40
		if show_changes:
			for change in changes:
				label(left,Rect2(16,line,490,28),change,13,GOLD).tooltip_text = change
				line += 29
		_button(left,Rect2(14,line,498,34),"Reset all local changes",func():
			root = base.duplicate(true)
			_select(root))
		line += 40
	left.custom_minimum_size = Vector2(517,line + 10)
	_update()
	if preview: _preview()
	else: _edit()
	right.custom_minimum_size = Vector2(660,y + 12)

func _item() -> String:
	var p := _parent(root,selected)
	while p:
		if p.type == "Collection": return C.SETS[p.collection]
		p = _parent(root,p)
	return ""


func _edit() -> void:
	var n := selected
	var inherited := C.find(base,n.uid)
	_label({"Test":"PROPERTY CHECK", "Collection":"EQUIPMENT CHECK", "Group":"LOGICAL GROUP", "Link":"REUSABLE CONDITION"}[n.type],MINT)
	match n.type:
		"Test": _test(n)
		"Link":
			var id := B.Targets.name_for(book,n.link)
			_label(book.title(id) + "   ·   Used by %d definitions" % book.references(id).size(),INK)
			_label(C.summary(book,C.resolve(book,n)),DIM,56)
			_action("Edit locally",edit_local)
			if n.get("edits",{}):
				_action("Reset local changes",func():
					n.erase("edits")
					draw())
			if not scope_note:
				_action("Edit shared definition…",func():
					_ask("Open shared condition?", "Discard changes in this editor? Editing the shared condition can affect all linked uses.",func():
						close()
						d.jump(id)))
			if not inherited:
				_action("Make independent",func():
					var copy := C.fresh(book,C.resolve(book,n))
					copy.uid = n.uid
					if n.get("negate",false): copy.negate = not copy.get("negate",false)
					_replace(n,copy)
					draw())
		_:
			if n.type == "Collection": _collection(n)
			_choose("Which must pass?",C.GROUPS,n.op,func(op): n.op = op,
				C.GROUPS.map(func(op): return {"All":"All checks", "Any":"At least one check", "None":"None of the checks"}[op]))
			if inherited:
				_choose("New checks",["Inherit all","Selected only"],"Selected only" if n.has("only") else "Inherit all",func(mode):
					if mode == "Selected only": n.only = C.child_ids(inherited)
					else:
						n.erase("only")
						for child in inherited.nodes:
							if child.uid not in C.child_ids(n): n.nodes.append(child.duplicate(true)))
			_action("+ Check",func(): add(n,_new_test()),200)
			_action("+ Group",func(): add(n,C.group(book)),200,228)
			_action("+ Equipment",func():
				add(n,C.node(book,"Collection",{"op":"All","nodes":[],"subject":"Actor","collection":"Armour","count":"Any","min":1,"max":3})),214,440)
			y += 42
			_link(n)
	if n == root and n.type not in ["Group","Collection"] and not base:
		_action("Combine with other checks",func():
			root = C.group(book,[root])
			_select(root))
	if not inherited and n.type != "Link" and (field or n != root) and not _item():
		_action("Make reusable…",func():
			title_field.text = ""
			promotion.popup_centered(Vector2i(430,130)))
	if n != root:
		var parent := _parent(root,n)
		_action("Duplicate",func(): add(parent,C.fresh(book,n)),200)
		_action("Disable",func():
			n.disabled = true
			_select(parent),200,228)
		if not inherited:
			_action("Remove",func():
				parent.nodes.erase(n)
				_select(parent),214,440)
		y += 42
	if inherited:
		_action("Reset this " + ("group" if n.has("nodes") else "check"),func():
			_replace(n,inherited)
			draw()).disabled = n == inherited
		for k in inherited:
			if k in ["nodes","uid","type"] or inherited[k] == n.get(k): continue
			_action("Reset " + k.capitalize() + " to inherited value",func():
				n[k] = inherited.duplicate(true)[k]
				draw())
	_action(("−" if advanced else "+") + " Advanced settings" + (" · Negated" if n.get("negate",false) else ""),func():
		advanced = not advanced
		draw())
	if advanced:
		_action("Remove negation" if n.get("negate",false) else "Negate result",func():
			if n.get("negate",false): n.erase("negate")
			else: n.negate = true
			draw())
		_action(("Hide" if planned else "Show") + " planned functionality",func():
			planned = not planned
			draw())
		if planned: _label("Planned · statuses, inventory, surfaces, position, quests and time of day",GOLD,50)


func _link(n: Dictionary) -> void:
	var ids: Array = book.ids("Conditions").filter(func(id): return id != host)
	if not ids:
		_label("Create a reusable condition in Game Data to link it here.")
		return
	_choose("Link existing",[""]+ids,"",func(id):
		if id:
			var use := C.link(book,id)
			if field and n == root and not base and not n.nodes:
				root = use
				_select(root)
			else: add(n,use),["Choose condition…"] + ids.map(book.title))


func _collection(n: Dictionary) -> void:
	_choose("Whose equipment?",["Actor","Target"],n.subject,func(v): n.subject = v)
	_choose("Collection",["Armour","Weapons","Accessories","Equipment"],n.collection,func(v):
		n.collection = v
		n.erase("slots")
		n.erase("occupied"))
	_choose("How many",C.COUNTS,n.count,func(v): n.count = v)
	if n.count not in C.GROUPS: _spin("Count",n,"min","",true)
	if n.count == "Between": _spin("Maximum",n,"max","",true)
	if n.collection == "Armour":
		var slots: Array = n.get("slots",[])
		_choose("Filter slots",B.S.Armour.SLOTS,"",func(s):
			if not s: slots.clear()
			elif s in slots: slots.erase(s)
			else: slots.append(s)
			n.slots = slots,["All slots" if not slots else ", ".join(slots)]+B.S.Armour.SLOTS.slice(1))
		if slots: _choose("Require occupied",[false,true],n.get("occupied",false),func(v): n.occupied = v,["No","Yes"])
	_label("Select Item in the checks below to test each piece separately.")


func _fields(o: Dictionary, compatible := {}) -> Array:
	var result := []
	var kind := P.kind_for(book,o,_item())
	if not kind: return result
	var fields: Array = ["tags"] if kind == "Equipment" else ["definition"] + book.properties(kind).keys() + P.relations(book,kind).keys()
	for stat_id in book.stat_ids():
		if B.Owners.mode(book,stat_id,kind) == "Incompatible": continue
		var candidate := o.duplicate(true)
		candidate.merge(P.stat(book,o.subject,stat_id),true)
		candidate.path = o.path
		var desc := P.describe(book,candidate,_item())
		if not desc: continue
		if not compatible or P.compatible(compatible,desc): result.append(["Stat · " + desc.name + " (" + desc.unit + ")",candidate])
		if stat_id in ["health","stamina"]:
			candidate = candidate.duplicate(true)
			candidate.points = true
			var points := P.describe(book,candidate,_item())
			if points and (not compatible or P.compatible(compatible,points)): result.append(["Stat · " + desc.name + " (pts)",candidate])
	var seen := {}
	for field_key in fields:
		if field_key in seen or field_key in B.S.GROUP_FLAGS: continue
		seen[field_key] = true
		var candidate := P.operand(o.subject,str(field_key),o.path)
		if o.has("kind"): candidate.kind = o.kind
		var desc := P.describe(book,candidate,_item())
		if not desc or (compatible and not P.compatible(compatible,desc)): continue
		var name: String = desc.name
		if field_key == "mass": name = "Weight"
		if desc.unit: name += " (" + desc.unit + ")"
		result.append([("Membership" if desc.type == "list" else "Property") + " · " + name,candidate])
	return result


func _operand(n: Dictionary, key: String, compatible := {}) -> void:
	var o: Dictionary = n[key]
	var subjects := P.ROOTS.keys() + ["Source"]
	if _item(): subjects.push_front("Item")
	_choose("What to check",subjects,o.subject,func(v):
		var next := P.operand(v,"tags" if v == "Item" else "definition")
		if v == "Source": next.kind = "Weapons"
		_pick_first(n,key,next,compatible))
	if o.subject == "Source":
		_choose("Source type",B.S.KINDS,o.get("kind","Weapons"),func(v): _pick_first(n,key,{"subject":"Source","kind":v,"path":[],"field":"definition"},compatible))
	var kind := P.kind_for(book,o,_item())
	if o.path:
		_action("‹  " + " → ".join([o.subject] + o.path),func():
			var up := o.duplicate(true)
			up.path.pop_back()
			_pick_first(n,key,up,compatible))
	if kind and kind != "Equipment":
		var paths := P.relations(book,kind).keys()
		if paths:
			_choose("Follow a link",[""]+paths,"",func(k):
				if k:
					var down := o.duplicate(true)
					down.path.append(k)
					_pick_first(n,key,down,compatible),["Explore related properties…"] + paths.map(func(k): return k.capitalize()))
	var choices := _fields(o,compatible)
	var options_list := []
	var names := []
	for pair in choices:
		if key == "left" and query and not pair[0].containsn(query) and pair[1] != o: continue
		names.append(pair[0])
		options_list.append(pair[1])
	if not names:
		_label("No compatible properties here. Choose another entry or follow a different link.",GOLD)
	else:
		_choose("Property",options_list,o,func(v):
			n[key] = v
			if key == "left": _default(n),names)


func _pick_first(n: Dictionary, key: String, o: Dictionary, compatible: Dictionary) -> void:
	var fields := _fields(o,compatible)
	n[key] = fields.front()[1] if fields else o
	query = ""
	if key == "left": _default(n)


func _default(n: Dictionary, keep_op := false) -> void:
	n.erase("right")
	n.erase("until")
	n.erase("value")
	var desc := P.describe(book,n.left,_item())
	if not desc: return
	if not keep_op: n.op = desc.ops.front()
	if n.op in P.PRESENT: return
	if P.multiple(n.op): n.value = []
	elif desc.type == "number":
		n.value = 0.0
		if n.op in ["Between","Outside"]: n.until = 100.0
	elif desc.type == "bool": n.value = true
	elif desc.choices: n.value = desc.choices.front()
	else: n.value = ""


func _test(n: Dictionary) -> void:
	var search := LineEdit.new()
	search.text = query
	search.placeholder_text = "Find a property or stat · press Enter to filter"
	search.clear_button_enabled = true
	put(right,search,Rect2(18,y,638,34))
	search.text_submitted.connect(func(v):
		query = v
		draw())
	y += 42
	_operand(n,"left")
	var desc := P.describe(book,n.left,_item())
	if not desc: return
	_choose("Comparison",desc.ops,n.op,func(op):
		n.op = op
		_default(n,true))
	if n.op in P.PRESENT: return
	if desc.type != "list" and not P.multiple(n.op) and n.op not in ["Between","Outside"]:
		_choose("Compare with",[false,true],n.has("right"),func(v):
			if v:
				n.erase("value")
				n.right = n.left.duplicate(true)
			else: _default(n,true),["Fixed value","Another property"])
	if n.has("right"):
		_operand(n,"right",desc)
		return
	if desc.type == "number":
		_spin("Minimum" if n.has("until") else "Value",n,"value",desc.unit)
		if n.op in ["Between","Outside"]: _spin("Maximum",n,"until",desc.unit)
	elif desc.type == "bool": _choose("Value",[true,false],n.value,func(v): n.value = v)
	else:
		var choices: Array = desc.choices.duplicate()
		if desc.ref:
			for id in book.ids(desc.ref):
				if desc.ref == "Tags" and desc.kind != "Equipment" and not B.Tags.permits(book,id,desc.kind): continue
				choices.append(book.rows[id].uuid)
		if not choices:
			_label("Create a compatible definition in Game Data first.",GOLD)
			return
		if P.multiple(n.op):
			_choose("Toggle value",[""]+choices,"",func(v):
				if not v: return
				if v in n.value: n.value.erase(v)
				else: n.value.append(v),["Select values…"] + choices.map(func(v): return C.display(book,v)))
			_label(C.display(book,n.value),INK,54)
		else:
			_choose("Value",choices,n.value,func(v): n.value = v,choices.map(func(v): return C.display(book,v)))

func _source_kind(n: Dictionary) -> String:
	for key in ["left","right"]:
		if n.get(key,{}).get("subject") == "Source": return n[key].kind
	for child in n.get("nodes",[]):
		var kind := _source_kind(child)
		if kind: return kind
	return ""


func _preview() -> void:
	_label("QUICK PREVIEW   ·   Existing definitions",MINT)
	for key in ["actor","weapon","skill","target"]:
		var kind: String = {"actor":"Characters","weapon":"Weapons","skill":"Skills","target":"Characters"}[key]
		var ids := [""] + book.ids(kind)
		_choose(key.capitalize(),ids,context[key],func(v): context[key] = v,ids.map(book.title))
	if error: return
	var ctx := context.duplicate()
	ctx.source = ctx.weapon
	var source_kind := _source_kind(C.expanded(book,root))
	if source_kind:
		var ids := [""] + book.ids(source_kind)
		ctx.source = context.get("source",ctx.weapon if source_kind == "Weapons" else "")
		_choose("Source",ids,ctx.source,func(v): context.source = v,ids.map(book.title))
	for slot in book.slots(ctx.weapon).values():
		if slot.skill == ctx.skill:
			ctx.skill_fields = slot.fields
			break
	var verdict := C.evaluate(book,root,ctx)
	_trace(verdict,0)


func _trace(verdict: Dictionary, depth: int) -> void:
	var prefix := "    ".repeat(mini(depth,6))
	var colour: Color = {1:MINT,0:RED,-1:GOLD}[verdict.state]
	var detail := verdict.get("reason","") as String
	_label(prefix + C.LABELS[verdict.state] + "   ·   " + verdict.get("label",""),colour,40)
	for key in ["left","right"]:
		var operand: Dictionary = verdict.get(key,{})
		if operand.get("exists",false):
			var text: String = C.display(book,operand.value) + " " + operand.unit + "    /    " + operand.source
			_label(prefix + "    " + text,DIM,36)
	if detail: _label(prefix + "    " + detail,DIM)
	for child in verdict.get("children",[]): _trace(child,depth+1)
