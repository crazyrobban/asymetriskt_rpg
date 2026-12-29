extends Control
## A page within Character. Browsing and moving focus never write a save.

signal back

const Style := preload("res://interface/style.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const Progression := preload("res://characters/progression.gd")
const Portraits := preload("res://interface/class_portraits.gd")


class Card extends BaseButton:
	var id := ""
	var art: AtlasTexture
	var selected := false
	var chosen := false
	var tint: Color
	var _emphasis := 0.0

	func _init(index: int) -> void:
		name = "Option%d" % (index + 1)
		size = Vector2(288, 342)
		position = Vector2(166 + 330 * index, 190)
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for event in [focus_entered, focus_exited]:
			event.connect(set_process.bind(true))

	func _gui_input(event: InputEvent) -> void:
		# A stationary cursor should not highlight a second portrait during keyboard navigation.
		if not disabled and not has_focus() and event is InputEventMouseMotion \
				and not event.relative.is_zero_approx():
			grab_focus()

	func _process(delta: float) -> void:
		# Ease toward the portrait without moving its hit box or text.
		var active := not disabled and (has_focus() or selected)
		var target := 1.0 if active else 0.0
		_emphasis = move_toward(_emphasis, target, delta * 6.0)
		set_process(_emphasis != target)
		queue_redraw()

	func display(can_choose: bool, draft: String, saved: String) -> void:
		selected = not id.is_empty() and id == draft
		chosen = not id.is_empty() and id == saved
		disabled = id.is_empty() or not can_choose
		focus_mode = FOCUS_NONE if disabled else FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
		accessibility_name = Subclasses.title(id)
		if id.is_empty():
			accessibility_name += ", locked"
		elif chosen:
			accessibility_name += ", your subclass"
		elif selected:
			accessibility_name += ", selected"
		accessibility_description = "" if disabled else "Select to review before confirming."
		set_process(true)
		queue_redraw()

	func _draw() -> void:
		if not art:
			return
		var hot := not disabled and has_focus()
		var marked := selected or chosen
		var edge := Style.GOLD if marked or hot else Style.BRASS
		if id.is_empty():
			edge = Color("70777c")
		var frame := Rect2(Vector2.ZERO, size)
		if marked or _emphasis > 0.0:
			var light := 0.016 if marked else _emphasis * 0.007
			for i in 8:
				draw_rect(frame.grow(i + 1), Color(edge, (8 - i) * light), false, 2)
		Style.panel(self, frame, edge, Color("101e29") if hot else Style.INK)
		var picture := Rect2(10, 10, 268, 268)
		var shade := 0.52 if id.is_empty() else (0.7 if disabled and not chosen else 1.0)
		var crop := 6.0 * smoothstep(0.0, 1.0, _emphasis)
		var region := Rect2(Vector2.ZERO, art.get_size()).grow(-crop)
		draw_texture_rect_region(art, picture, region, Color(shade, shade, shade))
		draw_rect(picture, Color(edge, 0.82), false, 1)
		draw_rect(Rect2(10, 278, 268, 54), Color(tint, 0.2 if marked else 0.065))
		if marked or id.is_empty():
			var badge := ("Your subclass" if chosen else "Selected") if marked else "Locked"
			var banner := Rect2(60, 237, 168, 32)
			draw_rect(banner, Color("0a141ff5"))
			draw_rect(banner, edge, false)
			Style.diamond(self, Vector2(74, 253), 3.5, edge)
			Style.diamond(self, Vector2(214, 253), 3.5, edge)
			Style.text(self, badge, 77, 253, 134, 16, Style.GOLD if marked else Style.DIM,
					HORIZONTAL_ALIGNMENT_CENTER)
		var color := Style.DIM if id.is_empty() else (Style.GOLD if marked else Style.PAPER)
		Style.text(self, Subclasses.title(id), 10, 305, 268, 25, color, HORIZONTAL_ALIGNMENT_CENTER, Style.TITLE)
		if hot:
			draw_rect(Rect2(6, 6, 276, 276), Color(Style.PAPER, 0.72), false)
		if marked:
			Style.diamond(self, Vector2(144, 341), 10, Style.INK)
			Style.diamond(self, Vector2(144, 341), 7, Style.GOLD)


var cards: Array[Card] = []
var confirm := Button.new()
var cancel := Button.new()
var draft := ""
var _player: CharacterBody3D
var _progress: Progression
var _role := ""
var _total_xp := 0
var _eligible := false
var _save_failed := false
var _status := ""
var _detail := ""
var _tone := Style.GOLD


func _ready() -> void:
	for i in 3:
		var card := Card.new(i)
		card.pressed.connect(_select.bind(card))
		cards.append(card)
		add_child(card)
	cancel.name = "Back"
	cancel.pressed.connect(back.emit)
	confirm.name = "Confirm"
	confirm.pressed.connect(_confirm)
	for button in [cancel, confirm]:
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.size = Vector2(246, 48)
		add_child(button)
	confirm.position = Vector2(653, 614)
	confirm.add_theme_stylebox_override("normal", Style.box(Color("573819"), Style.GOLD))
	confirm.add_theme_stylebox_override("hover", Style.box(Color("835021"), Style.PAPER, 2))
	confirm.add_theme_stylebox_override("disabled", Style.box(Color("111c27"), Color("46515b")))


func display(player: CharacterBody3D) -> void:
	_player = player
	_progress = player.progression
	_role = player.model.base_class
	accessibility_name = _role + " subclasses"
	draft = ""
	_save_failed = false
	for i in cards.size():
		cards[i].id = Subclasses.OPTIONS[_role][i]
		cards[i].art = Portraits.option(_role, i)
		cards[i].tint = Style.ROLE[_role]
	show()
	_refresh()
	if _eligible:
		cards[0].grab_focus()
	else:
		cancel.grab_focus()


func dismiss() -> void:
	hide()
	draft = ""
	_save_failed = false


func _process(_delta: float) -> void:
	# A party kill can unlock the choice while the gallery is open.
	if is_visible_in_tree() and _progress and (_total_xp != _progress.total_xp
			or _eligible != _progress.can_choose_subclass()):
		_refresh()


func _refresh() -> void:
	_total_xp = _progress.total_xp
	_eligible = _progress.can_choose_subclass()
	if not _eligible:
		draft = ""
	for card in cards:
		card.display(_eligible, draft, _progress.subclass)
		card.focus_neighbor_bottom = card.get_path_to(cancel if draft.is_empty() else confirm)
		if card.selected:
			confirm.focus_neighbor_top = confirm.get_path_to(card)
	cancel.text = "Choose later" if _eligible else "Back to character"
	cancel.position = Vector2(381 if _eligible else 517, 614)
	confirm.visible = _eligible
	confirm.disabled = draft.is_empty()
	confirm.focus_mode = FOCUS_NONE if confirm.disabled else FOCUS_ALL
	confirm.mouse_default_cursor_shape = CURSOR_ARROW if confirm.disabled else CURSOR_POINTING_HAND
	confirm.text = "Confirm choice" if confirm.disabled else "Confirm " + Subclasses.title(draft)
	_update_message()
	confirm.accessibility_description = "%s %s" % [_status, _detail]
	cancel.accessibility_description = "Return without saving." if _eligible else confirm.accessibility_description
	queue_redraw()


func _select(card: Card) -> void:
	if not is_visible_in_tree() or card.disabled or not _progress.can_choose_subclass():
		return
	draft = card.id
	_save_failed = false
	_refresh()


func _confirm() -> void:
	if not is_visible_in_tree() or draft.is_empty() or _player.health <= 0:
		return
	if _progress.choose_subclass(draft):
		back.emit()
		return
	_save_failed = true
	_refresh()
	if not _eligible:
		cancel.grab_focus()


func _update_message() -> void:
	var nickname: String = _player.character.get("name", "Player")
	var persistent: bool = _player.character.has("slot")
	_tone = Style.GOLD
	_detail = "Your base class, stats and skills stay the same."
	if not persistent:
		_detail = "No character slot selected. This choice lasts for this session only."
	if _progress.subclass:
		var title := Subclasses.title(_progress.subclass)
		_status = "%s already chose %s." % [nickname, title] if _save_failed else "You chose %s." % title
	elif _progress.subclass_error == ERR_FILE_CORRUPT or _progress.save_error != OK:
		_tone = Style.RED
		_status = "Could not read the subclass record." if _progress.subclass_error == ERR_FILE_CORRUPT \
				else "Could not load or save XP."
		_detail = "Check your character save before choosing a subclass."
	elif not _eligible:
		_status = "Unlocks at level %d   ·   %d XP to go" % [Subclasses.UNLOCK_LEVEL, _progress.xp_until_subclass()]
	elif draft.is_empty():
		_status = "Select a subclass to review it before confirming."
	elif persistent:
		_status = "Choose %s permanently for %s?" % [Subclasses.title(draft), nickname]
		if _save_failed:
			_detail = _status
			_status = "Could not save your subclass. Check save access and try again."
			_tone = Style.RED
	else:
		_status = "Choose %s for this session?" % Subclasses.title(draft)


func _draw() -> void:
	if not _progress:
		return
	draw_rect(Rect2(0, 69, 1280, 651), Color("040b13ad"))
	var name_text: String = _player.character.get("name", "Player")
	var header := "%s   ·   Level %d %s" % [name_text, _progress.level, _role]
	var header_width := get_theme_default_font().get_string_size(header, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var edge := floorf(640 - header_width * 0.5) - 22
	Style.rule(self, edge - 112, 103, 112)
	Style.rule(self, 1280 - edge, 103, 112)
	Style.text(self, header, 64, 103, 1152, 17, Style.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var heading := "Choose your subclass" if _eligible else _role + " subclasses"
	Style.text(self, heading, 0, 146, 1280, 34, Style.PAPER, HORIZONTAL_ALIGNMENT_CENTER, Style.TITLE)
	Style.text(self, _status, 35, 560, 1210, 19, _tone, HORIZONTAL_ALIGNMENT_CENTER)
	Style.text(self, _detail, 35, 587, 1210, 16, Style.DIM, HORIZONTAL_ALIGNMENT_CENTER)
