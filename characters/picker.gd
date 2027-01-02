extends ColorRect

signal selected
signal cancelled

const Slots := preload("res://characters/slots.gd")
const Progression := preload("res://characters/progression.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const Portraits := preload("res://interface/class_portraits.gd")
const Style := preload("res://interface/style.gd")
const DISPLAY := preload("res://assets/menu/cinzel.ttf")
const GOLD := Color("f1c47d")
const IVORY := Color("fff0d6")
const INK := Color("091722")

enum Page { SLOTS, CREATE, REVIEW }

var return_label := "Back to menu"
var page := Page.SLOTS
var index := 0
var _class := ""
var _nickname := ""
var _existing := false
var _draft := {}


func _ready() -> void:
	get_node("/root/Preferences").fit_window(self)
	$Name.max_length = Slots.MAX_NAME
	$Name.text_changed.connect(func(_value): _validate())
	$Name.text_submitted.connect(func(_value): $Cards.get_child(0).grab_focus())
	$Continue.pressed.connect(_advance)
	$Back.pressed.connect(go_back)
	_style()


func open() -> void:
	show()
	page = Page.SLOTS
	$Heading.text = "Choose Character"
	$Hint.text = "Select a character or create one in an empty slot."
	$Name.hide()
	_close_preview()
	$Continue.hide()
	$Back.position.y = 643
	$Back.text = return_label
	$Message.text = ""
	_clear_cards(214)
	var focus: Button
	for i in Slots.COUNT:
		var character := Slots.read(i)
		var title := "Slot %02d" % (i + 1)
		var progress := Progression.new(character) if character.has("name") else null
		if progress:
			title += "   ·   Lv %d" % progress.level
		var card := _card(title, character.get("base_class", ""), false, progress.subclass if progress else "")
		if character.has("unavailable"):
			card.disabled = true
			_caption(card, "Unreadable slot", 227, 17)
			$Message.text = "A saved character could not be read. Its slot is protected."
		elif character.is_empty():
			_caption(card, "+", 99, 55, GOLD)
			_caption(card, "Create character", 227, 18)
			card.pressed.connect(_edit.bind(i))
		else:
			var role := Subclasses.label(character.base_class, progress.subclass)
			card.tooltip_text = "%s · %s" % [character.name, role]
			card.accessibility_name = "%s, %s" % [title, card.tooltip_text]
			_caption(card, character.name, 217, Style.fit(get_theme_default_font(), character.name, 196, 19))
			_caption(card, role, 247, 16, GOLD)
			card.pressed.connect(_select.bind(i))
			var customize := Button.new()
			customize.name = "Customize"
			customize.text = "Customize"
			customize.position.y = 301
			customize.size = Vector2(214, 44)
			customize.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			card.add_child(customize)
			customize.pressed.connect(_customize.bind(i))
			card.focus_neighbor_bottom = card.get_path_to(customize)
		if not card.disabled and (not focus or i == Slots.active.get("slot", -1)):
			focus = card
	if focus:
		focus.grab_focus()
	else:
		$Back.grab_focus()


func _select(slot: int) -> void:
	if Slots.select(slot):
		selected.emit()
	else:
		open()
		$Message.text = "Could not load this character."


func _edit(slot: int, reset := true) -> void:
	page = Page.CREATE
	index = slot
	if reset:
		_draft = {}
		_class = ""
		$Name.clear()
	$Heading.text = "Create Character"
	$Hint.text = "Slot %02d    ·    Enter a name and choose a class" % (index + 1)
	$Name.show()
	_close_preview()
	$Continue.show()
	$Continue.position.y = 580
	$Back.position.y = 643
	$Continue.text = "Review character"
	$Back.text = "Back to slots"
	_clear_cards(270)
	var group := ButtonGroup.new()
	for choice in Slots.CLASSES:
		var card := _card(choice, choice, true)
		card.toggle_mode = true
		card.button_group = group
		card.button_pressed = choice == _class
		card.pressed.connect(_choose.bind(choice))
	_validate()
	$Name.grab_focus()


func _choose(choice: String) -> void:
	if _class != choice:
		_draft = {}
	_class = choice
	_validate()


func _validate() -> void:
	var valid := Slots.valid_name($Name.text.strip_edges())
	$Continue.disabled = not valid or _class.is_empty()
	$Message.text = "Your name and class are permanent once confirmed."
	if not valid and not $Name.text.is_empty():
		$Message.text = "Enter a name of 1–16 characters."


func _customize(slot: int) -> void:
	var record := Slots.read(slot)
	if not record.has("name"):
		open()
		return
	index = slot
	_nickname = record.name
	_class = record.base_class
	_show_preview(record.appearance, true)


func _show_preview(draft: Dictionary, existing: bool) -> void:
	page = Page.REVIEW
	_existing = existing
	for item in [$Crest, $Heading, $Hint, $Name, $Cards]:
		item.hide()
	$Preview.open(_nickname, _class, draft)
	$Message.position = Vector2(650, 540)
	$Message.size.x = 550
	$Message.text = "Only your name and class are permanent."
	if existing:
		$Message.text = "Changes apply to this slot only."
	# Keep confirmation clear of the previous button to guard against double-clicks.
	$Continue.position = Vector2(915, 619)
	$Continue.size = Vector2(285, 54)
	$Back.position = Vector2(650, 619)
	$Back.size = Vector2(245, 54)
	$Continue.disabled = false
	$Continue.show()
	$Continue.text = "Save appearance" if existing else "Create character"
	$Back.text = "Cancel" if existing else "Edit character"
	$Back.focus_neighbor_bottom = ^"../Continue"
	$Back.grab_focus()


func _close_preview() -> void:
	$Preview.hide()
	for item in [$Crest, $Heading, $Hint]:
		item.show()
	$Message.position = Vector2(0, 555 if page == Page.SLOTS else 534)
	$Message.size.x = 1280
	$Back.position.x = 480
	$Back.size = Vector2(320, 45)
	$Back.focus_neighbor_bottom = ^""
	$Continue.position.x = 479
	$Continue.size = Vector2(322, 54)


func _advance() -> void:
	if page == Page.CREATE:
		_nickname = $Name.text.strip_edges()
		_show_preview(_draft, false)
	elif page == Page.REVIEW:
		if _existing:
			if Slots.update_appearance(index, $Preview.options) == OK:
				open()
				$Message.text = "Appearance saved."
			else:
				$Message.text = "Could not save your appearance."
			return
		var result := Slots.create(index, _nickname, _class, $Preview.options)
		if result == OK:
			selected.emit()
		elif Slots.read(index).has("name"):
			open()
			$Message.text = "This slot is already occupied. Choose another slot."
		else:
			$Message.text = "Could not save this character. Check your save folder."


func go_back() -> void:
	match page:
		Page.SLOTS:
			cancelled.emit()
		Page.CREATE:
			open()
		Page.REVIEW:
			if _existing:
				open()
			else:
				_draft = $Preview.options
				_edit(index, false)


func _clear_cards(top: float) -> void:
	for child in $Cards.get_children():
		$Cards.remove_child(child)
		child.queue_free()
	$Cards.position.y = top
	$Cards.size.y = 0
	$Cards.show()


func _card(title: String, choice: String, class_choice := false, subclass := "") -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(214, 249 if class_choice else 290)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	$Cards.add_child(card)
	if card.get_index() > 0:
		var previous := $Cards.get_child(card.get_index() - 1) as Button
		card.focus_neighbor_left = card.get_path_to(previous)
		previous.focus_neighbor_right = previous.get_path_to(card)
	if class_choice:
		card.focus_neighbor_top = card.get_path_to($Name)
		card.focus_neighbor_bottom = card.get_path_to($Continue)
	if not choice.is_empty():
		var image := TextureRect.new()
		image.texture = Portraits.for_character(choice, subclass)
		image.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.position = Vector2(10, 10) if class_choice else Vector2(24, 46)
		image.size = Vector2(194, 194) if class_choice else Vector2(166, 166)
		card.add_child(image)
	var label := _caption(card, title, 209 if class_choice else 6, 21 if class_choice else 16, GOLD)
	label.add_theme_font_override("font", DISPLAY)
	return card


func _caption(card: Button, value: String, top: int, size_px: int, tint := IVORY) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", tint)
	card.add_child(label)
	label.text = value
	label.position = Vector2(6, top)
	label.size = Vector2(202, 32)
	return label


func _box(fill: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(3)
	return box


func _style() -> void:
	var skin := Theme.new()
	skin.default_font = ThemeDB.fallback_font
	skin.default_font_size = 18
	skin.set_color("font_color", "Label", IVORY)
	var field := _box(Color("091722ed"), Color("947b54"))
	var focus := _box(Color.TRANSPARENT, IVORY, 2)
	for type in ["Button", "LineEdit"]:
		skin.set_stylebox("normal", type, field)
		skin.set_stylebox("focus", type, focus)
	skin.set_stylebox("hover", "Button", _box(Color("192c39"), GOLD))
	for state in ["pressed", "hover_pressed"]:
		skin.set_stylebox(state, "Button", _box(Color("503c22"), GOLD, 4))
	theme = skin
	$Message.modulate = GOLD
	$Continue.add_theme_stylebox_override("normal", _box(GOLD, IVORY))
	$Continue.add_theme_stylebox_override("hover", _box(IVORY, GOLD))
	$Continue.add_theme_stylebox_override("pressed", _box(Color("e0ae62"), GOLD))
	for state in ["normal", "focus", "hover", "pressed"]:
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		$Continue.add_theme_color_override(key, INK)
	for button in [$Continue, $Back]:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
