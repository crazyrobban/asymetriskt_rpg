extends RefCounted
## The existing list and weapon builder share one screen. Browsing by code
## (references, filters and playtest) must never launch a new editing session.
var desk
var editor
var active := false
var switching := false
var return_to_details := false
var pending: Callable
var prompt := ConfirmationDialog.new()
const Strip := preload("res://tools/game_lab/navigation.gd").PanelStrip
enum Step { NONE, LIBRARY, WEAPONS }
var step := Step.NONE
var content_left := 0
var hint: Label
var library_button := Strip.new()
var list_button := Strip.new()
var guide_button: Button
var panels := preload("res://tools/game_lab/navigation.gd").Panels.new()
var library_pin: Button
var list_pin: Button
var browser := {}
var last_section := ""
var previous_mode := -1
var queued := ""


func setup(source, builder) -> void:
	desk = source
	editor = builder
	hint = desk.label(desk,Rect2(),"",18,desk.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	library_button.setup(desk,0,_toggle.bind(true))
	list_button.setup(desk,1,_toggle.bind(false))
	start_library()
	library_pin = _pin_button(desk.side,132,true)
	list_pin = _pin_button(desk.column,127,false)
	sync_pins()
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
			if not return_to_details and not switching: _show_list())


func _pin_button(parent: Control, x: int, library: bool) -> Button:
	var pin: Button = desk.button(parent,Rect2(x,6,69,32),"",func():
		if library: panels.library_pinned = not panels.library_pinned
		else: panels.list_pinned = not panels.list_pinned
		sync_pins())
	pin.name = "PinLibrary" if library else "PinWeapons"
	pin.focus_mode = Control.FOCUS_ALL
	pin.add_theme_font_size_override("font_size",13)
	return pin


func sync_pins() -> void:
	if not library_pin: return
	var enabled: bool = desk.category=="Weapons" and not desk.characters
	desk.title_label.size.x = desk.column.size.x-144 if enabled else 183
	for pin in [library_pin,list_pin]:
		pin.visible = enabled
		var library: bool = pin==library_pin
		var pinned: bool = panels.library_pinned if library else panels.list_pinned
		var panel := "Library" if library else "weapon list"
		pin.text = "Unpin" if pinned else "Pin"
		pin.accessibility_name = pin.text+" "+panel
		pin.tooltip_text = ("Let the "+panel+" close on your next selection." if pinned else "Keep the "+panel+" open when you make a selection this session.")
		desk.tint(pin,pinned)


func _remember_browser() -> void:
	browser = {"query":desk.query,"grip":desk.grip_filter.selected,
		"combat":desk.combat_filter.selected,"type":desk.weapon_filter_id,
		"scroll":desk.list.get_v_scroll_bar().value}


func choosing() -> bool:
	return step != Step.NONE


func in_library() -> bool:
	return step == Step.LIBRARY


func start_library() -> void:
	step = Step.LIBRARY
	desk.category = "Weapons"
	desk.view_mode = 3
	desk.explicit_action = false


func end_choice() -> void:
	if choosing():
		step = Step.NONE
		desk.view_mode = 0


func update_hint() -> void:
	if in_library():
		hint.text = "Choose a category from the Library."
	elif desk.keys.is_empty() and (desk.query or desk.grip_filter.selected or desk.combat_filter.selected or desk.weapon_filter_id):
		hint.text = "No matching weapons. Try a different search or filter."
	else:
		hint.text = "Choose a weapon or create a new one."


func _show_list() -> void:
	# Browse without selecting an item, even if a filter has only one match.
	if step == Step.WEAPONS: _remember_browser()
	desk.category = "Weapons"
	desk.explicit_action = false
	step = Step.WEAPONS
	desk.view_mode = panels.after_category()
	desk.query = browser.get("query","")
	desk.search.text = desk.query
	desk.grip_filter.select(browser.get("grip",0))
	desk.combat_filter.select(browser.get("combat",0))
	desk.weapon_filter_id = browser.get("type","")
	desk.redraw_all()
	desk.list.get_v_scroll_bar().set_deferred("value",browser.get("scroll",0))


func category(kind: String) -> void:
	if kind != "Weapons":
		if active: leave(desk.browse.bind(kind))
		else:
			if desk.category=="Weapons" and not in_library(): _remember_browser()
			desk.browse(kind)
	elif active:
		_show(panels.after_category())
	else:
		_show_list()


func _fit_both(compact: bool) -> void:
	var reduction := 24 if compact else 0
	if desk.side.size.x == 211-reduction: return
	desk.side.size.x = 211-reduction
	desk.column.size.x = 254-reduction
	desk.list.size.x = 236-reduction
	desk.duplicate_button.size.x = 232-reduction
	desk.create_button.size.x = 232-reduction
	desk.categories.get_child(0).custom_minimum_size.x = 184-reduction
	for item in desk.category_buttons.values():
		item.size.x = 185-reduction
		item.clip_text = compact
	library_pin.position.x = 132-reduction
	list_pin.position.x = 127-reduction
	desk.title_label.size.x = 110-reduction if desk.category=="Weapons" else 183


func arrange_panels() -> void:
	if not desk: return
	var strips := active or step == Step.WEAPONS
	var side: bool = desk.side.visible
	var column: bool = desk.column.visible
	_fit_both(active and side and column)
	library_button.visible = strips
	list_button.visible = active
	hint.visible = choosing()
	desk.selection_actions.visible = not choosing() and not active
	desk.inspector.visible = not choosing() and not active
	if not choosing() and not active:
		desk.side.position.x = 0
		return
	desk.guidance.hide()
	library_button.update_label(side,"Open Library","Close Library")
	list_button.update_label(column,"Choose a new weapon","Close weapon list")
	var x := Strip.STEP * (2 if active else (1 if strips else 0))
	desk.side.position.x = x
	if side: x += int(desk.side.size.x)+2
	desk.column.position.x = x
	if column: x += int(desk.column.size.x)+2
	content_left = x
	if choosing(): _place(hint,Rect2(x,56,1280-x,602))


func create(action: String) -> void:
	if active: leave(_create_after_edit.bind(action,editor.id))
	else: desk.prompt(action)


func _create_after_edit(action: String, id: String) -> void:
	if action == "New": _show_list()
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
		if editor.id == id:
			_show(panels.after_selection())
			return
		desk.list.deselect_all()
		var current: int = desk.keys.find(editor.id)
		if current >= 0: desk.list.select(current)
		leave(open.bind(id,editor.group,false,-1,desk.list.get_v_scroll_bar().value))
	else: open(id,last_section)


func open(id: String, section := "", from_details := false, mode := -1, offset := -1.0) -> void:
	if active or not desk.book.rows.has(id): return
	return_to_details = from_details
	if offset < 0: offset = desk.list.get_v_scroll_bar().value
	if not from_details: desk.choose(id)
	desk.list.get_v_scroll_bar().set_deferred("value",offset)
	editor.start(desk.book,"Weapons",id)
	if section and section in editor.markers: editor.open_group(section)
	active = true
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
	for b in [guide_button,tools]: b.focus_mode = Control.FOCUS_ALL
	_show(panels.after_selection() if mode<0 else mode)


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
	_remember_browser()
	if editor.group in editor.markers: last_section = editor.group
	active = false
	desk.view(0)
	editor.mouse_filter = Control.MOUSE_FILTER_STOP
	editor.stage.mouse_filter = Control.MOUSE_FILTER_STOP
	editor.background.show()
	desk.inspector.show()
	desk.redraw_all()
	desk.list.get_v_scroll_bar().set_deferred("value",browser.scroll)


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
	open(id,section,false,mode,browser.scroll)
	previous_mode = restore
	_layout()
	editor.notice.text = "Saved to the project library. Publish separately to update the game."


func _show(mode: int) -> void:
	previous_mode = -1
	desk.view(mode)
	_layout()


func _toggle(library: bool) -> void:
	var side: bool = desk.side.visible
	var column: bool = desk.column.visible
	var mode: int = panels.mode(not side if library else side,column if library else not column)
	if active: _show(mode)
	else: desk.view(mode)


func _guide() -> void:
	if previous_mode >= 0:
		_show(previous_mode)
	else:
		previous_mode = desk.view_mode
		desk.view(2)
		_layout()


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _layout() -> void:
	desk.guidance.hide()
	var left := content_left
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
	_place(editor.notice,Rect2(166,662,707,55))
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
