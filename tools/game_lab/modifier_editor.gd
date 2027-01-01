extends "res://tools/game_lab/selection_controls.gd"
## The weapon card and the full-width owner editor share one form and one
## transaction. Scratch bindings and nested edits are discarded on Cancel.
const Names := preload("res://tools/game_lab/modifier_names.gd")
const Rules := preload("res://game_data/modifier_rules.gd")
const Calc := Book.S.Calc
const VALUE_NAMES := preload("res://tools/game_lab/editor_layout.gd").VALUE_NAMES
const OPS := ["Add","Subtract","Percent","Percent","Multiply","Set base","Override","Minimum","Maximum"]
var grant := {}
var mod := {}
var actor := ""
var custom_title := ""
var title_input: LineEdit
var pending_selections := {}
var baseline: Book
var destination: Book
var inline_ui
var panel: Panel
var exit_card: Callable
var choosing := false
const Picker := preload("res://tools/game_lab/modifier_picker.gd")
var picker := Picker.new()
var filters_button: Button
var search: LineEdit
var options_list := []
var picking_kind := ""
var value_kind := "Fixed"
var details: Label
var amount_input: SpinBox
var comparison := {}
var apply_button: Button
var current_key := ""
var amount_hint: Label
var suggestions: Control
var sign_index := 0
var actions_y := 0
var decreasing := false
var sample_values := {}
var last_input := ""


func _init() -> void:
	for_modifier = true


func start(desk, use := {}) -> void:
	d = desk
	move_to_front()
	_open(d.book,d.selected,use)
	heading.text = work.title(host_id)+"    /    Local modifier"
	apply_button = get_node("ApplyModifier")
	apply_button.text = "Confirm"
	scroll.scroll_vertical = 0
	show()
	draw()


func embed(ui, owner: String, use: Dictionary, box: Panel, key: String, finished: Callable) -> void:
	inline_ui = ui
	d = ui
	panel = box
	exit_card = finished
	current_key = key
	_open(ui.work,owner,use)
	body.reparent(panel,false)
	body.position = Vector2.ZERO
	summary.reparent(panel,false)
	summary.size = Vector2(557,48)
	summary.add_theme_font_size_override("font_size",13)
	apply_button = button(panel,Rect2(433,0,139,34),"Confirm",commit)
	ui.fields["confirm_"+key] = apply_button
	ui.fields["cancel_"+key] = button(panel,Rect2(305,0,118,34),"Cancel",close)
	ui.fields.modifier_form = self
	draw()


func _open(book: Book, owner: String, use: Dictionary) -> void:
	host_id = owner
	destination = book
	baseline = Book.new(false)
	baseline.install(book.snapshot())
	work = Book.new(false)
	work.install(book.snapshot())
	var kind: String = work.rows[owner].kind
	weapon = owner if kind in ["Weapons","Weapon types"] else ""
	grant = use
	selected = []
	folded = {}
	tag_list = []
	restored_mode = {}
	inherited = {}
	pending_selections = {}
	sample_values = {}
	last_input = ""
	decreasing = false
	picker = Picker.new()
	sign_index = 0
	mod = {}
	custom_title = ""
	if grant:
		mod = work.values(grant.id).duplicate(true)
		custom_title = work.record(grant.id).title
	else:
		var props := work.properties("Modifiers")
		for field in props: mod[field] = props[field].default_value
		mod.numeric_only = true
		mod.amount = 0.0
		mod.stat = ""
	var target: String = T.TYPES.get(kind,kind)
	if target not in T.KINDS: target = "Characters"
	cfg = mod.targeting
	if not cfg:
		cfg = T.rule("Characters" if grant and mod.recipient=="Wielder" else target)
		mod.targeting = cfg
	value_kind = "Formula" if mod.formula else ("Scaled" if mod.scale_stat else ("Range" if mod.ranged else "Fixed"))
	if mod.input_mode: value_kind = mod.input_mode
	choosing = grant.is_empty()
	picking_kind = cfg.kind
	if choosing: options_list = Rules.choices(work,owner,picking_kind)


func close() -> void:
	if inline_ui:
		exit_card.call()
		return
	baseline = null
	destination = null
	super.close()


func _write(book: Book) -> void:
	var bindings := [mod.stat,mod.scale_stat,mod.formula,mod.selection]
	for key in cfg.get("parked",{}): bindings.append(T.name_for(work,cfg.parked[key].stat))
	for id in bindings:
		if id.begins_with("@") and work.record(id):
			book.rows[host_id].get_or_add("local_entries",{})[id] = work.record(id).duplicate(true)
		elif not book.rows.has(id) and work.rows.has(id):
			book.rows[id] = work.rows[id].duplicate(true)
	var data := mod.duplicate(true)
	data.input_mode = value_kind
	var caption := custom_title.strip_edges()
	if grant:
		var record := book.record(grant.id)
		record.fields = data
		record.title = caption
	else: Book.Local.add(book,host_id,"modifiers",data,caption)
	Book.Local.prune(book,book.rows[host_id])
	Book.Work.reconcile(book,host_id)


func commit() -> void:
	get_viewport().gui_release_focus()
	if choosing or not mod.stat: return
	if grant and not editable(destination,host_id,grant): return
	mod.input_mode = value_kind
	if not inline_ui: destination.checkpoint()
	_write(destination)
	close()
	if not inline_ui: d.redraw_all()


static func editable(book, owner: String, use: Dictionary) -> bool:
	return use.source==owner and use.id.begins_with("@") and book.Local.owner_of(book,use.id)==owner and not book.record(use.id).shared


func _pick_kind(kind: String) -> void:
	picking_kind = kind
	choosing = true
	options_list = Rules.choices(work,host_id,kind)
	draw()


func _change_kind(kind: String) -> void:
	var parked: Dictionary = cfg.get("parked",{}).duplicate(true)
	if mod.stat and cfg.kind!=kind:
		var prior := cfg.duplicate(true)
		prior.erase("parked")
		parked[cfg.kind] = {"stat":work.rows[mod.stat].uuid,"rule":prior}
		pending_selections[cfg.kind] = mod.selection
	if cfg.kind!=kind or not mod.stat:
		cfg = T.rule(kind)
		mod.selection = pending_selections.get(kind,"")
		if parked.has(kind):
			mod.stat = T.name_for(work,parked[kind].stat)
			cfg = parked[kind].rule
			parked.erase(kind)
		else:
			var field: String = {"Weapons":"base_damage","Skills":"damage_scale","Effects":"duration","Armour":"base_protection","Stacking groups":"strength_cap"}.get(kind,"")
			mod.stat = Book.Owners.register_field(work,kind,field) if field else "strength"
		if parked: cfg.parked = parked
		mod.targeting = cfg
		mod.damage_mode = "None"
	picking_kind = kind
	choosing = false
	draw()


func choose(item: Dictionary) -> void:
	if cfg.kind!=picking_kind:
		cfg = T.rule(picking_kind)
		mod.selection = ""
	mod.targeting = cfg
	var first_property: bool = not mod.stat
	mod.stat = item.id if item.id else Book.Owners.register_field(work,cfg.kind,item.field)
	var typed: bool = not item.damage.is_empty()
	var was_typed: bool = mod.damage_mode!="None"
	mod.damage_mode = "Adjust" if typed else "None"
	if typed:
		mod.damage_source = item.damage
		if item.damage==mod.damage_type: mod.damage_type = "Fire" if item.damage=="Frost" else "Frost"
	var requested := picker.operation()
	var index := sign_index
	if requested in Picker.TRANSFERS:
		index = 4+Picker.TRANSFERS.keys().find(requested)
	elif requested:
		index = 3 if picker.filter.filters.Operation=="Decrease by percentage" else OPS.find(requested)
	elif first_property:
		index = 2 if typed and item.damage not in Rules.Gear.DAMAGE else 0
	elif typed!=was_typed and index>=4:
		index = 0
	_set_operation(index,typed)
	choosing = false
	draw()


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _picker() -> void:
	picker.index(work,picking_kind,options_list)
	_label("Applies to")
	var names := T.KINDS.duplicate()
	if weapon: names[names.find("Weapons")] = "This weapon type" if work.rows[weapon].kind=="Weapon types" else "This weapon"
	names[names.find("Characters")] = "Wielder" if weapon else "Characters"
	_choice(163,270 if inline_ui else 381,names,T.KINDS.find(picking_kind),func(i): _pick_kind(T.KINDS[i]))
	y += 42
	search = LineEdit.new()
	search.name = "PropertySearch"
	search.placeholder_text = "Find a property or damage type…"
	search.text = picker.filter.query
	search.clear_button_enabled = true
	put(body,search,Rect2(18,y,395,36))
	filters_button = _button(420,126,"+ Filters",func():
		picker.expanded = not picker.expanded
		picker.render(self))
	search.text_changed.connect(func(words):
		picker.filter.query = words
		picker.show_inactive = not words.strip_edges().is_empty() or picker.filter.filters.get("Availability","")==Picker.INACTIVE
		picker.render(self))
	search.grab_focus()
	search.caret_column = search.text.length()
	y += 44
	suggestions = Control.new()
	put(body,suggestions,Rect2(0,y,562,1))
	picker.render(self)


func _layout(height: int) -> void:
	body.custom_minimum_size = Vector2(562,height)
	apply_button.disabled = choosing
	if not inline_ui: return
	var target_height := height+12
	var difference: int = target_height-int(panel.size.y)
	for control in inline_ui.body.get_children():
		if control!=panel and control.position.y>panel.position.y: control.position.y += difference
	inline_ui.body.custom_minimum_size.y += difference
	panel.size.y = target_height
	var top := height if choosing else actions_y
	if choosing:
		apply_button.hide()
		summary.hide()
		inline_ui.fields["cancel_"+current_key].position = Vector2(448,9)
		return
	apply_button.show()
	inline_ui.fields["cancel_"+current_key].position.x = 305
	summary.show()
	summary.position = Vector2(16,top)
	apply_button.position.y = top+49
	inline_ui.fields["cancel_"+current_key].position.y = top+49


func _spin(field: String, x: int, width: int, suffix: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = 0 if sign_index<4 and not mod.formula and not mod.scale_stat and (mod[field]>=0 or sign_index==3) else -10000
	spin.max_value = 10000
	spin.step = 0.000001
	spin.custom_arrow_step = 1
	spin.value = -mod[field] if sign_index==3 else mod[field]
	spin.suffix = suffix
	spin.value_changed.connect(func(n):
		mod[field] = -n if sign_index==3 else n
		_preview())
	put(body,spin,Rect2(x,y,width,34))
	return spin


func _set_operation(i: int, typed: bool) -> void:
	if typed:
		mod.damage_mode = Picker.TRANSFERS.keys()[i-4] if i>=4 else "Adjust"
	decreasing = i==3
	mod.operation = "Percent" if typed and i>=4 else OPS[i]
	if typed or mod.operation not in ["Add","Subtract"]: mod.stage = "Automatic"
	if mod.operation!="Set base":
		mod.force_base = false
		mod.polarity = "Automatic"
	if (i==3)!=(sign_index==3):
		var lower: float = mod.amount
		mod.amount = -mod.amount_max if mod.ranged else -lower
		if mod.ranged: mod.amount_max = -lower


func _operation() -> void:
	var unit: String = work.values(mod.stat).get("unit","")
	var names := Picker.BASIC.keys()
	if unit=="%":
		names[0] = "Increase by percentage points"
		names[1] = "Decrease by percentage points"
	var typed: bool = mod.damage_mode!="None"
	sign_index = 3 if mod.operation=="Percent" and (mod.amount<0 or (mod.amount==0 and decreasing)) else OPS.find(mod.operation)
	if typed:
		if mod.damage_mode!="Adjust": sign_index = 4 if mod.damage_mode=="Convert damage" else 5
		names.append_array(Picker.TRANSFERS.keys())
	elif sign_index>=4 or folded.get("operations",false):
		names.append_array(["Multiply","Set base · bonuses still apply","Set fixed value","Set minimum","Set maximum"])
	else: names.append("More operations…")
	_label("Change")
	_choice(163,381,names,sign_index,func(i):
		if names[i]=="More operations…":
			folded.operations = true
			draw()
			return
		_set_operation(i,typed)
		if picker.filter.filters.has("Operation"):
			picker.filter.filters.Operation = (Picker.BASIC.keys()+(Picker.TRANSFERS.keys() if typed else Picker.ADVANCED.keys()))[i]
		draw())
	y += 39
	if typed and sign_index>=4:
		_label("New type")
		var types: Array = Rules.Gear.DAMAGE.filter(func(t): return t!=mod.damage_source)
		_choice(163,381,types,types.find(mod.damage_type),func(i):
			mod.damage_type = types[i]
			draw())
		y += 39
	var kinds := ["Fixed","Range","Scaled","Formula"]
	_label("Value")
	_choice(163,381,["Fixed amount","Minimum to maximum","Scale from a stat","Use a formula"],kinds.find(value_kind),func(i):
		value_kind = kinds[i]
		mod.ranged = value_kind=="Range"
		if mod.ranged: mod.amount_max = mod.amount
		if value_kind!="Formula":
			mod.formula = ""
			mod.arguments = ""
		if value_kind not in ["Scaled","Formula"]: mod.scale_stat = ""
		draw())
	y += 39
	if not (mod.formula and mod.scale_stat):
		_label("Min  /  Max" if mod.ranged else ("Input" if mod.formula else ("Factor" if value_kind=="Scaled" else "Amount")))
		var suffix := Names.unit(work,mod)
		amount_input = _spin("amount_max" if mod.ranged and sign_index==3 else "amount",163,181 if mod.ranged else 381,suffix)
		if mod.ranged: _spin("amount" if sign_index==3 else "amount_max",360,184,suffix)
		if inline_ui: inline_ui.fields["amount_"+current_key] = amount_input
		y += 40
	var guide := ["20 + 5 = 25","20 − 5 = 15","20 increased by 10% gives 22.","20 reduced by 10% gives 18.",
		"20 × 1.5 = 30.","Start at 20. A 10% bonus still gives 22.","Use 20 instead of the calculated amount.","Raise values below 20 to 20.","Reduce values above 20 to 20."]
	if typed:
		if mod.damage_source in Rules.Gear.DAMAGE: guide[0] = "Add 4–10 "+mod.damage_source.to_lower()+" damage even if the weapon has none."
		guide[4] = "Move 25% of 80 points. Keep 60 and move 20 to the new type."
		guide[5] = "Keep all 80 points. Gain another 20 at 25%."
	elif unit=="%":
		guide[0] = "20% plus 5 percentage points gives 25%."
		guide[1] = "20% minus 5 percentage points gives 15%."
		guide[2] = "20% increased by 10% gives 22%."
		guide[3] = "20% reduced by 10% gives 18%."
	_label("Example   ·   "+guide[sign_index],DIM,18,540)
	y += 36


func draw() -> void:
	if last_input!=mod.scale_stat:
		if last_input: sample_values.clear()
		last_input = mod.scale_stat
	_clear(body)
	_clear(preview)
	_clear(results)
	y = 8
	if choosing:
		_picker()
		return
	_label("Property")
	var target: String = "Wielder" if cfg.kind=="Characters" and weapon else cfg.kind
	_button(163,381,target+"   /   "+Names.property(work,mod)+"   ›",_pick_kind.bind(cfg.kind))
	y += 40
	_operation()
	if value_kind in ["Scaled","Formula"]:
		_scaling()
		if value_kind=="Formula": _formulas()
	_label("Name")
	title_input = LineEdit.new()
	title_input.max_length = 55
	title_input.text = custom_title
	title_input.clear_button_enabled = true
	title_input.tooltip_text = "Clear the name to follow the suggestion. The amount is shown separately."
	title_input.text_changed.connect(func(value): custom_title = value)
	put(body,title_input,Rect2(163,y,381,34))
	y += 42
	if inline_ui:
		details = label(body,Rect2(18,y,535,40),"",14,MINT)
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		y += 40
		actions_y = y
		y += 92
	else:
		details = label(preview,Rect2(18,12,535,134),"",16,MINT)
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var applies: String = work.title(mod.selection) if mod.selection else cfg.mode
	if cfg.mode=="All" and not mod.selection and weapon and cfg.kind=="Weapons": applies = "This weapon"
	if _fold("targets","Targets   ·   "+applies):
		_membership()
		_selection()
		var matches := []
		for id in work.ids(cfg.kind):
			if T.selected(work,mod,id).state=="Applied": matches.append(work.title(id))
		if _fold("matches","Matching definitions   ·   "+str(matches.size())):
			for title in matches:
				_label(title,INK,18,530)
				y += 34
		_setting("reach","Source",T.REACH)
		if cfg.reach in ["Sources","Source tags"]: _list("sources","Source")
		if cfg.kind=="Effects": _setting("direction","Direction",T.DIRECTIONS)
	if _fold("calculation","Advanced   ·   "+Calc.stage(mod)):
		_advanced()
	if _fold("explain","Calculation and interactions"):
		amount_hint = label(body,Rect2(18,y,535,105),"",14,DIM)
		amount_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		y += 110
	else: amount_hint = null
	_layout(y+3)
	_preview()


func _advanced() -> void:
	if mod.damage_mode=="None":
		if mod.operation in ["Add","Subtract"]: _calculation_option("stage","Apply during",Calc.STAGES)
		if mod.operation=="Set base":
			_calculation_option("polarity","Type",Calc.TYPES)
			_button(163,381,"Force within this type   ·   "+("On" if mod.force_base else "Off"),func():
				mod.force_base = not mod.force_base
				draw())
			y += 39
		var groups := work.ids(Book.Groups.KIND).filter(func(k): return Book.Groups.compatible(work.values(k),mod))
		if groups or mod.stack_group:
			if mod.stack_group and mod.stack_group not in groups: groups.append(mod.stack_group)
			_label("Stacking group")
			_choice(163,381,["Automatic","Exclude from groups"]+groups.map(work.title),0 if mod.assignment=="Automatic" else (1 if mod.assignment=="Excluded" else groups.find(mod.stack_group)+2),func(i):
				mod.assignment = "Automatic" if i==0 else ("Excluded" if i==1 else "Manual")
				mod.stack_group = groups[i-2] if i>=2 else ""
				draw())
			y += 39
	if mod.scale_stat and (mod.scale_owner=="Wielder" or cfg.kind=="Characters"):
		var id: String = mod.scale_stat
		_label("Example input")
		if id in sample_values:
			var example := SpinBox.new()
			example.min_value = work.values(id).minimum
			example.max_value = work.values(id).maximum
			example.step = 0.1
			example.value = sample_values[id]
			example.value_changed.connect(func(n):
				sample_values[id] = n
				_preview())
			put(body,example,Rect2(163,y,196,33))
			_button(368,176,"Clear example",func():
				sample_values.clear()
				draw())
		else:
			_button(163,381,"Try a temporary "+work.title(id)+" value",func():
				sample_values[id] = work.values(id).base
				draw())
		y += 39
	_label("Timing   ·   Automatic. The action or effect decides when to read the value.",DIM,18,540)
	y += 36


func _scaling() -> void:
	_calculation_option("scale_owner","Whose stat?",Calc.SOURCES)
	var kind: String = {"Same owner":cfg.kind,"Wielder":"Characters","Weapon":"Weapons"}[mod.scale_owner]
	var ids := [""]+work.stat_ids().filter(func(k): return Book.Owners.mode(work,k,kind)!="Incompatible")
	if mod.scale_stat and mod.scale_stat not in ids: ids.append(mod.scale_stat)
	_label("Read stat")
	_choice(163,381,ids.map(func(k): return work.title(k) if k else ("Fixed input" if value_kind=="Formula" else "Choose a stat")),ids.find(mod.scale_stat),func(i):
		mod.scale_stat = ids[i]
		sample_values.clear()
		draw())
	y += 39
	if mod.scale_stat:
		_calculation_option("read_value","Which value?",Calc.READS)
		_label("Base skips bonuses. Persistent ignores temporary effects. Current includes both.",DIM,18,540)
		y += 36

func _calculation_option(key: String, caption: String, options_list: Array) -> void:
	_label(caption)
	var labels := options_list
	if key == "read_value":
		labels = options_list.map(func(value): return VALUE_NAMES.get(value,value))
	var choice := _choice(163, 381, labels, options_list.find(mod[key]), func(i):
		mod[key] = options_list[i]
		draw())
	if key == "read_value": choice.name = "StatValueChoice"
	_restore(key, mod, inherited)
	y += 39


func _formulas() -> void:
	var ids := [""] + work.ids("Formulas")
	if mod.formula not in ids: ids.append(mod.formula)
	_label("Formula")
	_choice(163,381,ids.map(func(k): return work.title(k) + ("   ·   Local" if k.begins_with("@") else "   ·   Shared") if k else "Standard calculation"),ids.find(mod.formula),func(i):
		if mod.formula != ids[i]: mod.arguments = ""
		mod.formula = ids[i]
		draw())
	_restore("formula",mod,inherited)
	y += 39
	var preset := 0
	var stat := work.title(mod.stat).to_lower()
	if stat.contains("cooldown") and mod.operation == "Percent": preset = 3
	elif stat.contains("resistance") or stat.contains("reduction"): preset = 7
	if not inline_ui: _button(163,183,"Choose template…",d.formulas.start.bind(d,"",preset,self))
	var valid: bool = work.record(mod.formula).get("kind") == "Formulas" if mod.formula else false
	if valid and not inline_ui: _button(356,188,"Customize copy",d.formulas.start.bind(d,mod.formula,-1,self))
	y += 39
	if not valid: return
	var defaults := Book.Formulas.Math.parameters(work.values(mod.formula).parameters)
	var args := Book.Formulas.Math.parameters(mod.arguments)
	if mod.arguments:
		_button(163,381,"Reset local values   ·   " + mod.arguments,func():
			mod.arguments = ""
			draw())
		_restore("arguments",mod,inherited)
		y += 39
	if defaults.error or args.error: return
	for key in defaults.values:
		_label(key.capitalize(),GOLD if key in args.values else DIM)
		var field := SpinBox.new()
		field.min_value = -1e12
		field.max_value = 1e12
		field.step = 0.000001
		field.custom_arrow_step = 1
		field.value = args.values.get(key,defaults.values[key])
		field.value_changed.connect(func(n):
			if n == defaults.values[key]: args.values.erase(key)
			else: args.values[key] = n
			mod.arguments = Book.Formulas.Math.settings(args.values)
			draw())
		put(body,field,Rect2(163,y,226,33))
		_button(400,144,"Reset   " + str(defaults.values[key]),func():
			args.values.erase(key)
			mod.arguments = Book.Formulas.Math.settings(args.values)
			draw())
		y += 39



func _preview() -> void:
	title_input.placeholder_text = Names.suggest(work,mod).left(55)
	mod.input_mode = value_kind
	var problem := T.issue(work,mod)
	if value_kind=="Formula" and not mod.formula: problem = "Choose a formula."
	if value_kind=="Scaled" and not mod.scale_stat: problem = "Choose a source stat."
	var draft := Book.new(false)
	draft.install(baseline.snapshot())
	_write(draft)
	if not problem: problem = Book.Graph.validate(draft)
	comparison = {}
	var hint := "Confirm keeps this change in the draft. Save the owner to keep it."
	if mod.stage=="Final": hint = "Final adds points after multipliers."
	if problem:
		summary.text = "Error   ·   "+problem
		details.text = "You can keep this draft. Resolve the error before publishing."
		return
	var before := Book.new(false)
	before.install(baseline.snapshot())
	if not before.rows.has(mod.stat): before.rows[mod.stat] = work.rows[mod.stat].duplicate(true)
	var left := _read(before)
	var right := _read(draft)
	var note: String = right.get("note","")
	if sample_values: hint = "Temporary example. The example input won’t be saved."
	if note: hint = note
	if mod.stage=="Final" and note: hint += " Final adds points after multipliers."
	summary.text = hint
	if right.has("low"):
		var unit: String = work.values(mod.stat).unit
		var change: float = right.low - left.low
		var delta: float = right.high - left.high
		var difference := _range(change,delta,true)
		var heading_text: String = right.get("title",Names.property(work,mod))
		details.text = heading_text+"    "+_range(left.low,left.high)+" → "+_range(right.low,right.high)+" "+unit+"    ("+difference+")"
		var helps: bool = work.Owners.policy(work,mod.stat).higher
		var tone := DIM if is_zero_approx(change) and is_zero_approx(delta) else (MINT if (change+delta>0)==helps else RED)
		details.add_theme_color_override("font_color",tone)
		comparison = {"before":left,"after":right}
	else: details.text = "No matching value on this owner. Check the target and required properties."
	var explanation: String = right.get("trace","")
	for id in right.get("related",{}):
		if not left.get("related",{}).has(id): continue
		var previous: Dictionary = left.related[id]
		var current: Dictionary = right.related[id]
		if previous.effective==current.effective and previous.maximum==current.maximum: continue
		explanation += "\n"+work.title(id)+"   "+_range(previous.effective,previous.maximum)+" → "+_range(current.effective,current.maximum)+" "+work.values(id).unit
	if right.get("note","").begins_with("Inactive"): details.add_theme_color_override("font_color",GOLD)
	if not explanation: explanation = "This entry changes an existing value. A trait can add the missing property."
	if amount_hint:
		amount_hint.clip_text = true
		amount_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		amount_hint.text = explanation
		amount_hint.tooltip_text = explanation
	if not inline_ui:
		_clear(results)
		var guide := label(results,Rect2(18,8,521,255),explanation,15,DIM)
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		results.custom_minimum_size = Vector2(539,270)


func _range(a: float,b: float,signed := false) -> String:
	var low := ("+" if signed and a>0 else "")+String.num(a,2)
	var high := ("+" if signed and b>0 else "")+String.num(b,2)
	return low if is_equal_approx(a,b) else low+"–"+high


func _read(book: Book) -> Dictionary:
	var stat: String = mod.stat
	var settings := Book.Owners.policy(book,stat)
	var here := T.compatible(cfg.kind,book.rows[host_id].kind)
	var result := {}
	var related := {}
	if weapon and cfg.kind=="Weapons":
		var ctx := T.context(book,"",weapon)
		if sample_values:
			ctx.actor = "example"
			ctx.inputs = sample_values
		var request := T.prepare(book,ctx,host_id,"Weapons",book.values(host_id))
		ctx.graph = request.graph
		if settings.field=="base_damage":
			var calc: Dictionary = request.graph.resolve(host_id,stat)
			var base: Dictionary = {"total":calc.get("effective",book.values(weapon).base_damage),"calculation":calc}
			var report := Book.Weapons.damage(book,weapon,base,ctx)
			var note := ""
			for rule in report.rules:
				if not rule.has("modifier") or rule.id not in report.inactive: continue
				if rule.id!=grant.get("id","") and rule.id in baseline.rows[host_id].get("local_entries",{}): continue
				note = "Inactive   ·   "+(rule.reason if rule.reason else _missing(book,rule.data.damage_source))
			if report.conflict: note = "Conversion requests exceed 100%. Each receives a proportional share."
			var rows := PackedStringArray()
			for part in report.portions:
				rows.append("%s → %s   %s   %s" % [part.origin,part.type,_range(part.result.x,part.result.y),", ".join(part.bonuses.map(book.title))])
			for line in calc.get("lines",[]):
				if line.state!="Applied":
					rows.append(line.source+"   ·   "+line.reason)
					if not note: note = "Inactive   ·   "+line.reason
				if line.group: rows.append(line.group+"   ·   "+str(line.requested)+" requested, "+str(line.amount)+" counted")
				if line.dependency: rows.append(book.title(line.dependency.stat)+"   ·   "+str(line.dependency.value))
			return {"title":"Damage","low":report.total,"high":report.maximum,"note":note,
				"trace":calc.get("formula",str(report.base_row.total))+" before type changes\n"+"\n".join(rows)}
		result = request.graph.resolve(host_id,stat)
	elif here and cfg.kind!="Characters":
		var ctx := T.context(book,"","",host_id if cfg.kind=="Skills" else "")
		if not ctx.grants:
			for use in Book.Entries.resolve(book,host_id,"modifiers").active:
				var entry := book.values(use.id)
				if entry.targeting: ctx.grants.append({"id":use.id,"owner":host_id,"mod":entry,"token":use.id})
		var request := T.prepare(book,ctx,host_id,cfg.kind,book.values(host_id))
		result = request.graph.resolve(host_id,stat)
	else:
		var values := {}
		var mods := {}
		for key in book.stat_ids():
			if Book.Owners.mode(book,key,cfg.kind)!="Incompatible":
				values[key] = book.values(key).base
		values.merge(sample_values,true)
		for use in Book.Entries.resolve(book,host_id,"modifiers").active:
			var data := book.values(use.id)
			if data.stat in values and data.targeting.get("kind")==cfg.kind and data.damage_mode=="None":
				mods.get_or_add(data.stat,[]).append([data,book.title(use.id),use.id,use.id])
		var graph := Book.Graph.new(book,"example",weapon)
		graph.bind("example",values,mods)
		result = graph.resolve("example",stat)
		for key in values:
			if book.values(key).derived_from==stat:
				var indirect := graph.resolve("example",key)
				if indirect: related[key] = indirect
	if not result: return {"note":"Inactive   ·   Add "+book.title(stat)+" to the owner to use this modifier."}
	var trace := PackedStringArray([result.formula])
	for line in result.lines:
		if line.group: trace.append(line.group+"   ·   "+str(line.requested)+" requested, "+str(line.amount)+" applied")
		if line.reason: trace.append(line.source+"   ·   "+line.reason)
		if line.dependency: trace.append(book.title(line.dependency.stat)+"   ·   "+str(line.dependency.value))
	if result.excess: trace.append("Limited by "+str(result.excess))
	var out := {"low":result.effective,"high":result.maximum,"trace":"\n".join(trace),"related":related}
	if (not here or cfg.kind=="Characters") and not sample_values: out.note = "Example with default stats. Check actual targets in Playtest."
	return out


func _missing(book: Book, damage: String) -> String:
	var traits := []
	for id in book.ids("Traits"):
		var data := book.values(id)
		if data.damage_rule=="Add damage" and Book.Weapons.matches_damage(damage,data.damage_type): traits.append(book.title(id))
	var suggestion := " or use "+", ".join(traits.slice(0,2)) if traits else ""
	return "No "+damage.to_lower().trim_suffix(" damage")+" damage. Add matching damage points"+suggestion+"."


func _enable(desk, use: Dictionary, enabled: bool) -> void:
	desk.book.checkpoint()
	if use.source == desk.selected:
		var ids: Array = desk.book.values(desk.selected).modifiers.duplicate()
		ids.erase(use.id)
		desk.book.edit_field(desk.selected, "modifiers", ids)
	else: Book.Entries.enable(desk.book, desk.selected, "modifiers", use.source, use.id, enabled)
	desk.redraw_all()



func listing(desk) -> void:
	var book: Book = desk.book
	var id: String = desk.selected
	if desk.category=="Modifiers":
		desk.info("Previous shared definition. Create new modifiers directly on an owner.",desk.GOLD)
		return
	var current := Book.Entries.resolve(book,id,"modifiers")
	desk.btn(18,200,"+ Add modifier",start.bind(desk))
	desk.y += 44
	for use in current.active:
		var data := T.merge(book.values(use.id),use.params)
		var origin := book.title(use.source)
		desk.info(Names.title(book,use.id)+"   ·   "+Names.value(book,data,data.amount)+"   /   "+origin,desk.MINT)
		if editable(book,id,use):
			desk.btn(18,130,"Edit",start.bind(desk,use))
			desk.btn(160,150,"Duplicate",func():
				book.checkpoint()
				Book.Local.duplicate_entry(book,id,"modifiers",use.id)
				desk.redraw_all())
		desk.btn(612,152,"Remove" if use.source==id else "Disable",_enable.bind(desk,use,false))
		desk.y += 41
		var issue := T.issue(book,data)
		if issue: desk.info(issue,desk.GOLD)
	if not current.disabled: return
	desk.btn(18,326,"Disabled modifiers   ·   "+str(current.disabled.size()),func():
		folded.disabled = not folded.get("disabled",false)
		desk.details())
	desk.y += 41
	if folded.get("disabled",false):
		for use in current.disabled:
			desk.btn(18,500,"Re-enable   ·   "+book.title(use.id),_enable.bind(desk,use,true))
			desk.y += 39


func _selection() -> void:
	var ids := [""]
	for id in work.ids("Selections"):
		if work.values(id).targeting.kind == cfg.kind and not work.values(id).condition: ids.append(id)
	if mod.selection not in ids: ids.append(mod.selection)
	_label("Selection")
	_choice(163, 381, ids.map(func(k): return work.title(k) if k else "No additional filter"), ids.find(mod.selection), func(i):
		mod.selection = ids[i]
		draw())
	_restore("selection", mod, inherited)
	y += 39
	if inline_ui: return
	_button(163, 180, "+ Local selection", d.selections.open.bind(d, "", self))
	if mod.selection:
		_button(353, 191, "Inspect / adjust", d.selections.open.bind(d, mod.selection, self))
	y += 39
