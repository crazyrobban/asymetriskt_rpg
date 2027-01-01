extends "res://tools/combat_lab_beta/chrome.gd"
## Select a type once to open the inherited item. Hover or focus to inspect first.
const Book := preload("res://game_data/library.gd")
const Gear := preload("res://tools/game_lab/weapon_layout.gd")
signal chosen(type_id: String)
signal create_type
signal cancelled
var book: Book
var search := LineEdit.new()
var grip: OptionButton
var method: OptionButton
var list := Control.new()
var preview: Panel
var buttons := {}
var count_label: Label


func start(source: Book) -> void:
	book = source
	surface(Rect2(0, 0, 1280, 62))
	label(self, Rect2(28, 0, 120, 62), "GAME LAB", 19)
	label(self, Rect2(162, 0, 710, 62), "NEW WEAPON    /    Choose a weapon type", 15, MINT)
	label(self, Rect2(62, 78, 1140, 48), "Which type should this weapon inherit from?", 27)
	label(self, Rect2(64, 129, 1150, 32), "Point to a type to see its settings. Select it to start editing your weapon.", 16, DIM)
	var box := surface(Rect2(61, 182, 549, 440))
	search.placeholder_text = "Find a weapon type"
	search.clear_button_enabled = true
	put(box, search, Rect2(17, 16, 514, 38))
	search.text_changed.connect(func(_q): populate())
	grip = options(box, Rect2(17, 65, 244, 36), Gear.filter_names(Gear.GRIPS), 0, func(_i): populate())
	method = options(box, Rect2(272, 65, 259, 36), Gear.filter_names(Gear.METHODS), 0, func(_i): populate())
	count_label = label(box, Rect2(19, 110, 490, 28), "", 12, GOLD)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(box, scroll, Rect2(16, 142, 518, 284))
	scroll.add_child(list)
	preview = surface(Rect2(625, 182, 594, 440))
	surface(Rect2(0, 652, 1280, 68))
	button(self, Rect2(61, 666, 238, 40), "+  Create a weapon type", create_type.emit).name = "SwitchCreation"
	button(self, Rect2(1087, 666, 132, 40), "Cancel", cancelled.emit)
	populate()
	search.grab_focus()


func _clear(node: Control) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func populate() -> void:
	_clear(list)
	buttons.clear()
	for key in book.weapon_types():
		if search.text and not book.title(key).containsn(search.text): continue
		if not Gear.matches(book.values(key), grip.selected, method.selected): continue
		var b := button(list, Rect2(2, 45 * buttons.size(), 495, 40), "  " + book.type_label(key) + "    ›", chosen.emit.bind(key))
		b.focus_mode = Control.FOCUS_ALL
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_entered.connect(show_type.bind(key))
		b.focus_entered.connect(show_type.bind(key))
		buttons[key] = b
	list.custom_minimum_size = Vector2(498, buttons.size() * 45)
	list.get_parent().scroll_vertical = 0
	count_label.text = "WEAPON TYPES    /    %d" % buttons.size()
	show_type(buttons.keys().front() if buttons else "")


func show_type(key: String) -> void:
	_clear(preview)
	for item in buttons: tint(buttons[item], key == item)
	if not key:
		label(preview, Rect2(25, 30, 545, 38), "No matching types", 21)
		label(preview, Rect2(25, 76, 545, 34), "Change the filters or create a weapon type below.", 15, DIM)
		return
	var values := book.values(key)
	var rules := Book.Rewards.resolve(book, key)
	label(preview, Rect2(25, 16, 544, 28), "INHERITED SETTINGS", 12, GOLD)
	label(preview, Rect2(25, 50, 544, 38), book.title(key), 23)
	var usage := Gear.summary(values, Gear.GRIPS) + "    /    " + Gear.summary(values, Gear.METHODS)
	var text := label(preview, Rect2(25, 90, 544, 45), usage, 15, MINT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var y := 149
	for pair in [["Base damage", str(values.base_damage)], ["Weight", str(values.mass) + " kg"], ["Reach", str(values.reach) + " cm"],
			["Skills", str(book.slots(key).size())], ["Proficiency rules", book.title(rules.source)], ["Skill pool", book.title(rules.pool)]]:
		label(preview, Rect2(25, y, 170, 32), pair[0], 14, DIM)
		label(preview, Rect2(204, y, 367, 32), pair[1], 15)
		y += 36
	var note := label(preview, Rect2(25, 370, 544, 55), "Your weapon follows future changes to this type. Only settings you customise stay local.", 14, DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
