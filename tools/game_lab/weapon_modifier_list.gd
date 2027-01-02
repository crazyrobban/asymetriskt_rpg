extends RefCounted
## The list and the open trait refer to the same entry. A modifier on a
## trait stays on the trait and is counted once.
const Names := preload("res://tools/game_lab/modifier_names.gd")


static func assignments(ui, direct: Array) -> Array:
	var groups := []
	for grant in direct: groups.append([grant,{}])
	for assignment in ui.Book.Entries.resolve(ui.work,ui.id,"traits").active:
		for grant in ui.Book.Entries.resolve(ui.work,assignment.id,"modifiers").active:
			groups.append([grant,assignment])
	return groups


const Editor := preload("res://tools/game_lab/modifier_editor.gd")


static func page(ui) -> void:
	ui._help("Modifiers","Search for a property or use Filters to choose an operation first. Add points to introduce a damage type. A percentage needs damage to act on.",
		"Confirm keeps one edit in this draft. Cancel discards it. Save writes the whole draft.",
		"Disable a whole inherited bonus or trait. Add a separate local modifier to increase it. Re-enable the source at any time.")
	owner_page(ui,ui.id)


static func owner_page(ui, owner: String) -> void:
	var book = ui.work
	var top: int = ui.y+42
	ui._action("+ Add modifier",10,225,open.bind(ui,owner,{},top,"modifier/new"),"modifiers")
	ui.y += 44
	var direct: Dictionary = book.Entries.resolve(book,owner,"modifiers")
	var items := []
	if owner==ui.id: items = assignments(ui,direct.active)
	else:
		for grant in direct.active: items.append([grant,{}])
	var buckets := {}
	var records := []
	var warnings := {}
	var inactive := {}
	if owner==ui.id and ui.kind in ["Weapons","Weapon types"]:
		var report: Dictionary = book.Weapons.damage(book,owner)
		for rule in report.rules:
			if rule.id in report.inactive:
				inactive[rule.id] = rule.reason if rule.reason else "No matching "+rule.data.damage_source.to_lower().trim_suffix(" damage")+" damage. Add points directly or use a trait."
	for i in items.size():
		var pair: Array = items[i]
		var grant: Dictionary = pair[0]
		var assignment: Dictionary = pair[1]
		var data: Dictionary = book.values(grant.id)
		var source: String = book.title(assignment.get("id",grant.source))
		var group := "From traits" if assignment else ("Local" if grant.source==owner else "From "+source)
		buckets.get_or_add(group,[]).append(str(i))
		var title := Names.title(book,grant.id)
		var issue: String = book.Targets.issue(book,data)
		if grant.id in inactive: issue = "Inactive   ·   "+inactive[grant.id]
		if issue: warnings[str(i)] = title+"   ·   "+issue
		records.append({"key":str(i),"search":title+" "+source+" "+book.title(data.stat),"criteria":{"Source":source,"Operation":data.operation,"Stat":book.title(data.stat)}})
	var visible: Array = records.map(func(record): return record.key)
	if items.size()>3 or ui.list_filters.has("modifiers"):
		visible = ui._search_list("modifiers",records,"Find a modifier, stat or source")
	if not items: ui._line("Choose a property above to add your first modifier.")
	elif not visible: ui._line("No modifiers match these filters.")
	var groups: Array = buckets.keys()
	if groups.has("Local"):
		groups.erase("Local")
		groups.push_front("Local")
	for group in groups:
		var matches: Array = buckets[group].filter(func(key): return key in visible)
		if not matches: continue
		for key in matches:
			if key in warnings: ui._line(warnings[key],ui.GOLD)
		if not ui._fold("mods_"+group,group+"   ·   "+str(matches.size()),group!="From traits"): continue
		header(ui)
		for index in matches:
			var pair: Array = items[int(index)]
			var grant: Dictionary = pair[0]
			row(ui,grant,pair[1],owner)
			if pair[1]:
				ui._line("From "+book.title(pair[1].id)+"   ·   Manage the whole trait in Traits.")
				continue
	if direct.disabled and ui._fold("disabled_modifiers","Disabled modifiers  (%d)" % direct.disabled.size()):
		for grant in direct.disabled:
			ui._action("Re-enable "+Names.title(book,grant.id)+"   ·   "+book.title(grant.source),10,570,func():
				book.Entries.enable(book,owner,"modifiers",grant.source,grant.id,true)
				ui._refresh(),"enable_"+grant.id)
			ui.y += 42


static func describe(ui, grant: Dictionary, assignment: Dictionary, host := "") -> Dictionary:
	var book = ui.work
	var owner: Dictionary = assignment if assignment else grant
	var mod: Dictionary = book.Weapons.modifier_data(book,grant,assignment.get("params",{}))
	var key: String = "modifier/"+owner.source+"/"+owner.id+"/"+grant.source+"/"+grant.id
	var id: String = host if host else ui.id
	var locked := not assignment.is_empty() or not Editor.editable(book,id,grant)
	var title := Names.title(book,grant.id)
	return {"data":mod,"grant":grant,"assignment":assignment,"base":mod.amount,"value":mod.amount,"key":key,
		"title":title,"locked":locked,"modified":not locked,"renamed":false,"host":id}


static func header(ui) -> void:
	for column in [[10,205,"MODIFIER"],[223,105,"VALUE"],[330,111,"APPLIES TO"]]:
		ui.label(ui.body,Rect2(column[0],ui.y,column[1],26),column[2],11,ui.GOLD)
	ui.y += 28


static func recipient(mod: Dictionary) -> String:
	var kind: String = mod.targeting.get("kind",mod.recipient)
	match kind:
		"Characters": return "Wielder"
		"Weapons": return "Weapon"
		"Item": return "Item"
	return kind


static func row(ui, grant: Dictionary, assignment: Dictionary, host := "") -> void:
	var item := describe(ui,grant,assignment,host)
	var key: String = item.key
	var top: int = ui.y
	var name_label: Label = ui.label(ui.body,Rect2(10,top,205,34),item.title,14,ui.MINT if item.renamed else ui.INK)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text = item.title
	ui.fields["name_"+key] = name_label
	var text := Names.value(ui.work,item.data,item.value)
	var amount: Label = ui.label(ui.body,Rect2(223,top,105,34),text,14,ui.MINT if item.modified else ui.INK)
	amount.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	amount.tooltip_text = text+"   ·   "+ui.work.title(assignment.get("id",grant.source))
	ui.fields["value_"+key] = amount
	ui.fields["target_"+key] = ui.label(ui.body,Rect2(330,top,106,34),recipient(item.data),14,ui.INK)
	var edit: Button = ui._action("Locked" if item.locked else "Edit",436,72,expand.bind(ui,item,top+38,false),"edit_"+key)
	if item.locked:
		edit.disabled = true
		edit.tooltip_text = "Controlled by "+ui.work.title(assignment.get("id",grant.source))
		edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		edit.draw.connect(func():
			edit.draw_arc(Vector2(15,15),4,PI,TAU,12,ui.GOLD,2,true)
			edit.draw_rect(Rect2(9,15,12,9),ui.GOLD))
	if host and not assignment:
		var book = ui.work
		var icons := preload("res://tools/game_lab/row_actions.gd")
		if Editor.editable(book,host,grant):
			var copy: Button = ui._action("",514,36,func():
				book.Local.duplicate_entry(book,host,"modifiers",grant.id)
				ui._refresh(),"duplicate_"+grant.id)
			icons.decorate(copy,false,item.title)
		if grant.source==host:
			var remove: Button = ui._action("",556,36,func():
				var next: Array = book.values(host).modifiers.duplicate()
				next.erase(grant.id)
				book.edit_field(host,"modifiers",next)
				ui._refresh(),"remove_"+grant.id)
			icons.decorate(remove,true,item.title)
		else:
			ui._action("Disable",514,78,func():
				book.Entries.enable(book,host,"modifiers",grant.source,grant.id,false)
				ui._refresh(),"remove_"+grant.id)
	ui.y += 42


# Base stats and modifiers both stage a single row until Confirm.
static func begin(ui, top: int, height: int) -> Panel:
	var paused := []
	for control in ui.stage.find_children("*","BaseButton",true,false):
		if not control.disabled and (not control is Button or control.text!="Scope ?"):
			control.disabled = true
			paused.append(control)
	for spin in ui.body.find_children("*","SpinBox",true,false): spin.editable = false
	for control in ui.body.get_children():
		if control is LineEdit: control.editable = false
		if control.position.y>=top: control.position.y += height+10
	ui.modifier_edit = {"paused":paused,"offset":ui.scroll.scroll_vertical}
	var box: Panel = ui._card(ui.body,Rect2(8,top,588,height),Color("1b3042"))
	ui.body.custom_minimum_size.y += height+10
	# Wait for the scroll range to include the new card and its buttons.
	var card: WeakRef = weakref(box)
	var viewport: WeakRef = weakref(ui.scroll)
	ui.get_tree().process_frame.connect(func():
		if card.get_ref() and card.get_ref().is_inside_tree():
			viewport.get_ref().scroll_vertical = maxi(0,top-36),CONNECT_ONE_SHOT)
	return box


static func expand(ui, item: Dictionary, top: int, _adding: bool) -> void:
	if not item.locked: open(ui,item.host,item.grant,top,item.key)


static func open(ui, owner: String, grant: Dictionary, top: int, key: String) -> void:
	if ui.modifier_edit: return
	var box := begin(ui,top,410)
	var form := Editor.new()
	box.add_child(form)
	form.embed(ui,owner,grant,box,key,finish.bind(ui))


static func finish(ui) -> void:
	var offset: int = ui.modifier_edit.offset
	for button in ui.modifier_edit.paused: button.disabled = false
	ui.modifier_edit.clear()
	ui.open_group(ui.group)
	ui.scroll.set_deferred("scroll_vertical",offset)
