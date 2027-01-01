extends "res://tools/game_lab/weapon_workspace.gd"
## Trait changes are part of the private weapon draft. No per-effect enable flags.
const ModifierList := preload("res://tools/game_lab/weapon_modifier_list.gd")
var replacing := ""
var adding_effect := false


func _design_page(title: String) -> bool:
	match title:
		"Modifiers":
			path_stack.clear()
			linked = ""
			ModifierList.page(self)
		"Traits":
			path_stack.clear()
			linked = ""
			_trait_list()
		"Trait": _trait()
		"New trait","Create a variant": _create_trait(title)
		"Replace trait","Find a trait": _pick_trait(title)
		"Edit trait": _trait_editor()
		"Add effect": _effect_choices()
		"New effect": _new_effect()
		_: return super._design_page(title)
	return true


func _trait_list() -> void:
	_help("Traits","Traits bundle effects, modifiers and skills. Open a trait to see what it gives this weapon. Only settings the designer exposed can be changed here.",
		"Disable a grant to stop inheriting it. If two sources give the same trait, the other source still works.",
		"Create a variant copies the values shown on this weapon into a separate trait. The original stays unchanged.")
	var grants := Book.Entries.resolve(work,id,"traits")
	var row: Dictionary = work.rows[id]
	var selected: bool = Book.Entries.rule(row,"traits").get("selected",false)
	if row.fields.has("traits"):
		label(body,Rect2(11,y,218,34),"Custom list",14,DIM)
	else:
		_action("Selected only" if selected else "Inherit all",10,165,func():
			Book.Entries.set_selected(work,id,"traits",not selected)
			_refresh(),"trait_mode").tooltip_text = "Switch to Inherit all" if selected else "Keep current traits and select future ones manually"
	_action("+ Create trait",246,165,_new_trait_page.bind("",false),"new_trait")
	_action("Restore list",422,169,func():
		row.erase("trait_variants")
		_restore("traits")).disabled = not work.customised(id,"traits")
	y += 45
	var available := work.ids("Traits").filter(func(k): return k not in grants.ids)
	var ok := []
	for k in available:
		var check := Design.compatibility(work,grants.ids,k)
		if check.errors: _line(work.title(k)+"   ·   "+", ".join(check.errors),GOLD)
		else: ok.append(k)
	fields.traits = _pick_one(ok,"+ Add trait",func(k):
		Design.restore(work,id,k)
		_refresh())
	var records := []
	for k in grants.ids:
		var data := work.values(k)
		records.append({"key":k,"criteria":{"Effects":"Has effects" if data.effects else "No effects","Damage":"Modifies damage" if data.damage_rule!="None" else "No damage modifier"},
			"search":work.title(k)+" "+_contents(k)})
	var visible_ids: Array = _search_list("traits",records,"Find a trait or benefit") if records else []
	_bar("Active traits    %s of %s" % [visible_ids.size(),grants.ids.size()])
	if not grants.ids: _line("No traits yet. Add one above or create a new trait.")
	for k in visible_ids:
		var sources := []
		for g in grants.active:
			if g.id == k: sources.append(("this type" if is_type else "this weapon") if g.source == id else work.title(g.source))
		var b := _action(work.title(k)+"   ›",9,263,_enter.bind("Trait",k),"trait_"+k)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_action("Create a variant",280,145,_new_trait_page.bind(k,false))
		scope.info(self,430,"Create a variant")
		_action("Replace",475,80,_replace_page.bind(k))
		scope.info(self,560,"Replace")
		y += 39
		_line("From "+", ".join(sources)+"   ·   "+_contents(k),MINT)
		var check := Design.compatibility(work,grants.ids,k)
		for issue in check.errors: _issue("Error",issue+". Resolve before publishing.",work.title(k))
		for issue in check.warnings: _issue("Warning",issue,work.title(k))
	if grants.disabled and _fold("disabled_traits","Disabled traits  ("+str(grants.disabled.size())+")"):
		for g in grants.disabled:
			_action("Restore "+work.title(g.id)+"   ·   "+work.title(g.source),10,580,func():
				Design.restore(work,id,g.id)
				_refresh())
			y += 40


func _contents(k: String) -> String:
	var data := Design.trait_data(work,id,k)
	var parts: Array = []
	for grant in Book.Entries.resolve(work,k,"modifiers").active:
		var mod := Design.modifier_data(work,grant,data)
		parts.append(mod.weapon_label if mod.weapon_label else ModifierNames.title(work,grant.id))
	parts.append_array((data.effects+data.grants).map(work.title))
	if data.damage_rule == "Increase or decrease": parts.append(data.damage_source)
	elif data.damage_rule != "None": parts.append(data.damage_type+" damage")
	var entry := Design.effective_penetration(work,id,k,data)
	if entry.percent or entry.points: parts.append(_penetration_text(entry))
	return ", ".join(parts) if parts else "No bonuses yet"


func _replace_page(k: String) -> void:
	replacing = k
	_enter("Replace trait")


func _new_trait_page(source: String, with_effect: bool) -> void:
	adding_effect = with_effect
	draft_name = ""
	_enter("Create a variant" if source else "New trait",source)


func _finish_trait(key: String) -> void:
	path_stack.clear()
	open_group("Traits")
	_enter("Trait",key)


func _create_trait(title: String) -> void:
	_back_row()
	var original := linked
	_help(title,"Give this reusable trait a name. Changes stay private until you save the weapon.",
		"Cancel the weapon to discard the whole draft. Other weapons keep the original trait.")
	if original:
		_line("Copy "+work.title(original)+" with this weapon’s current values. Keep or remove individual parts before saving.",INK)
		_line(_contents(original),MINT)
	_text_input("trait_name","New trait name",draft_name,func(t): draft_name = t)
	_action("Continue to trait editor",10,238,func():
		var caption := draft_name.strip_edges()
		if not caption or work.ids("Traits").any(func(k): return work.title(k).nocasecmp_to(caption)==0):
			_warn("Enter a new trait name.")
			return
		var copy := work.create("Traits",caption,original)
		if not copy: return
		if original:
			Design.apply_variant(work,id,original,copy)
			Design.replace(work,id,original,copy)
		else: work.edit_field(id,"traits",work.values(id).traits+[copy])
		draft_name = ""
		_finish_trait(copy)
		_enter("Edit trait",copy)
		if adding_effect: _enter("New effect",copy),"create_trait")
	y += 45


func _pick_trait(title: String) -> void:
	_back_row()
	var current: Array = work.values(id).traits.duplicate()
	if title == "Replace trait":
		current.erase(replacing)
		_line("Replacing "+work.title(replacing)+" changes these benefits: "+_contents(replacing),GOLD)
	var search := _text_input("find","Search by trait or effect",draft_name,func(t): draft_name = t,445)
	y -= 43
	_action("Find",465,122,_refresh)
	y += 46
	search.text_submitted.connect(func(_t): _refresh())
	for k in work.ids("Traits"):
		if k in current or (title == "Replace trait" and k == replacing): continue
		var details := _contents(k)
		if title == "Find a trait" and work.values(k).effects.is_empty(): continue
		var words := [work.title(k),details]
		for fx in work.values(k).effects:
			var effect := work.values(fx)
			words.append_array([work.title(effect.stat),work.title(effect.trigger),work.title(effect.condition),effect.operation])
		if not draft_name.is_empty() and " ".join(words).findn(draft_name)<0: continue
		var issues := Design.compatibility(work,current,k)
		var b := _action(work.title(k),10,540,func():
			if title == "Replace trait": _confirm_change(replacing,k)
			else:
				Design.restore(work,id,k)
				_finish_trait(k),"choose_"+k)
		b.disabled = not issues.errors.is_empty()
		y += 40
		_line(details)
		for fx in work.values(k).effects:
			var data := work.values(fx)
			_line("%s  ·  %s  ·  %s %s" % [work.title(fx),work.title(data.trigger),data.amount,work.title(data.stat)])
		for issue in issues.errors: _issue("Error",issue,work.title(k))
		for issue in issues.warnings: _issue("Warning",issue,work.title(k))


func _confirm_change(original: String, other: String) -> void:
	var msg := "Remove "+work.title(original)+" from this weapon?\n"+_contents(original)
	if other: msg += "\n\nReplace with "+work.title(other)+"\n"+_contents(other)
	var old := work.values(original)
	var remain: Array = work.values(id).traits.duplicate()
	remain.erase(original)
	if other: remain.append(other)
	for k in remain:
		for token in work.values(k).effects:
			if token in old.effects: msg += "\n"+work.title(k)+" still grants "+work.title(token)+"."
	for entry in work.slots(id).values():
		for token in entry.fields.effects:
			if token in old.effects: msg += "\n"+work.title(entry.skill)+" still grants "+work.title(token)+"."
	_confirm("Review changes",msg,func():
		Design.replace(work,id,original,other)
		open_group("Traits"))


func _trait() -> void:
	var key := linked
	var data := Design.trait_data(work,id,key)
	var grants := Book.Entries.resolve(work,id,"traits")
	heading.text = work.title(key)
	_back_row()
	_help("This weapon type" if is_type else "This weapon","Only exposed numbers can be changed here. Reset each change independently. To change the effect itself, replace the trait or create a variant.",
		"Editing a shared definition affects other users. Creating a variant leaves them unchanged.")
	_action("Create a variant",10,174,_new_trait_page.bind(key,false),"variant")
	scope.info(self,190,"Create a variant")
	_action("Replace trait",245,158,_replace_page.bind(key))
	scope.info(self,409,"Replace")
	y += 48
	for g in grants.active:
		if g.id != key: continue
		_action("Remove" if g.source == id else "Disable",442,140,func():
			if grants.active.filter(func(a): return a.id == key).size()==1:
				_confirm_change(key,"")
			else:
				_confirm("Keep the other sources","Only this grant will be removed. "+work.title(key)+" will remain active.",func():
					if g.source == id:
						var next: Array = grants.ids.duplicate()
						next.erase(key)
						work.edit_field(id,"traits",next)
					else: Book.Entries.enable(work,id,"traits",g.source,key,false)
					open_group("Traits")),"disable_"+g.source)
		_bar("From "+work.title(g.source))
		if data.allow_damage_override:
			_param(g,"damage_amount")
			if data.damage_max or g.params.has("damage_max"): _param(g,"damage_max")
		if data.allow_penetration_override:
			_line(Design.penetration(data).target+" penetration",MINT)
			_param(g,"penetration")
			_param(g,"flat_penetration")
		for fx in data.effects:
			_effect_params(g,fx)
		if data.modifiers: ModifierList.header(self)
		for modifier in Book.Entries.resolve(work,key,"modifiers").active:
			ModifierList.row(self,modifier,g)
	if data.damage_rule != "None":
		var text: String = data.damage_rule
		if data.damage_rule != "Add damage": text += "   ·   "+data.damage_source
		if data.damage_rule != "Increase or decrease": text += "   →   "+data.damage_type
		if not data.allow_damage_override: text += "    "+str(data.damage_amount)+(" pts" if data.damage_rule=="Add damage" else "%")
		_line(text,MINT)
	var entry := Design.effective_penetration(work,id,key,data)
	if entry.percent or entry.points: _line(_penetration_text(entry),MINT)
	for section in ["effects","grants"]:
		if data[section]: _bar("Granted skills" if section=="grants" else section.capitalize())
		for target in data[section]:
			_action(work.title(target)+"   ›",10,569,_enter.bind("Definition",target))
			y += 41
			if section=="effects":
				var details := work.values(target)
				_line("%s  ·  %s" % [work.title(details.trigger),details.target])


func _effect_params(g: Dictionary, fx: String) -> void:
	var settings: Dictionary = Book.Entries.resolve(work,g.id,"effects").settings.get(fx,{})
	var data := work.values(fx).merged(settings,true)
	for field in ["chance","amount","duration"]:
		if data.get("expose_"+field,false): _param(g,field,fx)


func _inherited_param(g: Dictionary, field: String, fx := ""):
	var key := Design.param(work,fx,field) if fx else field
	var base = work.values(g.id).get(field)
	if fx: base = Book.Entries.resolve(work,g.id,"effects").settings.get(fx,{}).get(field,work.values(fx)[field])
	if g.source != id:
		for parent in Book.Entries.resolve(work,id,"traits",true).active:
			if parent.id == g.id and parent.source == g.source: base = parent.params.get(key,base)
	return base


func _param(g: Dictionary, field: String, fx := "") -> void:
	var key := Design.param(work,fx,field) if fx else field
	var base = _inherited_param(g,field,fx)
	var spec = work.properties("Effects" if fx else "Traits")[field]
	var value = g.params.get(key,base)
	var reset := _action("Reset",477,108,func():
		Book.Entries.override_value(work,id,"traits",g.source,g.id,field,base,fx)
		_refresh(),"reset_"+key)
	reset.tooltip_text = Scope.HELP["Restore inherited"]
	reset.disabled = value == base
	var caption := (work.title(fx)+" · " if fx else "")+field.capitalize()
	if field == "penetration": caption = "Percentage ignored"
	if field == "flat_penetration": caption = "Points ignored"
	_edit_number(key,caption,spec,value,func(n):
		Book.Entries.override_value(work,id,"traits",g.source,g.id,field,n,fx)
		reset.disabled = Book.Store._equivalent(n,base)
		_marks()
		if fx and group=="Effects": _update_effect.call_deferred(fields[key]))
	fields[key].tooltip_text = Scope.HELP["Override"]
	var status := _line("Inherited")
	var show_status := func(n):
		var changed: bool = not Book.Store._equivalent(n,base)
		status.text = ("Modified   ·   Inherited   " if changed else "Inherited   ")+str(base)+" "+spec.unit
		status.add_theme_color_override("font_color",MINT if changed else DIM)
	show_status.call(value)
	fields[key].value_changed.connect(show_status)


func _update_effect(control: SpinBox) -> void:
	# Refresh the chance column, warnings and explanation after an edit.
	# Another page may have opened while the spin box was releasing focus.
	if work and group=="Effects" and is_instance_valid(control) and control.get_parent()==body: _refresh()


func _edit_trait(k: String) -> void:
	if not live.rows.has(k):
		_enter("Edit trait",k)
		return
	_enter("Definition",k)


func _trait_editor() -> void:
	var k := linked
	_back_row()
	heading.text = "Edit   /   "+work.title(k)
	_help("Trait definition","Changes apply to this trait wherever it is used. Use a variant for an individual weapon.",
		"Expose only the numbers that should vary by item. Keep other settings shared.",
		"Damage composition is a design preview. Timed status definitions are planned.")
	var data := work.values(k)
	_action("+ New effect",10,175,_enter.bind("New effect",k),"new_effect")
	if k in work.values(id).traits:
		_action("View assignment",199,170,_finish_trait.bind(k))
	y += 43
	for section in ["effects","modifiers","grants","required_traits","incompatible_traits","warn_traits"]:
		if section == "required_traits" and not _fold("compatibility","Compatibility"): break
		var target: String = work.properties("Traits")[section].target_kind
		var candidates := work.ids(target).filter(func(t): return t != k and t not in data[section])
		_bar("Granted skills" if section=="grants" else section.capitalize())
		for t in data[section]:
			_action(ModifierNames.title(work,t),10,420,_enter.bind("Definition",t))
			_action("Remove",445,139,func():
				var next: Array = data[section].duplicate()
				next.erase(t)
				work.edit_field(k,section,next)
				_refresh(),"unlink_"+t)
			y += 41
		var attach := func(t):
			work.edit_field(k,section,data[section]+[t])
			_refresh()
		if section=="modifiers":
			fields[section] = ModifierList.picker_for(self,candidates,"+ Link from "+target,attach)
		else: fields[section] = _pick_one(candidates,"+ Link from "+target,attach)
	if data.warn_traits: _control(k,"compatibility_note")
	_bar("Damage modifier")
	_control(k,"damage_rule","Behaviour")
	if data.damage_rule != "None":
		if data.damage_rule != "Add damage": _control(k,"damage_source","Calculate from")
		if data.damage_rule != "Increase or decrease": _control(k,"damage_type","Damage type")
		_control(k,"damage_amount","Amount" if data.damage_rule=="Add damage" else "Percentage")
		if data.damage_rule=="Add damage": _control(k,"damage_max","Range maximum (0 for fixed)")
		_control(k,"allow_damage_override","Allow this weapon to change the amount")
	_bar("Penetration")
	var targets := ["Damage type","Armour"] + Book.S.Gear.DAMAGE
	var names := targets.duplicate()
	names[0] = "Match damage type (" + data.damage_type + ")"
	if data.damage_rule in ["None","Increase or decrease"]:
		targets.pop_front()
		names.pop_front()
	var selection: String = data.penetration_target if "Damage type" in targets else Design.penetration(data).target
	_choice("penetration_target","Defence to ignore",targets,names,selection,func(next): _set_value(k,"penetration_target",next))
	_control(k,"penetration","Percentage ignored")
	_control(k,"flat_penetration","Points ignored")
	_line("Use a percentage, points or both. Leave both at zero for no penetration.")
	_control(k,"allow_penetration_override","Allow this weapon to change penetration")
	_control(k,"trait_value","Added value")


func _effect_choices() -> void:
	_back_row()
	_help("Add effect","Permanent weapon effects belong to a trait. A skill can also supply its own effects.")
	fields.existing_trait = _pick_one(work.values(id).traits,"Choose an existing trait to review…",_edit_trait)
	_action("Create a new trait with this effect",10,558,_new_trait_page.bind("",true),"create_with_effect")
	y += 44
	_action("Find a trait with this effect",10,558,func():
		draft_name = ""
		_enter("Find a trait"),"find_with_effect")
	y += 42


func _new_effect() -> void:
	_back_row()
	heading.text = "Add effect   /   "+work.title(linked)
	var current: Array = work.values(linked).effects
	fields.link_effect = _pick_one(work.ids("Effects").filter(func(k): return k not in current),"Link a reusable effect",func(k):
		work.edit_field(linked,"effects",current+[k])
		_return_page())
	_bar("Or create a local effect")
	_line("Stored in "+work.title(linked)+". Every weapon using this trait can receive the effect.",GOLD)
	_text_input("local_name","Optional effect name",draft_name,func(t): draft_name = t)
	_action("Choose trigger, target and action  ›",10,420,func():
		var token := Book.Local.add(work,linked,"effects",{},draft_name)
		draft_name = ""
		if not token: return
		_enter("Edit definition",token),"create_local")
	scope.info(self,440,"Local effect")
	y += 46
