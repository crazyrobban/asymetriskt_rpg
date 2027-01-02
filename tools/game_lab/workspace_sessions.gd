extends RefCounted
## One route per owner. Keep live specialised controls only when they contain
## private work (e.g. a half-entered number or an unapplied local requirement).
const Book := preload("res://game_data/library.gd")
const Builder := preload("res://tools/game_lab/weapon_builder.gd")
const Conditions := preload("res://tools/game_lab/condition_editor.gd")
const Modifiers := preload("res://tools/game_lab/modifier_editor.gd")
var ui
var desk
var lab
var parked := {}
var places := {}
var back := []
var forward := []
var trail := []
var frozen_list := ""


func setup(host) -> void:
	ui = host
	desk = ui.desk
	lab = ui.lab


func form():
	var b = lab.builder
	if desk.weapon_nav.active and is_instance_valid(b.rule_editor) and b.rule_editor.visible: return b.rule_editor
	if desk.conditions.visible: return desk.conditions
	if desk.modifiers.visible: return desk.modifiers
	return null


func views() -> Dictionary:
	var all := parked.duplicate()
	if desk.weapon_nav.active: all[desk.selected] = lab.builder
	elif form(): all[desk.selected] = form()
	return all


func local_pending(view) -> bool:
	if view is Builder:
		return not view.modifier_edit.is_empty() or (is_instance_valid(view.rule_editor) and view.rule_editor.visible)
	return view is Modifiers or (view is Conditions and (view.field!="" or view.parents or view.picker_key))


func dirty(view) -> bool:
	if local_pending(view): return true
	if view is Conditions: return view.root!=view.opening or view.book.rows!=view.session_start
	return view.work.rows!=view.session_start


func rows() -> Dictionary:
	var data: Dictionary = ui.store.edits()
	var editors := views()
	for id in editors:
		var view = editors[id]
		if view is Builder:
			for key in view.work.rows:
				if view.work.rows[key]!=view.session_start.get(key): data[key] = view.work.rows[key]
		elif view is Conditions and not view.field and not view.parents and view.root!=view.opening:
			for key in view.book.rows:
				if not view.session_start.has(key): data[key] = view.book.rows[key]
			var row: Dictionary = view.draft_row()
			if row: data[id] = row
	return data


func unfinished() -> Array:
	var result := rows().keys()
	var editors := views()
	for id in editors:
		if dirty(editors[id]) and id not in result: result.append(id)
	return result


func location() -> Dictionary:
	var id: String = desk.selected
	if not id or not desk.book.rows.has(id): return {}
	var b = lab.builder
	var weapon: bool = desk.weapon_nav.active
	var page: String = b.group if weapon else desk.section
	var scroll: int = b.scroll.scroll_vertical if weapon else desk.scroll.scroll_vertical
	return {"id":id,"uuid":desk.book.rows[id].uuid,"page":page,"scroll":scroll,
		"trail":trail.duplicate(),"mode":desk.view_mode,"weapon":weapon,"panel":ui.support.current,
		"list_kind":desk.library_nav.list_kind(),"list_offset":desk.list.get_v_scroll_bar().value}


func remember() -> void:
	desk.library_nav.remember()
	var item := location()
	if not item: return
	places[item.uuid] = item
	if not back or back.back()!=item: back.append(item)
	if back.size()>60: back.pop_front()
	forward.clear()


func _replace_form(view) -> void:
	var other
	if view is Conditions:
		other = Conditions.new()
		desk.conditions = other
	else:
		other = Modifiers.new()
		desk.modifiers = other
	lab.put(lab,other,Rect2(0,0,1280,720))


func suspend() -> void:
	ui.get_viewport().gui_release_focus()
	var id: String = desk.selected
	var b = lab.builder
	var view = form()
	if desk.weapon_nav.active:
		var keep := dirty(b)
		var guide = desk.weapon_nav.guide_button
		if keep:
			b.hide()
			parked[id] = b
			b.set_meta("guide_button",guide)
			desk.weapon_nav._detach()
			lab.builder = Builder.new()
			lab.put(lab,lab.builder,Rect2(0,0,1280,720))
			lab.bind_builder()
		else:
			desk.weapon_nav.switching = true
			b.cancel()
			desk.weapon_nav.switching = false
	elif view:
		if dirty(view):
			view.hide()
			parked[id] = view
			_replace_form(view)
		else: view.close()
	ui.support.restore_pin()
	ui.raise_controls()


func browse(kind: String) -> void:
	if kind==desk.category and desk.selected:
		desk.library_nav._show(desk.library_nav.panels.after_category())
		return
	remember()
	suspend()
	trail.clear()
	frozen_list = ""
	desk.library_nav.show_list(kind)
	ui.arrange()


func travel(direction: int) -> void:
	var stack := back if direction<0 else forward
	while stack:
		var target: Dictionary = stack.pop_back()
		var key := Book.Targets.name_for(desk.book,target.uuid)
		if not desk.book.rows.has(key): continue
		var here := location()
		if here: (forward if direction<0 else back).append(here)
		open(key,false,target)
		return


func open(id: String, linked := true, restored := {}, page := "") -> void:
	if not desk.book.rows.has(id): return
	if desk.book.rows[id].kind=="Characters":
		suspend()
		desk.jump(id)
		return
	if id==desk.selected and not restored and not page and (desk.weapon_nav.active or form()):
		desk.library_nav._show(desk.library_nav.panels.after_selection())
		return
	var nav = desk.library_nav
	var previous: String = desk.selected
	var was_weapon: bool = desk.weapon_nav.active
	var section: String = lab.builder.group if was_weapon else desk.section
	var same: bool = desk.category==desk.book.rows[id].kind
	if not restored: remember()
	elif previous: nav.remember()
	if linked and not same and nav.panels.list_pinned and previous and not frozen_list:
		frozen_list = desk.category
		# Keep the original filters while the owner changes.
	suspend()
	var target: Dictionary = restored if restored else places.get(desk.book.rows[id].uuid,{})
	if restored:
		trail = restored.trail.duplicate()
	elif linked:
		if not trail and previous: trail.append(previous)
		if id in trail: trail.resize(trail.find(id))
	else:
		trail.clear()
	if id not in trail: trail.append(id)
	if trail.size()>10: trail.pop_front()
	nav.automatic_selection = false
	desk.category = desk.book.rows[id].kind
	nav.restore_filters(frozen_list if frozen_list else desk.category)
	var preferred_page: String = page if page else target.get("page","Properties")
	if same and previous and not restored and not page: preferred_page = section
	if not same and not target and not page and desk.category=="Weapons": preferred_page = nav.desk.weapon_nav.last_section
	if frozen_list==desk.category or not nav.panels.list_pinned: frozen_list = ""
	desk.choose(id,preferred_page)
	var mode: int = restored.get("mode",nav.panels.after_selection())
	var old = parked.get(id)
	parked.erase(id)
	if old is Builder:
		lab.builder.queue_free()
		lab.builder = old
		desk.weapon_nav.editor = old
		desk.weapon_nav.active = true
		desk.weapon_nav.return_to_details = false
		nav.adapter = desk.weapon_nav
		desk.weapon_nav.guide_button = old.get_meta("guide_button")
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		old.stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		old.background.hide()
		old.show()
		desk.weapon_nav.show_panels(mode)
	elif old:
		if old is Conditions:
			desk.conditions.queue_free()
			desk.conditions = old
		else:
			desk.modifiers.queue_free()
			desk.modifiers = old
		old.show()
		desk.view(mode)
	elif desk.category=="Weapons" and restored.get("weapon",true):
		desk.weapon_nav.open(id,preferred_page,false,mode)
	else:
		desk.view(mode)
		if desk.category=="Conditions": desk.conditions.start(desk)
	if target and not page:
		var area = lab.builder.scroll if desk.weapon_nav.active else desk.scroll
		area.set_deferred("scroll_vertical",target.scroll)
	if restored and restored.get("list_kind","")==nav.list_kind():
		desk.list.get_v_scroll_bar().set_deferred("value",restored.list_offset)
	else: nav.restore_scroll()
	if restored and not ui.support.pin: ui.support.current = restored.panel
	ui.raise_controls()
	ui.arrange()
	ui.refresh(true)


func saved(ids: Array) -> void:
	# Propagate only accepted rows into private books. Never replay a stale snapshot.
	for owner in views():
		var view = views()[owner]
		var copy = view.work if view is Builder or view is Modifiers else view.book
		for id in ids:
			if not desk.baseline.rows.has(id): continue
			if not view is Modifiers:
				# The selection was checked for conflicting copies before persistence.
				view.session_start[id] = desk.baseline.rows[id].duplicate(true)
			copy.rows[id] = desk.baseline.rows[id].duplicate(true)
			if view is Conditions and id==owner and not view.field: view.opening = view.root.duplicate(true)
		if view is Builder and not local_pending(view) and not view.linked:
			view._refresh()
	ui.refresh(true)


func discard(id: String) -> void:
	if parked.has(id):
		parked[id].queue_free()
		parked.erase(id)
	if desk.baseline.rows.has(id): desk.book.rows[id] = desk.baseline.rows[id].duplicate(true)
	else: desk.book.rows.erase(id)
	if id==desk.book.bound or (not desk.book.bound and id==desk.baseline.bound):
		desk.book.bound = desk.baseline.bound
	ui.store.conflicts.erase(id)
	if id==desk.selected:
		if desk.weapon_nav.active: lab.builder.cancel()
		elif form(): form().close()
		desk.redraw_all()
	ui.refresh(true)


func rebase() -> void:
	if desk.conditions.visible and not dirty(desk.conditions):
		desk.conditions.close()
		if desk.book.rows.has(desk.selected): desk.conditions.start(desk)
	for id in views():
		var view = views()[id]
		var copy = view.book if view is Conditions else view.work
		var incoming: Dictionary = desk.baseline.rows.duplicate(true)
		if view is Modifiers: continue
		for key in copy.rows:
			if copy.rows[key]!=view.session_start.get(key): incoming[key] = copy.rows[key]
		copy.rows = incoming
		view.session_start = desk.baseline.rows.duplicate(true)
		if view is Builder and not local_pending(view): view._refresh()
