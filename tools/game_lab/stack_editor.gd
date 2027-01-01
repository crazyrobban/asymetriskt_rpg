extends "res://tools/combat_lab_beta/chrome.gd"
## Staged editor. The preview and matching list use a separate definition library.
const Book := preload("res://game_data/library.gd")
const Layout := preload("res://tools/game_lab/editor_layout.gd")
const G := Book.Groups
const M := G.Math
const Preview := preload("res://tools/game_lab/stack_preview.gd")
const LABELS := {"max_count":"How many effects count", "strength_cap":"Maximum total change", "secondary_rate":"Strength of extra effects"}
var d
var work: Book
var saved: Book
var id := ""
var source := ""
var previous_group := ""
var cancel_button: Button
var data := {}
var inherited := {}
var caption := ""
var folds := {}
var y := 0
var scroll := ScrollContainer.new()
var body := Control.new()
var preview := Preview.new()
var status: Label
var heading: Label
var confirm := ConfirmationDialog.new()
var help := AcceptDialog.new()
var pending: Callable
var resets := {}
var members := []
var base := {}


func _ready() -> void:
	hide()
	surface(Rect2(0,0,1280,720),Color("09141e"))
	surface(Rect2(0,0,1280,64))
	label(self,Rect2(24,0,240,64),"Stacking group",23)
	heading = label(self,Rect2(248,0,810,64),"",17,MINT)
	button(self,Rect2(1096,14,164,36),"How it works",_help)
	surface(Rect2(16,78,629,562))
	put(self,scroll,Rect2(16,78,629,558))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(body)
	put(self,preview,Rect2(659,78,605,562))
	preview.editor = self
	surface(Rect2(0,653,1280,67))
	status = label(self,Rect2(23,654,825,64),"",15,GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cancel_button = button(self,Rect2(863,667,185,38),"Cancel",close)
	var apply := button(self,Rect2(1060,667,200,38),"Apply to draft",commit)
	apply.name = "ApplyStackingGroup"
	tint(apply,true)
	add_child(confirm)
	add_child(help)
	confirm.confirmed.connect(func(): pending.call())


func open(desk, existing := "", title := "", effect := "") -> void:
	d = desk
	source = effect
	previous_group = G.find_group(d.book,source,d.book.values(source)).id if source else ""
	cancel_button.text = "Keep existing group" if previous_group else "Cancel"
	folds.clear()
	work = Book.new(false)
	work.install(d.book.snapshot())
	saved = Book.new(false)
	saved.install(d.baseline.duplicate(true))
	id = existing if existing else work.create(G.KIND,title)
	if not id: return
	caption = work.title(id)
	var parent: String = work.rows[id].parent
	inherited = work.values(parent).duplicate(true) if parent else {}
	data = work.values(id).duplicate(true)
	if not existing:
		data.stat = "movement_speed" if work.rows.has("movement_speed") else ""
		if source: data.merge(G.signature(work.values(source)),true)
		data.merge(M.preset("Reduced additional values" if G.is_slow(data) else "Strongest wins",G.is_slow(data)),true)
		if source:
			work.rows[source].fields.assignment = "Manual"
			work.rows[source].fields.stack_group = id
	_sync()
	preview.start()
	scroll.scroll_vertical = 0
	show()
	move_to_front()
	draw()


func close() -> void:
	hide()
	work = null
	saved = null
	d.refresh_status()


func commit() -> void:
	get_viewport().gui_release_focus()
	caption = caption.strip_edges()
	if not caption or caption.length() > 55:
		status.text = "Enter a name of up to 55 characters."
		return
	if source and not G.compatible(data,work.values(source)):
		status.text = "This group no longer matches " + work.title(source) + ". Check the stat, direction and units."
		return
	_sync()
	d.book.checkpoint()
	d.book.rows[id] = work.rows[id].duplicate(true)
	if source:
		d.book.edit_field(source,"stack_group",id)
		d.book.edit_field(source,"assignment","Manual")
	var target := source if source else id
	close()
	d.jump(target)
	d.refresh_status("Applied to the draft. Save separately to keep these changes.")


func _sync() -> void:
	work.rows[id].title = caption
	var fields := {}
	for key in data:
		if inherited and Book.Store._equivalent(inherited[key],data[key]): continue
		fields[key] = data[key]
	work.rows[id].fields = fields.duplicate(true)
	base = M.preset(data.preset,G.is_slow(data))
	members = G.affected(work,id)


func _help() -> void:
	help.title = "How does this group work?"
	var lines := PackedStringArray([caption, Layout.stacking_hint(data.method)])
	if not preview.problem: lines.append(preview.summary)
	if G.is_slow(data):
		lines.append("\nWhen should I create a separate group?")
		lines.append("Keep slows together if they should share the same rules.")
		lines.append("Create another group to decide separately how many slows count,")
		lines.append("how much each adds and how far they can reduce movement speed.")
		lines.append("To identify cold slows for other rules, use tags and selections.")
		lines.append("\nExample with invented values")
		lines.append("If a 40% slow already applies and extra slows count at 25% strength,")
		lines.append("a 20% slow adds 5 percentage points. The total is 45% before limits.")
	else:
		lines.append("\nKeep effects together if they share the same calculation and limit.")
		lines.append("Use tags and selections to identify effects without changing their rules.")
	lines.append("\nHow does an effect join this group?")
	lines.append("Automatic checks the stat, direction and units, then the tag and selection.")
	lines.append("More specific matches win. Higher priority breaks ties.")
	lines.append("Each effect uses one group. Use Manual on the effect to choose it.")
	help.dialog_text = "\n".join(lines)

	help.popup_centered(Vector2i(700,440))


func _label(words: String, x := 18, width := 560, color := INK, height := 34) -> Label:
	var item := label(body,Rect2(x,y,width,height),words,15,color)
	item.tooltip_text = words
	return item


func _note(words: String, color := DIM, height := 44) -> void:
	var item := _label(words,18,570,color,height)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	y += height + 4


func _btn(x: int, w: int, words: String, action: Callable) -> Button:
	var b := button(body,Rect2(x,y,w,33),words,action)
	b.clip_text = true
	b.tooltip_text = words
	return b


func _fold(key: String, words: String) -> bool:
	var expanded: bool = folds.get(key,false)
	_btn(16,576,("−   " if expanded else "+   ") + words,func():
		folds[key] = not expanded
		draw()).alignment = HORIZONTAL_ALIGNMENT_LEFT
	y += 39
	return expanded


func _update() -> void:
	heading.text = caption + ("   ·   Modified preset" if modified() else "   ·   " + data.preset)
	for key in resets:
		resets[key].visible = not Book.Store._equivalent(data[key],_default(key))
	var problem := G.issue(work,data,false)
	if not problem:
		for member in members:
			if member.conflict:
				problem = member.reason
				break
	if not problem and preview.problem: problem = preview.problem
	var notes := []
	if inherited: notes.append("Inherited from " + work.title(work.rows[id].parent))
	if source: notes.append("Assigns " + work.title(source) + " to this group")
	if previous_group: notes.append("Same examples compared with " + d.book.title(previous_group))
	if changed_settings(): notes.append("Advanced settings changed")
	if members: notes.append(("%d effect to review" if members.size() == 1 else "%d effects to review") % members.size())
	status.text = problem if problem else "   ·   ".join(notes + ["Apply first, then save the draft."])
	status.tooltip_text = status.text


func _default(key: String) -> Variant:
	return inherited.get(key,base.get(key,work.properties(G.KIND)[key].default_value))


func _reset(key: String) -> void:
	var reset := _btn(523,69,"Reset",func():
		var v = _default(key)
		data[key] = v.duplicate(true) if v is Array else v
		draw())
	reset.tooltip_text = "Restore inherited value" if inherited else "Restore default"
	resets[key] = reset


func _choice(key: String, title: String, values: Array, names := []) -> void:
	_label(title,18,242)
	options(body,Rect2(260,y,254,33),names if names else values,values.find(data[key]),func(i):
		data[key] = values[i]
		draw())
	_reset(key)
	y += 39


func _link(key: String, title: String, choices: Array, empty_name: String) -> void:
	var ids := [""] + choices
	if data[key] not in ids: ids.append(data[key])
	_choice(key,title,ids,ids.map(func(k): return work.title(k) if k else empty_name))


func _number(key: String, x: int, w: int, suffix := "") -> void:
	var field := SpinBox.new()
	var spec = work.properties(G.KIND)[key]
	field.min_value = spec.minimum
	field.max_value = spec.maximum
	field.step = spec.step
	field.custom_arrow_step = 1
	field.value = data[key]
	field.suffix = suffix
	field.name = "Field_" + key
	put(body,field,Rect2(x,y,w,33))
	_reset(key)
	field.value_changed.connect(func(v):
		data[key] = int(v) if spec.step == 1 else v
		if key == "match_priority":
			_sync()
			_update()
		else:
			preview.calculate()
			_update())


func modified() -> bool:
	for key in base:
		if not Book.Store._equivalent(base[key],data[key]): return true
	return false


func changed_settings() -> bool:
	var specs := work.properties(G.KIND)
	for field in M.SETTINGS:
		for suffix in ["_access","_min","_max"]:
			var key: String = field + suffix
			if data[key] != specs[key].default_value: return true
	return bool(data.match_priority or not data.rank_by.is_empty())


func select_preset(method: String) -> void:
	if modified():
		confirm.title = "Replace your changes?"
		confirm.dialog_text = "This replaces the calculation, selection order, count and cap.\nMatching rules and safety settings stay unchanged."
		pending = _apply_preset.bind(method)
		confirm.popup_centered(Vector2i(540,148))
		draw()
	else: _apply_preset(method)


func _apply_preset(method: String) -> void:
	data.merge(M.preset(method,G.is_slow(data)),true)
	draw()


func _presets() -> void:
	var methods := M.METHODS.duplicate()
	if G.unit(work,data) != "%":
		methods.erase("Remaining percentage")
		methods.erase("Boost strongest")
	if data.preset not in methods: methods.append(data.preset)
	_label("Start with a preset",18,182,MINT)
	var list := options(body,Rect2(196,y,310,33),methods,methods.find(data.preset),func(i): select_preset(methods[i]))
	list.name = "StackPreset"
	for i in methods.size():
		list.get_popup().set_item_tooltip(i,Layout.stacking_hint(methods[i]))
	_btn(513,79,"Restore",select_preset.bind(data.preset))
	y += 37
	var description := Layout.stacking_hint(data.method)
	if data.method == "Reduced additional values":
		description = "Use this when extra slows should still matter, but have less impact." if G.is_slow(data) else "Use this to give weaker effects a smaller share of the total."
	_note(description,DIM,52)
	if _fold("presets","Compare presets with these examples"):
		for method in methods:
			var opts := data.duplicate(true)
			opts.merge(M.preset(method,G.is_slow(data)),true)
			var out := G.evaluate(work,id,opts,preview.inputs())
			var example := "—" if out.error else preview.format_value(out.value)
			_btn(18,293,method,select_preset.bind(method))
			_label(example,325,190,MINT)
			y += 38
			_note(Layout.stacking_hint(method),DIM,52)


func _match_rules() -> void:
	var hint: String = work.title(data.stat) + " · " + data.direction + " · " + data.basis
	if data.match_tag: hint += " · " + work.title(data.match_tag)
	if data.selection: hint += " · " + work.title(data.selection)
	if not _fold("match","Match   /   " + hint): return
	_link("stat","Which stat changes?",work.stat_ids(),"Choose stat")
	_choice("direction","Which changes count?",["Reduction","Increase"])
	_choice("basis","How is the change applied?",["Points","Percent"])
	_link("match_tag","Require a tag",work.ids("Tags"),"Any tag")
	_link("selection","Narrow with a selection",work.ids("Selections").filter(func(k): return work.values(k).targeting.kind == "Effects"),"All matching effects")
	_note("Only continuous changes count. Points add or subtract a fixed amount. Percent scales the base value.")
	_label("Priority if groups tie",18,245)
	_number("match_priority",260,195)
	y += 40
	_note("The more specific rule wins. Higher priority breaks ties. Use Manual on an effect to choose explicitly.")


func _selection(slow: bool) -> void:
	if data.method in M.SINGLE:
		_note("Only one " + ("slow" if slow else "value") + " counts. " + data.method + ".",MINT,31)
		return
	var noun := "slow statuses" if slow else "effects"
	_label("How many different " + noun + " in this group can count at once?").tooltip_text = (
		"Each distinct effect counts once, even with multiple stacks. Others stay active and can count later.")
	y += 34
	_number("max_count",18,132)
	_label("0 means all. Stacks of one status count once." if slow else "0 means all. Stacks of one effect count once.",164,350,DIM)
	y += 40
	_choice_priority()


func _choice_priority() -> void:
	_label("Which count first?",18,240)
	var orders := ["Automatic · Strongest"] + M.RANKS
	options(body,Rect2(260,y,254,33),orders,0 if not data.rank_by else orders.find(data.rank_by.front()),func(i):
		data.rank_by = [orders[i]] if i else []
		draw())
	_reset("rank_by")
	y += 38


func _formula() -> void:
	if data.method != "Custom":
		_btn(18,275,"Edit as a custom formula",func():
			data.expression = M.EXPRESSIONS[M.METHODS.find(data.method)]
			data.method = "Custom"
			data.formula = ""
			draw())
		y += 40
		return
	_link("formula","Formula",work.ids("Formulas"),"Local expression")
	if data.formula:
		_note(work.values(data.formula).expression,MINT)
	else:
		var expr := LineEdit.new()
		expr.max_length = 240
		expr.text = data.expression
		expr.text_changed.connect(func(v):
			data.expression = v
			preview.calculate()
			_update())
		put(body,expr,Rect2(18,y,496,34))
		_reset("expression")
		y += 38
	_note("x is the selected total. Use " + ", ".join(M.INPUTS) + ". Linked formula parameters with these names receive the same inputs.",DIM,61)


func _advanced() -> void:
	if not _fold("advanced","Advanced settings" + ("   ·   Modified" if changed_settings() else "")): return
	if data.method not in M.SINGLE:
		var keys: Array = M.order_for(data)
		var extra := M.RANKS.filter(func(k): return not M.order_issue(keys + [k]))
		_note("Break ties in order   ·   " + " → ".join(keys) + " → Stable ID")
		options(body,Rect2(18,y,294,34),["+ Add priority"] + extra,0,func(i):
			if i:
				data.rank_by = keys + [extra[i-1]]
				draw())
		_btn(323,267,"Reset to automatic order",func():
			data.rank_by = []
			draw())
		y += 42
	_note("Can modifiers change these settings? Automatic allows changes. Locked ignores them. Limits always apply.",MINT)
	for key in M.SETTINGS:
		if G.blocked(data.merged({key+"_access":"Allowed"},true),key): continue
		_choice(key+"_access",LABELS[key],M.ACCESS)
		for suffix in ["_min","_max"]:
			_label("Safety " + ("minimum" if suffix == "_min" else "maximum"),44,205,DIM)
			_number(key+suffix,260,197)
			y += 38


func draw() -> void:
	_sync()
	d.empty(body)
	resets.clear()
	y = 14
	var slow := G.is_slow(data)
	var edit := LineEdit.new()
	edit.max_length = 55
	edit.text = caption
	edit.text_changed.connect(func(v):
		caption = v
		_update())
	_label("Name",18,90)
	put(body,edit,Rect2(108,y,483,34))
	y += 44
	if inherited:
		_btn(18,569,"Restore all from " + work.title(work.rows[id].parent),func():
			data = inherited.duplicate(true)
			draw())
		y += 39
	_match_rules()
	_presets()
	_selection(slow)
	if data.method == "Reduced additional values":
		_label("The strongest " + ("slow" if slow else "value") + " applies at full strength.",18,560,MINT)
		y += 33
		_label("Each additional " + ("slow" if slow else "value") + " applies at",18,251)
		_number("secondary_rate",263,105,"%")
		_label("of its normal strength.",375,206)
		y += 40
	elif data.method == "Custom":
		_label("Formula parameter · rate",18,240)
		_number("secondary_rate",263,105,"%")
		y += 40
	var limit := CheckBox.new()
	limit.text = "Limit the combined " + ("slow" if slow else "strength")
	limit.button_pressed = data.capped
	limit.toggled.connect(func(v):
		data.capped = v
		draw())
	put(body,limit,Rect2(14,y,465,34))
	_reset("capped")
	y += 38
	if data.capped:
		_label("The total cannot exceed",18,244)
		_number("strength_cap",263,175,G.unit(work,data))
		y += 39
	_formula()
	_advanced()
	if _fold("members","Affected effects   ·   " + str(members.size())):
		_note("Check which effects share these rules. An effect can use only one group. Resolve ties before publishing.")
		for entry in members: _note(work.title(entry.id) + "   ·   " + entry.reason,GOLD if entry.conflict else DIM)
		if not members: _note("No matching effects in the draft yet.")
	body.custom_minimum_size = Vector2(598,y+12)
	preview.draw()
	_update()
