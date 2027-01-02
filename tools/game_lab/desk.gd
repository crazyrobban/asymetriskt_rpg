extends "res://tools/combat_lab_beta/chrome.gd"
const Impact := preload("res://tools/game_lab/entry_impact.gd")
const Book := preload("res://game_data/library.gd")
const S := Book.S
const Navigation := preload("res://tools/game_lab/navigation.gd")
const Layout := preload("res://tools/game_lab/editor_layout.gd")
const Stats := preload("res://game_data/character_stats.gd")
const Stage := preload("res://tools/combat_lab_beta/preview.tscn")
const DARK := Color("0b1621")
const BLUE := Color("87c5ff")
const RED := Color("ffac8f")
const POOL := ["Weapons", "Weapon types", "Movesets"]
signal visit(tab: int)
signal draft_replaced
signal build_armour(kind: String, id: String)
signal build_weapon(kind: String, id: String)
var workspace
var book: Book
var conditions := preload("res://tools/game_lab/condition_editor.gd").new()
var formulas := preload("res://tools/game_lab/formula_editor.gd").new()
var stacking := preload("res://tools/game_lab/stack_editor.gd").new()
var selections := preload("res://tools/game_lab/selection_editor.gd").new()
var modifiers := preload("res://tools/game_lab/modifier_editor.gd").new()
var promote_token := ""
var work_board := preload("res://tools/game_lab/work_board.gd").new()
var work_button: Button
var selected := ""
var explicit_action := false
var weapon := ""
var actor := "hero"
var move := "heavy"
var section := "Moveset"
var category := "Weapons"
var characters := false
var previous := ["", "Moveset", "heavy"]
var query := ""
var search := LineEdit.new()
var list := ItemList.new()
var library_nav := preload("res://tools/game_lab/library_navigation.gd").new()
var weapon_nav := preload("res://tools/game_lab/weapon_navigation.gd").new()
var motion_filter: OptionButton
var motion_groups := ["All categories"] + S.Motions.GROUPS.keys() + ["Unassigned"]
var create_button: Button
var duplicate_button: Button
var grip_filter: OptionButton
var combat_filter: OptionButton
var weapon_filter: OptionButton
var weapon_filter_id := ""
var armour_filters := {}
var armour_choices := {}
var keys := []
var category_buttons := {}
var categories := ScrollContainer.new()
var side := Control.new()
var selection_actions := Control.new()
var column := Control.new()
var nav := Control.new()
var inspector := Control.new()
var scroll := ScrollContainer.new()
var body := Control.new()
var title_label: Label
var count_label: Label
var status: Label
var focused: Label
var portrait: SubViewportContainer
var y := 0
var view_mode := 0
var guidance := Control.new()
var library_path := Book.Project.ROOT
var backups := PopupMenu.new()
var transfer := preload("res://tools/game_lab/library_transfer.gd").new()
var full: Button
var confirm := ConfirmationDialog.new()
var ask_name := ConfirmationDialog.new()
var input := LineEdit.new()
var accept: Callable
var intent: String
var previous_path: Array = []
var baseline := {}
var profile_path := Book.LOCAL
var publish_path := Book.PROJECT
var publish_button: Button
var publication := preload("res://tools/game_lab/publish_panel.gd").new()
var save_entry: Button
var undo: Button
var redo: Button
var toggle: Button
var discard_button: Button
var last_weapon: Button


func _ready() -> void:
	weapon = book.values(actor).get("weapon","")
	if not weapon and book.ids("Weapons"): weapon = book.ids("Weapons")[0]
	selected = weapon
	previous[0] = weapon
	surface(Rect2(0, 54, 1280, 666), Color("08111b"))
	put(self, side, Rect2(0, 56, 211, 602))
	backdrop(side, Rect2(0, 0, 211, 602), PANEL)
	label(side, Rect2(6, 6, 62, 32), "LIBRARY", 11, DIM)
	side.get_child(0).set_anchor(SIDE_RIGHT,1.0)
	put(side, categories, Rect2(6, 43, 203, 555))
	categories.set_anchor(SIDE_RIGHT,1.0)
	put(self, column, Rect2(213, 56, 254, 602))
	backdrop(column, Rect2(0, 0, 254, 602), PANEL)
	title_label = label(column, Rect2(12, 5, 183, 36), "", 18)
	count_label = label(column, Rect2(197, 5, 46, 36), "", 13, DIM)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	search.placeholder_text = "Search in list"
	search.clear_button_enabled = true
	search.text_changed.connect(func(q):
		query = q
		if category in ["Weapons", "Weapon types", "Armour"]: _filter_gear()
		else: populate()
		if category == "Formulas" and not library_nav.choosing(): details())
	put(column, search, Rect2(11, 46, 232, 35))
	motion_filter = options(column, Rect2(11, 89, 232, 34), motion_groups, 0, func(_i):
		populate()
		if library_nav.automatic_selection and keys and not selected in keys: choose(keys.front()))
	grip_filter = options(column, Rect2(11, 89, 232, 34), Layout.Weapon.filter_names(Layout.Weapon.GRIPS), 0, func(_i): _filter_gear())
	combat_filter = options(column, Rect2(11, 130, 232, 34), Layout.Weapon.filter_names(Layout.Weapon.METHODS), 0, func(_i): _filter_gear())
	weapon_filter = options(column, Rect2(11, 171, 232, 34), [], -1, func(i):
		weapon_filter_id = weapon_filter.get_item_metadata(i)
		_filter_gear())
	for field in ["slot", "armour_type", "material"]:
		var rect := Rect2(11, 89 + armour_filters.size() * 41, 232, 34)
		armour_filters[field] = options(column, rect, [], -1, func(i):
			armour_choices[field] = armour_filters[field].get_item_metadata(i)
			_filter_gear())
	list.focus_mode = Control.FOCUS_NONE
	list.add_theme_font_size_override("font_size", 14)
	list.add_theme_constant_override("v_separation", 15)
	list.add_theme_stylebox_override("panel", style(DARK, 5, 9))
	for state in ["selected","selected_focus","hovered_selected","hovered_selected_focus"]:
		list.add_theme_stylebox_override(state,style(ACTIVE,4))
	list.add_theme_color_override("font_selected_color", MINT)
	list.item_selected.connect(library_nav.select_row)
	list.item_clicked.connect(func(i,_pos,mouse):
		if not characters and mouse==MOUSE_BUTTON_LEFT and list.is_item_selectable(i): library_nav.select_row(i))
	list.item_activated.connect(func(i):
		if not characters: library_nav.select_row(i))
	put(column, list, Rect2(9, 93, 236, 451))
	create_button = button(column, Rect2(11, 553, 111, 36), "+ New", library_nav.create.bind("New"))
	duplicate_button = button(column, Rect2(130, 553, 113, 36), "Duplicate", library_nav.create.bind("Duplicate"))
	# Leave room for both strips when the Library and filters are pinned.
	for field in [column.get_child(0),search,grip_filter,combat_filter,weapon_filter]:
		field.set_anchor(SIDE_RIGHT,1.0)
	count_label.set_anchor(SIDE_LEFT,1.0)
	count_label.set_anchor(SIDE_RIGHT,1.0)
	put(self, inspector, Rect2(469, 56, 811, 602))
	backdrop(inspector, Rect2(0, 0, 811, 602), PANEL)
	put(inspector, nav, Rect2(0, 0, 811, 105))
	put(inspector, scroll, Rect2(0, 106, 811, 485))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(body)
	surface(Rect2(0, 660, 1280, 60), Color("142332"))
	discard_button = button(self, Rect2(12, 672, 97, 35), "Discard", discard)
	status = label(self, Rect2(122, 662, 291, 54), "", 13, DIM)
	put(self, selection_actions, Rect2(0,660,1280,60))
	selection_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toggle = button(selection_actions, Rect2(419, 12, 98, 35), "Extend", func(): view(Navigation.Panels.mode(not side.visible,column.visible)))
	full = button(selection_actions, Rect2(524, 12, 120, 35), "Full screen", func(): view(Navigation.Panels.mode(side.visible,not column.visible)))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	last_weapon = button(selection_actions, Rect2(652, 12, 238, 35), "", func(): jump(weapon, "Moveset"))
	last_weapon.clip_text = true
	button(selection_actions, Rect2(898, 12, 115, 35), "Tuning", visit.emit.bind(5)).tooltip_text = "Open combat rules, stamina and NPC configuration"
	button(selection_actions, Rect2(1021, 12, 115, 35), "Preview", visit.emit.bind(8))
	tint(button(selection_actions, Rect2(1144, 12, 124, 35), "Playtest  ›", visit.emit.bind(3)), true)
	put(self, guidance, Rect2(815, 56, 465, 602))
	backdrop(guidance, Rect2(0, 0, 465, 602), PANEL)
	label(guidance, Rect2(15, 9, 180, 38), "FIELD GUIDE", 13, GOLD)
	focused = label(guidance, Rect2(15, 53, 426, 342), "", 15, INK)
	focused.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	focused.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var tip := label(guidance, Rect2(15, 400, 426, 185), "", 14, DIM)
	tip.name = "Tip"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	undo = button(self, Rect2(681, 10, 57, 34), "Undo", history.bind(true))
	redo = button(self, Rect2(742, 10, 57, 34), "Redo", history.bind(false))
	var backup_button := button(self, Rect2(804, 10, 104, 34), "Backups  ▾", _backups)
	backup_button.name = "Backups"
	backup_button.tooltip_text = "Import an older draft or save a private copy. Game Lab always opens the project library."
	add_child(backups)
	backups.id_pressed.connect(_backup_action)
	put(get_parent(), transfer, Rect2(0, 0, 1280, 720))
	transfer.reviewed.connect(_import)
	button(self, Rect2(913, 10, 81, 34), "Reload", func(): workspace.review.external() if workspace else load_profile()).tooltip_text = "Read the project files again after pulling changes from Git."
	button(self, Rect2(999, 10, 90, 34), "Save all", save_profile).tooltip_text = "Write all edited definitions to project files. Commit and push them in Git to share."
	work_board.d = self
	put(get_parent(), work_board, Rect2(0, 0, 1280, 720))
	work_button = button(self, Rect2(1096, 10, 83, 34), "Work 0", work_board.open.bind(self))
	work_button.tooltip_text = "Review reminders and missing requirements across all drafts."
	publish_button = button(self, Rect2(1186, 10, 82, 34), "Publish…", publish)
	tint(publish_button, true)
	put(get_parent(), publication, Rect2(0, 0, 1280, 720))
	put(get_parent(), conditions, Rect2(0,0,1280,720))
	put(get_parent(), modifiers, Rect2(0, 0, 1280, 720))
	put(get_parent(), stacking, Rect2(0,0,1280,720))
	put(get_parent(), selections, Rect2(0, 0, 1280, 720))
	put(get_parent(), formulas, Rect2(0, 0, 1280, 720))
	publication.changed.connect(redraw_all)
	publication.working_changed.connect(func():
		book.checkpoint()
		baseline = publication.service.working.snapshot()
		book.install(baseline.duplicate(true))
		draft_replaced.emit())
	publication.restore_requested.connect(_restore_published)
	add_child(confirm)
	confirm.confirmed.connect(func(): accept.call())
	add_child(ask_name)
	ask_name.add_child(input)
	input.custom_minimum_size = Vector2(380, 38)
	input.max_length = 55
	ask_name.register_text_enter(input)
	ask_name.confirmed.connect(named)
	build_portrait()
	baseline = book.snapshot()
	publication.service.open(publish_path, book.check_npcs)
	publication.service.saved(baseline, book.store)
	redraw_all()


func build_portrait() -> void:
	portrait = SubViewportContainer.new()
	portrait.stretch = true
	put(side, portrait, Rect2(0, 0, 211, 300))
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.msaa_3d = Viewport.MSAA_2X
	portrait.add_child(viewport)
	var stage := Stage.instantiate()
	viewport.add_child(stage)
	stage.target.hide()
	stage.camera.current = true
	var point: Vector3 = stage.actor.position + Vector3.UP * 1.03
	stage.camera.position = point + Vector3(1.3, 0.42, -3.3)
	stage.camera.look_at(point)
	stage.camera.fov = 42
	label(portrait, Rect2(12, 262, 190, 30), "GREAT AXE  /  TEST RIG", 12, MINT)
	label(portrait, Rect2(13, 311, 185, 31), "CHARACTER TOOLS", 12, GOLD)
	button(portrait, Rect2(11, 349, 189, 37), "Game NPCs  ›", visit.emit.bind(6))
	button(portrait, Rect2(11, 393, 189, 37), "Generate fighter", generate)
	button(portrait, Rect2(11, 437, 189, 37), "Test in Sparring", visit.emit.bind(7))
	var desc := label(portrait, Rect2(14, 480, 184, 110), "Templates use the Warrior rig. Open Game NPCs to edit the actual Raider, Imp and residents.", 13, DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func backdrop(parent: Control, rect: Rect2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style(color, 5, 0))
	put(parent, panel, rect)
	return panel


func empty(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func open(char_view: bool) -> void:
	if char_view != characters:
		explicit_action = false
		if char_view:
			library_nav.remember()
			library_nav.return_category = "" if library_nav.in_library() else category
			library_nav.return_mode = view_mode
			previous = [selected, section, move]
			selected = actor
			weapon = book.values(actor).weapon
			section = "Properties"
		else:
			selected = previous[0]
			section = previous[1]
			move = previous[2]
		characters = char_view
		query = ""
		search.text = ""
		view_mode = 0
	show()
	if char_view:
		library_nav.end_choice()
	elif library_nav.return_category:
		var saved := library_nav.return_category
		library_nav.return_category = ""
		if not selected or not book.rows.has(selected):
			library_nav.show_list(saved)
			return
		category = saved
		view_mode = library_nav.return_mode
		library_nav.restore_filters(saved)
		redraw_all()
		library_nav.restore_scroll()
		return
	elif not selected and not library_nav.choosing():
		library_nav.start_library()
	redraw_all()


func _filter_gear() -> void:
	populate()
	if library_nav.automatic_selection and selected not in keys:
		choose(keys.front() if keys else "")


func _matches_gear(key: String) -> bool:
	if category == "Weapons" and weapon_filter_id and weapon_filter_id not in book.lineage(key): return false
	if category == "Armour":
		var data := book.values(key)
		for field in armour_choices:
			if armour_choices[field] and data[field] != armour_choices[field]: return false
	elif not Layout.Weapon.matches(book.values(key), grip_filter.selected, combat_filter.selected): return false
	var row: Dictionary = book.rows[key]
	return not query or (row.title + " " + key + " " + row.note).containsn(query)


# Programmatic inspection for previews and migrations. User navigation goes through library_nav.category.
func browse(kind: String) -> void:
	library_nav.automatic_selection = true
	if library_nav.choosing():
		library_nav.end_choice()
		view_mode = 1
	armour_choices.clear()
	if kind != category:
		grip_filter.select(0)
		combat_filter.select(0)
		weapon_filter_id = ""
	motion_filter.select(0)
	category = kind
	query = ""
	search.text = ""
	var records := book.ids(kind)
	if kind == "Weapons" and book.rows.has(weapon_filter_id):
		records = records.filter(func(k): return weapon_filter_id in book.lineage(k))
	choose(records.front() if not records.is_empty() else "")
	explicit_action = false


func choose(id: String, preferred := "") -> void:
	library_nav.end_choice()
	explicit_action = id != "" and category in ["Weapons", "Weapon types", "Skills", "Animations"]
	selected = id
	section = preferred if preferred else ("Moveset" if category in POOL else "Properties")
	if category == "Weapons" and id: weapon = id
	if category == "Characters" and id:
		actor = id
		weapon = book.values(id).weapon
	if category in ["Movesets", "Weapon types"] and id:
		for item in [weapon] + book.ids("Weapons"):
			if id in book.lineage(item) or id in book.lineage(book.values(item).moveset):
				weapon = item
				break
	if category == "Skills" and id:
		for slot in book.slots(weapon):
			if book.slots(weapon)[slot].skill == id: move = slot
	scroll.scroll_vertical = 0
	redraw_all()


func jump(id: String, page: String = "Properties") -> void:
	library_nav.automatic_selection = false
	if id.begins_with("@"):
		var entry := book.record(id)
		id = entry.shared if entry.get("shared", "") else Book.Local.owner_of(book, id)
	if weapon_filter_id and weapon_filter_id not in book.lineage(id): weapon_filter_id = ""
	if book.rows.has(id) and book.rows[id].kind in ["Weapons", "Weapon types"]:
		if not Layout.Weapon.matches(book.values(id), grip_filter.selected, combat_filter.selected):
			grip_filter.select(0)
			combat_filter.select(0)
	if not book.rows.has(id): return
	previous_path = [selected, section, move, query, scroll.scroll_vertical, grip_filter.selected, combat_filter.selected, weapon_filter_id, armour_choices.duplicate(), motion_filter.selected]
	var char_view: bool = book.rows[id].kind == "Characters"
	if char_view != characters: visit.emit(4 if char_view else 2)
	query = ""
	search.text = ""
	category = book.rows[id].kind
	armour_choices.clear()
	motion_filter.select(0)
	choose(id)
	section = page
	redraw_all()


func back() -> void:
	var link := previous_path
	if not link[0] in book.rows: return
	move = link[2]
	jump(link[0], link[1])
	previous_path = []
	if link.size() > 3:
		query = link[3]
		search.text = query
		grip_filter.select(link[5])
		combat_filter.select(link[6])
		weapon_filter_id = link[7]
		armour_choices = link[8]
		motion_filter.select(link[9])
		populate()
		scroll.set_deferred("scroll_vertical", link[4])
	details()


func _armour_filters() -> void:
	var labels := {"slot": "slots", "armour_type": "armour types", "material": "materials"}
	for field in armour_filters:
		var picker: OptionButton = armour_filters[field]
		picker.visible = category == "Armour"
		if category != "Armour": continue
		var choices := S.Armour.SLOTS.slice(1) if field == "slot" else book.ids("Materials" if field == "material" else "Armour types")
		picker.clear()
		picker.add_item("All " + labels[field])
		picker.set_item_metadata(0, "")
		for option in choices:
			picker.add_item(option if field == "slot" else book.title(option))
			picker.set_item_metadata(picker.item_count - 1, option)
			if option == armour_choices.get(field, ""): picker.select(picker.item_count - 1)


func populate() -> void:
	var owner := category
	var pinned := library_nav.list_kind() if library_nav.desk else category
	category = pinned
	_populate_entries()
	category = owner
	title_label.text = pinned
	if pinned!=owner:
		create_button.text = "Show "+owner.to_lower()+" instead"
		create_button.clip_text = true
		duplicate_button.disabled = true


func _populate_entries() -> void:
	if library_nav.choosing() and not Navigation.Catalog.has_entries(category):
		list.clear()
		keys = []
		return
	_armour_filters()
	var motions := category == "Animations"
	motion_filter.visible = motions
	weapon_filter.visible = category == "Weapons"
	if category == "Weapons":
		if not book.rows.has(weapon_filter_id): weapon_filter_id = ""
		weapon_filter.clear()
		weapon_filter.add_item("All weapon types")
		weapon_filter.set_item_metadata(0, "")
		for type_id in book.weapon_types():
			weapon_filter.add_item(book.type_label(type_id))
			weapon_filter.set_item_metadata(weapon_filter.item_count - 1, type_id)
			if type_id == weapon_filter_id: weapon_filter.select(weapon_filter.item_count - 1)
	var gear := category in ["Weapons", "Weapon types"]
	grip_filter.visible = gear
	combat_filter.visible = gear
	create_button.text = {"Weapons": "+ Create weapon", "Weapon types": "+ Create weapon type"}.get(category, "+ New")
	var equipment := gear or category in S.Armour.KINDS
	if category in S.Armour.KINDS: create_button.text = "+ Create " + Layout.Armour.SINGULAR[category]
	create_button.position.y = 510 if equipment else 553
	duplicate_button.text = "Create variant" if category=="Traits" else "Duplicate"
	list.focus_mode = Control.FOCUS_ALL if not characters else Control.FOCUS_NONE
	list.position.y = 212 if category in ["Weapons", "Armour"] else (171 if gear else (131 if motions else 93))
	list.size.y = (501 if equipment else 544) - list.position.y
	search.placeholder_text = "Find a motion or variant" if motions else "Search "+category.to_lower()
	if category == "Formulas": search.placeholder_text = "Search formulas and uses"
	list.clear()
	keys = []
	var groups := {}
	var records := book.weapon_types() if category == "Weapon types" else book.ids(category)
	var counts := {}
	for id in records:
		var caption: String = book.title(id).to_lower()
		counts[caption] = counts.get(caption, 0) + 1
	for id in records:
		if (gear or category == "Armour") and not _matches_gear(id): continue
		var r: Dictionary = book.rows[id]
		if workspace and workspace.status_filter and not characters:
			var service = publication.service
			var complete: bool = service.drafts.has(r.uuid) and service.inspection(r.uuid).state=="Confirmed"
			if workspace.status_filter==1 and complete: continue
			if workspace.status_filter==2 and not complete: continue
			if workspace.status_filter==3 and service.status(r.uuid)!="Modified": continue
		var family := ""
		var words: String = r.title + " " + id + " " + r.note
		if category == "Formulas":
			var formula := book.values(id)
			family = formula.category
			words += " " + " ".join([family, formula.purpose, formula.uses, formula.keywords, formula.expression])
		if category == "Tags":
			family = book.values(id).category
			words += " " + family
		if motions:
			var clip: String = book.values(id).clip
			var group := S.Motions.group(clip)
			if motion_filter.selected > 0 and group != motion_filter.text: continue
			family = S.Motions.FAMILIES.get(clip, clip)
			words += " " + group + " " + family
		if not query.is_empty() and not words.containsn(query): continue
		groups.get_or_add(family, []).append(id)
	for family in groups:
		if motions or category in ["Tags", "Formulas"]:
			var heading := list.add_item(family.to_upper())
			list.set_item_selectable(heading, false)
			list.set_item_custom_fg_color(heading, GOLD)
		for id in groups[family]:
			var r: Dictionary = book.rows[id]
			keys.append(id)
			var caption: String = book.type_label(id) if category == "Weapon types" else r.title
			if counts[r.title.to_lower()] > 1: caption += "   ·   " + id
			if r.get("work_flags", {}): caption += "   • " + str(r.work_flags.size())
			var index := list.add_item(caption)
			list.set_item_metadata(index, id)
			var state := publication.service.status(r.uuid)
			var review := "Unsaved"
			if publication.service.drafts.has(r.uuid): review = publication.service.inspection(r.uuid).state
			if review=="Incomplete": list.set_item_text(index,caption+"   ·   Incomplete")
			list.set_item_tooltip(index, state + "   ·   " + review + "   ·   " + id + "\n" + r.note)
			list.set_item_custom_fg_color(index, publication._color(state))
			if id == selected: list.select(index)
	duplicate_button.disabled = not selected or (not characters and selected not in keys)
	count_label.text = str(keys.size())
	library_nav.sync_results()
	list.ensure_current_is_visible()


func redraw_all() -> void:
	if not book.rows.has(actor): actor = "hero"
	if not book.rows.has(weapon): weapon = book.values(actor).weapon
	var gear := category in ["Weapons", "Weapon types", "Armour"]
	for field in ["material", "armour_type"]:
		if not book.rows.has(armour_choices.get(field, "")): armour_choices.erase(field)
	if not book.rows.has(weapon_filter_id): weapon_filter_id = ""
	# Undo, deletion or a reload can remove the open definition.
	if selected and not book.rows.has(selected) and not characters and not library_nav.automatic_selection and not library_nav.choosing():
		library_nav.remember()
		library_nav.show_list(category)
		return
	if library_nav.choosing():
		selected = ""
	elif not book.rows.has(selected) or (library_nav.automatic_selection and gear and book.rows[selected].kind == category and not _matches_gear(selected)):
		var choices := book.ids(category)
		if gear: choices = choices.filter(_matches_gear)
		selected = choices.front() if not choices.is_empty() else ""
	if selected: category = book.rows[selected].kind
	if characters and selected:
		actor = selected
		weapon = book.values(actor).weapon
	elif category == "Weapons" and selected: weapon = selected
	portrait.visible = characters
	categories.visible = not characters
	view(view_mode)

	title_label.text = category
	populate()
	if not library_nav.choosing(): details()
	refresh_status()


func view(mode: int) -> void:
	library_nav.sync_pins()
	view_mode = mode
	column.visible = mode in [0,1]
	side.visible = mode in [0,3]
	column.position.x = 213 if mode == 0 else 0
	inspector.position.x = [469, 256, 0, 213][mode]
	guidance.visible = mode != 0
	guidance.position.x = inspector.position.x + 814
	focused.size.x = [427,176,427,219][mode]
	var tip := guidance.get_node("Tip") as Label
	tip.size.x = focused.size.x
	tip.text = "Save draft keeps this entry in the project. Review unfinished work to save several drafts. Publish separately to update the game."
	focused.text = "Hover over a setting to see what it does and where the value comes from.\n\nEnter a value to change it here. Restore base follows the parent or default again."
	toggle.text = "‹ Library" if side.visible else "Library ›"
	full.text = "‹ List" if column.visible else "List ›"
	toggle.tooltip_text = "Hide the library" if side.visible else "Show the library"
	full.tooltip_text = "Hide the entry list" if column.visible else "Show the entry list"
	tint(toggle, not side.visible)
	tint(full, not column.visible)
	library_nav.arrange_panels()
	if workspace: workspace.arrange()


func _backup_path(index: int) -> String:
	if index == 0: return profile_path
	return profile_path.get_basename() + "-" + str(index + 1) + ".json"


func _backups() -> void:
	backups.clear()
	backups.add_separator("Import to project")
	for i in 3:
		var path := _backup_path(i)
		backups.add_item("Local draft %d" % (i + 1), i)
		backups.set_item_disabled(backups.item_count - 1, not Book.Store.exists(path))
	backups.add_item("Previous full snapshot", 3)
	backups.set_item_disabled(backups.item_count - 1, not Book.Store._load(publish_path, "library"))
	backups.add_separator("Save a private backup")
	for i in 3: backups.add_item("Save to local draft %d…" % (i + 1), 4 + i)
	var opener := get_node("Backups") as Button
	backups.position = Vector2i(opener.get_screen_position() + Vector2(0, opener.size.y + 2))
	backups.popup()


func _backup_action(index: int) -> void:
	if index >= 4:
		var path := _backup_path(index - 4)
		ask("Save private backup?", "Save the open library to local draft %d? This replaces any previous backup in this slot. Project files stay unchanged." % (index - 3), func():
			var backup := Book.new(false)
			backup.install(book.snapshot())
			backup.check_npcs = book.check_npcs
			if not backup.save_file(path): refresh_status(backup.error)
			else: refresh_status("Private backup saved. Project files are unchanged."))
		return
	if book.data() != baseline:
		refresh_status("Save or discard open edits before importing.")
		return
	var backup := Book.new()
	backup.check_npcs = book.check_npcs
	if not backup.read_file(publish_path if index == 3 else _backup_path(index)):
		refresh_status(backup.error if backup.error else "No saved definitions here.")
		return
	transfer.preview(book, backup, "previous full snapshot" if index == 3 else "local draft %d" % (index + 1))


func _import(candidate: Book) -> void:
	if candidate.error:
		refresh_status(candidate.error)
		return
	candidate.store = book.store
	candidate.check_npcs = book.check_npcs
	if not _commit(candidate): return
	book.checkpoint()
	book.install(candidate.data())
	draft_replaced.emit()
	redraw_all()
	refresh_status("Imported to project files. Publication is unchanged.")


# A property editor saves only its own records, including any newly created
# dependencies. A separate, unconfirmed change elsewhere remains unsaved.
func persist(changes: Dictionary, save_npcs := false, removed := "") -> bool:
	if workspace:
		for id in changes:
			if workspace.store.conflicts.has(id):
				book.error = "Resolve changes on disk before saving "+book.title(id)+"."
				refresh_status(book.error)
				return false
	var candidate := Book.new()
	candidate.install(baseline.duplicate(true))
	candidate.store = book.store
	candidate.check_npcs = book.check_npcs
	if removed: candidate.rows.erase(removed)
	for key in changes:
		if baseline.rows.has(key) and baseline.rows[key].uuid != changes[key].uuid:
			book.error = "This name was reused after deletion. Choose Save all to confirm both changes."
			refresh_status(book.error)
			return false
		candidate.rows[key] = changes[key].duplicate(true)
	var pending := changes.keys()
	while pending:
		var key: String = pending.pop_back()
		for link in candidate.links(key):
			if candidate.rows.has(link) or not book.rows.has(link): continue
			if workspace and not changes.has(link) and not Book.Owners.builtin(book,link):
				book.error = "Save "+book.title(link)+" first or include it in Save selected."
				refresh_status(book.error)
				return false
			candidate.rows[link] = book.rows[link].duplicate(true)
			pending.append(link)
	if book.bound != baseline.bound and (book.bound in changes or (not book.bound and baseline.bound in changes)):
		candidate.bound = book.bound
	if save_npcs: candidate.npcs = book.npcs.duplicate(true)
	if not _commit(candidate): return false
	for key in changes: changes[key] = baseline.rows[key].duplicate(true)
	return true


func _commit(candidate: Book) -> bool:
	if workspace:
		for key in workspace.store.conflicts:
			if candidate.rows.get(key)!=baseline.rows.get(key):
				book.error = "Resolve the project conflict for "+book.title(key)+" before saving."
				refresh_status(book.error)
				return false
	if not candidate.store is Book.Project or not candidate.store.opened(library_path):
		book.error = "Unable to open the project. Fix the library files and reload."
		refresh_status(book.error)
		return false
	var now := Time.get_datetime_string_from_system(true) + "Z"
	for key in candidate.rows:
		if candidate.rows[key] != baseline.rows.get(key): candidate.rows[key].modified = now
	if not candidate.save_file(library_path):
		book.error = candidate.error
		refresh_status(book.error)
		return false
	book.error = ""
	baseline = candidate.snapshot()
	publication.service.saved(baseline, book.store)
	populate()
	return true


func _review_shared(keys: Array, proceed: Callable) -> bool:
	var stats := keys.filter(func(id): return book.rows[id].kind == "Stats" and book.rows[id] != baseline.rows.get(id))
	if not stats and not keys.any(func(id): return book.rows[id].kind in Book.Local.KINDS and baseline.rows.has(id) and book.rows[id] != baseline.rows[id]):
		return false
	var previous := Book.new(false)
	previous.install(baseline)
	var proposed := Book.new(false)
	proposed.install(baseline.duplicate(true))
	for id in keys: proposed.rows[id] = book.rows[id]
	for id in book.rows:
		if not proposed.rows.has(id): proposed.rows[id] = book.rows[id]
	var report := Impact.affected(previous, proposed, keys)
	var lines := PackedStringArray()
	if report: lines.append(Impact.summary(book, report))
	for stat in stats:
		var affected := Book.Owners.impact(proposed, stat)
		var count := affected.filter(func(u): return u.item.error != "").size()
		var before := Book.Owners.impact(previous, stat).size() if previous.rows.has(stat) else 0
		if before or affected:
			lines.append("%s   ·   %d → %d affected entries   ·   %d need fixes in Stat rules." % [book.title(stat), before, affected.size(), count])
	if not lines: return false
	ask("Save changes to shared definitions?", "\n".join(lines), proceed)
	return true


func save_edits(keys: Array, save_npcs := false, reviewed := false, confirm_values := false) -> bool:
	if not reviewed and _review_shared(keys, save_edits.bind(keys, save_npcs, true, confirm_values)): return false
	var changes := {}
	for key in keys: changes[key] = book.rows[key]
	if not persist(changes, save_npcs): return false
	for key in changes:
		if changes[key].has("modified"): book.rows[key].modified = changes[key].modified
	refresh_status("Saved to project files. Commit in Git to share.")
	if not confirm_values: work_board.after_save(keys)
	if confirm_values:
		publication.dialog.review_values(keys.map(func(id): return baseline.rows[id].uuid), false, true)
	elif keys.size() == 1:
		var review := publication.service.inspection(baseline.rows[keys[0]].uuid)
		if review.missing: refresh_status("Draft saved. " + review.missing[0])
		elif review.pending: refresh_status("Draft saved. Review %d values, including %d defaults." % [review.pending.size(), review.defaults.size()])
	return true


func _entry_state() -> void:
	if not is_instance_valid(save_entry) or not selected: return
	var binding_edit: bool = book.bound != baseline.bound and (book.bound == selected or (not book.bound and baseline.bound == selected))
	save_entry.disabled = not binding_edit and book.rows.get(selected) == baseline.rows.get(selected)
	save_entry.tooltip_text = "Save this entry. Save new dependencies separately or select them together. Review and publish separately to update the game."
	tint(save_entry, not save_entry.disabled)


func refresh_status(msg: String = "") -> void:
	_entry_state()
	var state := publication.service.status(book.rows[selected].uuid) if book.rows.has(selected) else ""
	publish_button.text = "Publish…"
	work_button.text = "Work " + str(Book.Work.list(book).size())
	publish_button.tooltip_text = state + "   ·   Compare the selected saved entry with the published version. Review required entries or restore a previous publication."
	undo.disabled = book.past.is_empty()
	redo.disabled = book.future.is_empty()
	discard_button.disabled = book.data() == baseline
	last_weapon.text = "Test   ·   " + book.title(weapon)
	status.text = msg if msg else ("Project library   ·   No unsaved changes" if discard_button.disabled else "Unsaved project edits")
	status.tooltip_text = status.text
	status.add_theme_color_override("font_color", GOLD if msg else DIM)


func history(older: bool) -> void:
	book.travel(older)
	redraw_all()


func ask(caption: String, text: String, task: Callable) -> void:
	accept = task
	confirm.title = caption
	confirm.dialog_text = text
	confirm.popup_centered(Vector2i(530, 165))


func discard() -> void:
	ask("Discard unsaved edits?", "Discard unsaved changes across the entire library, including weapons and characters? Saved drafts stay intact.", func():
		book.checkpoint()
		book.install(baseline.duplicate(true))
		explicit_action = false
		draft_replaced.emit()
		redraw_all())


func save_profile(reviewed := false) -> void:
	get_viewport().gui_release_focus()
	if not reviewed and _review_shared(book.rows.keys(), save_profile.bind(true)): return
	var candidate := Book.new()
	candidate.install(book.snapshot())
	candidate.store = book.store
	candidate.check_npcs = book.check_npcs
	if _commit(candidate):
		for key in book.rows:
			if baseline.rows[key].has("modified"): book.rows[key].modified = baseline.rows[key].modified
		refresh_status("Project saved. Commit in Git to share.")
		work_board.after_save(book.rows.keys())


func load_profile() -> void:
	ask("Reload project library?", "Reload all saved definitions? This clears unsaved edits and undo history across the library.", reload_project)


func reload_project() -> void:
	if not book.read_file(library_path):
		refresh_status(book.error)
		return
	explicit_action = false
	draft_replaced.emit()
	baseline = book.snapshot()
	publication.service.open(publish_path, book.check_npcs)
	publication.service.saved(baseline, book.store)
	redraw_all()
	refresh_status("Loaded %d project definitions." % book.rows.size())


func publish() -> void:
	if workspace and (workspace.store.conflicts or workspace.sessions.unfinished()):
		refresh_status("Review unfinished edits and conflicts before publishing.")
		return
	if not OS.has_feature("editor"):
		refresh_status("Publish from the development project in Godot.")
		return
	if not book.store is Book.Project:
		refresh_status("Reload the project before publishing.")
		return
	if book.data() != baseline:
		refresh_status("Save or discard unsaved changes before publishing.")
		return
	var uuid: String = book.rows[selected].uuid if book.rows.has(selected) else ""
	publication.show_entry(uuid)


func _restore_published(uuid: String) -> void:
	var candidate := publication.service.restored(uuid)
	if candidate.error:
		publication._message(candidate.error, true)
		return
	if not _commit(candidate):
		publication._message(book.error, true)
		return
	book.checkpoint()
	book.install(candidate.data())
	draft_replaced.emit()
	publication.hide()
	redraw_all()
	refresh_status("Restored the saved entry. Publication is unchanged.")


func prompt(action: String) -> void:
	if action == "New" and category in S.Armour.KINDS:
		build_armour.emit(category, "")
		return
	if action == "New" and category in ["Weapon types", "Weapons"]:
		build_weapon.emit(category, "")
		return
	intent = action
	ask_name.title = "Create a variant" if category=="Traits" and action=="Duplicate" else action + "   ·   " + category
	input.text = book.title(selected) if action == "Rename" else (book.title(selected) + " copy" if action == "Duplicate" else "")
	input.placeholder_text = "Name"
	ask_name.popup_centered(Vector2i(430, 125))
	input.grab_focus()
	input.select_all()


func named() -> void:
	var text := input.text.strip_edges()
	if not text: return
	if category == "Tags":
		var ignore := selected if intent == "Rename" else ""
		if Book.Tags.duplicate_name(book, text, ignore):
			refresh_status("A tag with this name already exists.")
			return
		var similar := Book.Tags.suggestions(book, text, ignore)
		if similar:
			ask("Possible duplicate classification", "Check existing definitions first.\n" + ", ".join(similar) + "\nContinue anyway?", _apply_name.bind(text))
			return
	_apply_name(text)


func _apply_name(text: String) -> void:
	if intent == "Rename":
		book.checkpoint()
		book.rows[selected].title = text
		redraw_all()
		save_edits([selected])
		return
	if category == Book.Groups.KIND and intent == "New":
		stacking.open(self,"",text)
		return
	if category == "Selections" and intent == "New":
		selections.open(self, "", null, text)
		return
	if category == "Formulas" and intent == "New":
		formulas.start(self)
		formulas.title = text
		formulas.initial_title = text
		formulas.draw()
		return
	var id := book.create(category, text, selected if intent == "Duplicate" else "")
	motion_filter.select(0)
	search.text = ""
	query = ""
	if workspace and category=="Conditions" and id and not library_nav.automatic_selection:
		workspace.sessions.open(id,false)
		return
	choose(id)
	if id: save_edits([id])


func generate() -> void:
	var id := book.create("Characters", "Fighter " + str(book.ids("Characters").size() + 1), actor)
	var fields: Dictionary = book.rows[id].fields
	fields.seed = randi_range(1, 999)
	var random := RandomNumberGenerator.new()
	random.seed = fields.seed
	var personalities := book.ids("Personalities")
	if personalities: fields.personality = personalities[random.randi_range(0, personalities.size() - 1)]
	var roll := Book.Rewards.for_fighter(book, id, random)
	var picks: Array = roll.always + roll.random
	fields.skills = picks
	choose(id)
	if not save_edits([id]): return
	refresh_status("%s   ·   Seed %d   ·   %d skills" % [roll.name, fields.seed, picks.size()])


func details() -> void:
	pass
