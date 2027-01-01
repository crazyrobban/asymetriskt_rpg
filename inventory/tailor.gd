extends Control
## Try finishes on the journal's model. Edits are per item, including pieces
## in the bag. Only Apply writes to the character or changes a network pose.

signal preview(mask: int, cloth: int, turn: bool)
signal finished(applied: bool)

const Gear := preload("res://inventory/gear.gd")
const Cloth := Gear.Tailoring
const Blade := preload("res://player/one_handed_blade.gd")
const Tile := preload("res://inventory/item_tile.gd")
const WeaponView := preload("res://inventory/weapon_view.gd")
const Style := preload("res://interface/style.gd")
const PLACES := ["Hat", "Shirt", "Gloves", "Pants", "Shoes", "Cape"]
const TABS := PLACES + ["Weapons"]
const CUTS := [Cloth.SHORT, Cloth.MEDIUM, Cloth.LONG]
const GRADES := [Cloth.DAMAGED, Cloth.NORMAL, Cloth.PRISTINE]
const BANDS := {
	Cloth.DAMAGED: "0–%d" % Cloth.DAMAGED_THROUGH,
	Cloth.NORMAL: "%d–%d" % [Cloth.DAMAGED_THROUGH + 1, Cloth.PRISTINE_FROM - 1],
	Cloth.PRISTINE: "%d–%d" % [Cloth.PRISTINE_FROM, Gear.MAX_DURABILITY],
}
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
var _view: WeaponView
var _board: Control
var _choices := {}
var _slots := {}
var _colors: Array[Button] = []
var _lengths := {}
var _samples := {}
var _error := ""


func _ready() -> void:
	name = "Tailor"
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	position = Vector2(44, 94)
	size = Vector2(768, 568)
	hide()
	for i in TABS.size():
		var place: String = TABS[i]
		var label: String = "Cape" if place == "Cape" else Gear.SLOTS.get(place, place)
		_slots[place] = _button(label, Rect2(26 + i * 104, 62, 92, 39), _slot.bind(place))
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
		_samples[grade] = _button(Cloth.CONDITIONS[grade], Rect2(308 + i * 147, 392, 140, 40),
				_sample.bind(grade))
		_samples[grade].accessibility_name = Cloth.CONDITIONS[grade] + ", " + BANDS[grade] + " durability"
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
	mask = _gear.worn
	length = _gear.cape_length
	for place in TABS:
		_choices[place] = []
	for piece: String in Gear.PACK_ORDER:
		if (Gear.can_dye(piece) or Gear.has_weapon_finish(piece)) and (_gear.cells.has(piece) or _gear.wearing(piece)):
			_choices[_tab(piece)].append(piece)
	var first := ""
	for place in TABS:
		_slots[place].disabled = _choices[place].is_empty()
		if not _slots[place].disabled and (place != "Weapons" or not first):
			first = place
	if first.is_empty():
		return
	show()
	if focus_item in _choices.get(_tab(focus_item), []):
		_try_on(focus_item)
	else:
		_slot(first)


func _tab(piece: String) -> String:
	return "Weapons" if Gear.has_weapon_finish(piece) else Gear.slot(piece)


func _slot(place: String) -> void:
	var worn: String
	if place == "Weapons":
		worn = Gear.BY_ID.get(Gear.main_hand(_gear.worn), "")
	else:
		worn = Gear.garment(mask, place)
	_try_on(_choices[place][0] if worn.is_empty() else worn)


func _step(by: int) -> void:
	var candidates: Array = _choices[_tab(item)]
	_try_on(candidates[posmod(candidates.find(item) + by, candidates.size())])


func _try_on(piece: String) -> void:
	var turn := item.is_empty() or (piece == "Cape") != (item == "Cape")
	if Gear.has_weapon_finish(item) or Gear.has_weapon_finish(piece):
		turn = piece != item
	item = piece
	var place := _tab(item)
	# Only the portrait tries on the new weapon. Keep compatible partners
	# and go back to the real pair as soon as we leave the Weapons tab.
	mask = (mask & ~Gear.WEAPONS) | (_gear.worn & Gear.WEAPONS)
	if place == "Weapons":
		var bit: int = Gear.ITEMS[item]
		if not Gear.valid_loadout(mask | bit):
			mask &= ~Gear.WEAPONS
			if bit & Gear.SHIELDS:
				var main := Gear.main_hand(_gear.worn)
				mask |= main if main & Gear.SHIELD_PARTNERS else Gear.ITEMS.Sword
			elif item == "SecondDagger":
				mask |= Gear.ITEMS.Dagger
	else:
		mask &= ~int(Gear.SLOT_MASKS.get(place, 0))
		if place == "Pants":
			mask &= ~Gear.ITEMS.Robes
		if item == "Robes":
			mask &= ~Gear.SLOT_MASKS.Pants
	mask |= Gear.ITEMS[item]
	_grade = -1
	refresh(turn)


# Start with the broad face of the blade or shield visible. Choosing another
# finish of the same piece leaves the player's hand-turned view alone.
func facing() -> float:
	if item == "Cape":
		return PI - 0.32
	if Gear.has_weapon_finish(item):
		var off := Gear.off_hand(mask)
		if off & Gear.SHIELDS:
			return -0.34
		if off == Gear.ITEMS.Staff:
			return -0.12
		match item:
			"Axe", "Greataxe": return -0.94
			"Sword": return -0.67
			"Mace": return -0.23
			"Dagger": return -0.34 if not off else 0.12
	return 0.25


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
	var slot := _tab(item)
	var weapon := slot == "Weapons"
	var cloth := _gear.tailoring(mask, changes, length, _mend)
	var left: bool = Gear.off_hand(mask) == Gear.ITEMS[item]
	var actual := Cloth.hand_grade(cloth, left) if weapon else Cloth.grade(cloth, slot)
	# Samples override the portrait only, even when a repair is queued.
	_sampled = actual if _grade < 0 else _grade
	if weapon:
		cloth = Cloth.with_hand_grade(cloth, left, _sampled)
		if not _view:
			_view = WeaponView.new()
			_view.name = "Inspection"
			_view.position = Vector2(26, 188)
			_view.size = Vector2(716, 188)
			add_child(_view)
		_view.display(item, _sampled)
		_icon = Tile.weapon_icon(item, _gear.condition(item))
	else:
		cloth += ((_sampled - actual) * Cloth.DYES.size()) << Cloth.SHIFTS[slot]
		_icon = _board.get_node(item).dyed_icon(_dye(), Cloth.LENGTHS[length])
	if _view:
		_view.visible = weapon
	for place in TABS:
		_select(_slots[place], place == slot)
	for i in _colors.size():
		_colors[i].visible = not weapon
		_select(_colors[i], i + 1 == _dye())
	$Original.visible = not weapon
	$MatchOutfit.visible = not weapon
	_select($Original, _dye() == 0)
	for cut in CUTS:
		_lengths[cut].visible = not weapon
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
	var weapon := Gear.has_weapon_finish(item)
	Style.text(self, "Armory" if weapon else "Tailoring", 26, 31, 325, 26, Style.GOLD,
			HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "Preview only  ·  Your gear stays equipped", 309, 31, 432, 16, Style.DIM,
			HORIZONTAL_ALIGNMENT_RIGHT)
	var extent := _icon.get_size()
	extent *= minf(62.0 / extent.x, 62.0 / extent.y)
	draw_texture_rect(_icon, Rect2(Vector2(120, 144) - extent * 0.5, extent), false)
	var label := "Cape" if item == "Cape" else _gear.display_name(item)
	Style.nameplate(self, label, 166, 132, 438, 21, Style.TITLE)
	var candidates: Array = _choices[_tab(item)]
	var number := "%d / %d" % [candidates.find(item) + 1, candidates.size()]
	Style.text(self, number, 596, 144, 78, 17, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	var source := "In bag" if _gear.cells.has(item) else "Equipped"
	var remaining := _gear.durability[item]
	var current: String = Cloth.CONDITIONS[Cloth.condition(remaining)]
	if Gear.is_weapon(item):
		current = "%d damage" % Blade.base_damage(Gear.ITEMS[item], _gear.condition(item))
	elif Gear.SHIELD_STATS.has(item):
		current = "%d%% block" % Gear.SHIELD_STATS[item].rating if remaining else "Broken"
	Style.text(self, "%s    ·    %s    ·    %d / 100 durability" % [source, current, remaining],
			166, 158, 423, 16, Style.DIM)
	Style.rule(self, 26, 180, 716)
	if not weapon:
		Style.text(self, "Dye   ·   " + Cloth.DYES[_dye()], 26, 203, 412, 19, Style.GOLD)
		Style.text(self, "Cape length", 26, 337, 272, 18, Style.GOLD)
		Style.text(self, "All cuts protect against rain", 26, 361, 272, 15, Style.DIM)
	Style.text(self, "Preview condition", 26, 405, 272, 18, Style.GOLD)
	var sample := "Rain protection   100%" if item == "Cape" else "Cosmetic clothing"
	if Gear.SHIELD_STATS.has(item):
		sample = "Broken   ·   Cannot block" if not remaining and _sampled == Cloth.DAMAGED \
				else "Block   %d%%" % Gear.SHIELD_STATS[item].rating
	elif weapon:
		sample = "%d damage" % Blade.base_damage(Gear.ITEMS[item], _sampled)
	elif Gear.ARMOR.has(item):
		sample = "Protection   %d%%" % Gear.piece_rating(item, _sampled)
	if weapon:
		sample = Cloth.CONDITIONS[_sampled] + "   ·   " + sample
	Style.text(self, sample, 26, 428, 272, 15, Style.DIM)
	for grade in GRADES:
		Style.text(self, BANDS[grade], _samples[grade].position.x, 447, 140, 14,
				ACCENT if _sampled == grade else Style.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	Style.rule(self, 26, 465, 716)
	if _error:
		Style.text(self, _error, 26, 478, 715, 15, Style.RED)
	if Gear.SHIELD_STATS.has(item):
		Style.text(self, "Mend all skips shields", 191, 507, 235, 16, ACCENT)
		Style.text(self, "and items on the ground.", 191, 529, 235, 15, Style.DIM)
	elif _mend:
		Style.text(self, "Apply to restore gear", 191, 507, 235, 16, ACCENT)
		Style.text(self, "to 100 durability.", 191, 529, 235, 15, Style.DIM)
	else:
		Style.text(self, "Mends weapons, armor", 191, 507, 235, 16, Style.PAPER)
		Style.text(self, "and clothing you carry.", 191, 529, 235, 15, Style.DIM)
