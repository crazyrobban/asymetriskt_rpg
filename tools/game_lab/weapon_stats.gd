extends RefCounted
## A view of the current weapon draft. No stat definitions are created on open.
const Damage := preload("res://tools/game_lab/weapon_damage_rows.gd")
const Rows := preload("res://tools/game_lab/weapon_modifier_list.gd")
const FILTERS := ["All stats","Modified only","Positive","Negative","Overridden"]
const PLANNED := ["critical_chance","critical_damage","attack_speed"]
const LOCAL := Color("87c5ff")
const LOSS := Color("ff938c")


static func draw(ui) -> void:
	ui._help("Stats","Expand a stat to see how its total is calculated. Each modifier shows its source and how much it changes the stat.",
		"Edit changes the same value as in the other sections. Restore inherited removes just that change.",
		"Blue marks local changes. Green helps and red hurts. Yellow marks rules to check. Character bonuses are excluded.")
	var book = ui.work
	var owned: Dictionary = book.Owners.state(book,ui.id)
	var properties: Dictionary = book.properties(ui.kind)
	var keys := properties.keys().filter(func(k): return properties[k].numeric)
	var rows: Dictionary = book.Weapons.overview(book,ui.id,keys,owned)
	var modifiers := _modifiers(ui)
	var wielder := modifiers.values().filter(func(item): return Rows.recipient(item.data)=="Wielder")
	if wielder and ui._fold("wielder_rules","Wielder modifiers   ·   "+str(wielder.size())):
		ui._line("These change the wielder’s stats. They do not change the weapon totals below.")
		Rows.header(ui)
		for item in wielder: Rows.row(ui,item.grant,item.assignment)
	var optional := []
	for stat in book.stat_ids():
		if book.Owners.mode(book,stat,ui.kind) == "Optional" and not owned.get(stat,{}).get("active",false):
			optional.append(stat)
	var filter: int = ui.expanded.get("stats_filter",0)
	ui.fields.stats_filter = ui.options(ui.body,Rect2(7,ui.y,256,36),FILTERS,filter,func(i):
		ui.expanded.stats_filter = i
		ui.open_group("Stats"))
	if optional:
		ui.fields.add_stat = ui.options(ui.body,Rect2(272,ui.y,322,36),["+ Add stat"]+optional.map(book.title),0,func(i):
			if i == 0: return
			var stat: String = optional[i-1]
			book.Owners.assign(book,ui.id,stat,{"add":true,"disabled":false})
			ui.expanded.stats_filter = 0
			ui.open_group("Stats")
			ui.scroll.set_deferred("scroll_vertical",ui.fields["calc_stat/"+stat].position.y))
	ui.y += 46
	_header(ui,["STAT","BASE","SOURCE","TOTAL"])
	var shown := 0
	for key in rows:
		var row: Dictionary = rows[key]
		var report: Dictionary = book.Weapons.damage(book,ui.id,row) if key=="base_damage" else {}
		if not _present(ui,key,row,modifiers,filter,report): continue
		shown += 1
	if not shown: ui._line("No stats match this filter.")


static func draw_damage(ui, report: Dictionary) -> void:
	_header(ui,["STAT","BASE","SOURCE","TOTAL"])
	_present(ui,"base_damage",report.base_row,_modifiers(ui),0,report)


static func _present(ui, key: String, row: Dictionary, modifiers: Dictionary, filter: int, report: Dictionary) -> bool:
	var book = ui.work
	var stat: String = row.calculation.get("stat","")
	var cfg: Dictionary = book.Owners.policy(book,stat) if stat else {}
	var state: Dictionary = book.Owners.resolve(book,ui.id,stat) if stat else {}
	row.title = book.title(stat) if key.begins_with("stat/") else ui.Gear.caption(key)
	row.local = state.get("local",book.customised(ui.id,key))
	if not row.local and not ui.is_type and key in book.Weapons.SCALED and book.values(ui.id).material:
		row.source = book.values(ui.id).material
	row.problem = state.get("error","")
	if not row.problem: row.problem = row.calculation.get("problem","")
	row.higher = cfg.get("higher",true)
	row.stat = stat
	row.lines = row.calculation.get("lines",[])
	if report:
		if ui.group=="Damage" and not cfg.get("overrides",true):
			ui.fields.base_damage.editable = false
		row.title = "Damage"
		if report.conflict: row.problem = "Conversions exceed 100%. Reduce the amount converted by a trait."
	if not _matches(row,modifiers,filter) and not _matches_damage(ui,report,filter): return false
	_draw_stat(ui,key,row,cfg,modifiers,report)
	return true


static func _matches_damage(ui, report: Dictionary, filter: int) -> bool:
	if not report: return false
	for rule in report.rules:
		if filter==1 or (filter==4 and Damage.modified(ui,rule)): return true
		if rule.id in report.inactive or rule.data.damage_rule=="Convert damage": continue
		if (filter==2 and rule.high>0) or (filter==3 and rule.high<0): return true
	return false


# Match the calculator's source token, including the trait assignment. The
# same definition can be attached directly and supplied by different traits.
static func _modifiers(ui) -> Dictionary:
	var result := {}
	var direct: Array = ui.Book.Entries.resolve(ui.work,ui.id,"modifiers").active
	for pair in Rows.assignments(ui,direct):
		var grant: Dictionary = pair[0]
		var assignment: Dictionary = pair[1]
		var token := "%s/%s/%s" % [assignment.get("id",ui.id),grant.source,grant.id]
		result[token] = Rows.describe(ui,grant,assignment)
	return result


static func _matches(row: Dictionary, modifiers: Dictionary, filter: int) -> bool:
	match filter:
		0: return true
		1: return row.local or not row.lines.is_empty() or row.base != row.total
		4: return row.local or row.lines.any(func(line): return modifiers.get(line.token,{}).get("modified",false))
	for line in row.lines:
		if line.state != "Applied" or is_equal_approx(line.before,line.after): continue
		var benefit: bool = (line.after > line.before) == row.higher
		if benefit == (filter == 2): return true
	return false


static func _header(ui, titles: Array, source := 295) -> void:
	var positions := [14,200,source,430]
	for i in titles.size():
		ui.label(ui.body,Rect2(positions[i],ui.y,140,24),titles[i],11,ui.GOLD)
	ui.y += 25


static func _cell(ui, x: int, width: int, text: String, tint: Color) -> Label:
	var cell: Label = ui.label(ui.body,Rect2(x,ui.y,width,34),text,13,tint)
	cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cell.tooltip_text = text
	return cell


static func _source(ui, id: String) -> String:
	if not id: return "Default"
	if id == ui.id: return "This type" if ui.is_type else "This weapon"
	return ui.work.title(id)


static func _draw_stat(ui, key: String, row: Dictionary, cfg: Dictionary, modifiers: Dictionary, report: Dictionary) -> void:
	var planned := key in PLANNED
	var tone: Color = ui.DIM if planned else ui.INK
	var opened: bool = ui.Overview._toggle(ui,"calc_"+key,row.title,182)
	var base: String = ui._value(row.base,row.unit)
	var total: String = ui._value(row.total,row.unit)
	if row.calculation:
		total = row.calculation.display + (" "+row.unit if row.unit else "")
	if report: total = Damage.amount(ui,report.total,report.maximum)
	var origin := _source(ui,row.source)
	if row.source == row.stat: origin = "Default"
	ui.fields["base_"+key] = _cell(ui,200,91,base,LOCAL if row.local else tone)
	ui.fields["source_"+key] = _cell(ui,295,130,origin,LOCAL if row.local else ui.DIM)
	var result := _cell(ui,430,89,"Check" if row.problem else total,ui.GOLD if row.problem else tone)
	var font := FontVariation.new()
	font.base_font = result.get_theme_font("font")
	font.variation_embolden = 0.7
	result.add_theme_font_override("font",font)
	ui.fields["total_"+key] = result
	if planned or not cfg.get("overrides",true):
		_cell(ui,520,76,"Planned" if planned else "Locked",ui.DIM)
	elif ui.group=="Stats":
		var edit: Button = ui._action("Edit",522,70,_edit.bind(ui,key,row,cfg,ui.y+38),"edit_base_"+key)
		edit.tooltip_text = "Edit the base value for "+row.title
	ui.y += 39
	if row.problem: ui._line(row.problem,ui.GOLD)
	if row.lines or (report and report.rules):
		_header(ui,["   MODIFIERS","CHANGE","SOURCE"],322)
		for line in row.lines:
			_modifier(ui,line,modifiers.get(line.token,{}),row,planned)
	if opened:
		ui._line("Base   ·   "+base+" from "+origin,ui.DIM)
		for line in row.lines:
			if line.state == "Applied":
				var item: Dictionary = modifiers.get(line.token,{})
				var label: String = item.get("title",line.source)
				var amount := str(line.amount)+"%" if line.operation=="Percent" else str(line.amount)
				ui._line(label+"   ·   "+line.operation+" "+amount+"   ·   "+ui._value(line.before,row.unit)+" → "+ui._value(line.after,row.unit))
		if row.calculation:
			var calc: Dictionary = row.calculation
			var heading := "Modified base" if report and report.rules else "Calculation"
			ui._line(heading+"   ·   "+calc.formula+" = "+str(calc.calculated))
			if calc.rounded != calc.calculated: ui._line("Rounded to "+str(calc.rounded))
			if calc.effective != calc.rounded: ui._line("Limited to "+ui._value(calc.effective,row.unit))
		elif not report or not report.rules: ui._line("No modifiers apply. The total equals the base value.")
		ui.y += 6
	if report: Damage.draw(ui,report,opened)


static func _modifier(ui, line: Dictionary, item: Dictionary, row: Dictionary, planned: bool) -> void:
	var applied: bool = line.state == "Applied"
	var title: String = item.get("title",line.source)
	var source := "Derived"
	var changed := false
	if item:
		source = _source(ui,item.assignment.get("id",item.grant.source))
		changed = item.modified
	var tone: Color = ui.GOLD
	var text: String = line.state
	if applied:
		var delta: float = line.after-line.before
		tone = ui.DIM if is_zero_approx(delta) else (ui.MINT if (delta>0)==row.higher else LOSS)
		text = ("+" if delta>0 else "")+ui._value(delta,row.unit)
	if applied and line.operation=="Percent":
		text += " ("+str(line.amount).trim_suffix(".0")+"%)"
	_cell(ui,26,168,title,LOCAL if changed else ui.INK)
	var amount := _cell(ui,200,119,text,tone)
	_cell(ui,322,192,source,ui.DIM)
	if item:
		amount.tooltip_text = ui.ModifierNames.value(ui.work,item.data,item.value)+"   ·   "+text
		ui.fields["change_"+item.key] = amount
		if not planned:
			ui._action("Details" if item.locked else "Edit",522,70,Rows.expand.bind(ui,item,ui.y+38,false),"edit_"+item.key)
	ui.y += 39
	if not applied:
		var reason: String = line.reason
		if item and item.data.scale_stat and item.data.scale_owner=="Wielder":
			reason = "Needs the wielder’s "+ui.work.title(item.data.scale_stat)+". Excluded from the weapon total."
		ui._line(reason,ui.GOLD)
	elif item and item.data.condition: ui._line("When "+ui.work.title(item.data.condition),ui.GOLD)


static func _edit(ui, key: String, row: Dictionary, cfg: Dictionary, top: int) -> void:
	if ui.modifier_edit: return
	var book = ui.work
	var spec = book.properties(ui.kind).get(key)
	var inherited: float
	var can_restore := true
	var spin := SpinBox.new()
	if row.stat:
		var data: Dictionary = book.values(row.stat)
		var original: Dictionary = book.Owners.resolve(book,ui.id,row.stat,true)
		inherited = original.base
		can_restore = original.error.is_empty()
		spin.min_value = data.minimum
		spin.max_value = data.maximum
		spin.step = 1 if cfg.whole else 0.000001
		spin.custom_arrow_step = cfg.increment
	else:
		inherited = book.inherited(ui.id,key)
		spin.min_value = spec.minimum
		spin.max_value = spec.maximum
	if spec: spin.step = maxf(spin.step,spec.step) if row.stat else spec.step
	spin.suffix = row.unit
	spin.value = row.base
	spin.update_on_text_changed = true
	var box := Rows.begin(ui,top,160)
	var heading: Label = ui.label(box,Rect2(14,6,558,30),"Edit base   /   "+row.title,16,ui.INK)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.put(box,spin,Rect2(14,42,283,36))
	ui.fields[key] = spin
	var reset: Button = ui.button(box,Rect2(310,42,261,36),"Restore inherited",func(): spin.value = inherited)
	ui.fields["reset_base_"+key] = reset
	var info: Label = ui.label(box,Rect2(14,84,290,60),"Inherited   "+ui._value(inherited,row.unit),14,ui.DIM)
	if not can_restore: info.text = "No single inherited value"
	var display := func(n):
		reset.disabled = not can_restore or book.Store._equivalent(n,inherited)
		info.add_theme_color_override("font_color",ui.DIM if reset.disabled else LOCAL)
	spin.value_changed.connect(display)
	display.call(row.base)
	ui.fields["cancel_base_"+key] = ui.button(box,Rect2(310,103,124,38),"Cancel",Rows.finish.bind(ui))
	var confirm: Button = ui.button(box,Rect2(444,103,127,38),"Confirm",func():
		ui.get_viewport().gui_release_focus()
		if row.stat and not book.Owners.valid_base(spin.value,book.values(row.stat),cfg):
			ui._warn("Choose a base value within the stat’s limits.")
			return
		if not spec:
			book.Owners.edit(book,ui.id,row.stat,spin.value)
		elif can_restore and book.Store._equivalent(spin.value,inherited):
			book.reset_field(ui.id,key)
		else:
			book.edit_field(ui.id,key,spin.value)
		Rows.finish(ui))
	ui.fields["confirm_base_"+key] = confirm
	ui.tint(confirm,true)
	spin.get_line_edit().select_all_on_focus = true
	spin.get_line_edit().grab_focus()
