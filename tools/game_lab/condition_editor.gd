extends "res://tools/combat_lab_beta/chrome.gd"
## One editor for condition definitions, skill requirements and modifier uses.
## Navigation and previews only touch the private working copy.
const B := preload("res://game_data/library.gd")
const C := B.Conditions
const P := B.Checks
const Actions := preload("res://tools/game_lab/condition_actions.gd")
const RED := Color("ffac8f")
var d
var session_start := {}
var workspace_apply: Callable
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


var opening := {}
var last_preview := {}
var layer_cache := {}
var show_before := false
var method_memory := {}
var compact := false
var narrow_workspace := false
var tree_only := false
var preview_button: Button
var size_button: Button
var cancel_button: Button
var backdrop: Panel
var header_panel: Panel
var footer_panel: Panel
var left_panel: Panel
var right_panel: Panel
var title_label: Label
var prior_focus: WeakRef
var notice := ""
var undo_steps := []
var notes_open := false
var example := preload("res://tools/game_lab/temporary_examples.gd").new()
var example_edit := false
var preview_scroll := 0
var edit_scroll := 0
var creating := false
var behaviour := ""
var group_marks := []
var picker_key := ""
var subject_filter := ""
var options_cache := []
var results_panel: Control
var issue_list := false
var review_button: Button
var issues := []


func _ready() -> void:
	hide()
	backdrop = surface(Rect2(0,0,1280,720),Color("09141e"))
	header_panel = surface(Rect2(0,0,1280,66))
	left_panel = surface(Rect2(16,80,541,515))
	right_panel = surface(Rect2(570,80,694,515))
	footer_panel = surface(Rect2(0,651,1280,69))
	title_label = label(self,Rect2(24,0,220,65),"Condition editor",23)
	heading = label(self,Rect2(254,0,720,65),"",16,MINT)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview_button = _button(self,Rect2(),"Try an example",toggle_preview)
	preview_button.name = "PreviewCondition"
	size_button = _button(self,Rect2(),"Expand editor",toggle_view)
	size_button.name = "ChangeView"
	for pair in [[left_scroll,left,16,541],[right_scroll,right,570,694]]:
		put(self,pair[0],Rect2(pair[2],80,pair[3],512))
		pair[0].horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		pair[0].add_child(pair[1])
	summary = label(self,Rect2(),"",15,INK)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	message = label(self,Rect2(),"",14,GOLD)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	review_button = _button(self,Rect2(),"Review problems",func():
		issue_list = not issue_list
		preview = false
		right_scroll.scroll_vertical = 0
		draw())
	review_button.name = "ReviewProblems"
	cancel_button = _button(self,Rect2(),"Cancel",cancel_edit)
	apply_button = _button(self,Rect2(),"Confirm",func():
		if workspace_apply.is_valid() and not parents: workspace_apply.call()
		else: commit())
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


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func layout_session() -> void:
	left_panel.visible = not compact
	left_scroll.visible = not compact
	title_label.visible = not compact
	backdrop.modulate.a = 0.84 if compact else 1.0
	var x := 264 if compact else 0
	var w := 694 if compact else 1280
	var top := 72 if compact else 0
	var foot := 577 if compact else 651
	_place(header_panel,Rect2(x,top,w,60))
	_place(right_panel,Rect2(x if compact else 570,top+62,694,foot-top-62))
	_place(right_scroll,Rect2(x if compact else 570,top+62,694,foot-top-115))
	_place(footer_panel,Rect2(x,foot,w,69))
	_place(heading,Rect2(x+16 if compact else 245,top,332 if compact else 682,60))
	_place(preview_button,Rect2(x+w-330,top+12,158,36))
	_place(size_button,Rect2(x+w-164,top+12,150,36))
	_place(summary,Rect2(x+16,foot-53,w-32,51))
	_place(message,Rect2(x+16,foot,w-314,66))
	_place(review_button,Rect2(x+16,foot+14,w-316,39))
	_place(cancel_button,Rect2(x+w-291,foot+15,102,38))
	_place(apply_button,Rect2(x+w-180,foot+15,164,38))
	preview_button.text = "Return to edit" if preview else "Try an example"
	size_button.text = "Expand editor" if compact else "Compact view"
	for control in [preview_button,size_button]: control.tooltip_text = control.text


func toggle_view() -> void:
	get_viewport().gui_release_focus()
	if narrow_workspace:
		tree_only = not tree_only
		return
	compact = not compact
	var offset := right_scroll.scroll_vertical
	var other := left_scroll.scroll_vertical
	layout_session()
	right_scroll.set_deferred("scroll_vertical",offset)
	left_scroll.set_deferred("scroll_vertical",other)


func toggle_preview() -> void:
	if picker_key: return
	get_viewport().gui_release_focus()
	issue_list = false
	if preview: preview_scroll = right_scroll.scroll_vertical
	else: edit_scroll = right_scroll.scroll_vertical
	preview = not preview
	draw()
	right_scroll.set_deferred("scroll_vertical",preview_scroll if preview else edit_scroll)


func start(desk, key := "", use := {}, new_weapon_rule := false) -> void:
	creating = new_weapon_rule
	var focused := get_viewport().gui_get_focus_owner()
	prior_focus = weakref(focused) if focused else null
	tree_only = false
	narrow_workspace = false
	workspace_apply = Callable()
	compact = not scope_note.is_empty()
	example.reset()
	layer_cache.clear()
	last_preview.clear()
	example_edit = false
	show_before = false
	method_memory.clear()
	group_marks.clear()
	undo_steps.clear()
	picker_key = ""
	notice = ""
	notes_open = false
	issue_list = false
	preview_scroll = 0
	edit_scroll = 0
	right_scroll.scroll_vertical = 0
	left_scroll.scroll_vertical = 0
	d = desk
	host = d.selected
	book = B.new(false)
	book.install(d.book.snapshot())
	session_start = book.rows.duplicate(true)
	field = key
	grant = use
	parents.clear()
	show_changes = false
	folded.clear()
	base = {}
	original = host
	if key:
		original = book.values(host)[key] if not grant else B.Targets.merge(book.values(grant.id),grant.params)[key]
	if creating or not original: root = C.group(book)
	elif key and book.rows.has(original): root = C.link(book,original)
	else: root = C.expression(book,original).duplicate(true)
	if not root: root = C.group(book)
	if creating:
		host = B.Local.add(book,d.weapon,"requirements",{})
		original = host
		root = C.group(book)
		root.nodes.append(_new_test())
		root.nodes[0].erase("value")
		picker_key = "left"
		subject_filter = ""
	selected = root.nodes[0] if creating else root
	behaviour = book.values(host).get("requirement_behaviour","") if scope_note else ""
	if behaviour and not creating:
		behaviour = B.Entries.resolve(book,d.weapon,"requirements").settings.get(host,{}).get("requirement_behaviour",behaviour)
	opening = {} if creating or not original else root.duplicate(true)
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


func cancel_edit() -> void:
	if workspace_apply.is_valid() and (root!=opening or picker_key or book.rows!=session_start):
		_ask("Discard condition changes?", "Close this condition and discard its unfinished changes?",close)
	else: close()


func close() -> void:
	hide()
	book = null
	example.reset()
	if prior_focus and prior_focus.get_ref() and prior_focus.get_ref().is_inside_tree(): prior_focus.get_ref().grab_focus()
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
	if picker_key: return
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


func draft_row() -> Dictionary:
	if field or host.begins_with("@") or not book.rows.has(host): return {}
	var row: Dictionary = book.rows[host].duplicate(true)
	if root==opening: return row
	for key in ["negate","mode","children","compare","threshold","stat"]: row.fields.erase(key)
	row.fields.logic = root.duplicate(true)
	return row


func _store() -> void:
	var before := book.snapshot()
	if not field and host.begins_with("@"):
		var record := book.record(host)
		var policy: String = behaviour if behaviour else record.fields.get("requirement_behaviour","Required")
		record.fields = {"logic":root.duplicate(true),"requirement_behaviour":policy}
		record.shared = ""
		if scope_note and behaviour:
			B.Entries.override_value(book,d.weapon,"requirements",d.weapon,host,"requirement_behaviour",policy)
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
	# Applying a component may only write the rows touched by this form.
	for id in book.rows:
		if book.rows[id]!=session_start.get(id): d.book.rows[id] = book.rows[id].duplicate(true)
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
	issue_list = false
	picker_key = "left" if n.type=="Test" and not n.has("value") and not n.has("right") and n.op not in P.PRESENT else ""
	notes_open = false
	query = ""
	preview = false
	advanced = false
	right_scroll.scroll_vertical = 0
	draw()


func _new_test() -> Dictionary:
	return C.node(book,"Test",{"left":P.operand("Actor","level"),"op":"At least","value":1})


func add(n: Dictionary, child: Dictionary) -> void:
	n.erase("unrestricted")
	notice = ""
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
	btn.focus_mode = Control.FOCUS_ALL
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
	var title := _row_title(n)
	var item := _button(left,Rect2(start_x,line,513-start_x,35),title,_select.bind(n))
	item.name = "Row_"+n.uid
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tint(item,n.uid == selected.uid and not preview)
	item.set_drag_forwarding(func(_pos): return n.uid,_can_move.bind(n),_move.bind(n))
	line += 41
	if folded.get(n.uid,false):
		_collect_disabled(n)
		return
	for child in n.get("nodes",[]): _row(child,depth+1)


func _row_title(n: Dictionary) -> String:
	if picker_key and selected == n and not n.has("value") and not n.has("right") and n.op not in P.PRESENT: return "Choose a property…"
	var title := C.summary(book,n,false)
	var inherited := C.find(base,n.uid)
	if inherited and n != inherited: title = "Modified · " + title
	elif base and not inherited: title = "Added · " + title
	return title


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
	label(right,Rect2(18,y,173,35),title,14,DIM)
	var labels: Array = names if names else choices.map(func(v): return str(v))
	var picker := options(right,Rect2(193,y,461,35),labels,choices.find(current),func(i):
		setter.call(choices[i])
		draw())
	picker.focus_mode = Control.FOCUS_ALL
	picker.name = title.replace(" ","")
	picker.tooltip_text = {
		"What to check":"Actor is the character taking action. Target is the one affected. Source is the entry being tested or providing the effect.",
		"Which must pass?":"All requires every check. Any requires at least one. None requires every check to fail. Missing information can leave the result unknown.",
		"Follow a link":"Check a property of a linked entry, such as the weapon a character has equipped.",
		"New checks":"Inherit all includes new checks added to the shared condition. Selected only keeps your current choices."
	}.get(title,title)
	y += 42


func _spin(title: String, data: Dictionary, key: String, unit := "", whole := false) -> void:
	label(right,Rect2(18,y,170,35),title,14,DIM)
	var spin := preload("res://tools/game_lab/numerical_value_editor.gd").number(right,Rect2(193,y,320,35),data.get(key,0),unit,0 if whole else -1e10,1e10,func(v):
		data[key] = int(v) if whole else v
		_update())
	spin.name = "Input_"+key
	if whole: spin.step = 1
	spin.get_line_edit().select_all_on_focus = true
	y += 42


func _collect_issues(n: Dictionary, item := "") -> void:
	var start := issues.size()
	var nested_item: String = C.SETS.get(n.get("collection",""),item)
	for child in n.get("nodes",[]):
		if not child.get("disabled",false): _collect_issues(child,nested_item)
	var local := C.warnings(book,n,false)
	if error and issues.size()==start:
		var problem := C.problem(book,n,item)
		if problem: local.push_front(problem)
	var seen := []
	for reason in local:
		if reason in seen: continue
		seen.append(reason)
		issues.append({"reason":reason,"node":n})
	var row := left.get_node_or_null("Row_"+n.uid) as Button
	if row:
		var count := issues.size()-start
		row.text = ("⚠ %d  ·  " % count if count else "")+_row_title(n)
		row.tooltip_text = row.text


func _review_issues() -> void:
	_label("Choose a requirement to review it.",MINT)
	for issue in issues:
		var n: Dictionary = issue.node
		_label(issue.reason,GOLD,44)
		_action(C.summary(book,n,false),_select.bind(n))
		if issue.reason.begins_with("Conflicting") or issue.reason.begins_with("Repeated") or issue.reason.begins_with("Overlapping"):
			for child in Actions.active(n):
				if child.type=="Test" and C.caption(book,child.left) in issue.reason:
					_action("    "+C.summary(book,child),_select.bind(child))
	_label("Review the limits or disable a check. Conflicts and impossible counts must be fixed before publishing.",DIM,58)


func _update() -> void:
	error = C.problem(book,root)
	issues.clear()
	if not picker_key: _collect_issues(root)
	summary.text = "Choose a property to continue." if picker_key else C.summary(book,root)
	summary.tooltip_text = summary.text
	var hint := "Confirm keeps this edit in the draft. Save the owner separately."
	if not field and not scope_note: hint = "Save this condition as a draft or confirm its values to mark it complete."
	if scope_note: hint = "Apply updates the requirement. Save "+book.title(d.weapon)+" separately."
	message.text = notice if notice else (error if error else hint)
	if picker_key: message.text = "Search or select a property. Nothing changes until you confirm."
	preview_button.disabled = not picker_key.is_empty()
	review_button.visible = not issues.is_empty()
	message.visible = not review_button.visible
	if issues:
		review_button.text = "Return to edit" if issue_list else "Review (%d)   ·   " % issues.size()+issues.front().reason
		review_button.tooltip_text = issues.front().reason
	else: issue_list = false
	message.tooltip_text = message.text
	apply_button.disabled = not error.is_empty() or not picker_key.is_empty()
	apply_button.text = "Keep local changes" if parents else "Confirm"


func draw() -> void:
	layout_session()
	for panel in [left,right]:
		for child in panel.get_children():
			panel.remove_child(child)
			child.queue_free()
	line = 14
	y = 14
	disabled = []
	heading.text = book.title(host) + ("   /   Local changes" if parents else ("   /   Shared condition" if not field else "   /   " + field.capitalize()))
	if scope_note:
		heading.text = scope_note+"    /    "+("New requirement" if creating else "Requirements")
		heading.add_theme_color_override("font_color",GOLD if scope_shared else MINT)
		heading.tooltip_text = heading.text
		heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label(left,Rect2(15,line,477,32),"REQUIREMENTS" if not base else "LOCAL CHANGES   ·   " + book.title(B.Targets.name_for(book,parents.back().link.link)),14,MINT)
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
					Actions.restore(self,_parent(root,n),n))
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
	if issue_list: _review_issues()
	elif preview: _preview()
	elif picker_key: _search(selected)
	else: _edit()
	right.custom_minimum_size = Vector2(660,y + 12 + (results_panel.size.y if picker_key and not preview else 0.0))

func _item() -> String:
	var p := _parent(root,selected)
	while p:
		if p.type == "Collection": return C.SETS[p.collection]
		p = _parent(root,p)
	return ""


func _edit() -> void:
	var n := selected
	var inherited := C.find(base,n.uid)
	if undo_steps and undo_steps.back().root==root.uid:
		_action("Undo   ·   "+notice,Actions.undo.bind(self)).name = "UndoRequirement"
	if n!=root:
		_action("‹  "+C.suggested_title(_parent(root,n)),_select.bind(_parent(root,n))).name = "BackToGroup"
	_label({"Test":"What must be true?", "Collection":"Which items should count?", "Group":"How should the requirements work together?", "Link":"Linked condition"}[n.type],MINT)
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
			Actions.controls(self,n)
			if inherited:
				_choose("New checks",["Inherit all","Selected only"],"Selected only" if n.has("only") else "Inherit all",func(mode):
					if mode == "Selected only": n.only = C.child_ids(inherited)
					else:
						n.erase("only")
						for child in inherited.nodes:
							if child.uid not in C.child_ids(n): n.nodes.append(child.duplicate(true)))
			if advanced: _link(n)
	if behaviour and not parents:
		_choose("When unmet",B.S.Gear.REQUIREMENTS,behaviour,func(v): behaviour=v)
		_label({"Required":"Prevents equipping. If eligibility is lost, the weapon stays equipped but cannot be used.",
			"Recommended":"Allows use. The penalty system is planned.","Informational":"Advice only. The weapon stays usable."}[behaviour],GOLD,43)
	_notes(n)
	if n == root and n.type not in ["Group","Collection"] and not base:
		_action("Combine with other checks",func():
			root = C.group(book,[root])
			_select(root))
	if advanced and not inherited and n.type != "Link" and (field or n != root) and not _item():
		_action("Make reusable…",func():
			title_field.text = ""
			promotion.popup_centered(Vector2i(430,130)))
	if n != root:
		Actions.actions(self,n,inherited)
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
	_choose("Whose equipment?",["Actor","Target"],n.subject,func(v): n.subject = v,[_subject_name("Actor"),"Target"])
	_choose("Items to check",["Armour","Weapons","Accessories","Equipment"],n.collection,func(v):
		n.collection = v
		n.erase("slots")
		n.erase("occupied")
		n.erase("subset"))
	var filters := [""]
	for id in book.ids("Groups")+book.ids("Selections"):
		var data := book.values(id)
		var kind: String = data.get("member_type",data.get("targeting",{}).get("kind",""))
		if kind == n.collection or (n.collection=="Equipment" and kind in ["Weapons","Accessories","Armour"]):
			filters.append(id)
	var current: String = B.Targets.name_for(book,n.get("subset",""))
	_choose("Matching items",filters,current,func(k):
		if k: n.subset = book.rows[k].uuid
		else: n.erase("subset"),filters.map(func(k): return book.title(k) if k else "Use the requirements below"))
	_choose("How many items?",C.COUNTS,n.count,func(v): n.count = v,Actions.LABELS)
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
	_label("Each item counts once. Use Each equipped item to test all requirements on the same piece. All needs at least one equipped item.",DIM,58)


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


func _subject_name(key: String) -> String:
	if key == "Actor":
		if scope_note: return "Character equipping the weapon"
		if d.category == "Effects": return "Character applying the effect"
		if d.category == "Conditions": return "Character performing the action"
	return C.subject_name(key)


func _subjects() -> Array:
	var result := P.ROOTS.keys()
	if scope_note: result = ["Actor","Weapon used"]
	if _item(): result.push_front("Item")
	if not scope_note: result.append("Source")
	return result


func _browse(n: Dictionary, key: String) -> void:
	picker_key = key
	subject_filter = ""
	query = ""
	right_scroll.scroll_vertical = 0
	draw()


func _search(n: Dictionary) -> void:
	var comparison := picker_key == "right"
	var filter := P.describe(book,n.left,_item()) if comparison else {}
	var choices := [""] + _subjects()
	_label("Choose a comparison property" if comparison else "What should be checked?",MINT)
	_choose("Show properties of",choices,subject_filter,func(v): subject_filter = v,
		choices.map(func(v): return _subject_name(v) if v else "Everyone and everything"))
	var search := LineEdit.new()
	search.name = "PropertySearch"
	search.text = query
	search.placeholder_text = "Find a property or stat, such as Strength or stamina"
	search.clear_button_enabled = true
	put(right,search,Rect2(18,y,630,36))
	y += 43
	if n.get(picker_key,{}) and (n.has("value") or n.has("right") or n.op in P.PRESENT):
		_action("‹  Keep current property",func():
			picker_key = ""
			query = ""
			draw())
	options_cache = []
	for person in choices.slice(1):
		if subject_filter and person != subject_filter: continue
		var candidate := P.operand(person,"definition")
		if person=="Source": candidate.kind = n.get(picker_key,{}).get("kind","Weapons")
		var rows := _fields(candidate,filter)
		rows.sort_custom(func(a,b): return a[0].naturalnocasecmp_to(b[0])<0)
		for pair in rows: options_cache.append(pair)
	results_panel = Control.new()
	put(right,results_panel,Rect2(0,y,660,1))
	search.text_changed.connect(func(value):
		query = value
		_results(n))
	_results(n)


func _results(n: Dictionary) -> void:
	for child in results_panel.get_children():
		results_panel.remove_child(child)
		child.queue_free()
	var pos := 0
	var last := ""
	var term := query.strip_edges().to_lower()
	var synonyms := {"energy":"stamina","hp":"health","endurance":"stamina","mass":"weight","power":"strength"}
	var ctx := context.merged({"source":context.weapon},true)
	for pair in options_cache:
		var o: Dictionary = pair[1]
		var name: String = pair[0].get_slice(" · ",1)
		var search_in := (name+" "+_subject_name(o.subject)).to_lower()
		if term and not search_in.contains(term) and not search_in.contains(synonyms.get(term,term)): continue
		if last != o.subject:
			last = o.subject
			var who: String = ctx.get(preload("res://tools/game_lab/condition_preview.gd").SUBJECTS.get(last,""),"")
			label(results_panel,Rect2(18,pos,590,34),_subject_name(last)+("   ·   Example with "+book.title(who) if who else ""),15,MINT)
			pos += 36
		var current := P.read(book,o,ctx)
		var value := "Choose an example"
		if current.exists: value = C.display(book,current.value)+" "+current.unit
		var pick := _button(results_panel,Rect2(18,pos,410,34),name,_use_property.bind(n,o))
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.set_meta("property",o)
		pick.tooltip_text = name+" on "+_subject_name(o.subject).to_lower()+". "+(book.record(B.Targets.name_for(book,o.stat)).get("note","") if o.has("stat") else pair[0].get_slice(" · ",0))
		var note := label(results_panel,Rect2(443,pos,205,34),value,13,DIM)
		note.tooltip_text = current.source+"   "+value
		pos += 39
	if not pos:
		label(results_panel,Rect2(18,0,636,40),"No matches. Try another name or change whose properties you are checking.",14,GOLD)
		pos = 48
	results_panel.size.y = pos
	right.custom_minimum_size.y = y+pos+12


func _use_property(n: Dictionary, o: Dictionary) -> void:
	var key := picker_key
	var same: bool = n.get(key,{})==o and (n.has("value") or n.has("right") or n.op in P.PRESENT)
	var change := func():
		n[key] = o.duplicate(true)
		if key == "left" and not same:
			method_memory.erase(n.uid)
			_default(n)
		picker_key = ""
		query = ""
		_select(n)
	if key=="left" and n.has("left") and n.left != o and (n.has("right") or n.has("value")):
		_ask("Change property?","This will reset the comparison and its value. Cancel to keep your current choices.",change)
	else: change.call()


func _operand(n: Dictionary, key: String, compatible := {}) -> void:
	var o: Dictionary = n[key]
	var side := "Property to check" if key=="left" else "Comparison property"
	label(right,Rect2(18,y,168,35),side,14,DIM)
	var desc := P.describe(book,o,_item())
	var caption: String = _subject_name(o.subject)+"  /  "+desc.get("name","Missing property")
	if o.field=="cost": caption = _subject_name(o.subject)+"  /  Stamina cost"
	if o.field=="mass": caption = _subject_name(o.subject)+"  /  Weight"
	if o.path: caption = C.caption(book,o)
	var pick := _action(caption+"   ›",_browse.bind(n,key),460,193)
	pick.name = "Pick_"+key
	y += 40
	if o.has("stat") and desc.get("id","") in ["health","stamina"]:
		_choose("Measure in",[false,true],o.get("points",false),func(v):
			o.points = v
			if key == "left" and n.has("right") and n.right.get("stat"):
				n.right.points = v,["Percentage of maximum","Points"])
	if o.has("stat") and not o.path and o.subject in ["Actor","Target"]:
		var names := ["Automatic · "+("Including equipment" if scope_note else "Current value"),"Base · before bonuses","Permanent · no equipment","Including equipment · no temporary changes","Current · including temporary changes"]
		var mode: String = o.get("read","Automatic")
		_choose("Value to use",P.READS,mode,func(v):
			if v == "Automatic": o.erase("read")
			else: o.read = v,names)
		if mode!="Automatic": _action("Reset to automatic",func():
			o.erase("read")
			draw())
	if advanced:
		if o.subject == "Source":
			_choose("Type of entry",B.S.KINDS,o.get("kind","Weapons"),func(v): _pick_first(n,key,{"subject":"Source","kind":v,"path":[],"field":"definition"},compatible))
		var kind := P.kind_for(book,o,_item())
		if o.path:
			_action("‹  "+C.caption(book,o),func():
				var up := o.duplicate(true)
				up.path.pop_back()
				_pick_first(n,key,up,compatible))
		if kind and kind != "Equipment":
			var paths := P.relations(book,kind).keys()
			if paths:
				_choose("Related entry",[""]+paths,"",func(k):
					if k:
						var down := o.duplicate(true)
						down.path.append(k)
						_pick_first(n,key,down,compatible),["Choose a related entry…"]+paths.map(func(k): return k.capitalize()))
		var fields := _fields(o,compatible)
		if fields:
			_choose("Related property",fields.map(func(pair): return pair[1]),o,func(v):
				n[key] = v
				if key=="left": _default(n),fields.map(func(pair): return pair[0]))


func _pick_first(n: Dictionary, key: String, o: Dictionary, compatible: Dictionary) -> void:
	var fields := _fields(o,compatible)
	n[key] = fields.front()[1] if fields else o
	query = ""
	if key == "left": _default(n)


func _default(n: Dictionary, keep_op := false) -> void:
	for k in ["adjust","factor","calculation"]: n.erase(k)
	n.erase("right")
	n.erase("until")
	n.erase("value")
	var desc := P.describe(book,n.left,_item())
	if not desc: return
	if not keep_op: n.op = "At least" if desc.type=="number" else desc.ops.front()
	if n.op in P.PRESENT: return
	if P.multiple(n.op): n.value = []
	elif desc.type == "number":
		n.value = 0.0
		if n.op in ["Between","Outside"]: n.until = 100.0
	elif desc.type == "bool": n.value = true
	elif desc.choices: n.value = desc.choices.front()
	else: n.value = ""


func _method(n: Dictionary, other: bool) -> void:
	var all: Dictionary = method_memory.get_or_add(n.uid,{})
	var old := {}
	for k in ["right","adjust","factor","calculation","value","until"]:
		if n.has(k):
			old[k] = n[k]
			n.erase(k)
	all[not other] = old.duplicate(true)
	if all.has(other):
		n.merge(all[other].duplicate(true),true)
	elif other:
		n.right = n.left.duplicate(true)
		_browse(n,"right")
	else: _default(n,true)


func _adjust(n: Dictionary, desc: Dictionary) -> void:
	if desc.type!="number": return
	var op: String = n.get("adjust","Unchanged")
	_choose("Adjust comparison",P.ADJUST,op,func(v):
		n.adjust = v
		if v!="Formula": n.erase("calculation")
		if v!="Unchanged" and not n.has("factor"): n.factor = 1.0)
	if op=="Formula":
		var options := [""]+book.ids("Formulas").filter(func(k):
			var data := book.values(k)
			return data.input_unit in ["Any",desc.unit] and data.output_unit in ["Any",desc.unit])
		var ids := options.map(func(k): return book.rows[k].uuid if k else "")
		_choose("Comparison formula",ids,n.get("calculation",""),func(v): n.calculation = v,
			options.map(func(k): return book.title(k) if k else "Choose a formula…"))
		_label("The comparison property supplies x. Create or edit calculations in Game Data → Formulas.",DIM,45)
	elif op!="Unchanged":
		_spin("Adjustment",n,"factor","%" if op=="Percentage of" else ("×" if op=="Multiply by" else ""))


func _notes(n: Dictionary) -> void:
	_action(("−" if notes_open else "+")+"  Design notes"+("   ·   1" if n.get("note","") else ""),func():
		notes_open = not notes_open
		draw())
	if notes_open:
		var note := LineEdit.new()
		note.name = "DesignNote"
		note.placeholder_text = "Why is this rule here? Only the design team sees this."
		note.text = n.get("note","")
		note.max_length = 240
		note.text_changed.connect(func(t):
			if t.strip_edges(): n.note = t
			else: n.erase("note"))
		put(right,note,Rect2(18,y,636,36))
		y += 42


func _test(n: Dictionary) -> void:
	_operand(n,"left")
	var desc := P.describe(book,n.left,_item())
	if not desc: return
	_choose("Comparison",desc.ops,n.op,func(op):
		var previous: String = n.op
		n.op = op
		if desc.type=="number" and previous not in P.PRESENT and op not in P.PRESENT:
			if n.has("right") and op in ["Between","Outside"]: _method(n,false)
			if op in ["Between","Outside"]: n.get_or_add("until",n.get("value",0))
			else: n.erase("until")
			return
		method_memory.erase(n.uid)
		_default(n,true))
	if n.op in P.PRESENT: return
	if desc.type != "list" and not P.multiple(n.op) and n.op not in ["Between","Outside"]:
		_choose("Compare with",[false,true],n.has("right"),func(v): _method(n,v),["A specific value","Another property"])
	if n.has("right"):
		_operand(n,"right",desc)
		if advanced or n.get("adjust","Unchanged")!="Unchanged": _adjust(n,desc)
		else: _action("+ Adjust comparison",func():
			advanced = true
			draw())
		return
	if desc.type == "number":
		_spin("Minimum value" if n.has("until") else "Comparison value",n,"value",desc.unit)
		if n.op in ["Between","Outside"]: _spin("Maximum value",n,"until",desc.unit)
		var hints := {"At least":"The minimum itself qualifies.","Above":"The value must be higher. An exact match does not qualify.",
			"At most":"The maximum itself qualifies.","Below":"The value must be lower. An exact match does not qualify.",
			"Between":"Both limits count.","Outside":"Values equal to either limit are inside the range."}
		if hints.has(n.op): _label(hints[n.op])
	elif desc.type == "bool": _choose("Comparison value",[true,false],n.value,func(v): n.value = v)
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
	preload("res://tools/game_lab/condition_preview.gd").draw(self)
