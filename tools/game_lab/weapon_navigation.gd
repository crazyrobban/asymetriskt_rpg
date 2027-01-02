extends RefCounted
## Embedded weapon editor adapter. The Library owns the shared panels and list.
var desk
var editor
var active := false
var switching := false
var return_to_details := false
var pending: Callable
var prompt := ConfirmationDialog.new()
var guide_button: Button
var last_section := ""
var previous_mode := -1


func setup(source, builder) -> void:
	desk = source
	editor = builder
	desk.library_nav.routes["weapon"] = _open_selected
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
		if active:
			_detach()
			if not return_to_details and not switching: desk.library_nav.show_list("Weapons"))


func current_id() -> String:
	return editor.id


func switch_to(id: String) -> void:
	leave(open.bind(id,editor.group,false,-1,desk.list.get_v_scroll_bar().value))


func _open_selected(id: String) -> void:
	open(id,last_section)


func create(action: String) -> void:
	if active: leave(_create_after_edit.bind(action,editor.id))
	else: desk.prompt(action)


func _create_after_edit(action: String, id: String) -> void:
	if action == "New": desk.library_nav.show_list("Weapons")
	# A filter can hide the edited weapon. Never duplicate a different row.
	if action == "Duplicate" and desk.selected != id: desk.jump(id)
	desk.prompt(action)


func open(id: String, section := "", from_details := false, mode := -1, offset := -1.0) -> void:
	if active or not desk.book.rows.has(id): return
	return_to_details = from_details
	if offset < 0: offset = desk.list.get_v_scroll_bar().value
	if not from_details: desk.choose(id)
	desk.list.get_v_scroll_bar().set_deferred("value",offset)
	editor.start(desk.book,"Weapons",id)
	if section and section in editor.markers: editor.open_group(section)
	active = true
	desk.library_nav.adapter = self
	editor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	editor.stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	editor.background.hide()
	editor.brand.hide()
	editor.step_label.move_to_front()
	desk.inspector.hide()
	guide_button = editor.button(editor.stage,Rect2(1119,73,137,37),"",_guide)
	guide_button.tooltip_text = "Show field explanations or return to your previous layout."
	var tools: Button = editor.button(editor.stage,Rect2(12,670,137,39),"Library tools",func(): leave(_tools.bind(editor.id)))
	tools.tooltip_text = "Inspect this weapon, undo changes, review drafts or publish."
	var about: Button = editor.button(editor.stage,Rect2(157,670,147,39),"About weapons",desk.library_nav.show_about)
	for b in [about,guide_button,tools]: b.focus_mode = Control.FOCUS_ALL
	show_panels(desk.library_nav.panels.after_selection() if mode<0 else mode)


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
	switching = true
	editor.cancel()
	switching = false
	if next.is_valid(): next.call()


func _detach() -> void:
	desk.library_nav.remember()
	if editor.group in editor.markers: last_section = editor.group
	active = false
	desk.library_nav.adapter = null
	desk.view(0)
	editor.mouse_filter = Control.MOUSE_FILTER_STOP
	editor.stage.mouse_filter = Control.MOUSE_FILTER_STOP
	editor.background.show()
	desk.inspector.show()
	desk.redraw_all()
	desk.list.get_v_scroll_bar().set_deferred("value",desk.library_nav.remembered.Weapons.scroll)


func saved(id: String) -> void:
	var mode: int = desk.view_mode
	var restore := previous_mode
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
	open(id,section,false,mode,desk.library_nav.remembered.Weapons.scroll)
	previous_mode = restore
	_layout()
	editor.notice.text = "Saved to the project library. Publish separately to update the game."


func show_panels(mode: int) -> void:
	previous_mode = -1
	desk.view(mode)
	_layout()


func _guide() -> void:
	if previous_mode >= 0:
		show_panels(previous_mode)
	else:
		previous_mode = desk.view_mode
		desk.view(2)
		_layout()


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _layout() -> void:
	desk.guidance.hide()
	var left: int = desk.library_nav.content_left
	var full: bool = desk.view_mode == 2
	var width := 215 if full else (156 if desk.view_mode == 0 else 237)
	var start := left+width+4
	var end := 919 if full else 1278
	var mid := int((start+end-624)/2.0)
	_place(editor.top_bar,Rect2(677,0,603,54))
	_place(editor.scope.badge,Rect2(688,1,470,27))
	_place(editor.scope.detail,Rect2(688,27,470,24))
	_place(editor.scope.info_button,Rect2(1175,8,90,37))
	_place(editor.bottom_bar,Rect2(0,660,1280,60))
	_place(editor.notice,Rect2(321,662,553,55))
	_place(editor.menu_panel,Rect2(left,56,width,602))
	editor.menu.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_place(editor.menu,Rect2(left+3,63,width-6,539))
	editor.fit_menu()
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
	guide_button.visible = not full or previous_mode >= 0
	guide_button.text = "Restore panels" if full else "Field guide  ›"
