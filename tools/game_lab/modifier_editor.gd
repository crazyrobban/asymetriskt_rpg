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
const Inputs := preload("res://tools/game_lab/modifier_inputs.gd")
const Settings := preload("res://tools/game_lab/modifier_settings.gd")
const Audience := preload("res://tools/game_lab/modifier_audience.gd")
var audience := Audience.new()
const Picker := preload("res://tools/game_lab/modifier_picker.gd")
var picker := Picker.new()
var filters_button: Button
var search: LineEdit
var options_list := []
var picking_kind := ""
const Values := preload("res://tools/game_lab/numerical_value_editor.gd")
var numbers: Values
var value_kind := "Fixed"
var details: Label
var value_hint: Label
var amount_input: SpinBox
var comparison := {}
var apply_button: Button
var current_key := ""
var explanation_y := 0
var reading: Book
var inspector := preload("res://tools/game_lab/modifier_inspection.gd").new()
const Report := preload("res://game_data/modifier_report.gd")
var suggestions: Control
var sign_index := 0
var actions_y := 0
var decreasing := false
var sample_session := preload("res://tools/game_lab/temporary_examples.gd").new()
var sample_values: Dictionary = sample_session.values
var legacy_target := false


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
	sample_session.reset()
	var defaults := {}
	for field in Values.FIELDS: defaults[field] = work.properties("Modifiers")[field].default_value
	numbers = Values.new(defaults)
	decreasing = false
	picker = Picker.new()
	audience = Audience.new()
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
	legacy_target = not grant.is_empty() and cfg.is_empty()
	if not cfg:
		cfg = T.rule("Characters" if grant and mod.recipient=="Wielder" else target)
		mod.targeting = cfg
	value_kind = "Formula" if mod.formula else ("Scaled" if mod.scale_stat or mod.count_condition else ("Range" if mod.ranged else "Fixed"))
	if mod.input_mode: value_kind = mod.input_mode
	choosing = grant.is_empty()
	picking_kind = cfg.kind
	if choosing: options_list = Rules.choices(work,owner,picking_kind)


func close() -> void:
	inspector.close()
	reading = null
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
		if legacy_target:
			# Preserve the legacy recipient, activation and the original sparse fields.
			for key in ["amount","amount_max"]:
				if mod[key]!=baseline.values(grant.id)[key]: record.fields[key] = mod[key]
		else:
			record.fields = data
		record.title = caption
	else: Book.Local.add(book,host_id,"modifiers",data,caption)
	Book.Local.prune(book,book.rows[host_id])
	Book.Work.reconcile(book,host_id)


func commit() -> void:
	get_viewport().gui_release_focus()
	if choosing or not mod.stat or (mod.ranged and mod.amount_max < mod.amount): return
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
	audience = Audience.new()
	choosing = false
	draw()


func choose(item: Dictionary) -> void:
	var prior := mod.duplicate()
	var prior_audience = audience
	if cfg.kind!=picking_kind:
		if mod.stat and (cfg!=T.rule(cfg.kind) or mod.selection) and not folded.get("new_target",false):
			_ask("Change the target?","The previous filters, exclusions and scope will be cleared. Cancel to keep them.",func():
				folded.new_target = true
				choose(item))
			return
		folded.erase("new_target")
		audience = Audience.new()
		cfg = Audience.fresh(work.rows[host_id].kind,picking_kind)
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
	if typed and prior.damage_mode in Picker.TRANSFERS and not requested and item.damage in Rules.Gear.DAMAGE:
		mod.damage_type = item.damage
		mod.damage_source = prior.damage_source if prior.damage_source!=item.damage else Rules.Gear.DAMAGE.filter(func(t): return t!=item.damage)[0]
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
	var incompatible := Settings.incompatible(work,mod)
	if incompatible:
		var proposal := mod.duplicate()
		var next_audience = audience
		audience = prior_audience
		mod = prior
		cfg = mod.targeting
		decreasing = sign_index==3
		_ask("Reset incompatible settings?","This property needs different settings. Reset "+", ".join(incompatible)+"?",func():
			audience = next_audience
			mod = proposal
			cfg = mod.targeting
			decreasing = index==3
			for key in incompatible: Settings.reset(mod,key)
			choosing = false
			draw())
		return
	choosing = false
	draw()


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _picker() -> void:
	picker.index(work,picking_kind,options_list)
	picker.describe(work,host_id,picking_kind)
	_label("Applies to")
	var owner: String = work.rows[host_id].kind
	var kinds := Audience.targets(owner)
	if picking_kind not in kinds: kinds.append(picking_kind)
	var names := kinds.map(func(k): return Audience.caption(owner,k))
	_choice(163,270 if inline_ui else 381,names,kinds.find(picking_kind),func(i): _pick_kind(kinds[i])).name = "AppliesTo"
	y += 38
	help_line(Audience.describe(owner,picking_kind,work.title(host_id)))
	y += 4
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
	apply_button.disabled = choosing or (mod.ranged and mod.amount_max < mod.amount)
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
	var negative := sign_index == 3
	var minimum := 0.0 if sign_index < 4 and not mod.formula and not mod.scale_stat and (mod[field] >= 0 or negative) else -10000.0
	var editor := Values.number(body, Rect2(x,y,width,34), -mod[field] if negative else mod[field], suffix, minimum, 10000.0, func(n):
		mod[field] = -n if negative else n
		_preview())
	if value_kind in ["Fixed","Range"] and mod.operation in ["Add","Subtract"] and work.rows.has(mod.stat):
		var policy := Book.Owners.policy(work,mod.stat)
		editor.custom_arrow_step = policy.increment
	return editor


func _change_method(method: String) -> void:
	get_viewport().gui_release_focus()
	numbers.switch(mod, value_kind, method, sign_index == 3)
	value_kind = method
	draw()


func _set_operation(i: int, typed: bool) -> void:
	if typed:
		mod.damage_mode = Picker.TRANSFERS.keys()[i-4] if i>=4 else "Adjust"
	decreasing = i==3
	mod.operation = "Percent" if typed and i>=4 else OPS[i]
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
		var previous := mod.duplicate()
		if typed and i>=4 and sign_index<4 and mod.damage_source in Rules.Gear.DAMAGE:
			# Property-first means "gain this type". Operation-first keeps
			# the chosen source. Both workflows store the same two fields.
			mod.damage_type = mod.damage_source
			var primary: String = work.values(host_id).get("primary_damage","Slashing")
			mod.damage_source = primary if primary!=mod.damage_type else Rules.Gear.DAMAGE.filter(func(t): return t!=mod.damage_type)[0]
		elif typed and i<4 and sign_index>=4:
			mod.damage_source = mod.damage_type
		_set_operation(i,typed)
		var proposal := mod.duplicate()
		mod = previous
		decreasing = sign_index==3
		try_settings(proposal,i)).name = "Operation"
	y += 39
	if typed and sign_index>=4:
		_label("Convert from" if sign_index==4 else "Based on")
		var sources: Array = Rules.Gear.SOURCES.filter(func(t): return t!=mod.damage_type)
		_choice(163,381,sources,sources.find(mod.damage_source),func(i):
			mod.damage_source = sources[i]
			draw()).name = "DamageFrom"
		y += 39
		_label("Convert to" if sign_index==4 else "Gain as")
		var types: Array = Rules.Gear.DAMAGE.filter(func(t): return t!=mod.damage_source)
		_choice(163,381,types,types.find(mod.damage_type),func(i):
			mod.damage_type = types[i]
			draw()).name = "DamageTo"
		y += 39
	_values_help(typed,unit)
	Values.tabs(body, Rect2(18,y,526,34), value_kind, _change_method)
	y += 41
	if not (mod.formula and (mod.scale_stat or mod.count_condition)):
		_label("Min  /  Max" if mod.ranged else ("Input" if mod.formula else ("Factor" if value_kind=="Scaled" else "Amount")))
		var suffix := Names.unit(work,mod)
		amount_input = _spin("amount_max" if mod.ranged and sign_index==3 else "amount",163,181 if mod.ranged else 381,suffix)
		if mod.ranged: _spin("amount" if sign_index==3 else "amount_max",360,184,suffix)
		if inline_ui: inline_ui.fields["amount_"+current_key] = amount_input
		y += 40


func _values_help(typed: bool, unit: String) -> void:
	var guide := ["Add a number of points to the current value.", "Remove points from the current value.",
		"Increase the existing value by a share of itself.", "Reduce the existing value by a share of itself.",
		"Multiply the result by this factor.", "Choose a new starting value. Other bonuses still apply.",
		"Replace the calculated result with a fixed value.", "Set the lowest allowed result.", "Set the highest allowed result."]
	if typed:
		if mod.damage_source in Rules.Gear.DAMAGE:
			guide[0] = "Adds "+mod.damage_source.to_lower()+" damage even if this weapon has none."
		guide[1] = "Only removes damage that the weapon already deals."
		guide[4] = "Moves part of the original damage to another type."
		guide[5] = "Adds damage of another type and keeps the original damage."
	elif unit=="%":
		guide[0] = "Adds percentage points. For example, 20% plus 5 points gives 25%."
		guide[1] = "Removes percentage points. For example, 20% minus 5 points gives 15%."
		guide[2] = "Increases the existing percentage. For example, 20% increased by 10% gives 22%."
		guide[3] = "Reduces the existing percentage. For example, 20% reduced by 10% gives 18%."
	help_line(guide[sign_index])


func _open_formula(id: String, preset: int) -> void:
	if not inline_ui:
		d.formulas.start(d,id,preset,self)
		return
	var editor := preload("res://tools/game_lab/formula_editor.gd").new()
	put(inline_ui.stage,editor,Rect2(0,0,1280,720))
	editor.start(d,id,preset,self)
	editor.promote.hide()
	editor.visibility_changed.connect(func():
		if not editor.visible: editor.queue_free())


func help_line(message: String, color := DIM) -> void:
	var note := label(body,Rect2(18,y,528,24),message,13,color)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.tooltip_text = message
	y += 24 if message.length()<72 else 44


func inspect(id: String, reason := "") -> void:
	inspector.show_entry(self,id,reason)


func draw() -> void:
	inspector.close()
	_clear(body)
	_clear(preview)
	_clear(results)
	y = 8
	if choosing:
		if mod.stat and not legacy_target:
			_button(18,134,"‹ Keep property",func():
				picking_kind = cfg.kind
				choosing = false
				draw())
			y += 39
		_picker()
		return
	if legacy_target:
		help_line("Older modifier. Edit the amount or name here. Its original target stays unchanged.",GOLD)
		_button(18,526,"Review and enable explicit targeting…",func():
			_ask("Use explicit targeting?","The proposed target is "+cfg.kind+". Review the target and calculation, then confirm to update this entry. Cancel leaves it untouched.",func():
				legacy_target = false
				draw()))
		y += 39
	_label("Property")
	var target := Audience.caption(work.rows[host_id].kind,cfg.kind)
	_button(163,381,target+"   /   "+(mod.damage_type+" damage" if mod.damage_mode in Picker.TRANSFERS else Names.property(work,mod))+"   ›",_pick_kind.bind(cfg.kind)).disabled = legacy_target
	y += 40
	if not legacy_target: audience.draw(self)
	_operation()
	if value_kind in ["Scaled","Formula"] and not legacy_target:
		_scaling()
		if value_kind=="Formula": _formulas()
	if legacy_target:
		for control in body.get_children():
			if control is OptionButton: control.disabled = true
			elif control is Button and not control.text.begins_with("Review and enable"): control.disabled = true
	value_hint = null
	if value_kind in ["Range","Scaled"]:
		value_hint = label(body,Rect2(18,y,528,36),"",13,DIM)
		value_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		y += 39
	_label("Name")
	title_input = LineEdit.new()
	title_input.max_length = 55
	title_input.text = custom_title
	title_input.clear_button_enabled = true
	title_input.tooltip_text = "Clear the name to follow the suggestion. The amount is shown separately."
	title_input.text_changed.connect(func(value): custom_title = value)
	put(body,title_input,Rect2(163,y,381,34))
	y += 42
	Inputs.examples(self)
	if inline_ui:
		details = label(body,Rect2(18,y,535,40),"",14,MINT)
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		y += 40
		actions_y = y
		y += 92
	else:
		details = label(preview,Rect2(18,12,535,134),"",16,MINT)
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview()


func try_settings(proposed: Dictionary, index := -1) -> void:
	var incompatible := Settings.incompatible(work,mod.merged(proposed,true))
	var apply := func():
		mod.merge(proposed,true)
		for key in incompatible: Settings.reset(mod,key)
		if index>=0:
			decreasing = index==3
			if picker.filter.filters.has("Operation"):
				picker.filter.filters.Operation = (Picker.BASIC.keys()+(Picker.TRANSFERS.keys() if mod.damage_mode!="None" else Picker.ADVANCED.keys()))[index]
		draw()
	if incompatible:
		draw()
		_ask("Reset incompatible settings?","Changing this option will reset "+", ".join(incompatible)+". Cancel to keep your current choices.",apply)
	else: apply.call()


func stage_result(stage: String) -> Dictionary:
	var draft := Book.new(false)
	draft.install(baseline.snapshot())
	var saved: String = mod.stage
	mod.stage = stage
	_write(draft)
	mod.stage = saved
	return _read(draft)


func _scaling() -> void:
	var counts := [""]
	for id in work.ids("Conditions"):
		if Book.Conditions.counted_rule(work,id).get("subject") == "Actor": counts.append(id)
	if mod.count_condition and mod.count_condition not in counts: counts.append(mod.count_condition)
	if counts.size() > 1:
		_label("Input source")
		_choice(163,381,counts.map(func(id): return "Count · "+work.title(id) if id else "Stat or fixed input"),counts.find(mod.count_condition),func(i):
			mod.count_condition = counts[i]
			if i: mod.scale_stat = ""
			draw()).name = "EquipmentCount"
		y += 39
		if mod.count_condition:
			help_line("Counts matching equipped items once each. Test with a wielder in Characters or Playtest.")
			return
	_calculation_option("scale_owner","Whose stat?",Calc.SOURCES)
	var kind: String = {"Same owner":cfg.kind,"Wielder":"Characters","Weapon":"Weapons"}[mod.scale_owner]
	var ids := [""]+work.stat_ids().filter(func(k): return Book.Owners.mode(work,k,kind)!="Incompatible")
	if mod.scale_stat and mod.scale_stat not in ids: ids.append(mod.scale_stat)
	_label("Read stat")
	_choice(163,381,ids.map(func(k): return work.title(k) if k else ("Fixed input" if value_kind=="Formula" else "Choose a stat")),ids.find(mod.scale_stat),func(i):
		mod.scale_stat = ids[i]
		draw())
	y += 39
	if mod.scale_stat:
		_calculation_option("read_value","Which value?",Calc.READS)
		var meaning := {"Base":"Uses the starting value before bonuses.",
			"Persistent":"Includes permanent bonuses and ignores temporary effects.",
			"Effective":"Includes permanent bonuses and temporary effects."}
		help_line(meaning.get(mod.read_value,""))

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
		if mod.formula==ids[i]: return
		var change := func():
			mod.arguments = ""
			mod.argument_sources = []
			mod.formula = ids[i]
			draw()
		if mod.arguments or mod.argument_sources:
			draw()
			_ask("Switch formulas?","The new formula will use its own parameters. Cancel to keep your current choices.",change)
		else: change.call())
	_restore("formula",mod,inherited)
	y += 39
	var preset := 0
	var stat := work.title(mod.stat).to_lower()
	if stat.contains("cooldown") and mod.operation == "Percent": preset = 3
	elif stat.contains("resistance") or stat.contains("reduction"): preset = 7
	_button(18,172,"Create formula…",_open_formula.bind("",preset)).name = "NewFormula"
	var valid: bool = work.record(mod.formula).get("kind") == "Formulas" if mod.formula else false
	if valid:
		_button(198,166,"Inspect formula",inspect.bind(mod.formula))
		_button(372,172,"Customize copy",_open_formula.bind(mod.formula,-1))
	y += 39
	if not valid: return
	var info: Dictionary = work.values(mod.formula)
	if info.purpose: help_line(info.purpose)
	if info.example and _fold("formula_example","Show an example"): help_line(info.example)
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
		if Inputs.argument(self,key): continue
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
	inspector.close()
	title_input.placeholder_text = Names.suggest(work,mod).left(55)
	mod.input_mode = value_kind
	var problem := T.issue(work,mod)
	if value_kind=="Formula" and not mod.formula: problem = "Choose a formula."
	if value_kind=="Scaled" and not mod.scale_stat and not mod.count_condition: problem = "Choose a source stat."
	var draft := Book.new(false)
	draft.install(baseline.snapshot())
	_write(draft)
	if not problem: problem = Book.Graph.validate(draft)
	comparison = {}
	var hint := "Confirm updates this draft. Save "+work.title(host_id)+" to keep it."
	if mod.stage=="Final": hint = "Add these points after multipliers."
	if problem:
		summary.text = "Error   ·   "+problem
		details.text = "Correct the range before confirming." if mod.ranged and mod.amount_max<mod.amount else "You can keep this draft. Resolve the error before publishing."
		if not inline_ui: _clear(results)
		details.add_theme_color_override("font_color",RED)
		_feedback()
		return
	var before := Book.new(false)
	before.install(baseline.snapshot())
	if not before.rows.has(mod.stat): before.rows[mod.stat] = work.rows[mod.stat].duplicate(true)
	var left := _read(before)
	var right := _read(draft)
	var note: String = right.get("note","")
	if sample_values: hint = "Temporary example. These inputs won’t be saved."
	if note: hint = note
	summary.text = hint
	if not sample_values and cfg.kind=="Characters" and weapon and not mod.scale_stat and not mod.formula:
		hint = "Wielder   ·   "+Names.value(work,mod,mod.amount)+" "+Names.property(work,mod)+". Totals use example stats."
		summary.text = hint
	if right.has("low") and left.has("low"):
		var unit: String = work.values(mod.stat).unit
		var change: float = right.low - left.low
		var delta: float = right.high - left.high
		var difference := _range(change,delta,true)
		if not is_equal_approx(change,delta):
			difference = "min "+_range(change,change,true)+" / max "+_range(delta,delta,true)
		var heading_text: String = right.get("title",Names.property(work,mod))
		if sample_values or cfg.kind=="Characters" or not T.compatible(cfg.kind,work.rows[host_id].kind): heading_text = "Example · "+heading_text
		details.text = heading_text+"    "+_range(left.low,left.high)+" → "+_range(right.low,right.high)+" "+unit+"    ("+difference+")"
		var helps: bool = work.Owners.policy(work,mod.stat).higher
		var tone := DIM if change*delta<0 or (is_zero_approx(change) and is_zero_approx(delta)) else (MINT if (change+delta>0)==helps else RED)
		details.add_theme_color_override("font_color",tone)
		comparison = {"before":left,"after":right}
	else: details.text = "No matching value on this owner. Check the target and required properties."
	reading = draft
	var editing: String = grant.get("id","")
	if not editing: editing = draft.values(host_id).modifiers.back()
	comparison.editing = editing
	comparison.report = Report.compare(draft,left,right,editing)
	for line in right.get("calc",{}).get("lines",[]):
		if line.origin==editing:
			comparison.current = line

	if not comparison.report.notice and right.has("low") and left.has("low") and is_equal_approx(right.low,left.low) and is_equal_approx(right.high,left.high) and not grant:
		if comparison.report.changed_types: hint = "The damage types changed. Total damage stayed the same."
		elif not mod.amount and not mod.ranged and not mod.formula: hint = "Enter an amount to see how this change affects the result."
		elif not note: hint = "No change in this example. Check the calculation and any limits."
		if mod.stage!="Final": summary.text = hint
	if comparison.report.changed_types and comparison.report.changed_types.size()<=2 and not note and not sample_values:
		var changes := PackedStringArray()
		for item in comparison.report.changed_types:
			changes.append(item.type+"   "+item.before+" → "+item.after)
		summary.text = "     ·     ".join(changes)
	if comparison.report.notice:
		summary.text = comparison.report.notice
		details.add_theme_color_override("font_color",GOLD)
	if mod.stage=="Final" and not "after multipliers" in summary.text: summary.text += " Applied after multipliers."
	_feedback()
	var explanation: String = right.get("trace","")
	for id in right.get("related",{}):
		if not left.get("related",{}).has(id): continue
		var previous: Dictionary = left.related[id]
		var current: Dictionary = right.related[id]
		if previous.effective==current.effective and previous.maximum==current.maximum: continue
		explanation += "\n"+work.title(id)+"   "+_range(previous.effective,previous.maximum)+" → "+_range(current.effective,current.maximum)+" "+work.values(id).unit
	if right.get("note","").begins_with("Inactive"): details.add_theme_color_override("font_color",GOLD)
	if not explanation: explanation = "Inspect the matching definitions and check the property requirements."
	if not inline_ui:
		_clear(results)
		var guide := label(results,Rect2(18,8,521,255),explanation,15,DIM)
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		results.custom_minimum_size = Vector2(539,270)


func _feedback() -> void:
	for child in body.get_children():
		if child.has_meta("feedback"):
			body.remove_child(child)
			child.queue_free()
	var start := body.get_child_count()
	var pos := y
	var suffix := Names.unit(work,mod.merged({"scale_stat":""},true))
	if not suffix: suffix = "points"
	var hint := Values.hint(mod,value_kind,suffix,work.title(mod.scale_stat) if mod.scale_stat else "")
	if is_instance_valid(value_hint):
		if mod.count_condition: hint = "Multiply the factor by the number of matching equipped items."
		value_hint.text = hint if hint else "Choose a stat to calculate the amount."
	preload("res://tools/game_lab/modifier_breakdown.gd").draw(self)
	if not legacy_target: Settings.draw(self)
	_layout(y+3)
	y = pos
	for i in range(start,body.get_child_count()): body.get_child(i).set_meta("feedback",true)


func _range(a: float,b: float,signed := false) -> String:
	return Report.amount(a,b,signed)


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
					if not note: note = line.state+"   ·   "+line.reason
				if line.group: rows.append(line.group+"   ·   "+str(line.requested)+" requested, "+str(line.amount)+" counted")
				if line.dependency: rows.append(book.title(line.dependency.stat)+"   ·   "+str(line.dependency.value))
			return {"calc":calc,"damage":report,"title":"Damage","low":report.total,"high":report.maximum,"note":note,
				"trace":calc.get("formula",str(report.base_row.total))+" before type changes\n"+"\n".join(rows)}
		result = request.graph.resolve(host_id,stat)
	elif not here and cfg.kind in ["Skills","Effects"]:
		var id: String = audience.example
		if not id: return {"note":"No matching definition. Review the filters or save for later."}
		var ctx := T.context(book,"",weapon,id if cfg.kind=="Skills" else "")
		ctx.direction = "Incoming" if cfg.direction=="Incoming" else "Outgoing"
		if sample_values:
			ctx.actor = "example"
			ctx.inputs = sample_values
		if not weapon:
			for use in Book.Entries.resolve(book,host_id,"modifiers").active:
				var entry := T.merge(book.values(use.id),use.params)
				if entry.targeting: ctx.grants.append({"id":use.id,"owner":host_id,"mod":entry,"token":use.id})
		var request := T.prepare(book,ctx,id,cfg.kind,book.values(id))
		result = request.graph.resolve(id,stat)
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
			var recipient: String = data.targeting.get("kind","Characters" if data.recipient=="Wielder" else "")
			if data.stat in values and recipient==cfg.kind and data.damage_mode=="None":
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
	var out := {"calc":result,"low":result.effective,"high":result.maximum,"trace":"\n".join(trace),"related":related}
	if not here and cfg.kind in ["Skills","Effects"]:
		out.title = book.title(audience.example)+" · "+Names.property(book,mod)
		out.note = "Example with this definition. Check the actual equipment and action in Playtest."
	elif (not here or cfg.kind=="Characters") and not sample_values: out.note = "Example with default stats. Check actual targets in Playtest."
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
	Book.Entries.enable(desk.book, desk.selected, "modifiers", use.source, use.id, enabled)
	desk.redraw_all()


func _remove_local(desk, use: Dictionary) -> void:
	desk.book.checkpoint()
	Book.Entries.remove_local(desk.book,desk.selected,"modifiers",use.id)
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
		var words := Names.title(book,use.id)+"   ·   "+Names.value(book,data,data.amount)+"   /   "+origin
		var label_row: Label = desk.label(desk.body,Rect2(18,desk.y,450,34),words,15,desk.MINT)
		label_row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label_row.tooltip_text = words
		var icons := preload("res://tools/game_lab/row_actions.gd")
		if editable(book,id,use):
			desk.btn(564,99,"Edit",start.bind(desk,use))
			icons.decorate(desk.btn(671,41,"",func():
				book.checkpoint()
				Book.Local.duplicate_entry(book,id,"modifiers",use.id)
				desk.redraw_all()),false,Names.title(book,use.id))
		if use.source==id:
			desk.btn(474,84,"Disable",_enable.bind(desk,use,false))
			icons.decorate(desk.btn(720,41,"",_remove_local.bind(desk,use)),true,Names.title(book,use.id))
		else: desk.btn(664,97,"Disable",_enable.bind(desk,use,false))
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
			var data: Dictionary = book.values(use.id)
			desk.btn(18,704,"Re-enable   ·   "+Names.title(book,use.id)+"   "+Names.value(book,data,data.amount)+"   ·   "+book.title(use.source),_enable.bind(desk,use,true))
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
