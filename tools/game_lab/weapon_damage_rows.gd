extends RefCounted
## Damage and Stats edit the same numeric settings as the assigned trait.
const Rows := preload("res://tools/game_lab/weapon_modifier_list.gd")
const LOCAL := Color("87c5ff")
const LOSS := Color("ff938c")


static func amount(ui, low: float, high: float, unit := "pts") -> String:
	if is_equal_approx(low,high): return ui._value(low,unit)
	return ui._value(low,"")+"–"+ui._value(high,unit)


static func _settings(data: Dictionary, grant: Dictionary) -> Array:
	if data.damage_rule == "Add damage" and (data.damage_max or grant.params.has("damage_max")): return ["damage_amount","damage_max"]
	return ["damage_amount"]


static func modified(ui, rule: Dictionary) -> bool:
	for grant in rule.grants:
		for field in _settings(rule.data,grant):
			if grant.params.has(field) and not ui.Book.Store._equivalent(grant.params[field],ui._inherited_param(grant,field)):
				return true
	return false


static func _caption(ui, data: Dictionary) -> String:
	var pct: String = ui._value(data.damage_amount,"")+"%"
	match data.damage_rule:
		"Points": return data.damage_source+" points"
		"Add damage": return "Add "+data.damage_type
		"Convert damage": return "Convert "+pct+" to "+data.damage_type
		"Gain additional damage": return "Gain "+pct+" as "+data.damage_type
	return data.damage_source+" "+("+" if data.damage_amount>0 else "")+pct


static func _cell(ui, x: int, width: int, text: String, tone: Color) -> Label:
	var label: Label = ui.label(ui.body,Rect2(x,ui.y,width,34),text,13,tone)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.tooltip_text = text
	return label


static func draw(ui, report: Dictionary, expanded: bool) -> void:
	for rule in report.rules:
		var data: Dictionary = rule.data
		var changed := modified(ui,rule)
		var conversion: bool = data.damage_rule == "Convert damage"
		var inactive: bool = rule.id in report.inactive
		var delta := amount(ui,minf(rule.low,rule.high),maxf(rule.low,rule.high))
		var tone: Color = ui.MINT if rule.high > 0 else LOSS
		if inactive:
			delta = "Inactive" if inactive else "Check"
			tone = ui.GOLD
		elif conversion:
			delta += " moved"
			tone = ui.INK
		elif is_zero_approx(rule.high):
			tone = ui.DIM
		elif rule.high > 0:
			delta = "+"+delta
		var title := _caption(ui,data)
		var key: String = "damage_trait/"+rule.id
		_cell(ui,22,171,title,LOCAL if changed else ui.INK)
		ui.fields["change_"+key] = _cell(ui,200,119,delta,tone)
		_cell(ui,322,192,ui.work.title(rule.id),ui.DIM)
		if rule.has("modifier") and rule.modifier.owner==ui.id and rule.id.begins_with("@"):
			var grant: Dictionary = ui.Book.Entries.resolve(ui.work,ui.id,"modifiers").active.filter(func(g): return g.id==rule.id).front()
			var item := Rows.describe(ui,grant,{})
			if not item.locked: ui._action("Edit",522,70,Rows.expand.bind(ui,item,ui.y+38,false),"edit_"+item.key)
			else: _cell(ui,522,72,"Locked",ui.DIM)
		elif not data.allow_damage_override:
			_cell(ui,522,72,"Locked",ui.DIM)
		elif rule.grants.size()==1:
			_button(ui,rule.grants[0],data,key)
		ui.y += 39
		if data.allow_damage_override and rule.grants.size()>1:
			# One damage rule can have several independent granting sources.
			for grant in rule.grants:
				_cell(ui,30,478,"From "+ui.work.title(grant.source),ui.DIM)
				_button(ui,grant,data,key+"/"+grant.source)
				ui.y += 39
		if inactive: ui._line(rule.reason if rule.reason else "No matching "+data.damage_source.to_lower().trim_suffix(" damage")+" damage to change.",ui.GOLD)
		elif conversion and rule.limited:
			for source in rule.shares:
				var share: Vector2 = rule.shares[source]
				ui._line("%s   ·   %s%% requested, %s%% applied. Requests share the available damage proportionally." % [source,str(data.damage_amount),String.num(share.x,2)],ui.GOLD)
		elif expanded:
			var detail := title+"   ·   "+delta
			if rule.limited:
				detail += "   ·   Damage cannot fall below zero."
			elif data.damage_rule not in ["Add damage","Points"]:
				var basis := amount(ui,rule.basis_low,rule.basis_high)
				detail = ui._value(data.damage_amount,"")+"% of "+basis+" = "+delta
			ui._line(ui.work.title(rule.id)+"   ·   "+detail)
	if expanded:
		for part in report.portions:
			var names: Array = part.bonuses.map(ui.work.title)
			ui._line(part.origin+" → "+part.type+"   ·   "+amount(ui,part.initial.x,part.initial.y)+" → "+amount(ui,part.result.x,part.result.y)+"   "+", ".join(names))
	if expanded or ui.group=="Damage" or report.rules:
		var types := PackedStringArray()
		for kind in report.low:
			types.append(kind+"   "+amount(ui,report.low[kind],report.high[kind]))
		ui._line("Before defences   ·   "+"   /   ".join(types),ui.MINT)


static func _button(ui, grant: Dictionary, data: Dictionary, key: String) -> void:
	if grant.source!=ui.id:
		_cell(ui,522,72,"Locked",ui.DIM)
		return
	var edit: Button = ui._action("Edit",522,70,_edit.bind(ui,grant,data,key,ui.y+38),"edit_"+key)
	edit.tooltip_text = "Edit "+ui.work.title(grant.id)+" on "+ui.work.title(ui.id)


static func _edit(ui, grant: Dictionary, data: Dictionary, key: String, top: int) -> void:
	if ui.modifier_edit: return
	var settings := _settings(data,grant)
	var box := Rows.begin(ui,top,122+settings.size()*70)
	var title: Label = ui.label(box,Rect2(14,4,557,32),"Edit   /   "+ui.work.title(grant.id),16,ui.INK)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var spins := {}
	var y := 40
	for field in settings:
		var spec = ui.work.properties("Traits")[field]
		var base: float = ui._inherited_param(grant,field)
		var spin := SpinBox.new()
		var flat: bool = data.damage_rule=="Add damage"
		spin.min_value = spec.minimum if data.damage_rule=="Increase or decrease" else 0
		spin.max_value = 100 if data.damage_rule=="Convert damage" else spec.maximum
		spin.step = spec.step
		spin.value = grant.params.get(field,base)
		spin.suffix = "pts" if flat else "%"
		spin.update_on_text_changed = true
		var caption := "Percentage"
		if flat: caption = "Maximum" if field=="damage_max" else ("Minimum" if settings.size()>1 else "Damage")
		ui.label(box,Rect2(14,y,126,34),caption,14)
		ui.put(box,spin,Rect2(142,y,183,34))
		var token: String = key+"/"+field
		ui.fields[token] = spin
		spins[field] = spin
		var reset: Button = ui.button(box,Rect2(339,y,230,34),"Restore inherited",func(): spin.value = base)
		ui.fields["reset_"+token] = reset
		var note: Label = ui.label(box,Rect2(142,y+34,416,28),"Inherited   "+ui._value(base,spin.suffix),13,ui.DIM)
		var display := func(n):
			reset.disabled = ui.Book.Store._equivalent(n,base)
			note.add_theme_color_override("font_color",ui.DIM if reset.disabled else LOCAL)
		spin.value_changed.connect(display)
		display.call(spin.value)
		y += 70
	ui.fields["cancel_"+key] = ui.button(box,Rect2(310,y+12,124,38),"Cancel",Rows.finish.bind(ui))
	var confirm: Button = ui.button(box,Rect2(444,y+12,127,38),"Confirm",func():
		ui.get_viewport().gui_release_focus()
		if spins.has("damage_max") and spins.damage_max.value and spins.damage_max.value < spins.damage_amount.value:
			ui._warn("The maximum must be at least the minimum. Use zero for fixed damage.")
			return
		var prior: Dictionary = ui.work.rows[ui.id].duplicate(true)
		for field in spins:
			if not ui.Book.Entries.override_value(ui.work,ui.id,"traits",grant.source,grant.id,field,spins[field].value):
				ui.work.rows[ui.id] = prior
				ui._warn("Check the damage values. The draft has not changed.")
				return
		Rows.finish(ui))
	ui.fields["confirm_"+key] = confirm
	ui.tint(confirm,true)
	spins.damage_amount.get_line_edit().select_all_on_focus = true
	spins.damage_amount.get_line_edit().grab_focus()
