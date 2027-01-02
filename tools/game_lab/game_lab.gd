extends "res://tools/combat_lab_beta/chrome.gd"
## Share one editable library between the five views. Reuse Combat Lab's
## existing simulation and tuning controls, isolating its old presets.
const Desk := preload("res://tools/game_lab/detail.gd")
const Bridge := preload("res://tools/game_lab/bridge.gd")
const Editor := preload("res://tools/combat_lab_beta/combat_lab_beta.tscn")
const Book := Bridge.Book
var beta
var desk: Desk
var book := Book.new()
var bridge := Bridge.new(book)
var header: Panel
var tabs: Dictionary = {}
var page := -1
var workspace := preload("res://tools/game_lab/workspace.gd").new()
var return_to_weapons := false
var library_path := Book.Project.ROOT
var local_path := Book.LOCAL
var project_path := Book.PROJECT
var tuning_path := "user://game_lab_tuning.cfg"
var setup_cache := {}
var edit_scope: Label
var armour_builder := preload("res://tools/game_lab/armour_builder.gd").new()
var builder := preload("res://tools/game_lab/weapon_builder.gd").new()
var browser := preload("res://tools/game_lab/action_browser.gd").new()


func _ready() -> void:
	book.check_npcs = Bridge.Preview.Npcs.valid
	var loaded := book.read_file(library_path)
	beta = Editor.instantiate()
	beta.use_lab_draft = true
	beta.settings_path = tuning_path
	add_child(beta)
	edit_scope = label(beta.presets, Rect2(911, 0, 241, 54), "", 13, MINT)
	button(beta.presets, Rect2(1157, 10, 111, 34), "Save all", _save_draft).tooltip_text = "Apply this action and save all edits to project files."
	desk = Desk.new()
	beta.prompt.dialog_text = "Save your tuning changes before continuing?"
	desk.book = book
	builder.persist = desk.persist
	armour_builder.persist = desk.persist
	desk.library_path = library_path
	desk.profile_path = local_path
	desk.publish_path = project_path
	desk.visit.connect(go)
	desk.draft_replaced.connect(func():
		browser.target = ""
		browser.slot = "")
	put(self, desk, Rect2(0, 0, 1280, 720))
	browser.book = book
	browser.picked.connect(_pick)
	browser.change_target.connect(_choose)
	browser.motion_requested.connect(_open_motion)
	browser.back.connect(go.bind(2))
	put(self, browser, Rect2(0, 0, 1280, 720))
	beta.action_requested.connect(_from_tuning)
	beta.draft_saved.connect(_on_save)
	header = surface(Rect2(0, 0, 677, 54), Color("0c1926"))
	label(header, Rect2(15, 0, 118, 54), "GAME LAB", 19)
	for i in [2, 4, 0, 1, 3]:
		var caption: String = ["Actions", "Combos", "Game Data", "Playtest", "Characters"][i]
		var b := button(header, Rect2(128 + tabs.size() * 109, 9, 105, 36), caption, go.bind(i))
		tabs[i] = b
	put(self, builder, Rect2(0, 0, 1280, 720))
	put(self, armour_builder, Rect2(0, 0, 1280, 720))
	desk.build_armour.connect(func(kind, id): armour_builder.start(book, kind, id))
	armour_builder.definition_saved.connect(desk.redraw_all)
	armour_builder.applied.connect(func(id):
		desk.jump(id, "Properties")
		desk.refresh_status("Saved to project files. Commit in Git to share."))
	desk.library_nav.setup(desk)
	desk.weapon_nav.setup(desk,builder)
	desk.build_weapon.connect(func(kind, id):
		if kind=="Weapons" and id: desk.weapon_nav.open(id,"",true)
		else: builder.start(book, kind, id))
	bind_builder()
	put(self,workspace,Rect2(0,0,1280,720))
	workspace.setup(self)
	go(2)
	if not loaded:
		desk.refresh_status(book.error)
		desk.ask("Unable to load project definitions", book.error + "\n\nProject saves and publishing are blocked. Correct the files and use Reload to try again.", desk.reload_project)
	var args := OS.get_cmdline_user_args()
	if "--frostbite" in args and book.rows.has("frost"):
		desk.jump("frost")
		desk.weapon_nav.open("frost")
	elif "--iron-axe" in args and book.rows.has("iron_axe"):
		desk.jump("iron_axe")
		desk.weapon_nav.open("iron_axe")
	elif "--armour" in args: desk.library_nav.category("Armour")
	elif "--proficiency" in args: desk.library_nav.category("Proficiency")
	elif "--weapon-types" in args: desk.library_nav.category("Weapon types")
	elif "--animations" in args: desk.library_nav.category("Animations")
	elif "--characters" in args: go(4)
	elif "--actions" in args: go(0)
	elif "--playtest" in args: go(3)


func bind_builder() -> void:
	builder.persist = desk.persist
	desk.weapon_nav.attach(builder)
	builder.applied.connect(func(id):
		if desk.weapon_nav.active:
			desk.weapon_nav.saved(id)
			return
		var from_picker: bool = desk.library_nav.step == desk.library_nav.Step.LIST and book.rows[id].kind=="Weapons"
		desk.weapon_filter_id = ""
		desk.jump(id, "Properties")
		if from_picker: desk.weapon_nav.open(id,"Identity")
		desk.refresh_status("Saved to project files. Commit in Git to share."))


func _process(_delta: float) -> void:
	if not header: return
	var hidden: bool = beta.visible and ((beta.current_tab == 0 and beta.mode == 2) or (beta.current_tab == 3 and beta.playtest.full))
	header.visible = not hidden
	browser.sidebar.visible = beta.visible and beta.current_tab == 0 and beta.mode == 0
	if beta.visible and beta.current_tab != page and not (page in [5, 6] and beta.current_tab == 2):
		page = 5 if beta.current_tab == 2 else beta.current_tab
		highlight()


func highlight() -> void:
	for i in tabs: tint(tabs[i], i == (2 if page in [5, 6] else page))
	get_window().title = "Game Lab   |   " + ["Actions", "Combos", "Game Data", "Playtest", "Characters", "Combat tuning", "Game NPCs"][page]


func _open_motion() -> void:
	get_viewport().gui_release_focus()
	if beta.unsaved:
		beta._guard(_open_motion)
		return
	var motion: String = bridge.slots[browser.slot].fields.animation
	go(2)
	if desk.selected != motion: desk.jump(motion)
	desk.scroll.scroll_vertical = 0


func _choose() -> void:
	if beta.unsaved:
		beta._guard(_choose)
		return
	if page != 2: go(2)
	desk.hide()
	browser.choose()
	for i in tabs: tint(tabs[i], i == 0)
	get_window().title = "Game Lab  |  Choose an action set"


func _from_tuning(id: int) -> void:
	if bridge.by_id.has(id):
		var key: String = bridge.by_id[id]
		_pick(desk.selected if key == "@preview" else bridge.weapon, key)


func _pick(target: String, key: String) -> void:
	get_viewport().gui_release_focus()
	if beta.unsaved:
		beta._guard(_pick.bind(target, key))
		return
	if not book.rows.has(target): return
	if book.rows[target].kind == "Animations" and book.values(target).clip == "Unassigned":
		desk.refresh_status("Choose a motion in the animation library before previewing it.")
		return
	var shared: bool = book.rows[target].kind in ["Skills", "Animations"]
	var moves := book.slots(target)
	if not shared and not moves:
		go(2)
		desk.refresh_status("This selection has no actions. Add a skill in Moveset first.")
		return
	if not shared and not moves.has(key): key = moves.keys().front()
	if beta.visible: _capture()
	if not shared:
		if desk.characters: desk.open(false)
		if desk.selected != target or desk.section != "Moveset":
			desk.jump(target, "Moveset")
		desk.move = key
	desk.explicit_action = false
	browser.display(target, "@preview" if shared else key)
	_enter(0, target, key)


func _capture() -> void:
	if beta.playtest: beta.playtest.pause()
	if page in [0, 5, 6] and bridge.capture(beta.preview):
		_invalidate_combos()


func _save_draft() -> void:
	get_viewport().gui_release_focus()
	if beta.unsaved and not beta._save_changes(): return
	desk.save_profile()
	if beta.visible:
		beta._notice(book.error if book.error else "Saved to project files")
		beta.message.tooltip_text = desk.status.text


func _on_save() -> void:
	var previous := book.snapshot()
	if not bridge.capture(beta.preview) or previous == book.data(): return
	_invalidate_combos()
	if page == 0: browser._list()
	var changed := book.rows.keys().filter(func(key): return book.rows[key] != previous.rows.get(key))
	var ok := desk.save_edits(changed, previous.npcs != book.npcs)
	beta.call_deferred("_notice", "Saved to project files" if ok else book.error)


func _invalidate_combos() -> void:
	if beta.combos:
		beta.combos.queue_free()
		beta.combos = null


func go(destination: int) -> void:
	get_viewport().gui_release_focus()
	if page == destination and not browser.choosing: return
	if desk.visible and not desk.characters and desk.selected and (desk.weapon_nav.active or workspace.sessions.form()):
		workspace.sessions.remember()
		workspace.sessions.suspend()
		return_to_weapons = false
		workspace.resume_on_return = desk.selected
	if desk.weapon_nav.active:
		desk.weapon_nav.leave(func():
			return_to_weapons = not desk.weapon_nav.return_to_details
			go(destination))
		return
	if beta.visible and beta.unsaved:
		beta._guard(go.bind(destination))
		return
	if destination in [0, 8]:
		if destination == 8 or (desk.visible and desk.explicit_action):
			var id := desk.selected if desk.category in ["Skills", "Animations", "Weapons", "Weapon types"] else desk.weapon
			_pick(id, desk.move)
		elif book.rows.has(browser.target) and not browser.choosing:
			_pick(browser.target, browser.slot)
		else:
			_choose()
		return
	if beta.visible: _capture()
	_enter(destination)


func _compile(item: String, key: String, focus: String) -> void:
	if beta.current_tab == 1: beta._switch_tab(0)
	_invalidate_combos()
	bridge.compile(beta.preview, item, desk.actor, key, focus)
	beta.search.clear()
	beta._filter("")
	beta.mode = 0
	beta.preview.edit_title = ""
	beta.preview.edit_scope = ""
	if bridge.by_id.has(bridge.selected_id):
		var active_key: String = bridge.by_id[bridge.selected_id]
		var skill: String = bridge.slots[active_key].skill
		beta.preview.edit_title = book.title(focus if focus else skill)
		var kind: String = "Shared" if focus or book.rows[item].kind == "Weapon types" else "Weapon"
		beta.preview.edit_scope = kind + "  ·  " + book.title(focus if focus else item)
	beta.select_action(bridge.selected_id, true)
	beta._sync_fields()


func _enter(destination: int, target := "", key := "") -> void:
	var in_desk := destination in [2, 4]
	if not in_desk:
		var issue := book.validate()
		if issue or not book.rows.has(desk.weapon) or not Bridge.Preview.Npcs.valid(book.npcs):
			if not desk.visible: go(2)
			desk.refresh_status(issue if issue else "Choose a complete weapon and valid NPC setup.")
			return
	var actual := destination
	if destination == 7: actual = 3
	if destination in [5, 6]: actual = 2
	browser.choosing = false
	browser.filters.hide()
	browser.visible = actual == 0
	desk.visible = in_desk
	beta.visible = not in_desk
	beta.set_physics_process(not in_desk)
	beta.set_process_unhandled_key_input(not in_desk)
	if in_desk:
		desk.open(destination == 4)
		if destination==2 and workspace.resume_on_return:
			workspace.resume_editor()
		if destination==2 and return_to_weapons:
			return_to_weapons = false
			if desk.category=="Weapons": desk.library_nav.show_list("Weapons")
	else:
		if actual == 0:
			var shared: bool = book.rows[target].kind in ["Skills", "Animations"]
			_compile(desk.weapon if shared else target, key, target if shared else "")
		elif page in [2, 4] or page == -1:
			_compile(desk.weapon, desk.move, desk.selected if desk.category in ["Skills", "Animations"] else "")
		if actual == 3 and beta.current_tab == 3: beta.playtest.enter(beta.preview.snapshot())
		else: beta._switch_tab(actual)
		if actual == 0:
			beta._layout(0)
			beta.library_panel.hide()
			browser.sidebar.show()
			edit_scope.text = beta.preview.edit_scope
			edit_scope.tooltip_text = edit_scope.text
			edit_scope.add_theme_color_override("font_color", MINT if book.rows[target].kind == "Weapons" else GOLD)
			beta._notice("Project library")
		if actual == 2:
			beta.config.open_page(beta.Config.Page.NPCS if destination == 6 else beta.Config.Page.RULES)
		if actual == 3:
			var cache_key := {"character": desk.actor, "weapon": bridge.weapon, "draft": book.snapshot(), "slot": bridge.by_id, "focus": desk.selected}
			if setup_cache != cache_key:
				bridge.prepare(beta.playtest)
				setup_cache = cache_key.duplicate(true)
			if destination == 7: beta.playtest.select(3)
	page = destination if destination != 7 else 3
	highlight()
