extends RefCounted
## Both the Modifiers page and an open trait draw the same assignment.
## A trait-owned modifier stays on its trait. It is never linked a second time.
const Names := preload("res://tools/game_lab/modifier_names.gd")


static func assignments(ui, direct: Array) -> Array:
	var groups := []
	for grant in direct: groups.append([grant,{}])
	for assignment in ui.Book.Entries.resolve(ui.work,ui.id,"traits").active:
		for grant in ui.Book.Entries.resolve(ui.work,assignment.id,"modifiers").active:
			groups.append([grant,assignment])
	return groups


static func page(ui) -> void:
	var book = ui.work
	var id: String = ui.id
	ui._help("Modifiers","Choose Edit to change an amount or give it a local name. You can also edit a trait’s modifier in Traits.",
		"Confirm keeps the change in your draft. Cancel discards the open row. Only Save writes the draft.",
		"Green values have changed here. A lock means the source controls the amount. See the source in Edit or Details. Open Shared definitions to inspect it.")
	var direct: Dictionary = book.Entries.resolve(book,id,"modifiers")
	var choices: Array = book.ids("Modifiers").filter(func(k): return k not in direct.ids and not direct.disabled.any(func(g): return g.id==k))
	var picker := picker_for(ui,choices,"+ Add modifier",func(k):
		var grant := {"id":k,"source":id,"params":{}}
		ui.fields.modifiers.select(0)
		expand(ui,describe(ui,grant,{}),54,true))
	ui.fields.modifiers = picker
	var groups := assignments(ui,direct.active)
	var visible := range(groups.size())
	if groups.size()>3 or ui.list_filters.has("modifiers"):
		var records := []
		for i in groups.size():
			var item: Array = groups[i]
			var entry := describe(ui,item[0],item[1])
			var data: Dictionary = entry.data
			var source: String = book.title(item[1].id if item[1] else item[0].source)
			records.append({"key":str(i),"search":entry.title+" "+book.title(item[0].id)+" "+source+" "+book.title(data.stat),
				"criteria":{"Source":source,"Operation":data.operation,"Stat":book.title(data.stat)}})
		visible = ui._search_list("modifiers",records,"Find a modifier, stat or source").map(func(k): return int(k))
	if not groups: ui._line("Add a modifier above or select a trait that supplies one.")
	elif not visible: ui._line("No modifiers match these filters.")
	if visible: header(ui)
	for index in visible:
		var pair: Array = groups[index]
		row(ui,pair[0],pair[1])
	if direct.disabled and ui._fold("disabled_modifiers","Disabled modifiers  (%d)" % direct.disabled.size()):
		for grant in direct.disabled:
			ui._action("Restore "+Names.title(book,grant.id)+"   ·   "+book.title(grant.source),10,570,func():
				book.Entries.enable(book,id,"modifiers",grant.source,grant.id,true)
				ui._refresh())
			ui.y += 42
	if book.customised(id,"modifiers"):
		ui._action("Restore direct modifiers…",10,288,func():
			ui._confirm("Restore inherited modifiers?","Remove directly added modifiers and reset this list’s overrides. Trait assignments stay unchanged.",ui._restore.bind("modifiers")))
		ui.y += 43


static func picker_for(ui, choices: Array, caption: String, add: Callable) -> OptionButton:
	var picker: OptionButton = ui._pick_one(choices,caption,add)
	for i in choices.size():
		var key: String = choices[i]
		var data: Dictionary = ui.work.values(key)
		var title := Names.title(ui.work,key)
		picker.set_item_text(i+1,title)
		picker.set_item_tooltip(i+1,title+"   ·   "+Names.value(ui.work,data,data.amount))
	return picker


static func describe(ui, grant: Dictionary, assignment: Dictionary) -> Dictionary:
	var book = ui.work
	var id: String = ui.id
	var mod: Dictionary = book.Weapons.modifier_data(book,grant)
	var owner: Dictionary = assignment if assignment else grant
	var field: String = book.Weapons.modifier_key(book,grant) if assignment else "amount"
	var section := "traits" if assignment else "modifiers"
	var base: float = mod.amount if assignment else book.values(grant.id).amount
	var label_key := field+":name" if assignment else "weapon_label"
	var inherited: String = mod.weapon_label if assignment else book.values(grant.id).weapon_label
	if owner.source != id:
		for parent in book.Entries.resolve(book,id,section,true).active:
			if parent.id == owner.id and parent.source == owner.source:
				base = parent.params.get(field,base)
				inherited = parent.params.get(label_key,inherited)
	var value: float = owner.params.get(field,base)
	var key: String = "modifier/"+owner.source+"/"+owner.id+"/"+grant.source+"/"+grant.id
	var custom: String = owner.params.get(label_key,inherited)
	var original := Names.title(book,grant.id)
	var title := custom if custom else original
	var locked: bool = not mod.expose_amount or (mod.formula and mod.scale_stat)
	var source: String = "local" if owner.source==id else book.rows[owner.source].uuid
	var patch: Dictionary = book.Entries.rule(book.rows[id],section).get("patches",{}).get(owner.id,{}).get(source,{})
	return {"data":mod,"grant":grant,"assignment":assignment,"base":base,"value":value,"key":key,
		"custom":custom,"inherited":inherited,"title":title,"original":original,"locked":locked,
		"modified":patch.has(field),"renamed":patch.has(label_key)}


static func header(ui) -> void:
	for column in [[10,205,"MODIFIER"],[223,105,"VALUE"],[330,158,"APPLIES TO"]]:
		ui.label(ui.body,Rect2(column[0],ui.y,column[1],26),column[2],11,ui.GOLD)
	ui.y += 28


static func recipient(mod: Dictionary) -> String:
	var kind: String = mod.targeting.get("kind",mod.recipient)
	match kind:
		"Characters": return "Wielder"
		"Weapons": return "Weapon"
		"Item": return "Item"
	return kind


static func row(ui, grant: Dictionary, assignment: Dictionary) -> void:
	var item := describe(ui,grant,assignment)
	var key: String = item.key
	var top: int = ui.y
	var name_label: Label = ui.label(ui.body,Rect2(10,top,205,34),item.title,14,ui.MINT if item.renamed else ui.INK)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text = item.title
	ui.fields["name_"+key] = name_label
	var text := Names.value(ui.work,item.data,item.value)
	var amount: Label = ui.label(ui.body,Rect2(223,top,105,34),text,14,ui.MINT if item.modified else ui.INK)
	amount.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	amount.tooltip_text = text+"   ·   Inherited "+Names.value(ui.work,item.data,item.base)
	ui.fields["value_"+key] = amount
	ui.fields["target_"+key] = ui.label(ui.body,Rect2(330,top,158,34),recipient(item.data),14,ui.INK)
	var edit: Button = ui._action("Details" if item.locked else "Edit",496,96,expand.bind(ui,item,top+38,false),"edit_"+key)
	if item.locked:
		edit.tooltip_text = "Locked amount. View details or change the local name."
		edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		edit.draw.connect(func():
			edit.draw_arc(Vector2(15,15),4,PI,TAU,12,ui.GOLD,2,true)
			edit.draw_rect(Rect2(9,15,12,9),ui.GOLD))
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
			viewport.get_ref().scroll_vertical = maxi(0,top-67),CONNECT_ONE_SHOT)
	return box


static func expand(ui, item: Dictionary, top: int, adding: bool) -> void:
	if ui.modifier_edit: return
	var book = ui.work
	var mod: Dictionary = item.data
	var key: String = item.key
	var box := begin(ui,top,310)
	var heading: Label = ui.label(box,Rect2(14,6,412,32),("Add   /   " if adding else "Edit   /   ")+item.title,16,ui.INK)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.tooltip_text = heading.text
	if not item.assignment and not adding:
		var local: bool = item.grant.source==ui.id
		ui.fields["remove_"+key] = ui.button(box,Rect2(441,6,132,32),"Remove" if local else "Disable",remove.bind(ui,item.grant))
	var origin: String = book.title(item.grant.source)
	if item.assignment:
		origin = book.title(item.assignment.id)+" (Trait)"
		if item.assignment.source!=ui.id: origin += "   ·   "+book.title(item.assignment.source)
	elif item.grant.source==ui.id:
		origin = "This weapon type" if ui.is_type else "This weapon"
	var detail: String = "Applies to "+recipient(mod)+"   ·   "+book.title(mod.stat)+"   ·   "+mod.operation
	if mod.condition: detail += "   ·   When "+book.title(mod.condition)
	var provider: Label = ui.label(box,Rect2(14,39,553,22),"Provided by   ·   "+origin,14,ui.DIM)
	var rule: Label = ui.label(box,Rect2(14,61,553,22),detail,14,ui.DIM)
	for text in [provider,rule]:
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.tooltip_text = text.text
	ui.fields["provider_"+key] = provider
	var input := LineEdit.new()
	input.max_length = 55
	input.text = item.custom if item.renamed else ""
	input.placeholder_text = item.inherited if item.inherited else item.original
	input.tooltip_text = "Optional name for this assignment. Clear it to follow the source again."
	ui.label(box,Rect2(14,89,122,35),"Local name",14)
	ui.put(box,input,Rect2(132,89,437,35))
	ui.fields["caption_"+key] = input
	var suggestion: Button = ui.button(box,Rect2(132,130,437,32),"",func(): input.text = input.get_meta("suggestion"))
	suggestion.clip_text = true
	suggestion.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	suggestion.add_theme_font_size_override("font_size",13)
	ui.fields["suggest_"+key] = suggestion
	var update_name := func(n):
		var name := Names.suggest(book,mod.merged({"amount":n},true))
		input.set_meta("suggestion",name)
		suggestion.text = "Use suggestion   ·   "+name
		suggestion.tooltip_text = suggestion.text
	var caption := "Amount"
	if mod.formula: caption = "Formula input"
	elif mod.scale_stat: caption = "Multiplier"
	ui.label(box,Rect2(14,174,118,36),caption,14)
	var fixed: bool = mod.formula!="" and mod.scale_stat!=""
	var spin := SpinBox.new()
	var spec = book.properties("Modifiers").amount
	spin.min_value = spec.minimum
	spin.max_value = spec.maximum
	spin.step = 0.000001
	# Keep typed input current without re-parsing stale text after Restore.
	spin.update_on_text_changed = true
	spin.custom_arrow_step = 1
	spin.suffix = Names.unit(book,mod)
	spin.value = item.value
	spin.editable = not item.locked
	spin.get_line_edit().select_all_on_focus = true
	ui.put(box,spin,Rect2(132,174,174,36))
	if fixed:
		spin.hide()
		ui.label(box,Rect2(132,174,427,36),book.title(mod.formula)+" uses "+book.title(mod.scale_stat),13,ui.DIM)
	if not item.locked: ui.fields[key] = spin
	var reset: Button = ui.button(box,Rect2(317,174,252,36),"Restore inherited",func(): spin.value = item.base)
	reset.visible = not fixed
	reset.disabled = not item.modified
	reset.tooltip_text = "Restore only the amount. Confirm to keep it."
	ui.fields["reset_"+key] = reset
	var info: Label = ui.label(box,Rect2(14,215,557,35),"",14,ui.DIM)
	var display := func(n):
		update_name.call(n)
		var changed: bool = not book.Store._equivalent(n,item.base)
		reset.disabled = not changed
		info.text = ("Locked   ·   " if item.locked else "")+"Inherited   "+Names.value(book,mod,item.base)
		if mod.scale_stat: info.text += "   ·   Uses "+book.title(mod.scale_stat)
		elif mod.formula: info.text += "   ·   "+book.title(mod.formula)
		if changed: info.text += "   ·   Modified"
		info.add_theme_color_override("font_color",ui.MINT if changed else ui.DIM)
	spin.value_changed.connect(display)
	display.call(item.value)
	ui.fields["cancel_"+key] = ui.button(box,Rect2(315,258,118,38),"Cancel",finish.bind(ui))
	var confirm: Button = ui.button(box,Rect2(443,258,126,38),"Confirm",func():
		ui.get_viewport().gui_release_focus()
		var label: String = input.text.strip_edges()
		if not label: label = item.inherited
		apply_row(ui,item,adding,spin.value,label))
	ui.fields["confirm_"+key] = confirm
	ui.tint(confirm,true)
	if item.locked: input.grab_focus()
	else: spin.get_line_edit().grab_focus()


static func apply_row(ui, item: Dictionary, adding: bool, value: float, caption: String) -> void:
	var book = ui.work
	var id: String = ui.id
	var prior: Dictionary = book.rows[id].duplicate(true)
	var grant: Dictionary = item.grant
	if adding:
		book.edit_field(id,"modifiers",book.values(id).modifiers+[grant.id])
	var valid := true
	if not item.locked or (item.modified and value!=item.value):
		valid = book.Entries.override_modifier(book,id,grant,item.assignment,value)
	if valid and caption!=item.custom:
		valid = book.Entries.name_modifier(book,id,grant,item.assignment,caption)
	if not valid:
		book.rows[id] = prior
		ui._warn("Check the amount and name. The draft has not changed.")
		return
	if adding: ui.list_filters.erase("modifiers")
	finish(ui)


static func remove(ui, grant: Dictionary) -> void:
	if grant.source==ui.id:
		var next: Array = ui.work.values(ui.id).modifiers.duplicate()
		next.erase(grant.id)
		ui.work.edit_field(ui.id,"modifiers",next)
	else: ui.Book.Entries.enable(ui.work,ui.id,"modifiers",grant.source,grant.id,false)
	finish(ui)


static func finish(ui) -> void:
	var offset: int = ui.modifier_edit.offset
	for button in ui.modifier_edit.paused: button.disabled = false
	ui.modifier_edit.clear()
	ui.open_group(ui.group)
	ui.scroll.set_deferred("scroll_vertical",offset)
