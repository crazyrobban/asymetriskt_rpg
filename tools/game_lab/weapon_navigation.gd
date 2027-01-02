extends RefCounted
## The existing list and weapon builder share one screen. Browsing by code
## (references, filters and playtest) must never launch a new editing session.
var desk
var editor
var active := false
var return_to_details := false
var pending: Callable
var prompt := ConfirmationDialog.new()
var library_button: Button
var list_button: Button
var guide_button: Button
var previous_mode := 0
var queued := ""


func setup(source, builder) -> void:
	desk = source
	editor = builder
	desk.add_child(prompt)
	prompt.get_ok_button().text = "Save and continue"
	prompt.get_cancel_button().text = "Keep editing"
	prompt.add_button("Discard changes",true,"discard")
	prompt.confirmed.connect(_save_and_continue)
	prompt.canceled.connect(func(): pending = Callable())
	prompt.custom_action.connect(func(action):
		if action == "discard":
			prompt.hide()
			_finish())
	editor.cancelled.connect(func():
		if active: _detach())


func category(kind: String) -> void:
	if active:
		if kind != "Weapons": leave(desk.browse.bind(kind))
		return
	desk.browse(kind)
	if kind == "Weapons" and desk.selected: open(desk.selected)


func create(action: String) -> void:
	if active: leave(_create_after_edit.bind(action,editor.id))
	else: desk.prompt(action)


func _create_after_edit(action: String, id: String) -> void:
	# A filter can hide the edited weapon. Never duplicate a different row.
	if action == "Duplicate" and desk.selected != id: desk.jump(id)
	desk.prompt(action)


func select_row(index: int) -> void:
	if index < 0 or index >= desk.list.item_count: return
	var id: String = desk.list.get_item_metadata(index)
	if desk.category != "Weapons":
		desk.choose(id)
		return
	# A click on a highlighted row can emit only item_clicked. Wait for
	# both signals before rebuilding the list beneath the pointer.
	if not queued: _activate.call_deferred()
	queued = id


func _activate() -> void:
	var id := queued
	queued = ""
	if not desk.visible or desk.category != "Weapons" or id not in desk.keys: return
	if active:
		if editor.id == id: return
		desk.list.deselect_all()
		var current: int = desk.keys.find(editor.id)
		if current >= 0: desk.list.select(current)
		leave(open.bind(id,editor.group))
	else: open(id)


func open(id: String, section := "", from_details := false) -> void:
	if active or not desk.book.rows.has(id): return
	return_to_details = from_details
	if not from_details: desk.choose(id)
	editor.start(desk.book,"Weapons",id)
	if section and section in editor.markers: editor.open_group(section)
	active = true
	editor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	editor.stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	editor.background.hide()
	editor.brand.hide()
	editor.step_label.move_to_front()
	desk.inspector.hide()
	library_button = editor.button(editor.stage,Rect2(10,670,111,39),"",_toggle.bind(true))
	list_button = editor.button(editor.stage,Rect2(129,670,113,39),"",_toggle.bind(false))
	guide_button = editor.button(editor.stage,Rect2(1119,73,137,37),"",_guide)
	guide_button.tooltip_text = "Show field explanations or return to your previous layout."
	var tools: Button = editor.button(editor.stage,Rect2(250,670,131,39),"Library tools",func(): leave(_tools.bind(editor.id)))
	tools.tooltip_text = "Inspect this weapon, undo changes, review drafts or publish."
	for b in [library_button,list_button,guide_button,tools]: b.focus_mode = Control.FOCUS_ALL
	_layout()


func _tools(id: String) -> void:
	if desk.selected != id: desk.jump(id)
	elif not return_to_details:
		desk.section = "Properties"
		desk.details()


func leave(next: Callable) -> void:
	if not active or prompt.visible: return
	editor.get_viewport().gui_release_focus()
	if editor.modifier_edit:
		editor._warn("Confirm or cancel the open value before switching.")
		return
	pending = next
	if editor.work.rows == editor.live.rows:
		_finish()
		return
	prompt.title = "Unsaved weapon changes"
	prompt.dialog_text = "Save changes to "+editor.work.title(editor.id)+" before leaving?"
	if editor.scope.pending_names:
		prompt.dialog_text += "\nIncludes shared changes to "+", ".join(editor.scope.pending_names)+"."
	prompt.popup_centered(Vector2i(565,185))


func _save_and_continue() -> void:
	editor._save()
	# Success emits applied synchronously. Invalid drafts stay in the editor.
	if active: pending = Callable()


func _finish() -> void:
	var next := pending
	pending = Callable()
	editor.cancel()
	if next.is_valid(): next.call()


func _detach() -> void:
	active = false
	editor.mouse_filter = Control.MOUSE_FILTER_STOP
	editor.stage.mouse_filter = Control.MOUSE_FILTER_STOP
	editor.background.show()
	desk.inspector.show()
	desk.redraw_all()


func saved(id: String) -> void:
	var section: String = editor.group
	var next := pending
	pending = Callable()
	_detach()
	if next.is_valid():
		next.call()
		return
	if return_to_details:
		desk.refresh_status("Saved to the project library. Publish separately to update the game.")
		return
	# A rename or a change of weapon type can invalidate the current filter.
	if not desk._matches_gear(id): desk.jump(id)
	open(id,section)
	editor.notice.text = "Saved to the project library. Publish separately to update the game."


func _toggle(library: bool) -> void:
	desk.view([1,0,3,2][desk.view_mode] if library else [3,2,1,0][desk.view_mode])
	_layout()


func _guide() -> void:
	if desk.view_mode == 2: desk.view(previous_mode)
	else:
		previous_mode = desk.view_mode
		desk.view(2)
	_layout()


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _layout() -> void:
	desk.guidance.hide()
	var left: int = desk.inspector.position.x
	var full := left == 0
	var width := 164 if left>300 else 237
	var start := left+width+4
	var end := 919 if full else 1278
	var mid := int((start+end-624)/2.0)
	_place(editor.top_bar,Rect2(677,0,603,54))
	_place(editor.scope.badge,Rect2(688,1,470,27))
	_place(editor.scope.detail,Rect2(688,27,470,24))
	_place(editor.scope.info_button,Rect2(1175,8,90,37))
	_place(editor.bottom_bar,Rect2(0,660,1280,60))
	_place(editor.notice,Rect2(395,662,482,55))
	_place(editor.menu_panel,Rect2(left,56,width,602))
	_place(editor.menu,Rect2(left+3,63,width-6,539))
	var pages: Control = editor.menu.get_child(0)
	pages.custom_minimum_size.x = width-24
	for item in pages.get_children():
		item.size.x = width-27
		if item is Button:
			item.clip_text = true
			item.add_theme_font_size_override("font_size",12 if width<200 else 13)
	_place(editor.scope.shared_button,Rect2(left+5,609,width-10,40))
	editor.scope.shared_button.add_theme_font_size_override("font_size",12 if width<200 else 14)
	editor.scope.shared_button.clip_text = true
	_place(editor.body_panel,Rect2(start,56,end-start,602))
	_place(editor.step_label,Rect2(mid+10,62,450,26))
	editor.step_label.add_theme_color_override("font_color",editor.MINT)
	editor.step_label.add_theme_font_size_override("font_size",13)
	_place(editor.heading,Rect2(mid+10,86,451,39))
	editor.heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(editor.scroll,Rect2(mid,131,624,516))
	_place(guide_button,Rect2(end-150,74,137,37))
	editor.guide.visible = full
	guide_button.text = "Restore panels" if full else "Field guide  ›"
	library_button.text = "‹  Library" if desk.side.visible else "Library  ›"
	list_button.text = "‹  Weapons" if desk.column.visible else "Weapons  ›"
