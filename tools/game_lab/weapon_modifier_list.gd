extends RefCounted
## Both the Modifiers page and an open trait draw the same assignment.
## A trait-owned modifier stays on its trait. It is never linked a second time.
static func page(ui) -> void:
	var book = ui.work
	var id: String = ui.id
	ui._help("Modifiers","Change an amount here or in Traits. Both views edit the same value on this "+("weapon type." if ui.is_type else "weapon."),
		"Restore follows the source again. Entering the inherited amount does the same. A locked amount is controlled by its creator.",
		"Open a name to inspect its definition. Use Shared definitions to change a rule for everyone.")
	var direct: Dictionary = book.Entries.resolve(book,id,"modifiers")
	var choices: Array = book.ids("Modifiers").filter(func(k): return k not in direct.ids)
	ui.fields.modifiers = ui._pick_one(choices,"+ Add modifier",func(k):
		book.edit_field(id,"modifiers",direct.ids+[k])
		ui.list_filters.erase("modifiers")
		ui.open_group("Modifiers"))
	var groups := []
	for grant in direct.active: groups.append([grant,{}])
	for assignment in book.Entries.resolve(book,id,"traits").active:
		for grant in book.Entries.resolve(book,assignment.id,"modifiers").active:
			groups.append([grant,assignment])
	var visible := range(groups.size())
	if groups.size()>3 or ui.list_filters.has("modifiers"):
		var records := []
		for i in groups.size():
			var item: Array = groups[i]
			var data: Dictionary = book.Weapons.modifier_data(book,item[0])
			var source: String = book.title(item[1].id if item[1] else item[0].source)
			records.append({"key":str(i),"search":book.title(item[0].id)+" "+source+" "+book.title(data.stat),
				"criteria":{"Source":source,"Operation":data.operation,"Stat":book.title(data.stat)}})
		visible = ui._search_list("modifiers",records,"Find a modifier, stat or source").map(func(k): return int(k))
	if not groups: ui._line("Add a modifier above or select a trait that supplies one.")
	elif not visible: ui._line("No modifiers match these filters.")
	var section := ""
	for index in visible:
		var pair: Array = groups[index]
		var title := "From traits" if pair[1] else "On this weapon"
		if ui.is_type and not pair[1]: title = "On this weapon type"
		if title != section:
			ui._bar(title)
			section = title
		row(ui,pair[0],pair[1])
	if direct.disabled and ui._fold("disabled_modifiers","Disabled modifiers  (%d)" % direct.disabled.size()):
		for grant in direct.disabled:
			ui._action("Restore "+book.title(grant.id)+"   ·   "+book.title(grant.source),10,570,func():
				book.Entries.enable(book,id,"modifiers",grant.source,grant.id,true)
				ui._refresh())
			ui.y += 42
	if book.customised(id,"modifiers"):
		ui._action("Restore direct modifiers…",10,288,func():
			ui._confirm("Restore inherited modifiers?","Remove directly added modifiers and reset this list’s overrides. Trait assignments stay unchanged.",ui._restore.bind("modifiers")))
		ui.y += 43


static func row(ui, grant: Dictionary, assignment: Dictionary) -> void:
	var book = ui.work
	var id: String = ui.id
	var mod: Dictionary = book.Weapons.modifier_data(book,grant)
	var owner: Dictionary = assignment if assignment else grant
	var field: String = book.Weapons.modifier_key(book,grant) if assignment else "amount"
	var section := "traits" if assignment else "modifiers"
	var base: float = mod.amount if assignment else book.values(grant.id).amount
	if owner.source != id:
		for parent in book.Entries.resolve(book,id,section,true).active:
			if parent.id == owner.id and parent.source == owner.source:
				base = parent.params.get(field,base)
	var value: float = owner.params.get(field,base)
	var key: String = "modifier/"+owner.source+"/"+owner.id+"/"+grant.source+"/"+grant.id
	var name_button: Button = ui._action("Source   ·   "+book.title(grant.id)+"   ›",10,300,ui._enter.bind("Definition",grant.id))
	name_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not assignment:
		ui._action("Remove" if grant.source==id else "Disable",453,136,func():
			if grant.source==id:
				var next: Array = book.values(id).modifiers.duplicate()
				next.erase(grant.id)
				book.edit_field(id,"modifiers",next)
			else: book.Entries.enable(book,id,"modifiers",grant.source,grant.id,false)
			ui._refresh(),"remove_"+key)
	elif ui.group=="Modifiers":
		ui._action("Trait   ·   "+book.title(assignment.id)+"   ›",320,268,ui._enter.bind("Trait",assignment.id),"source_"+key)
	ui.y += 39
	var origin: String = book.title(owner.source)
	var target: String = mod.targeting.get("kind",mod.recipient)
	var description: String = book.title(mod.stat)+"   ·   "+mod.operation+"   ·   "+target
	if owner.source!=id and (not assignment or ui.group=="Modifiers"): description += "   /   From "+origin
	if assignment and grant.source!=assignment.id: description += "   /   "+book.title(grant.source)
	ui._line(description,ui.INK)
	if mod.condition: ui._line("When   ·   "+book.title(mod.condition))
	if mod.formula and mod.scale_stat:
		ui._line(book.title(mod.formula)+" uses "+book.title(mod.scale_stat)+" as its input.")
		return
	var unit: String = book.values(mod.stat).get("unit","")
	if mod.operation=="Percent": unit = "%"
	elif mod.operation=="Multiply": unit = "×"
	elif unit=="%" and mod.operation in ["Add","Subtract"]: unit = "pp"
	var caption := "Amount"
	if mod.formula:
		caption = "Input for "+book.title(mod.formula)
		unit = ""
	elif mod.scale_stat:
		caption = book.title(mod.scale_stat)+" multiplied by"
		unit = "×"
	var reset: Button = ui._action("Restore",477,108,func():
		if book.Entries.override_modifier(book,id,grant,assignment,base): ui._refresh(),"reset_"+key)
	reset.tooltip_text = ui.Scope.HELP["Restore inherited"]
	if not mod.expose_amount:
		reset.visible = not book.Store._equivalent(value,base)
		ui.label(ui.body,Rect2(10,ui.y,457,34),caption+"   "+str(value)+" "+unit+"   ·   Locked by the modifier",14,ui.DIM)
		ui.y += 40
		if reset.visible: ui._line("Modified   ·   Inherited   "+str(base)+" "+unit,ui.MINT)
		return
	var spin: SpinBox = ui._edit_number(key,caption,book.properties("Modifiers").amount,value,func(n):
		if not book.Entries.override_modifier(book,id,grant,assignment,n):
			ui._warn("This amount cannot be changed here. Check the source definition.")
			return
		ui._marks())
	spin.step = 0.000001
	spin.custom_arrow_step = 1
	spin.set_value_no_signal(value)
	spin.suffix = unit
	spin.tooltip_text = ui.Scope.HELP["Override"]
	var status: Label = ui._line("Inherited")
	var show_status := func(n):
		reset.disabled = book.Store._equivalent(n,base)
		status.text = ("Inherited   " if reset.disabled else "Modified   ·   Inherited   ")+str(base)+" "+unit
		status.add_theme_color_override("font_color",ui.DIM if reset.disabled else ui.MINT)
	show_status.call(value)
	spin.value_changed.connect(show_status)
	ui.y += 10
