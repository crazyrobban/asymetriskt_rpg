extends RefCounted
## Browsing and editing are separate. A category may have no saved kind at all.
const Navigation := preload("res://tools/game_lab/navigation.gd")
const Catalog := Navigation.Catalog
const Intro := preload("res://tools/game_lab/category_intro.gd")
const Strip := Navigation.PanelStrip
enum Step { NONE, LIBRARY, LIST }
var step := Step.NONE
var desk
var adapter
var routes := {}
var menu := preload("res://tools/game_lab/library_menu.gd").new()
var panels := Navigation.Panels.new()
var library_button := Strip.new()
var list_button := Strip.new()
var library_pin: Button
var list_pin: Button
var hint: Label
var intro := Intro.new()
var about := AcceptDialog.new()
var about_page := Intro.new()
var about_button: Button
var draft := ConfirmationDialog.new()
var pending: Callable
var content_left := 0
var remembered := {}
var queued := ""
var return_category := ""
var return_mode := 0
var empty_hint: Label
var automatic_selection := false


func setup(source) -> void:
	desk = source
	hint = desk.label(desk,Rect2(),"Choose a category from the Library.",18,desk.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_hint = desk.label(desk.column,Rect2(),"",13,desk.DIM)
	empty_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.add_child(intro)
	intro.setup(desk,category)
	desk.add_child(about)
	about.add_child(about_page)
	about_page.setup(desk,show_about)
	about_page.custom_minimum_size = Vector2(890,533)
	about.get_ok_button().text = "Back to editing"
	about_button = desk.button(desk.selection_actions,Rect2(419,12,222,35),"",show_about)
	about_button.focus_mode = Control.FOCUS_ALL
	desk.add_child(draft)
	draft.title = "Unsaved changes"
	draft.get_ok_button().text = "Keep changes and continue"
	draft.get_cancel_button().text = "Stay here"
	draft.canceled.connect(func(): pending = Callable())
	draft.confirmed.connect(func():
		var next := pending
		pending = Callable()
		if next.is_valid(): next.call())
	library_button.setup(desk,0,_toggle.bind(true))
	list_button.setup(desk,1,_toggle.bind(false))
	library_pin = _pin_button(desk.side,132,true)
	list_pin = _pin_button(desk.column,127,false)
	menu.setup(desk)
	start_library()


func show_about(kind := "") -> void:
	if not kind: kind = desk.category
	if not Catalog.PAGES.has(kind): return
	about.title = "About "+kind.to_lower()
	about_page.display(kind,menu.indicators,menu.show_planned)
	if not about.visible: about.popup_centered()


func refresh_intro() -> void:
	if step==Step.LIST: intro.display(desk.category,menu.indicators,menu.show_planned)


func templates() -> void:
	if step!=Step.LIST or desk.category!="Formulas" or about.visible: return
	step = Step.NONE
	desk.view(panels.after_selection())
	desk.details()


func _pin_button(parent: Control, x: int, library: bool) -> Button:
	var pin: Button = desk.button(parent,Rect2(x,6,69,32),"",func():
		if library: panels.library_pinned = not panels.library_pinned
		else:
			panels.list_pinned = not panels.list_pinned
			if not panels.list_pinned: follow_editor()
		sync_pins())
	pin.name = "PinLibrary" if library else "PinWeapons"
	pin.focus_mode = Control.FOCUS_ALL
	pin.add_theme_font_size_override("font_size",13)
	return pin


func sync_pins() -> void:
	if not library_pin: return
	var enabled: bool = not desk.characters
	desk.title_label.size.x = desk.column.size.x-121 if enabled else 183
	for pin in [library_pin,list_pin]:
		pin.visible = enabled
		var library: bool = pin==library_pin
		var pinned: bool = panels.library_pinned if library else panels.list_pinned
		var panel := "Library" if library else "entry list"
		pin.text = "Unpin" if pinned else "Pin"
		pin.accessibility_name = pin.text+" "+panel
		pin.tooltip_text = ("Let the "+panel+" close on your next selection." if pinned else "Keep the "+panel+" open when you make a selection this session.")
		desk.tint(pin,pinned)


func list_kind() -> String:
	if desk.workspace and not desk.characters and not choosing() and desk.workspace.sessions.frozen_list:
		return desk.workspace.sessions.frozen_list
	return desk.category


func follow_editor() -> void:
	if not desk.workspace or not desk.workspace.sessions.frozen_list: return
	remember()
	desk.workspace.sessions.frozen_list = ""
	restore_filters(desk.category)
	desk.view(desk.view_mode)
	desk.populate()
	restore_scroll()


func remember() -> void:
	if in_library() or desk.characters or not Catalog.has_entries(desk.category): return
	remembered[list_kind()] = {"query":desk.query,"grip":desk.grip_filter.selected,
		"combat":desk.combat_filter.selected,"type":desk.weapon_filter_id,
		"motion":desk.motion_filter.selected,"armour":desk.armour_choices.duplicate(),
		"scroll":desk.list.get_v_scroll_bar().value}


func restore_scroll() -> void:
	var state: Dictionary = remembered.get(list_kind(),{})
	desk.list.get_v_scroll_bar().set_deferred("value",state.get("scroll",0))


func choosing() -> bool:
	return step != Step.NONE


func in_library() -> bool:
	return step == Step.LIBRARY


func start_library() -> void:
	automatic_selection = false
	step = Step.LIBRARY
	desk.category = "Weapons"
	desk.view_mode = 3
	desk.explicit_action = false


func end_choice() -> void:
	if choosing():
		step = Step.NONE
		if not desk.characters: desk.view_mode = panels.after_selection()


func category(kind: String) -> void:
	if not Catalog.PAGES.has(kind): return
	if Catalog.PAGES[kind].state=="Planned" and not menu.show_planned: return
	if kind==desk.category and not choosing() and desk.selected:
		follow_editor()
		_show(panels.after_category())
		return
	if desk.workspace:
		desk.workspace.sessions.browse(kind)
	elif adapter:
		adapter.leave(show_list.bind(kind))
	else:
		remember()
		_guard(show_list.bind(kind))


func show_list(kind: String) -> void:
	desk.category = kind
	desk.explicit_action = false
	desk.section = "Properties"
	automatic_selection = false
	step = Step.LIST
	desk.view_mode = panels.mode(panels.library_pinned,Catalog.has_entries(kind))
	restore_filters(kind)
	refresh_intro()
	desk.redraw_all()
	restore_scroll()


func restore_filters(kind: String) -> void:
	var state: Dictionary = remembered.get(kind,{})
	desk.query = state.get("query","")
	desk.search.text = desk.query
	desk.grip_filter.select(state.get("grip",0))
	desk.combat_filter.select(state.get("combat",0))
	desk.weapon_filter_id = state.get("type","")
	desk.motion_filter.select(state.get("motion",0))
	desk.armour_choices = state.get("armour",{}).duplicate()


func sync_results() -> void:
	if not empty_hint: return
	empty_hint.visible = desk.keys.is_empty() and not desk.characters and Catalog.has_entries(desk.category)
	if not empty_hint.visible: return
	empty_hint.position = desk.list.position+Vector2(12,10)
	empty_hint.size = Vector2(desk.list.size.x-24,72)
	empty_hint.text = "No matches. Try changing the search or filters." if desk.book.ids(desk.category) else "No entries yet. Use the create button below to add one."


func _guard(next: Callable) -> void:
	desk.get_viewport().gui_release_focus()
	var key: String = desk.selected
	if key and desk.book.rows.has(key) and desk.book.rows[key]!=desk.baseline.rows.get(key):
		pending = next
		draft.dialog_text = "Keep edits to "+desk.book.title(key)+" in this session? Use Save all to write them to the project."
		draft.popup_centered(Vector2i(530,165))
	else: next.call()


func select_row(index: int) -> void:
	if index<0 or index>=desk.list.item_count: return
	if not desk.list.is_item_selectable(index): return
	var id: String = desk.list.get_item_metadata(index)
	if desk.characters:
		desk.choose(id)
		return
	# Both item_clicked and item_selected can fire before the next layout.
	if not queued: _activate.call_deferred()
	queued = id


func _activate() -> void:
	var id := queued
	queued = ""
	if not desk.visible or desk.characters or id not in desk.keys: return
	automatic_selection = false
	var route: String = Catalog.PAGES[desk.category].editor
	if adapter and adapter.current_id()==id:
		_show(panels.after_selection())
		return
	if desk.selected==id and not adapter and not routes.has(route):
		_show(panels.after_selection())
		return
	desk.list.deselect_all()
	for i in desk.list.item_count:
		if desk.list.get_item_metadata(i)==desk.selected: desk.list.select(i)
	remember()
	if desk.workspace:
		desk.workspace.sessions.open(id,false)
	elif adapter:
		adapter.switch_to(id)
	elif routes.has(route):
		_guard(routes[route].bind(id))
	else:
		_guard(_edit.bind(id,desk.section if desk.selected else "Properties"))


func _edit(id: String, section: String) -> void:
	if not desk.book.rows.has(id): return
	desk.choose(id,section)
	_show(panels.after_selection())
	restore_scroll()


func create(action: String) -> void:
	if list_kind()!=desk.category:
		follow_editor()
		return
	if desk.workspace and desk.workspace.sessions.form(): return
	if desk.characters: desk.prompt(action)
	elif not Catalog.has_entries(desk.category): return
	elif adapter: adapter.create(action)
	else: _guard(desk.prompt.bind(action))


func _toggle(library: bool) -> void:
	var side: bool = desk.side.visible
	var column: bool = desk.column.visible
	_show(panels.mode(not side if library else side,column if library else not column))


func _show(mode: int) -> void:
	if adapter: adapter.show_panels(mode)
	else: desk.view(mode)


func _fit_panels(compact: bool) -> void:
	# Two open panels plus two strips must still leave the inspector 811 px.
	var narrow := compact and adapter==null
	var reduction := (44 if narrow else 24) if compact else 0
	desk.side.size.x = 187 if compact else 211
	desk.column.size.x = 254-reduction
	desk.list.size.x = 236-reduction
	for field in desk.armour_filters.values()+[desk.motion_filter]:
		field.size.x = 232-reduction
	var equipment: bool = list_kind()!=desk.category or list_kind() in desk.S.Armour.KINDS or list_kind() in ["Weapons","Weapon types"]
	desk.create_button.size.x = 232-reduction if equipment else 111-(reduction>>1)
	desk.duplicate_button.position.x = 11 if equipment else 130-(reduction>>1)
	desk.duplicate_button.size.x = 232-reduction if equipment else 113-(reduction>>1)
	desk.duplicate_button.add_theme_font_size_override("font_size",12 if narrow or desk.category=="Traits" else 14)
	library_pin.position.x = 111 if compact else 132
	list_pin.position.x = 148-reduction
	list_pin.size.x = 61
	desk.count_label.size.x = 36
	desk.title_label.size.x = list_pin.position.x-14
	desk.title_label.tooltip_text = desk.category
	var size := 18
	while size>12 and desk.title_label.get_theme_font("font").get_string_size(desk.category,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>desk.title_label.size.x:
		size -= 1
	desk.title_label.add_theme_font_size_override("font_size",size)
	desk.title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sync_results()
	menu.reflow()


func arrange_panels() -> void:
	if not desk: return
	var side: bool = desk.side.visible
	var column: bool = desk.column.visible
	var editing: bool = not choosing() and not desk.characters
	_fit_panels(editing and side and column)
	menu.settings.visible = not desk.characters
	library_button.visible = editing or step==Step.LIST
	list_button.visible = editing
	hint.visible = in_library()
	intro.visible = step==Step.LIST
	desk.selection_actions.visible = not choosing() and not adapter
	desk.inspector.visible = not choosing() and not adapter
	desk.toggle.visible = desk.characters
	desk.full.visible = desk.characters
	about_button.visible = editing and not adapter
	if desk.characters:
		desk.side.position.x = 0
		desk.title_label.size.x = 183
		return
	var kind: String = list_kind()
	var single: String = Catalog.PAGES.get(kind,{}).get("single","entry")
	var choose := "Choose a new "+single
	if kind=="Combat rules": choose = "Choose combat rules"
	library_button.update_label(side,"Open Library","Close Library")
	list_button.update_label(column,choose,"Close "+single+" list")
	about_button.text = "About "+desk.category.to_lower()
	var x := Strip.STEP * (2 if editing else (0 if in_library() else 1))
	desk.side.position.x = x
	if side: x += int(desk.side.size.x)+2
	desk.column.position.x = x
	if column: x += int(desk.column.size.x)+2
	content_left = x
	desk.guidance.hide()
	if in_library():
		hint.position = Vector2(x,56)
		hint.size = Vector2(1280-x,602)
	elif step==Step.LIST:
		intro.position = Vector2(x,56)
		intro.size = Vector2(1278-x,602)
	elif not adapter:
		desk.inspector.position.x = x
		var guide_x := x+814
		if 1280-guide_x>=150:
			desk.guidance.show()
			desk.guidance.position.x = guide_x
			desk.guidance.size.x = 1280-guide_x
			desk.guidance.get_child(0).size.x = 1280-guide_x
			desk.focused.size.x = 1280-guide_x-28
			desk.guidance.get_node("Tip").size.x = desk.focused.size.x
