extends Control
## Try fabric on the journal's model. Edits are per item, including pieces
## in the bag. Only Apply writes to the character or changes a network pose.

signal preview(mask: int, cloth: int, turn: bool)
signal finished(applied: bool)

const Gear := preload("res://inventory/gear.gd")
const Cloth := Gear.Tailoring
const Style := preload("res://interface/style.gd")
const PLACES := ["Hat", "Shirt", "Gloves", "Pants", "Shoes", "Cape"]
const CUTS := [Cloth.SHORT, Cloth.MEDIUM, Cloth.LONG]
const GRADES := [Cloth.DAMAGED, Cloth.NORMAL, Cloth.PRISTINE]
const SOFT := Color("637681")
const ACCENT := Color("f5d490")

var item := ""
var mask := 0
var length := Cloth.MEDIUM
var changes := {}
var _grade := -1
var _mend := false
var _sampled := Cloth.NORMAL
var _icon: Texture2D
var _gear: Gear
var _board: Control
var _choices := {}
var _slots := {}
var _colors: Array[Button] = []
var _lengths := {}
var _samples := {}
var _error := ""


func _ready() -> void:
	name = "Tailor"
	position = Vector2(44, 94)
	size = Vector2(768, 568)
	hide()
	for i in PLACES.size():
		var place: String = PLACES[i]
		var label: String = "Cape" if place == "Cape" else Gear.SLOTS[place]
		_slots[place] = _button(label, Rect2(26 + i * 121, 62, 111, 39), _slot.bind(place))
	_button("‹", Rect2(26, 115, 44, 57), _step.bind(-1)).name = "Previous"
	_button("›", Rect2(698, 115, 44, 57), _step.bind(1)).name = "Next"
	for i in range(1, Cloth.DYES.size()):
		var button := _button(Cloth.DYES[i], Rect2(26 + (i - 1) * 90, 231, 84, 72), _paint.bind(i))
		button.accessibility_name = button.text
		button.text = ""
		button.draw.connect(_swatch.bind(button, i))
		_colors.append(button)
	_button("Original", Rect2(448, 186, 121, 34), _paint.bind(0))
	_button("Match outfit", Rect2(579, 186, 163, 34), _match)
	for i in 3:
		var cut: int = CUTS[i]
		_lengths[cut] = _button(Cloth.LENGTHS[cut], Rect2(308 + i * 147, 329, 140, 42), _cut.bind(cut))
		var grade: int = GRADES[i]
		_samples[grade] = _button(Cloth.CONDITIONS[grade], Rect2(308 + i * 147, 396, 140, 42),
				_sample.bind(grade))
	_button("Mend all", Rect2(26, 495, 149, 46), _toggle_mend)
	_button("Cancel", Rect2(434, 495, 138, 46), func(): finished.emit(false))
	_button("Apply", Rect2(584, 495, 158, 46), apply)


func _button(label: String, rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.name = label.to_pascal_case() if label.length() > 1 else "Arrow"
	button.text = label
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 17 if label.length() > 1 else 28)
	button.add_theme_stylebox_override("focus", Style.box(Color.TRANSPARENT, Style.AQUA, 2))
	_select(button, false)
	button.pressed.connect(action)
	add_child(button)
	return button


func _select(button: Button, active: bool) -> void:
	var edge := ACCENT if active else SOFT
	button.add_theme_stylebox_override("normal", Style.box(Color("44362a") if active else Color("10222f"),
			edge, 2 if active else 1))
	button.add_theme_color_override("font_color", ACCENT if active else Style.PAPER)


func display(board: Control, focus_item := "") -> void:
	item = ""
	_board = board
	_gear = board.gear
	changes.clear()
	_mend = false
	_error = ""
	_choices.clear()
	mask = _gear.worn & ~Gear.WEAPONS
	length = _gear.cape_length
	for place in PLACES:
		_choices[place] = []
	for piece: String in Gear.PACK_ORDER:
		if Gear.can_dye(piece) and (_gear.cells.has(piece) or Gear.garment(mask, Gear.slot(piece)) == piece):
			_choices[Gear.slot(piece)].append(piece)
	var first := ""
	for place in PLACES:
		_slots[place].disabled = _choices[place].is_empty()
		if not _slots[place].disabled:
			first = place
	if first.is_empty():
		return
	show()
	if Gear.can_dye(focus_item) and focus_item in _choices[Gear.slot(focus_item)]:
		_try_on(focus_item)
	else:
		_slot(first)


func _slot(place: String) -> void:
	var worn := Gear.garment(mask, place)
	_try_on(_choices[place][0] if worn.is_empty() else worn)


func _step(by: int) -> void:
	var candidates: Array = _choices[Gear.slot(item)]
	_try_on(candidates[posmod(candidates.find(item) + by, candidates.size())])


func _try_on(piece: String) -> void:
	var turn := item.is_empty() or (piece == "Cape") != (item == "Cape")
	item = piece
	var place := Gear.slot(item)
	mask &= ~int(Gear.SLOT_MASKS.get(place, 0))
	if place == "Pants":
		mask &= ~Gear.ITEMS.Robes
	if item == "Robes":
		mask &= ~Gear.SLOT_MASKS.Pants
	mask |= Gear.ITEMS[item]
	_grade = -1
	refresh(turn)


func _dye() -> int:
	return changes.get(item, _gear.dyes.get(item, 0))


func _paint(dye: int) -> void:
	changes[item] = dye
	refresh()


func _match() -> void:
	var dye := _dye()
	for place in PLACES:
		var piece := Gear.garment(mask, place)
		if piece:
			changes[piece] = dye
	refresh()


func _cut(cut: int) -> void:
	length = cut
	if item != "Cape":
		_try_on("Cape")
	else:
		refresh()


func _sample(grade: int) -> void:
	_grade = -1 if _grade == grade else grade
	refresh()


func _toggle_mend() -> void:
	_mend = not _mend
	_grade = -1
	refresh()


func refresh(turn := false) -> void:
	_error = ""
	var slot := Gear.slot(item)
	var cloth := _gear.tailoring(mask, changes, length, _mend)
	if slot == "Hat":
		# The tailor needs to show the dye, even on a hidden helmet.
		cloth &= ~Cloth.HIDE_HELMET
	_icon = _board.get_node(item).dyed_icon(_dye(), Cloth.LENGTHS[length])
	var actual := Cloth.grade(cloth, slot)
	# Samples override the portrait only, even when a repair is queued.
	_sampled = actual if _grade < 0 else _grade
	cloth += ((_sampled - actual) * Cloth.DYES.size()) << Cloth.SHIFTS[slot]
	for place in PLACES:
		_select(_slots[place], place == slot)
	for i in _colors.size():
		_select(_colors[i], i + 1 == _dye())
	_select($Original, _dye() == 0)
	for cut in CUTS:
		_lengths[cut].disabled = _choices.Cape.is_empty()
		_select(_lengths[cut], length == cut)
	for grade in GRADES:
		_select(_samples[grade], grade == _sampled)
	$MendAll.disabled = not _gear.needs_mending()
	$MendAll.text = "Undo mend" if _mend else "Mend all"
	_select($MendAll, _mend)
	$Previous.disabled = _choices[slot].size() == 1
	$Next.disabled = $Previous.disabled
	_select($Apply, true)
	preview.emit(mask, cloth, turn)
	queue_redraw()


func apply() -> void:
	if _gear.tailor(changes, length, _mend):
		finished.emit(true)
	else:
		_error = "Could not save your changes."
		queue_redraw()


func _swatch(button: Button, id: int) -> void:
	var color: Color = Cloth.COLORS[id]
	Style.text(button, Cloth.DYES[id], 2, 57, 80, 14, Style.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	button.draw_rect(Rect2(7, 7, 70, 38), color)
	for i in 7:
		button.draw_rect(Rect2(7 + i * 10, 7, 4, 38), Color(Color.BLACK, 0.11))
	if id == _dye():
		Style.diamond(button, Vector2(42, 26), 10, Style.INK)
		Style.diamond(button, Vector2(42, 26), 6, ACCENT)


func _draw() -> void:
	if not item:
		return
	Style.panel(self, Rect2(Vector2.ZERO, size))
	Style.text(self, "Tailoring", 26, 31, 325, 26, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "Preview only  ·  Your gear stays equipped", 309, 31, 432, 16, Style.DIM,
			HORIZONTAL_ALIGNMENT_RIGHT)
	var extent := _icon.get_size()
	extent *= minf(62.0 / extent.x, 62.0 / extent.y)
	draw_texture_rect(_icon, Rect2(Vector2(120, 144) - extent * 0.5, extent), false)
	var label := "Cape" if item == "Cape" else Gear.item_name(item)
	Style.nameplate(self, label, 166, 132, 438, 21, Style.TITLE)
	var candidates: Array = _choices[Gear.slot(item)]
	var number := "%d / %d" % [candidates.find(item) + 1, candidates.size()]
	Style.text(self, number, 596, 144, 78, 17, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	var source := "In bag" if _gear.cells.has(item) else "Equipped"
	var remaining := _gear.durability[item]
	Style.text(self, "%s    ·    %s    ·    %d / 100 durability" %
			[source, Cloth.CONDITIONS[Cloth.condition(remaining)], remaining], 166, 158, 423, 16, Style.DIM)
	Style.rule(self, 26, 180, 716)
	Style.text(self, "Dye   ·   " + Cloth.DYES[_dye()], 26, 203, 412, 19, Style.GOLD)
	Style.text(self, "Cape length", 26, 337, 272, 18, Style.GOLD)
	Style.text(self, "All cuts protect against rain", 26, 361, 272, 15, Style.DIM)
	Style.text(self, "Preview condition", 26, 405, 272, 18, Style.GOLD)
	var sample := "Rain protection   100%" if item == "Cape" else "Cosmetic clothing"
	if Gear.ARMOR.has(item):
		sample = "Protection   %d%%" % Gear.piece_rating(item, _sampled)
	Style.text(self, sample, 26, 428, 272, 15, Style.DIM)
	Style.rule(self, 26, 465, 716)
	if _error:
		Style.text(self, _error, 26, 478, 715, 15, Style.RED)
	if _mend:
		Style.text(self, "Apply to restore gear", 191, 507, 235, 16, ACCENT)
		Style.text(self, "to 100 durability.", 191, 529, 235, 15, Style.DIM)
	else:
		Style.text(self, "Mends armor and clothing", 191, 507, 235, 16, Style.PAPER)
		Style.text(self, "worn or in your bag.", 191, 529, 235, 15, Style.DIM)
