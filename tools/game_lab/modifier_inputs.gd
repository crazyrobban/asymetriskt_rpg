extends RefCounted
## Only the binding is authored. Numerical examples stay in the open form.
static func sources(book, owner: String, data: Dictionary) -> Array:
	var result := []
	var mods := [data]
	for use in book.Entries.resolve(book,owner,"modifiers").active:
		mods.append(book.Targets.merge(book.values(use.id),use.params))
	for mod in mods:
		if mod.targeting.get("kind")!=data.targeting.get("kind"): continue
		if mod.stat!=data.stat and data.scale_stat!=mod.stat: continue
		if mod.scale_stat and (mod.scale_owner=="Wielder" or (mod.scale_owner=="Same owner" and mod.targeting.get("kind")=="Characters")):
			if mod.scale_stat not in result: result.append(mod.scale_stat)
		for key in book.Formulas.source_ids(book,mod):
			if key not in result: result.append(key)
	return result


static func examples(ui) -> void:
	var inputs := sources(ui.work,ui.host_id,ui.mod)
	if not inputs:
		ui.sample_values.clear()
		return
	for id in inputs:
		if not ui.sample_values.has(id): ui.sample_values[id] = ui.work.values(id).base
	if not ui._fold("examples","Try example values    ·    "+str(inputs.size())): return
	ui.help_line("Temporary values for both sides of the comparison. They are never saved.",ui.GOLD)
	for id in inputs:
		var spec: Dictionary = ui.work.values(id)
		var editor := SpinBox.new()
		editor.min_value = spec.minimum
		editor.max_value = spec.maximum
		editor.step = 0.001
		editor.custom_arrow_step = 1
		editor.value = ui.sample_values[id]
		editor.suffix = spec.unit
		editor.value_changed.connect(func(value):
			ui.sample_values[id] = value
			ui._preview())
		ui._label(ui.work.title(id))
		ui.put(ui.body,editor,Rect2(163,ui.y,265,34))
		ui._button(436,108,"Reset",func(): editor.value = spec.base)
		ui.y += 39
	if inputs.size()>1:
		ui._button(391,153,"Reset all",func():
			for id in inputs: ui.sample_values.erase(id)
			ui.draw())
		ui.y += 39


static func argument(ui, key: String) -> bool:
	var books = ui.work
	var ids := [""]
	for id in books.stat_ids():
		if books.Owners.mode(books,id,"Characters")!="Incompatible": ids.append(id)
	var bindings: Array = ui.mod.argument_sources
	var active := ""
	for pair in bindings:
		if pair.key==key: active = books.Targets.name_for(books,pair.uuid)
	ui._choice(163,381,ids.map(func(k): return "Fixed parameter" if not k else "Wielder · "+books.title(k)),ids.find(active),func(i):
		ui.mod.argument_sources = bindings.filter(func(pair): return pair.key!=key)
		if i: ui.mod.argument_sources.append({"key":key,"uuid":books.rows[ids[i]].uuid})
		ui.draw())
	ui.y += 39
	return not active.is_empty()
