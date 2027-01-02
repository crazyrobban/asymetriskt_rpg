extends "res://tools/game_lab/weapon_editor.gd"
## Reuse the private builder session for linked definitions, including newly created ones.
const Design := Book.Weapons
const WeaponStats := preload("res://tools/game_lab/weapon_stats.gd")
const Overview := preload("res://tools/game_lab/weapon_overview.gd")
const Slots := Book.S.Gear.SLOTS
var path_stack := []
var linked := ""
var fx_count := 0
var draft_name := ""
var confirmation: ConfirmationDialog
var pending_action: Callable
var rule_editor: Control
var requirement_undo := {}


# Adapter for the shared condition editor. It commits to the weapon draft only.
class RuleSession:
	var selected: String
	var book
	var actor := "erik"
	var category := "Conditions"
	var weapon: String
	var move := "heavy"
	var owner

	func _init(editor, target: String):
		owner = editor
		selected = target
		book = editor.work
		weapon = editor.id

	func refresh_status() -> void:
		pass

	func redraw_all() -> void:
		owner._refresh()

	func jump(target: String) -> void:
		owner._enter("Definition",target)


func _edit_rule(key: String, creating := false) -> void:
	if not rule_editor:
		rule_editor = preload("res://tools/game_lab/condition_editor.gd").new()
		put(self,rule_editor,Rect2(0,0,1280,720))
	var target := scope.owner(self,key)
	var shared := is_type or target!=id
	rule_editor.scope_note = ("Shared   ·   " if shared else "Local   ·   ")+work.title(target)
	rule_editor.scope_shared = shared
	rule_editor.start(RuleSession.new(self,key),"",{},creating)


func _begin_design() -> void:
	expanded = {}
	path_stack = []
	list_filters = {}
	removed_modifiers.clear()
	requirement_undo.clear()
	modifier_grouping = "Source"
	linked = ""
	draft_name = ""
	fx_count = 0
	if not confirmation:
		confirmation = ConfirmationDialog.new()
		add_child(confirmation)
		confirmation.confirmed.connect(func():
			if pending_action.is_valid(): pending_action.call())


func _confirm(title: String, message: String, action: Callable) -> void:
	pending_action = action
	confirmation.title = title
	confirmation.dialog_text = message
	confirmation.popup_centered(Vector2i(530,210))


func _extra_keys(title: String) -> Array:
	match title:
		"Physical": return ["material","durability","wear_per_hit","max_effectiveness","effectiveness_loss"]
		"Identity": return ["icon_path","model_path","rarity","value_bonus"]
		"Damage": return ["primary_damage"]
		"Requirements": return ["requirements"]
		"Skills": return ["grants"] + work.properties(kind).keys().filter(func(k): return k.begins_with("slot_") or k.begins_with("unlock_"))
	return []


func _page_label(title: String) -> String:
	if title == "Physical": return "Physical properties"
	if title == "Effects" and fx_count:
		return "Effects    ·    1 issue" if fx_count == 1 else "Effects    ·    %d issues" % fx_count
	return title


func _issue(severity: String, message: String, source := "") -> void:
	var prefix: String = severity+"   ·   "
	if source: prefix += source+"   ·   "
	_line(prefix+message,MINT if severity=="Information" else GOLD)


func _edit_number(key: String, caption: String, spec, value: float, action: Callable) -> SpinBox:
	var name_label := label(body,Rect2(10,y,297,35),caption,14)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text = caption
	var box := SpinBox.new()
	box.min_value = spec.minimum
	box.max_value = spec.maximum
	box.step = spec.step
	box.suffix = spec.unit
	box.value = value
	box.value_changed.connect(action)
	put(body,box,Rect2(310,y,155,35))
	fields[key] = box
	y += 42
	return box


func _enter(page: String, target := "") -> void:
	path_stack.append([group,linked,scroll.scroll_vertical])
	linked = target
	open_group(page)


func _return_page() -> void:
	if path_stack.is_empty():
		open_group("Traits")
		return
	var back: Array = path_stack.pop_back()
	linked = back[1]
	open_group(back[0])
	scroll.set_deferred("scroll_vertical",back[2])


func _back_row() -> void:
	var page: String = path_stack.back()[0] if path_stack else "Traits"
	_action("‹  Back to "+page,10,198,_return_page,"back")
	y += 43


func _set_value(owner: String, key: String, value: Variant, refresh := true) -> void:
	if owner.begins_with("@"): Book.Local.edit(work,owner,key,value)
	else: work.edit_field(owner,key,value)
	if refresh: _refresh()
	else: _marks()


func _control(owner: String, key: String, caption := "") -> void:
	var spec = work.properties(work.record(owner).kind)[key]
	var value = work.values(owner)[key]
	var title := caption if caption else key.capitalize()
	if key.begins_with("expose_"): title = "Allow the "+key.trim_prefix("expose_")+" to vary by weapon"
	var edit := _set_value
	if spec.numeric:
		_edit_number(key,title,spec,value,func(n): edit.call(owner,key,n,false))
	elif spec.target_kind and not spec.multiple:
		var ids := work.ids(spec.target_kind)
		if not spec.requires_link: ids.push_front("")
		if value and value not in ids: ids.append(value)
		_choice(key,title,ids,ids.map(work.title),value,func(next): edit.call(owner,key,next))
	elif spec.choices:
		_choice(key,title,spec.choices,spec.choices,value,func(next): edit.call(owner,key,next))
	elif value is bool:
		var check := CheckBox.new()
		check.text = title
		check.button_pressed = value
		check.toggled.connect(func(on): edit.call(owner,key,on))
		put(body,check,Rect2(10,y,565,35))
		fields[key] = check
		y += 40
	elif value is String:
		_text_input(key,title,value,func(t): edit.call(owner,key,t,false))


func _design_page(title: String) -> bool:
	if markers.has(title):
		path_stack.clear()
		linked = ""
	var data := work.values(id)
	match title:
		"Identity":
			_identity_page()
			_control(id,"rarity")
			_action("Restore rarity",10,172,_restore.bind("rarity")).disabled = not work.customised(id,"rarity")
			y += 41
			var minimum: float = work.values(data.material).get("material_value",0)
			for k in data.traits: minimum += work.values(k).trait_value
			_line("Minimum value   ·   %s gold from material and traits" % minimum,MINT)
			_number("value_bonus")
			var gold := _line("Value    %s gold" % (minimum+data.value_bonus),INK)
			fields.value_bonus.value_changed.connect(func(amount): gold.text = "Value    %s gold" % (minimum+amount))
			_bar("Appearance   ·   project assets")
			_appearance(data)
			_identity_info()
		"Physical":
			heading.text = "Physical properties"
			_help("Material and wear","One material supplies base durability and scales weight and damage. An override stays fixed until you restore it.",
				"At zero durability the item should stay in inventory, unusable. Effectiveness affects damage separately.",
				"Wear and repairs are planned. The editor stores design values. Current item condition belongs to gameplay.")
			_control(id,"material")
			_material_source(data,"mass")
			_number("mass")
			_bar("Durability and effectiveness")
			for key in ["durability","wear_per_hit","max_effectiveness","effectiveness_loss","reach","length"]: _number(key)
			_bar("Traits")
			_trait_links(data.traits)
		"Damage":
			_help("Weapon damage","The weapon type sets one physical damage type. Add permanent damage through Traits.",
				"Expand Damage to follow the calculation. Edit a bonus here or in Stats. Both change the same value on this weapon.",
				"Damage types and conversion are design previews. Critical hits and animation speed are reserved for later systems.")
			if is_type: _control(id,"primary_damage")
			else: _line("Primary damage    ·    "+data.get("primary_damage","Slashing")+"    /    "+work.title(work.type_of(id)),MINT)
			_material_source(data,"base_damage")
			_number("base_damage")
			var first := body.get_child_count()
			var report := Design.damage(work,id)
			WeaponStats.draw_damage(self,report)
			_bar("Penetration from traits")
			var boundary := body.get_child(-1)
			fields.base_damage.value_changed.connect(func(_value):
				_redraw_damage(first,boundary.get_index()))
			_penetration_report(report.penetration)
			_bar("Planned settings")
			for key in ["critical_chance","critical_damage","attack_speed"]:
				_edit_number(key,key.capitalize()+"   ·   Planned",work.properties(kind)[key],data[key],func(_n): pass).editable = false
		"Impact","Defence": Overview.draw(self,title)
		"Requirements":
			_help(title,"Add reusable conditions or create a local check. Choose how an unmet requirement affects equipment.",
				"Only Required should prevent equipping. Recommended penalties are planned.","Check character eligibility separately in Characters. These rules are for authoring.")
			_requirements()
			for k in Gear.GROUPS[title]: _number(k)
		"Ammunition":
			_control(id,"ammunition")
			_number("capacity_per_load")
		"References":
			_help(title,"These definitions refer to the current weapon.")
			var refs := work.references(id)
			if not refs: _line("No references yet.")
			for target in refs:
				_action(ModifierNames.title(work,target),10,568,_enter.bind("Definition",target))
				y += 42
		"Stats": WeaponStats.draw(self)
		"Materials","Definition","Edit definition": _definition()
		"Shared definitions": scope.directory(self)
		_: return false
	return true


func _appearance(data: Dictionary) -> void:
	for key in ["icon_path","model_path"]:
		var icon: bool = key == "icon_path"
		var folder := "res://assets/inventory/" if icon else "res://assets/weapons/"
		var paths := [""]
		var names := ["No icon" if icon else "No model"]
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() not in (["png","webp","svg"] if icon else ["glb"]): continue
			paths.append(folder+file)
			names.append(file.get_basename().capitalize())
		if data[key] and data[key] not in paths:
			paths.append(data[key])
			names.append(data[key].get_file()+" (missing)")
		_choice(key,"Icon" if icon else "Model",paths,names,data[key],func(v): _set_value(id,key,v))
		_action("Restore inherited",10,176,_restore.bind(key)).disabled = not work.customised(id,key)
		y += 43
	if data.icon_path or data.model_path:
		_empty(guide)
		label(guide,Rect2(15,13,300,30),"APPEARANCE   /   PREVIEW",13,GOLD)
		if data.icon_path.begins_with("res://assets/inventory/") and ResourceLoader.exists(data.icon_path,"Texture2D"):
			var image := TextureRect.new()
			image.texture = load(data.icon_path)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			put(guide,image,Rect2(107,52,124,124))
		if data.model_path.begins_with("res://assets/weapons/") and data.model_path.ends_with(".glb") and ResourceLoader.exists(data.model_path):
			_model(data.model_path)
		_words(guide,Rect2(20,471,298,80),"Static preview. This asset choice is saved for the weapon. Playtest still uses the practice rig.")


func _model(path: String) -> void:
	var box := SubViewportContainer.new()
	put(guide,box,Rect2(16,190,306,270))
	var scene := SubViewport.new()
	scene.size = Vector2i(306,270)
	scene.transparent_bg = true
	scene.own_world_3d = true
	scene.render_target_update_mode = SubViewport.UPDATE_ONCE
	box.add_child(scene)
	var asset: Node3D = load(path).instantiate()
	scene.add_child(asset)
	var bounds := AABB()
	for mesh in asset.find_children("*","MeshInstance3D",true,false):
		bounds = bounds.merge(mesh.global_transform * mesh.get_aabb())
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(0.1,bounds.size.length()*1.08)
	camera.position = bounds.get_center()+Vector3(0.75,0.3,1).normalized()*camera.size*2
	camera.look_at(bounds.get_center())
	var light := DirectionalLight3D.new()
	scene.add_child(light)
	light.rotation = camera.rotation
	light.light_energy = 2.0


func _trait_links(keys: Array) -> void:
	for key in keys:
		_action(work.title(key)+"   ›",10,360,_enter.bind("Trait",key))
		y += 41


func _material_source(data: Dictionary, key: String) -> void:
	if is_type: return
	var base = work.values(work.rows[id].parent).get(key,work.properties(kind)[key].default_value)
	var factor = work.values(data.material).get(Design.SCALED[key],1)
	_line("%s × %s  ·  %s  /  %s" % [base,factor,work.title(work.rows[id].parent),work.title(data.material) if data.material else "No material"])
	if key != "mass": return
	_line("Material from "+(work.title(work.origin(id,"material")) if data.material else "no assignment")+"    ·    Base durability "+str(work.values(data.material).get("weapon_durability",work.inherited(id,"durability"))))
	_action("Restore material",10,160,_restore.bind("material")).disabled = not work.customised(id,"material")
	scope.info(self,180,"Restore inherited")
	_action("+ New material",240,154,_enter.bind("Materials",""))
	y += 43


func _redraw_damage(first: int, last: int) -> void:
	# A live change must not replace the spin box while its text field has focus.
	var previous := y
	var start: float = body.get_child(first).position.y
	var end: float = body.get_child(last).position.y
	var suffix := body.get_children().slice(last)
	for child in body.get_children().slice(first,last):
		body.remove_child(child)
		child.queue_free()
	y = int(start)
	WeaponStats.draw_damage(self,Design.damage(work,id))
	var delta := y-int(end)
	for child in suffix:
		body.move_child(child,-1)
		child.position.y += delta
	y = previous+delta
	body.custom_minimum_size.y = y+5


func _penetration_text(entry: Dictionary) -> String:
	var amounts := []
	if entry.percent: amounts.append(_value(entry.percent,"%"))
	if entry.points: amounts.append(_value(entry.points,"pts"))
	return entry.target+" penetration    "+(" and ".join(amounts) if amounts else "None")


func _penetration_report(entries: Dictionary) -> void:
	if entries.is_empty():
		_line("No trait grants penetration. Add or create a trait to ignore some armour or resistance.")
	for key in entries:
		var b := _action(work.title(key)+"   ›",10,227,_enter.bind("Trait",key),"penetration_"+key)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var amount := label(body,Rect2(247,y,346,34),_penetration_text(entries[key]),14,INK)
		amount.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		amount.tooltip_text = amount.text
		y += 42
	_action("Open traits  ›",10,175,open_group.bind("Traits"),"open_traits")
	y += 45


func _requirements() -> void:
	_help("Requirements","Required level and Strength below are separate minimums. Use Add requirement for extra checks or alternatives.",
		"Required blocks equipping. Recommended allows use with a planned penalty. Informational gives advice.",
		"Use Try an example to check a rule. Confirm updates this draft. Save the weapon to keep it.")
	_action("+ Add requirement",10,268,_edit_rule.bind(id,true),"new_requirement").focus_mode = Control.FOCUS_ALL
	var state_rules := Book.Entries.resolve(work,id,"requirements")
	var inherited: Array = state_rules.disabled.filter(func(g): return g.source!=id)
	var undo: Array = requirement_undo.get_or_add(id,[])
	if work.rows[id].fields.has("requirements") and work.rows[id].parent:
		_action("Reset legacy list…",290,235,func():
			_confirm("Restore the inherited list?","This removes the weapon’s own requirements and restores the current type requirements. Cancel to keep this list.",func():
				undo.clear()
				_restore("requirements")))
	elif inherited:
		_action("Restore inherited (%d)" % inherited.size(),290,270,func():
			for grant in inherited:
				Book.Entries.enable(work,id,"requirements",grant.source,grant.id,true)
			requirement_undo[id] = undo.filter(func(t): return t.get("source",id)==id)
			_refresh(),"restore_inherited_requirements")
	y += 44
	var current: Array = work.values(id).requirements
	_pick_one(work.ids("Conditions").filter(func(k): return k not in current),"Link an existing condition…",func(k):
		work.edit_field(id,"requirements",current+[k])
		_refresh())
	if undo:
		_line("No extra requirements remain. Built-in minimums still apply." if not current else "Requirement disabled or removed.",GOLD)
		_action("Undo",10,150,func():
			var ticket: Dictionary = undo.back()
			if ticket.has("owner"):
				if not Book.Entries.undo_remove(work,ticket): return
			else:
				Book.Entries.enable(work,id,"requirements",ticket.source,ticket.id,true)
			undo.pop_back()
			_refresh(),"undo_requirement")
		y += 44
	for grant in state_rules.active:
		var k: String = grant.id
		var source: String = grant.source
		var local: bool = k.begins_with("@") and Book.Local.owner_of(work,k)==id
		var data := work.values(k)
		var setting = state_rules.settings[k].get("requirement_behaviour",data.requirement_behaviour)
		_line(("Local" if local else ("Inherited from "+work.title(source) if source!=id else "Linked"))+"   ·   "+(Book.Conditions.summary(work,data.logic) if data.logic else work.title(k)),INK)
		_choice("rule_"+k,"Requirement behaviour",Gear.REQUIREMENTS,Gear.REQUIREMENTS,setting,func(v):
			Book.Entries.override_value(work,id,"requirements",source,k,"requirement_behaviour",v)
			_refresh())
		if local: _action("Edit",10,145,_edit_rule.bind(k),"rules_"+k)
		elif not k.begins_with("@"): _action("Open shared",10,145,_enter.bind("Definition",k))
		_action("Disable",163,132,func():
			Book.Entries.enable(work,id,"requirements",source,k,false)
			undo.append({"id":k,"source":source})
			_refresh(),"disable_"+k)
		_action("Reset behaviour",303,200,func():
			var base = work.values(k).requirement_behaviour
			if source != id:
				for g in Book.Entries.resolve(work,id,"requirements",true).active:
					if g.id == k and g.source == source: base = g.params.get("requirement_behaviour",base)
			Book.Entries.override_value(work,id,"requirements",source,k,"requirement_behaviour",base)
			_refresh())
		if source==id:
			var remove := _action("",544,45,func():
				var ticket := Book.Entries.remove_local(work,id,"requirements",k)
				if ticket: undo.append(ticket)
				_refresh(),"remove_"+k)
			preload("res://tools/game_lab/row_actions.gd").decorate(remove,true,work.title(k))
		y += 45
	if state_rules.disabled and _fold("disabled_requirements","Disabled requirements (%d)" % state_rules.disabled.size()):
		for grant in state_rules.disabled:
			_action("Restore "+work.title(grant.id),10,580,func():
				Book.Entries.enable(work,id,"requirements",grant.source,grant.id,true)
				requirement_undo[id] = undo.filter(func(t): return t.id!=grant.id)
				_refresh(),"restore_"+grant.id)
			y += 44


func _definition() -> void:
	_back_row()
	if not linked:
		_help("New material","Enter a material name. Adjust its weapon values here or in the Materials editor.")
		_text_input("material_name","New material name",draft_name,func(t): draft_name = t)
		_action("Create material",10,180,func():
			var caption := draft_name.strip_edges()
			if not caption or work.ids("Materials").any(func(m): return work.title(m).nocasecmp_to(caption)==0):
				_warn("Enter a new material name.")
				return
			var k := work.create("Materials",caption)
			if not k: return
			work.edit_field(id,"material",k)
			linked = k
			draft_name = ""
			_refresh())
		y += 46
		return
	var row := work.record(linked)
	var data := work.values(linked)
	heading.text = ModifierNames.title(work,linked)
	var editable := group in ["Materials","Edit definition"]
	if editable:
		_help(row.kind,"Changes stay in your draft until you save. Back returns to the previous page.",
			"Check the scope above before making changes. A local effect belongs to its owner.")
	else:
		scope.preview(self,linked)
	if row.kind=="Conditions":
		_line(Book.Conditions.summary(work,Book.Conditions.expression(work,linked)),INK)
		return
	var advanced := false
	if row.kind=="Effects":
		_bar("What happens")
		for effect_key in ["trigger","condition","target","stat","operation","amount","chance","duration"]:
			if editable: _control(linked,effect_key)
			elif work.properties(row.kind)[effect_key].target_kind:
				if data[effect_key]:
					_action(effect_key.capitalize()+"   ·   "+work.title(data[effect_key]),10,548,_enter.bind("Definition",data[effect_key]))
					y += 42
			else: _line(effect_key.capitalize()+"    "+str(data[effect_key]),INK)
		advanced = _fold("advanced_fx_"+linked,"Advanced settings and editable numbers")
		if not advanced: return
	for key in work.properties(row.kind):
		if key=="weapon_label": continue
		if row.kind=="Effects" and key in ["trigger","condition","target","stat","operation","amount","chance","duration"]: continue
		var spec = work.properties(row.kind)[key]
		if not editable and spec.multiple and spec.target_kind and data[key] is Array:
			for ref in data[key]:
				_action(key.capitalize()+"   ·   "+ModifierNames.title(work,ref),10,558,_enter.bind("Definition",ref))
				y += 40
		if spec.multiple or spec.expression or data[key] is Dictionary: continue
		if editable and row.kind in ["Effects","Conditions","Traits","Skills","Materials","Triggers","Modifiers"]:
			_control(linked,key)
		elif spec.target_kind and data[key]:
			_action(key.capitalize()+"  ·  "+work.title(data[key]),10,558,_enter.bind("Definition",data[key]))
			y += 40
		elif data[key] != spec.default_value or spec.numeric: _line(key.capitalize()+"    "+str(data[key]))
