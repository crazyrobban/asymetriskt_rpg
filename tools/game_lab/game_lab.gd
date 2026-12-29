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
var local_path := Book.LOCAL
var project_path := Book.PROJECT
var tuning_path := "user://game_lab_tuning.cfg"
var setup_cache := {}


func _ready() -> void:
	book.check_npcs = Bridge.Preview.Npcs.valid
	var restored := book.read_file(local_path)
	if not restored and FileAccess.file_exists(project_path):
		var published := ResourceLoader.load(project_path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if published and published.has_meta("library"): book.restore_data(published.get_meta("library"))
	if not Bridge.Preview.Npcs.valid(book.npcs): book.npcs = {}
	beta = Editor.instantiate()
	beta.use_lab_draft = true
	beta.settings_path = tuning_path
	add_child(beta)
	beta.prompt.dialog_text = "Save your tuning changes before continuing?"
	desk = Desk.new()
	desk.book = book
	desk.profile_path = local_path
	desk.publish_path = project_path
	desk.visit.connect(go)
	put(self, desk, Rect2(0, 0, 1280, 720))
	header = surface(Rect2(0, 0, 677, 54), Color("0c1926"))
	label(header, Rect2(15, 0, 118, 54), "GAME LAB", 19)
	for i in [0, 1, 2, 4, 3]:
		var caption: String = ["Actions", "Combos", "Game Data", "Playtest", "Characters"][i]
		var b := button(header, Rect2(128 + tabs.size() * 109, 9, 105, 36), caption, go.bind(i))
		tabs[i] = b
	go(2)
	if book.error: desk.refresh_status(book.error)
	var args := OS.get_cmdline_user_args()
	if "--characters" in args: go(4)
	elif "--actions" in args: go(0)
	elif "--playtest" in args: go(3)


func _process(_delta: float) -> void:
	if not header: return
	var hidden: bool = beta.visible and ((beta.current_tab == 0 and beta.mode == 2) or (beta.current_tab == 3 and beta.playtest.full))
	header.visible = not hidden
	if beta.visible and beta.current_tab != page and not (page in [5, 6] and beta.current_tab == 2):
		page = 5 if beta.current_tab == 2 else beta.current_tab
		highlight()


func highlight() -> void:
	for i in tabs: tint(tabs[i], i == (2 if page in [5, 6] else page))
	get_window().title = "Game Lab   |   " + ["Actions", "Combos", "Game Data", "Playtest", "Characters", "Combat tuning", "Game NPCs"][page]


func go(destination: int) -> void:
	get_viewport().gui_release_focus()
	if page == destination: return
	if beta.visible and beta.unsaved:
		beta._guard(go.bind(destination))
		return
	if beta.visible and page >= 0:
		if beta.playtest: beta.playtest.pause()
		if page in [0, 5, 6] and bridge.capture(beta.preview) and beta.combos:
			beta.combos.free()
			beta.combos = null
	var in_desk := destination in [2, 4]
	if not in_desk:
		var issue := book.validate()
		if issue or not book.rows.has(desk.weapon) or not Bridge.Preview.Npcs.valid(book.npcs):
			desk.refresh_status(issue if issue else "Choose a complete weapon and valid NPC setup.")
			return
	var actual := destination
	if destination == 7: actual = 3
	if destination in [5, 6]: actual = 2
	desk.visible = in_desk
	beta.visible = not in_desk
	beta.set_physics_process(not in_desk)
	beta.set_process_unhandled_key_input(not in_desk)
	if in_desk:
		desk.open(destination == 4)
	else:
		if page in [2, 4] or page == -1:
			bridge.compile(beta.preview, desk.weapon, desk.actor, desk.move, desk.selected if desk.category in ["Skills", "Animations"] else "")
			beta.weapon_label.text = book.title(desk.weapon)
			beta.weapon_label.tooltip_text = beta.weapon_label.text
			beta.weapon_label.add_theme_font_size_override("font_size", 14)
			for id in beta.library:
				var entry: Dictionary = bridge.slots.get(bridge.by_id.get(id, ""), {})
				var caption := book.title(entry.skill) if entry and entry.skill else Bridge.Preview.action_title(id)
				beta.library[id].text = "  " + caption
				beta.library[id].clip_text = true
				beta.library[id].tooltip_text = caption
			beta.search.clear()
			beta._filter("")
			beta.dirty = true
			beta.saved = beta.preview.snapshot()
			beta.unsaved = false
			beta.return_frame = -1
			beta._sync_fields()
			beta.inspector.rebuild(true)
			if beta.current_tab == 1: beta._switch_tab(0)
			if beta.combos:
				beta.combos.free()
				beta.combos = null
		if page in [2, 4]:
			beta.mode = 0
			beta.select_action(bridge.selected_id, true)
		if actual == 3 and beta.current_tab == 3: beta.playtest.enter(beta.preview.snapshot())
		else: beta._switch_tab(actual)
		if actual == 0:
			beta._layout(beta.mode)
			beta._notice("Shared motion · " + book.title(bridge.slots["@preview"].fields.animation) if bridge.slots.has("@preview") else "Local · " + book.title(desk.weapon))
		if actual == 2:
			beta.config.open_page(beta.Config.Page.NPCS if destination == 6 else beta.Config.Page.RULES)
		if actual == 3:
			var key := {"character": desk.actor, "weapon": desk.weapon, "draft": book.snapshot(), "slot": desk.move, "focus": desk.selected}
			if setup_cache != key:
				bridge.prepare(beta.playtest)
				setup_cache = key
			if destination == 7: beta.playtest.select(3)
	page = destination if destination != 7 else 3
	highlight()
