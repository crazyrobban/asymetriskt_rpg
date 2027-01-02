extends "res://tools/game_lab/selection_controls.gd"
## Edit a library definition or a modifier's private working copy. Nothing
## reaches the project until the owning draft is saved.
const Rules := Book.Selections
var host
var data := {}
var link := ""
var caption := ""
var fields := []


func _ready() -> void:
	super()
	button(self, Rect2(705, 667, 193, 38), "Make reusable", _apply.bind(true)).name = "PromoteSelection"
	summary.size.x = 675


func _defaults(kind: String) -> Dictionary:
	var defaults := {}
	var specs := work.properties("Selections")
	for key in specs:
		defaults[key] = specs[key].default_value
	defaults.targeting = T.rule(kind)
	return defaults.duplicate(true)


func open(desk, id := "", caller = null, initial := "") -> void:
	d = desk
	host = caller
	work = host.work if host else d.book
	host_id = id
	link = ""
	selected.clear()
	folded.clear()
	tag_list.clear()
	restored_mode.clear()
	inherited = {}
	var kind: String = host.cfg.kind if host else "Skills"
	caption = initial if initial else (work.title(id) if id else "Local selection")
	data = work.values(id).duplicate(true) if id else _defaults(kind)
	if id:
		link = work.record(id).shared if id.begins_with("@") else (id if host else work.rows[id].parent)
		if link:
			inherited = work.values(link).duplicate(true)
			if host: caption = work.title(link)
			var raw: Dictionary = work.record(id).fields.get("targeting", {})
			for key in T.LISTS:
				if raw.get(key) is Dictionary and raw[key].has("only"): selected.append(key)
	cfg = data.targeting
	get_node("PromoteSelection").visible = host != null and not link
	scroll.scroll_vertical = 0
	move_to_front()
	show()
	draw()


func close() -> void:
	host = null
	super()


func _patch() -> Dictionary:
	if not inherited: return data.duplicate(true)
	var changes := {}
	for key in data:
		if key == "targeting":
			var delta := T.override_rule(inherited.targeting, cfg, selected)
			if delta: changes.targeting = delta
		elif not Book.Store._equivalent(inherited[key], data[key]):
			changes[key] = data[key]
	return changes.duplicate(true)


func commit() -> void:
	_apply(false)


func _apply(promote: bool) -> void:
	get_viewport().gui_release_focus()
	caption = caption.strip_edges()
	if not caption or caption.length() > 55:
		summary.text = "Enter a name of up to 55 characters."
		return
	if host and cfg.kind != host.cfg.kind:
		summary.text = "Choose a selection matching the modifier target."
		return
	var changes := _patch()
	if host:
		var id := link
		if promote:
			id = work.create("Selections", caption)
			if not id: return
			work.rows[id].fields = data.duplicate(true)
		elif not link or changes:
			if host_id in work.rows[host.host_id].get("local_entries", {}):
				id = host_id
				work.record(id).fields = changes
				work.record(id).title = "" if link else caption
			else:
				id = Book.Local._new(work, work.rows[host.host_id], "Selections", changes, "" if link else caption, link)
		host.mod.selection = id
		host.draw()
	else:
		var id := host_id
		if not id:
			id = work.create("Selections", caption)
			if not id: return
		else: work.checkpoint()
		work.rows[id].title = caption
		work.rows[id].fields = changes
		Book.Local.prune(work, work.rows[id])
		d.jump(id)
		d.refresh_status("Selection applied. Save the draft to keep it.")
	close()


func _change_type(kind: String) -> void:
	data = _defaults(kind)
	cfg = data.targeting
	selected.clear()
	folded.clear()
	restored_mode.clear()
	draw()


func _field_choices() -> Array:
	var choices := []
	var props := work.properties(cfg.kind)
	for key in props:
		if props[key].numeric: choices.append(key)
	for stat in work.ids("Stats"):
		if Book.Owners.mode(work, stat, cfg.kind) != "Incompatible":
			choices.append("@" + work.rows[stat].uuid)
	return choices


func _number(key: String, x: int, width: int) -> void:
	var spec = work.properties("Selections")[key]
	var spin := SpinBox.new()
	spin.min_value = spec.minimum
	spin.max_value = spec.maximum
	spin.step = spec.step
	spin.value = data[key]
	var reset: Button
	if inherited.has(key):
		reset = _button(554, 70, "Reset", func():
			data[key] = inherited[key]
			draw())
		reset.name = "Reset_" + key
		reset.visible = not Book.Store._equivalent(data[key], inherited[key])
	spin.name = "Value_" + key
	spin.value_changed.connect(func(v):
		data[key] = v
		if reset: reset.visible = not Book.Store._equivalent(v, inherited[key])
		_preview())
	put(body, spin, Rect2(x, y, width, 33))


func draw() -> void:
	d.empty(body)
	y = 14
	fields = _field_choices()
	heading.text = ("Override · " + work.title(link)) if link else ("Local to modifier" if host else "Reusable definition")
	_label("Name")
	var edit := LineEdit.new()
	edit.text = caption
	edit.max_length = 55
	edit.editable = not (host and link)
	edit.text_changed.connect(func(v): caption = v)
	put(body, edit, Rect2(163, y, 461, 33))
	y += 39
	_label("What to select")
	var kind := _choice(163, 381, T.KINDS, T.KINDS.find(cfg.kind), func(i):
		draw()
		if cfg.kind != T.KINDS[i]:
			_ask("Change what this selection looks for?", "The new type starts with empty filters and priorities. Cancel the editor to keep the previous draft.", _change_type.bind(T.KINDS[i])))
	kind.disabled = host != null or not link.is_empty()
	y += 39
	if link:
		_button(18, 606, "Reset all to " + work.title(link), func():
			data = inherited.duplicate(true)
			cfg = data.targeting
			selected.clear()
			draw())
		y += 39
	_membership()
	if not host:
		_label("Condition")
		var ids := [""] + work.ids("Conditions")
		if data.condition not in ids: ids.append(data.condition)
		_choice(163, 381, ids.map(work.title), ids.find(data.condition), func(i):
			data.condition = ids[i]
			draw())
		_restore("condition", data, inherited)
		y += 39
	_label("Check a number")
	var keys := [""] + fields
	if data.filter_by not in keys: keys.append(data.filter_by)
	_choice(163, 381, keys.map(func(key): return Rules.title(work,key) if key else "None"), keys.find(data.filter_by), func(i):
		data.filter_by = keys[i]
		draw())
	_restore("filter_by", data, inherited)
	y += 39
	if data.filter_by:
		var ops: Array = work.properties("Selections").comparison.choices
		_choice(18, 181, ops, ops.find(data.comparison), func(i):
			data.comparison = ops[i]
			draw())
		_restore("comparison", data, inherited) # Reserve a separate row when both values differ.
		if inherited and data.comparison != inherited.comparison:
			y += 39
			_label("Threshold")
		_number("threshold", 210, 334)
		y += 39
	if data.filter_by or data.priorities:
		_setting_source()
	_label("How many? 0 = all")
	_number("limit", 163, 381)
	y += 39
	_label("Which come first?", MINT)
	_restore("priorities", data, inherited)
	var free := fields.filter(func(key): return not data.priorities.any(func(r): return r.key == key))
	_choice(163, 381, ["+ Add priority"] + free.map(func(key): return Rules.title(work,key)), 0, func(i):
		if i:
			data.priorities.append({"key":free[i-1],"descending":true})
			draw())
	y += 39
	for i in data.priorities.size():
		var entry: Dictionary = data.priorities[i]
		_label("%d. %s" % [i+1, Rules.title(work,entry.key)], INK, 18, 245)
		_button(268, 142, "Highest first" if entry.descending else "Lowest first", func():
			entry.descending = not entry.descending
			draw())
		_button(417, 85, "Up", func():
			data.priorities.insert(i-1,data.priorities.pop_at(i))
			draw()).disabled = i == 0
		_button(509, 115, "Remove", func():
			data.priorities.remove_at(i)
			draw())
		y += 39
	body.custom_minimum_size = Vector2(634, y + 10)
	_preview()


func _setting_source() -> void:
	_label("Which values?")
	_choice(163,381,["Automatic · Base before modifiers","Base before modifiers"], int(data.value_source == "Base"), func(i):
		data.value_source = ["Automatic","Base"][i]
		draw())
	_restore("value_source", data, inherited)
	y += 39


func _preview() -> void:
	d.empty(preview)
	d.empty(results)
	var ids := work.ids(cfg.kind)
	var out := Rules.evaluate(work, data, ids)
	label(preview, Rect2(18, 8, 530, 34), "Matching entries    ·    %d of %d selected" % [out.ids.size(), ids.size()], 18, MINT)
	var guide := "Each entry is the Source when testing a condition. Missing information can leave a check undecided. Entry IDs break ties."
	if host: guide += " The modifier can narrow these matches further."
	var hint := label(preview, Rect2(18, 46, 524, 104), guide, 15, DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.text = out.problem if out.problem else ("Local changes · " + ", ".join(_patch().keys()) if link and _patch() else "The preview includes inherited values before modifiers. Apply changes, then save the draft.")
	var at := 0
	if not out.problem:
		for id in out.ids + ids.filter(func(k): return k not in out.ids):
			var item: Dictionary = out.details[id]
			var prefix := ("#%d" % item.rank) if item.has("rank") else str(item.state)
			label(results, Rect2(18,at,520,30), prefix + "    " + work.title(id), 16, MINT if item.has("rank") else GOLD)
			var detail := label(results, Rect2(18,at+30,510,48), item.reason, 14, DIM)
			detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail.tooltip_text = item.reason
			at += 84
	results.custom_minimum_size = Vector2(535, at + 12)
