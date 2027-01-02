extends "res://tools/game_lab/weapon_effects.gd"
## A source supplies assignments. Slot policy and grants stay on their owners.


func _moveset_source() -> void:
	var row: Dictionary = work.rows[id]
	var follows: bool = row.fields.get("moveset",row.parent)!=""
	_bar("Moveset")
	var toggle := CheckBox.new()
	toggle.text = "Follow a reusable moveset" if is_type else "Inherit skill assignments"
	toggle.button_pressed = follows
	put(body,toggle,Rect2(10,y,310,35))
	fields.inherit_moveset = toggle
	toggle.toggled.connect(func(on):
		toggle.set_pressed_no_signal(follows)
		if not on:
			Book.Assignments.detach(work,id)
			_refresh()
		elif not is_type: _follow_moveset("")
		else: fields.moveset.show_popup())
	var sources := work.ids("Movesets")
	toggle.disabled = is_type and not sources and not follows
	_action("Save as reusable moveset",337,255,_save_moveset,"save_moveset").disabled = not Book.Assignments.snapshot(work,id)
	y += 42
	var keys := sources.duplicate()
	var names := sources.map(work.title)
	if not is_type:
		keys.push_front("@type")
		names.push_front("Weapon type · "+work.title(row.parent))
	if not follows:
		keys.push_front("")
		names.push_front("Local assignments")
	var choice := _choice("moveset","Take assignments from",keys,names,row.fields.get("moveset","" if is_type else "@type"),func(key):
		if key: _follow_moveset("" if key=="@type" else key))
	if not follows: choice.set_item_disabled(0,true)
	_line("Edits here affect this "+("type" if is_type else "weapon")+" only. Turning inheritance off keeps the current assignments." if follows else "These assignments stay here even when the source changes.")
	for issue in Book.Assignments.issues(work,id): _issue("Error",issue,"Moveset")


func _follow_moveset(source: String) -> void:
	var apply := func(keep: bool):
		var accepted := Book.Assignments.follow(work,id,source,keep)
		_refresh()
		if not accepted: _warn("Cannot use these assignments. "+work.error)
	if not work.rows[id].moves:
		apply.call(true)
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Follow "+work.title(source if source else work.rows[id].parent)+"?"
	dialog.dialog_text = "Keep your different assignments here, or clear them to use every assignment from the source. Slot settings stay the same."
	dialog.ok_button_text = "Keep my changes"
	dialog.add_button("Use all from source",true,"restore")
	dialog.confirmed.connect(apply.bind(true))
	dialog.custom_action.connect(func(_action_key):
		dialog.hide()
		apply.call(false))
	dialog.canceled.connect(_refresh)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered()


func _save_moveset() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Save as reusable moveset"
	dialog.ok_button_text = "Create draft"
	var form := VBoxContainer.new()
	var info := Label.new()
	info.text = "Include skills and animation overrides. Keep the current source unchanged."
	form.add_child(info)
	var input := LineEdit.new()
	input.placeholder_text = "Name the moveset"
	input.max_length = 55
	form.add_child(input)
	dialog.get_ok_button().disabled = true
	input.text_changed.connect(func(value):
		dialog.get_ok_button().disabled = value.strip_edges().is_empty() or work.ids("Movesets").any(func(k): return work.title(k).nocasecmp_to(value.strip_edges())==0))
	dialog.confirmed.connect(func():
		var created := Book.Assignments.save_as(work,id,input.text)
		_refresh()
		if created: notice.text = work.title(created)+" created. Select it in Unfinished to save it."
		else: _warn("Check the moveset name and resolve incompatible assignments first."))
	dialog.add_child(form)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered()
	input.grab_focus()


func _skills_page() -> void:
	_help("Attack slots","The moveset supplies default attacks. A local assignment changes this weapon only. Disable a slot to keep its choice for later.",
		"An optional condition controls when an enabled slot is available. Playtest checks are planned.",
		"Granting a skill makes it available without equipping it. Other actions such as parry keep their existing moveset entries.")
	var data := work.values(id)
	var slots := work.slots(id,true)
	var off := []
	var records := []
	for key in Slots:
		var skill: String = slots.get(key,{}).get("skill","")
		records.append({"key":key,"criteria":{"Availability":data["slot_"+key],"Assignment":"Assigned" if skill else "Empty"},
			"search":Slots[key]+" "+work.title(skill)})
	var matches := _search_list("skills",records,"Find a slot or assigned skill")
	_bar("Core attacks    %d of %d" % [matches.size(),Slots.size()])
	for slot in matches:
		if data["slot_"+slot]=="Disabled": off.append(slot)
		else: _slot(slot,data,slots)
	if off and (list_filters.skills.active() or _fold("off_slots","Disabled slots  ("+str(off.size())+")")):
		for slot in off: _slot(slot,data,slots)
	_bar("Additional granted skills")
	var used: Array = data.grants.duplicate()
	for k in data.traits:
		for skill in work.values(k).grants:
			if skill not in used: used.append(skill)
	fields.grant_skill = _pick_one(work.ids("Skills").filter(func(k): return k not in used),"+ Grant skill",func(k):
		work.edit_field(id,"grants",data.grants+[k])
		_refresh())
	for skill in used:
		var sources := []
		for g in Book.Entries.resolve(work,id,"grants").active:
			if g.id == skill: sources.append(work.title(g.source))
		for k in data.traits:
			if skill in work.values(k).grants: sources.append(work.title(k))
		_action(work.title(skill),10,324,_enter.bind("Definition",skill))
		_action("Remove grant",350,161,func():
			var next: Array = data.grants.duplicate()
			next.erase(skill)
			work.edit_field(id,"grants",next)
			_refresh()).disabled = skill not in data.grants
		y += 39
		_line(", ".join(sources))
	for g in Book.Entries.resolve(work,id,"grants").disabled:
		_action("Restore "+work.title(g.id),10,450,func():
			Book.Entries.enable(work,id,"grants",g.source,g.id,true)
			_refresh())
		y += 40
	_bar("Other actions")
	for slot in slots:
		if slot in Slots: continue
		var m: Dictionary = slots[slot]
		_action(work.title(m.skill),10,265,_enter.bind("Definition",m.skill))
		_action("Restore" if m.removed else "Remove",316,145,func():
			if m.removed: work.rows[id].moves.erase(slot)
			else: work.rows[id].moves.get_or_add(slot,{}).removed=true
			_refresh()).disabled = m.removed and m.source!=id
		y += 40


func _slot(slot: String, data: Dictionary, slots: Dictionary) -> void:
	var field := "slot_"+slot
	var setting: String = data[field]
	var entry: Dictionary = slots.get(slot,{})
	var current: String = "" if entry.get("suppressed",false) else entry.get("skill","")
	var moves: Dictionary = work.rows[id].moves
	var line: String = Slots[slot]+"    /    "+(work.title(current) if current else "Empty")
	if setting != "Enabled": line += "    ·    "+setting
	if moves.has(slot) or work.customised(id,field): line += "   •"
	if not _fold("open_"+slot,line): return
	_line("Skill from "+work.title(entry.get("source",""))+"   ·   Availability from "+(work.title(work.origin(id,field)) if work.origin(id,field) else "default"))
	var toggle := CheckBox.new()
	toggle.text = "Enabled"
	toggle.button_pressed = setting=="Enabled"
	toggle.toggled.connect(func(on): _set_value(id,field,"Enabled" if on else "Disabled"))
	put(body,toggle,Rect2(10,y,250,35))
	fields[field] = toggle
	y += 40
	_control(id,"unlock_"+slot,"Availability condition")
	var allowed := [""]
	var unavailable := []
	for candidate in work.ids("Skills"):
		var reason := Design.skill_issue(work,id,slot,candidate)
		if reason: unavailable.append(work.title(candidate)+"   ·   "+reason)
		else: allowed.append(candidate)
	if current and current not in allowed:
		_issue("Warning",Design.skill_issue(work,id,slot,current),work.title(current))
		allowed.append(current)
	_choice("skill_"+slot,"Default skill",allowed,["Empty"]+allowed.slice(1).map(work.title),current,func(next):
		_choose_skill(slot,next))
	_action("Reset availability",10,176,func():
		work.reset_field(id,field)
		work.reset_field(id,"unlock_"+slot)
		_refresh(),"reset_state_"+slot).disabled = not work.customised(id,field) and not work.customised(id,"unlock_"+slot)
	_action("Reset assignment",194,178,func():
		moves.erase(slot)
		_refresh(),"reset_slot_"+slot).disabled = not moves.has(slot)
	_action("Open skill",383,145,_enter.bind("Definition",current)).disabled = not current
	y += 43
	if unavailable and _fold("unavailable_"+slot,"Unavailable skills   ("+str(unavailable.size())+")"):
		for msg in unavailable: _line(msg)


func _assign_slot(slot: String, skill: String, pool := {}) -> void:
	var moves: Dictionary = work.rows[id].moves
	moves.erase(slot)
	var base: Dictionary = work.slots(id,true).get(slot,{})
	if skill:
		if pool: moves[slot] = pool.duplicate(true)
		elif base.get("skill","")!=skill or base.get("suppressed",false): moves[slot] = {"skill":skill}
	elif base: moves[slot] = {"removed":true}


func _choose_skill(slot: String, skill: String) -> void:
	var active := work.slots(id)
	var assignments := Book.Assignments.snapshot(work,id)
	for other in active:
		if not skill or other == slot or active[other].skill != skill: continue
		var old: String = active.get(slot,{}).get("skill","")
		var can_swap: bool = old != "" and other in Slots and not Design.skill_issue(work,id,other,old)
		var dialog := ConfirmationDialog.new()
		dialog.title = "Skill already assigned"
		dialog.dialog_text = "%s is in %s. Moving it here will leave that slot empty.\nCurrent choice: %s" % [work.title(skill),Slots.get(other,other),work.title(old)]
		dialog.ok_button_text = "Move here"
		add_child(dialog)
		dialog.confirmed.connect(func():
			_assign_slot(other,"")
			_assign_slot(slot,skill,assignments[other]))
		if can_swap:
			dialog.add_button("Swap skills",true,"swap")
			dialog.custom_action.connect(func(_a):
				_assign_slot(other,old,assignments[slot])
				_assign_slot(slot,skill,assignments[other])
				dialog.hide())
		dialog.visibility_changed.connect(func():
			if not dialog.visible:
				dialog.queue_free()
				_refresh.call_deferred())
		dialog.popup_centered()
		return
	_assign_slot(slot,skill)
	_refresh()
