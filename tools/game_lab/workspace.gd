extends "res://tools/combat_lab_beta/chrome.gd"
## Shared actions and navigation for Game Data. Forms own their fields only.
const Book := preload("res://game_data/library.gd")
const Builder := preload("res://tools/game_lab/weapon_builder.gd")
const Conditions := preload("res://tools/game_lab/condition_editor.gd")
var store := preload("res://tools/game_lab/workspace_store.gd").new()
var sessions := preload("res://tools/game_lab/workspace_sessions.gd").new()
var layout := preload("res://tools/game_lab/workspace_layout.gd").new()
var support := preload("res://tools/game_lab/workspace_support.gd").new()
var review := preload("res://tools/game_lab/workspace_review.gd").new()
var desk
var lab
var bar: Panel
var footer: Panel
var global_bar: Panel
var ready_for_input := false
var resume_on_return := ""
var commands := {}
var more := PopupMenu.new()
var project := PopupMenu.new()
var preferences := PopupMenu.new()
var path: Button
var path_menu := PopupMenu.new()
var state: Label
var scope: Label
var message: Label
var feedback := ""
var feedback_until := 0
var next_refresh := 0
var signature := ""
var last_form
var saving := false
var show_tips := true
var status_filter := 0
var check_files := false


func setup(source) -> void:
	lab = source
	desk = lab.desk
	desk.workspace = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	store.setup(desk)
	sessions.setup(self)
	layout.setup(self)
	global_bar = surface(Rect2(677,0,603,54),Color("0c1926"))
	bar = surface(Rect2(68,55,1210,70))
	footer = surface(Rect2(0,660,1280,60))
	global_bar.name = "WorkspaceActions"
	_act(global_bar,"unfinished","Unfinished  0",6,161,review.open.bind(false))
	_act(global_bar,"work","Work",172,100,work.bind(false))
	_act(global_bar,"project","Project  ▾",278,117,popup.bind("project",project))
	_act(global_bar,"settings","View  ▾",401,94,popup.bind("settings",preferences))
	_act(global_bar,"focus","Focus",501,94,focus)
	_act(bar,"previous","‹",6,34,sessions.travel.bind(-1),"Back  ·  Alt + Left")
	_act(bar,"forward","›",43,34,sessions.travel.bind(1),"Forward  ·  Alt + Right")
	path = _act(bar,"path","",82,270,breadcrumbs)
	path.alignment = HORIZONTAL_ALIGNMENT_LEFT
	state = label(bar,Rect2(10,40,690,25),"",13,MINT)
	scope = label(bar,Rect2(600,40,530,25),"",13,GOLD)
	scope.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_act(bar,"info","Information",0,108,support.toggle.bind("Information"))
	_act(bar,"changes","Changes",0,99,support.toggle.bind("Changes"))
	_act(bar,"problems","Problems",0,105,support.toggle.bind("Problems"))
	_act(bar,"work_entry","Reminders",0,112,support.toggle.bind("Reminders"))
	_act(bar,"more","•••",0,45,popup.bind("more",more),"More actions")
	_act(footer,"about","About",12,146,desk.library_nav.show_about,"About this category  ·  F1")
	_act(footer,"tools","Library tools",167,120,tools)
	message = label(footer,Rect2(299,0,464,60),"",13,DIM)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_act(footer,"discard","Discard",764,113,discard)
	_act(footer,"save","Save draft",887,150,save_active,"Save this definition  ·  Ctrl + S")
	_act(footer,"complete","Save as complete",1049,215,confirm_complete)
	tint(commands.save,true)
	for menu in [project,preferences,more,path_menu]: add_child(menu)
	for item in ["Save selected edits…","Review external changes…","Review publication…","Backups and import…"]:
		project.add_item(item)
	project.index_pressed.connect(project_action)
	for item in ["Show suggestions","Show editor menu","Show field guide"]:
		preferences.add_check_item(item)
		preferences.set_item_checked(preferences.item_count-1,true)
	preferences.add_separator("Filter entry lists")
	for item in ["All entries","Drafts","Complete","Unpublished changes"]:
		preferences.add_radio_check_item(item)
	preferences.set_item_checked(4,true)
	preferences.index_pressed.connect(setting)
	more.id_pressed.connect(more_action)
	path_menu.index_pressed.connect(func(i): sessions.open(path_menu.get_item_metadata(i)))
	support.setup(self)
	review.setup(self)
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(review.close_requested)
	get_window().focus_entered.connect(func(): check_files = true)
	ready_for_input = true
	arrange()


func _act(parent: Control, key: String, caption: String, x: int, w: int, action: Callable, tip := "") -> Button:
	var b := button(parent,Rect2(x,11 if parent==footer else (9 if parent==global_bar else 5),w,38 if parent==footer else 35),caption,action)
	b.name = key
	b.clip_text = true
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = tip if tip else caption
	b.add_theme_font_size_override("font_size",13)
	commands[key] = b
	return b


func position_bar(x: int,w: int) -> void:
	layout.place(bar,x,55,w,70)
	var end := w-6
	for key in ["more","work_entry","problems","changes","info"]:
		end -= int(commands[key].size.x)+4
		commands[key].position.x = end
	path.size.x = end-87
	state.size.x = w*0.57
	scope.position.x = state.size.x+10
	scope.size.x = w-scope.position.x-10
	footer_buttons(false,false)


func footer_buttons(shared: bool,condition: bool) -> void:
	for child in footer.get_children(): child.visible = not condition or child==commands.complete
	footer.self_modulate.a = 0 if condition else 1
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE if condition else Control.MOUSE_FILTER_STOP
	commands.complete.visible = not condition or shared


func arrange() -> void:
	if not ready_for_input: return
	layout.arrange()


func raise_controls() -> void:
	move_to_front()
	var form = sessions.form()
	if form and form.get_parent()==lab:
		form.move_to_front()
		move_to_front()


func resume_editor() -> void:
	var id := resume_on_return
	resume_on_return = ""
	if desk.book.rows.has(id):
		var place: Dictionary = sessions.places.get(desk.book.rows[id].uuid,{})
		desk.selected = ""
		sessions.open(id,false,place)


func blocked() -> bool:
	for view in [desk.work_board,desk.publication,desk.selections,desk.stacking,desk.formulas,desk.transfer,lab.armour_builder]:
		if view.visible: return true
	return lab.builder.visible and not desk.weapon_nav.active


func _process(_dt: float) -> void:
	if not ready_for_input: return
	visible = desk.visible and not desk.characters and not blocked()
	if check_files:
		check_files = false
		if store.detect(): commands.project.text = "Review disk"
	if not visible: return
	var form = sessions.form()
	if form!=last_form or (form and form.visible):
		if form!=last_form:
			last_form = form
			layout.preview_only = false
			raise_controls()
		arrange()
	if Time.get_ticks_msec()<next_refresh: return
	next_refresh = Time.get_ticks_msec()+300
	refresh()


func notify_user(words: String) -> void:
	feedback = words
	feedback_until = Time.get_ticks_msec()+6000
	desk.refresh_status(words)
	message.text = words
	message.tooltip_text = words
	if sessions.form():
		var form = sessions.form()
		if form is Conditions: form.message.text = words
		else: form.summary.text = words


func refresh(force := false) -> void:
	if not ready_for_input: return
	var id: String = desk.selected
	var form = sessions.form()
	var dirty := sessions.unfinished()
	var count := dirty.size()+int(desk.book.npcs!=desk.baseline.npcs)
	commands.unfinished.text = "Unfinished  "+str(count)
	commands.work.text = "Work  "+str(Book.Work.list(desk.book).size())
	commands.project.text = "Review disk" if store.review_needed or store.conflicts else "Project  ▾"
	commands.previous.disabled = sessions.back.is_empty()
	commands.forward.disabled = sessions.forward.is_empty()
	var key := str([id,desk.view_mode,desk.weapon_nav.active,form,support.current,support.expanded,desk.library_nav.content_left,desk.characters,desk.library_nav.step])
	if force or signature!=key:
		signature = key
		arrange()
	if not id or not desk.book.rows.has(id) or desk.characters or not bar.visible: return
	if not sessions.trail or sessions.trail.back()!=id: sessions.trail = [id]
	var labels := []
	for dest in sessions.trail:
		if desk.book.rows.has(dest): labels.append(desk.book.title(dest))
	path.text = "  ›  ".join(labels.slice(-3))+"  ▾"
	path.tooltip_text = "  ›  ".join(labels)
	var status := "New draft"
	var uuid: String = desk.book.rows[id].uuid
	if desk.publication.service.drafts.has(uuid):
		var service = desk.publication.service
		status = "Complete" if service.inspection(uuid).state=="Confirmed" else "Draft"
		status += "   ·   "+{"Draft":"Unpublished","Modified":"Unpublished changes"}.get(service.status(uuid),service.status(uuid))
	var local: bool = form and (not form is Conditions or form.field or form.scope_note)
	var b = lab.builder
	var owner: String = desk.book.title(id)
	var active_scope: String = "Local to "+owner if local else desk.category+"   ·   "+owner
	if desk.weapon_nav.active and not form: active_scope = b.scope.badge.text
	state.text = active_scope+("   •   Unsaved" if id in dirty else "")
	state.tooltip_text = state.text
	scope.text = "Project conflict" if store.conflicts.has(id) else status
	scope.tooltip_text = scope.text
	commands.about.text = "About "+desk.category.to_lower()
	commands.changes.text = "Changes "+str(support.diff(id).size())
	commands.work_entry.text = "Reminders "+str(Book.Work.list(desk.book,id).size())
	support.update(force)
	commands.problems.text = "Problems "+str(support.problems.size())
	for name in ["Information","Changes","Problems","Reminders"]:
		tint(commands[{"Reminders":"work_entry","Information":"info"}.get(name,name.to_lower())],support.current==name)
	if desk.weapon_nav.active and b.modifier_edit:
		message.text = "Confirm the modifier to apply it to this draft, or cancel the edit."
		message.tooltip_text = message.text
	elif Time.get_ticks_msec()>feedback_until:
		message.text = "Save to the project. Publish separately."
		if desk.weapon_nav.active and b.notice.text: message.text = b.notice.text
		if sessions.frozen_list: message.text = "Pinned list · "+sessions.frozen_list+"     Editing · "+desk.category
		elif desk.selected not in desk.keys and desk.column.visible: message.text = "Filters hide this entry. Use More → Clear filters."
		message.tooltip_text = message.text
	commands.tools.visible = desk.weapon_nav.active or desk.category=="Conditions"
	commands.discard.disabled = not id in dirty
	var pending: bool = desk.weapon_nav.active and b.modifier_edit
	commands.save.disabled = pending or saving
	commands.complete.disabled = pending or saving or local
	commands.save.tooltip_text = "Apply or cancel the open modifier first." if pending else "Save draft  ·  Ctrl + S"
	commands.complete.tooltip_text = "Apply or cancel the open modifier first." if pending else "Review and confirm this definition without publishing."


func focus() -> void:
	if not bar.visible: return
	if layout.focus_mode<0:
		layout.focus_mode = desk.view_mode
		desk.library_nav._show(2)
	else:
		desk.library_nav._show(layout.focus_mode)
		layout.focus_mode = -1
	commands.focus.text = "Restore" if layout.focus_mode>=0 else "Focus"


func breadcrumbs() -> void:
	path_menu.clear()
	for id in sessions.trail:
		if not desk.book.rows.has(id): continue
		path_menu.add_item(desk.book.title(id))
		path_menu.set_item_metadata(path_menu.item_count-1,id)
	popup("path",path_menu)


func popup(key: String, menu: PopupMenu) -> void:
	if menu==more:
		more.clear()
		for item in ["Calculation","Clear filters","Undo","Redo","Review publication…","Rename…","Duplicate…","Delete…","Review saved values…","Preview","Tuning"]:
			more.add_item(item)
		for index in [2,3]:
			more.set_item_disabled(index,not history_safe(index==2))
		more.set_item_disabled(8,not desk.baseline.rows.has(desk.selected) or desk.selected in sessions.unfinished())
		for index in [5,6,7]:
			more.set_item_disabled(index,desk.selected in sessions.unfinished() or sessions.form()!=null)
	menu.reset_size()
	var corner: Vector2 = commands[key].global_position+Vector2(0,39)
	menu.popup(Rect2i(Vector2i(corner),Vector2i.ZERO))


func setting(i: int) -> void:
	if i>=4:
		status_filter = i-4
		for option in range(4,8): preferences.set_item_checked(option,i==option)
		commands.settings.text = "Filtered ▾" if status_filter else "View  ▾"
		desk.populate()
		return
	preferences.set_item_checked(i,not preferences.is_item_checked(i))
	match i:
		0: show_tips = preferences.is_item_checked(i)
		1: layout.menu_closed = not preferences.is_item_checked(i)
		2: layout.guide_closed = not preferences.is_item_checked(i)
	arrange()
	refresh(true)


func project_action(i: int) -> void:
	match i:
		0: review.open(false)
		1: review.external()
		2: publication_review()
		3: desk._backups()


func more_action(i: int) -> void:
	match i:
		0: support.toggle("Calculation")
		1:
			setting(4)
			desk.query = ""
			desk.search.text = ""
			desk.grip_filter.select(0)
			desk.combat_filter.select(0)
			desk.motion_filter.select(0)
			desk.weapon_filter_id = ""
			desk.armour_choices.clear()
			desk.populate()
		2,3:
			if history_safe(i==2): desk.history(i==2)
		4: publication_review()
		5,6,7:
			if desk.weapon_nav.active: desk.weapon_nav.leave(func(): more_action(i))
			elif i==7: desk.erase_record()
			else: desk.prompt("Rename" if i==5 else "Duplicate")
		8:
			if desk.baseline.rows.has(desk.selected) and desk.selected not in sessions.unfinished():
				desk.publication.dialog.review_values([desk.baseline.rows[desk.selected].uuid],false,true)
		9: lab.go(8)
		10: lab.go(5)


func publication_review() -> void:
	if store.detect() or store.conflicts:
		review.external()
	elif sessions.unfinished() or desk.book.npcs!=desk.baseline.npcs:
		notify_user("Save or discard unfinished edits before publication.")
		review.open()
	else: desk.publish()


func history_safe(older: bool) -> bool:
	if not desk.selected or sessions.form() or desk.weapon_nav.active: return false
	var stack: Array = desk.book.past if older else desk.book.future
	if not stack or stack.back().npcs!=desk.book.npcs or stack.back().bound!=desk.book.bound: return false
	var rows: Dictionary = stack.back().rows
	if not rows.has(desk.selected) or rows.size()!=desk.book.rows.size(): return false
	for id in rows:
		if id!=desk.selected and rows[id]!=desk.book.rows.get(id): return false
	return true


func work(filtered: bool) -> void:
	desk.work_board.open(desk,desk.selected if filtered else "")


func tools() -> void:
	if desk.weapon_nav.active:
		desk.weapon_nav.leave(desk.weapon_nav._tools.bind(desk.selected))
	elif desk.conditions.visible:
		if sessions.dirty(desk.conditions): notify_user("Save or discard this condition before opening Library tools.")
		else: desk.conditions.close()


func discard() -> void:
	var id: String = desk.selected
	desk.ask("Discard changes?", "Discard changes to "+desk.book.title(id)+" including unfinished local components?",sessions.discard.bind(id))


func confirm_complete() -> void:
	desk.ask("Save as complete?", "Save "+desk.book.title(desk.selected)+" and confirm all its current values, including defaults? This does not publish it.",save_active.bind(true))


func save_active(complete := false) -> void:
	if saving or not desk.selected: return
	get_viewport().gui_release_focus()
	var form = sessions.form()
	if form:
		if not form is Conditions or form.scope_note or form.field or form.parents:
			form.commit()
			return
		if form.picker_key:
			notify_user("Finish the open requirement first.")
			return
		var issue: String = Book.Conditions.problem(form.book,form.root)
		if issue:
			notify_user(issue)
			return
	if desk.weapon_nav.active and lab.builder.modifier_edit:
		notify_user("Apply or cancel the open modifier first.")
		return
	save_ids([desk.selected],complete)


func save_ids(ids: Array,complete := false, npcs := false) -> bool:
	if saving: return false
	var selected := {}
	var drafts := sessions.rows()
	var views := sessions.views()
	for owner in views:
		var view = views[owner]
		if view is Builder:
			for id in ids:
				if view.work.rows.get(id)!=view.session_start.get(id) and desk.book.rows.get(id)!=view.session_start.get(id) and desk.book.rows.get(id)!=desk.baseline.rows.get(id) and desk.book.rows.get(id)!=view.work.rows.get(id):
					notify_user("Conflicting edits to "+desk.book.title(id)+". Review both drafts before saving.")
					return false
			# A property-backed stat is an internal binding, not a second authored definition.
			for id in ids:
				if not view.work.rows.has(id): continue
				for key in view.work.links(id):
					if view.work.rows.has(key) and not desk.baseline.rows.has(key) and Book.Owners.builtin(view.work,key):
						selected[key] = view.work.rows[key]
	for id in ids:
		if views.has(id) and sessions.local_pending(views[id]):
			notify_user("Finish the local edit on "+desk.book.title(id)+" before saving.")
			return false
		if not drafts.has(id) and not desk.book.rows.has(id): return false
		selected[id] = drafts.get(id,desk.book.rows.get(id))
		if views.has(id) and views[id] is Conditions:
			var c = views[id]
			var error: String = Book.Conditions.problem(c.book,c.root)
			if error:
				notify_user(error)
				return false
			selected[id] = c.draft_row()
		if views.has(id) and views[id] is Builder:
			var error: String = views[id]._name_error(selected[id].title)
			if error:
				notify_user(error)
				return false
	saving = true
	var result := store.save(selected,complete,npcs)
	saving = false
	if not result:
		notify_user(store.issue)
		if store.detect(): review.external()
		return false
	sessions.saved(selected.keys())
	desk.redraw_all()
	arrange()
	notify_user("Saved as complete. Publication is unchanged." if complete else "Draft saved. Publication is unchanged.")
	return true


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo: return
	if get_viewport().gui_get_focus_owner() is LineEdit and event.keycode in [KEY_Z,KEY_Y]: return
	if get_viewport().gui_get_focus_owner() is TextEdit and event.keycode in [KEY_Z,KEY_Y]: return
	if event.alt_pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		sessions.travel(-1 if event.keycode==KEY_LEFT else 1)
	elif event.keycode==KEY_ESCAPE and support.current: support.close()
	elif event.keycode==KEY_F1 and not desk.library_nav.in_library(): desk.library_nav.show_about()
	elif event.ctrl_pressed or event.meta_pressed:
		match event.keycode:
			KEY_S:
				if event.shift_pressed: review.open(false)
				elif bar.visible: save_active()
			KEY_F:
				if not bar.visible and not desk.column.visible: return
				if not desk.column.visible: desk.library_nav._toggle(false)
				desk.search.grab_focus()
				desk.search.select_all()
			KEY_N:
				if desk.column.visible or bar.visible: desk.library_nav.create("New")
			KEY_Z,KEY_Y:
				var undo: bool = event.keycode==KEY_Z and not event.shift_pressed
				if history_safe(undo): desk.history(undo)
			_: return
	else: return
	get_viewport().set_input_as_handled()
