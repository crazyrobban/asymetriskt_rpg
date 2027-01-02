extends Control

signal toggle(item: String)
signal drop(item: String)
signal move(item: String, cell: Vector2i)
signal preview_outfit(mask: int)

const Skills := preload("res://characters/skill_slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Tile := preload("res://inventory/item_tile.gd")
const Firebolt := preload("res://spells/firebolt_staff.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const FONT := preload("res://assets/menu/cinzel.ttf")
const PLAIN_CAPE := preload("res://assets/inventory/cape.png")
const CELL := Tile.CELL
const BAG := Vector2(268, 0)
const GOLD := Color("f1c782")
const IVORY := Color("fff0d6")
const POSITIONS := {
	"Hat": Vector2(0, 0), "Cape": Vector2(130, 0),
	"Shirt": Vector2(0, 110), "Gloves": Vector2(130, 110),
	"Pants": Vector2(0, 220), "Sword": Vector2(130, 220),
	"Shoes": Vector2(0, 330), "Shield": Vector2(130, 330),
}
const SLOT_SIZE := Vector2(118, 102)
const DROP := Rect2(0, 438, 248, 44)

var _legs_label: Label
var _head_label: Label
var helmet := CheckBox.new()
var gear: Gear
var _bindings: Skills
var rogue: bool
var details := PanelContainer.new()
var _description := VBoxContainer.new()
var _target := Rect2()
var _valid := false
var _inspecting := ""
var _trial := ""
var _outfit_title := ""
@onready var _heading: Label = $"../Armor"
@onready var _title_color := _heading.get_theme_color("font_color")


# The sword marks the shared weapon slot when it is empty.
func slot_position(item: String) -> Vector2:
	var id: int = Gear.ITEMS[item]
	if Gear.ARMOR.has(item):
		return POSITIONS[Gear.slot(item)]
	if id & Gear.SECONDARY or (id == Gear.ITEMS.Staff and gear.worn & Gear.ITEMS.Sword):
		return POSITIONS.Shield
	return POSITIONS.Sword if id & Gear.PRIMARY else POSITIONS[item]


func setup(inventory: Gear, is_rogue: bool, bindings: Skills) -> void:
	gear = inventory
	_bindings = bindings
	mouse_exited.connect(_clear_target)
	rogue = is_rogue
	for item in Gear.ITEMS:
		var tile := Tile.new()
		tile.name = item
		tile.rare = item in Gear.RELIC_ITEMS
		if item == "Cape":
			tile.icon = PLAIN_CAPE
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		elif item == "Hat" or Gear.ARMOR.has(item):
			var folder := "ranger" if item == "Hat" or item in Gear.SETS.Shirt else "armor"
			tile.icon = load("res://assets/inventory/%s/%s.png" % [folder, item.to_snake_case()])
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		else:
			tile.icon = Tile.weapon_icon(item)
		tile.activated.connect(toggle.emit.bind(item))
		tile.drop_requested.connect(drop.emit.bind(item))
		tile.mouse_entered.connect(_inspect.bind(item))
		tile.mouse_exited.connect(_dismiss.bind(item))
		tile.focus_entered.connect(_inspect.bind(item))
		tile.focus_exited.connect(_dismiss.bind(item))
		add_child(tile)
	for item in POSITIONS:
		var label := Label.new()
		if item == "Pants":
			_legs_label = label
		elif item == "Hat":
			_head_label = label
		label.text = Gear.SLOTS[item]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = POSITIONS[item] + Vector2(0, 75)
		label.size = Vector2(SLOT_SIZE.x, 23)
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", GOLD)
		add_child(label)
	# Replace the caption on a filled head slot, leaving the full icon
	# for inspection, drag-and-drop and unequipping.
	helmet.name = "HideHelmet"
	helmet.position = POSITIONS.Hat + Vector2(3, 73)
	helmet.size = Vector2(SLOT_SIZE.x - 6, 26)
	helmet.text = "Hide helmet"
	helmet.tooltip_text = "Show your hair instead. Keep all armor protection."
	helmet.add_theme_font_size_override("font_size", 14)
	helmet.add_theme_color_override("font_color", GOLD)
	helmet.add_theme_color_override("font_pressed_color", IVORY)
	helmet.add_theme_color_override("checkbox_checked_color", GOLD)
	helmet.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	add_child(helmet)
	var border := StyleBoxFlat.new()
	border.bg_color = Color("09141afa")
	border.border_color = GOLD
	border.set_border_width_all(1)
	border.set_content_margin_all(16)
	border.shadow_size = 8
	border.shadow_color = Color(0, 0, 0, 0.6)
	details.name = "Stats"
	details.z_index = 1
	details.mouse_filter = MOUSE_FILTER_IGNORE
	details.add_theme_stylebox_override("panel", border)
	_description.mouse_filter = MOUSE_FILTER_IGNORE
	details.add_child(_description)
	add_child(details)
	details.hide()


# The same undyed cape takes its colors from the chest slot, even in a mixed set.
func _cape_style() -> String:
	var chest: int = gear.worn & Gear.SLOT_MASKS.Shirt
	return Gear.ITEMS.find_key(chest) if chest and gear.worn & Gear.ITEMS.Cape else ""


func refresh() -> void:
	# A successful equip, move or drop already restored the live outfit.
	_mark_trial("")
	details.hide()
	helmet.visible = bool(gear.worn & Gear.SLOT_MASKS.Hat)
	helmet.set_pressed_no_signal(gear.hide_helmet)
	_head_label.visible = not helmet.visible
	_legs_label.text = "Locked" if gear.worn & Gear.ITEMS.Robes else Gear.SLOTS.Pants
	var styles := {}
	for item in Gear.ARMOR:
		if gear.wearing(item):
			var piece: Dictionary = Gear.ARMOR[item]
			styles[piece.style] = piece.tier
	var title := "Unarmored"
	if styles.size() == 1:
		var style: String = styles.keys()[0]
		var group: String = Gear.PROFILES.get(style, Gear.ARMOR[style]).name
		title = "%s   ·   %s" % [group, styles[style]]
	elif styles.size() > 1:
		title = "Mixed armor"
	_outfit_title = "%s   ·   %d%% protection" % [title, gear.protection(gear.worn)]
	_heading.text = _outfit_title
	var cape := _cape_style()
	$Cape.original = PLAIN_CAPE if cape.is_empty() else load(
			"res://assets/inventory/cloaks/%s.png" % cape.to_snake_case())
	var used := 0
	for item in Gear.ITEMS:
		var tile: Tile = get_node(item)
		tile.spares = gear.spares.get(item, 0)
		tile.suggested = false
		var dye: int = gear.dyes.get(item, 0)
		tile.dye = Gear.Tailoring.COLORS[dye]
		tile.icon = tile.dyed_icon(dye, Gear.Tailoring.LENGTHS[gear.cape_length])
		tile.visible = gear.wearing(item) or gear.cells.has(item)
		if not tile.visible:
			continue
		if Gear.can_dye(item):
			var grade := Gear.Tailoring.condition(gear.durability[item])
			tile.damaged = grade == Gear.Tailoring.DAMAGED
			if Gear.ARMOR.has(item):
				tile.rating = Gear.piece_rating(item, grade)
		tile.equipped = gear.wearing(item)
		if tile.equipped:
			tile.position = slot_position(item)
			tile.size = SLOT_SIZE
		else:
			tile.position = BAG + Vector2(gear.cells[item]) * CELL
			tile.size = Vector2(Gear.footprint(item)) * CELL
			used += Rect2i(Vector2i.ZERO, Gear.footprint(item)).get_area()
		tile.queue_redraw()
	$"../Count".text = "%d / %d cells" % [used, Gear.GRID.x * Gear.GRID.y]
	queue_redraw()


# Opening an empty slot from the sheet highlights choices in place. Keep
# the bag order intact and leave the actual equip decision to the player.
func highlight_slot(slot: String) -> String:
	if Gear.locked(slot, gear.worn):
		get_node("Robes").grab_focus()
		return "Remove the robes to equip pants."
	var count := 0
	for item: String in gear.cells:
		if slot_position(item) != POSITIONS[slot]:
			continue
		var without_offhand := gear.worn & ~Gear.off_hand(gear.worn)
		if slot == "Shield" and item != "Torch" and not Gear.valid_loadout(without_offhand | Gear.ITEMS[item]):
			continue
		var tile: Tile = get_node(item)
		tile.suggested = true
		tile.queue_redraw()
		count += 1
	var title: String = "Main hand" if slot == "Sword" else Gear.SLOTS[slot]
	if not count:
		return title + "   ·   No matching items in your backpack."
	var label := "item" if count == 1 else "items"
	return "%s   ·   %d matching %s highlighted. Click to equip." % [title, count, label]


# Pin the outfit while Shift is down so crossing the bag to rotate the
# portrait does not change it. Only the portrait receives the proposed mask.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or event.echo:
		return
	if event.keycode != KEY_SHIFT and event.physical_keycode != KEY_SHIFT:
		return
	if not event.pressed:
		finish_trial()
	elif details.visible and Gear.ARMOR.has(_inspecting):
		_preview(Gear.ARMOR[_inspecting].style)


func _preview(style: String) -> void:
	var mask := _trial_outfit(style)
	if mask and mask != gear.worn:
		details.hide()
		_mark_trial(style)
		_heading.text = "Preview   ·   %s   ·   %d%%" % [Gear.PROFILES[style].name, gear.protection(mask)]
		preview_outfit.emit(mask)


func _trial_outfit(style: String) -> int:
	if not Gear.SETS.has(style):
		return 0
	var mask := gear.worn & (Gear.WEAPONS | Gear.ITEMS.Cape)
	for piece: String in Gear.SETS[style]:
		if not gear.owns(piece) or gear.ground.has(piece):
			return 0
		mask |= Gear.ITEMS[piece]
	return mask


func _mark_trial(style: String) -> void:
	if style == _trial:
		return
	var group := _trial if style.is_empty() else style
	_trial = style
	for piece: String in Gear.SETS[group]:
		var tile: Tile = get_node(piece)
		tile.previewed = not style.is_empty()
		tile.queue_redraw()
	if style.is_empty():
		_heading.text = _outfit_title
		_heading.add_theme_color_override("font_color", _title_color)
	else:
		_heading.add_theme_color_override("font_color", Color("9cebd4"))


func finish_trial() -> void:
	if _trial.is_empty():
		return
	_mark_trial("")
	preview_outfit.emit(gear.worn)
	if not _inspecting.is_empty():
		_inspect(_inspecting)


# An incoming hit in co-op can change a tooltip while the bag is open.
func refresh_wear() -> void:
	var source := inspected_item()
	var style := _trial
	refresh()
	if style:
		_preview(style)
	elif source:
		_inspect(source)


func inspected_item() -> String:
	return _inspecting if details.visible else ""


func _inspect(item: String) -> void:
	if get_viewport().gui_is_dragging():
		return
	_inspecting = item
	if not _trial.is_empty():
		return
	var tile: Tile = get_node(item)
	for child in _description.get_children():
		child.free()
	var cells := Gear.footprint(item)
	var cape := _cape_style() if item == "Cape" else ""
	_line(Gear.item_name(item) if cape.is_empty() else "Cloak", GOLD, 21)
	var slot: String = "Chest + legs" if item == "Robes" else Gear.SLOTS[Gear.slot(item)]
	_line("%s    ·    %s" % [slot, "Equipped" if tile.equipped else "In bag"])
	_separator()
	var bit: int = Gear.ITEMS[item]
	if Gear.ARMOR.has(item):
		_armor_details(item, tile)
	elif bit & Gear.SHIELDS:
		var stats: Dictionary = Gear.SHIELD_STATS[item]
		var remaining := gear.durability[item]
		_line("Armor while blocking   %d%%" % (stats.rating if remaining else 0))
		if remaining:
			_line("Pair with a sword, axe or mace")
			_line("Hold right mouse to block")
		else:
			_line("Broken • Swap or remove to block", Color("ff9980"))
	elif bit == Gear.ITEMS.Torch:
		_line("Lights the area while held")
		_line("Uses your off hand; replaces shields and two-handed weapons")
	elif Gear.WEAPON_DAMAGE.has(bit):
		var damage: Dictionary = Gear.WEAPON_DAMAGE[bit]
		var kind := "   (melee)" if bit == Gear.ITEMS.FireboltStaff else ""
		_line("Base damage   %d%s" % [Blade.base_damage(bit), kind])
		_line("Piercing %d   ·   Slashing %d   ·   Blunt %d" % [damage.piercing, damage.slashing, damage.blunt], GOLD)
		_line("Cooldown   %.2f s   ·   Melee   %d stamina" % [Melee.attack_cooldown(bit, rogue), Melee.stamina_cost(bit)])
		match bit:
			Gear.ITEMS.SecondDagger:
				_line("Equip a dagger first")
				_line("Alternate hands on each attack")
			Gear.ITEMS.Dagger:
				var key := _bindings.key_for(Skills.TRAUMA)
				_line(key + " for Trauma Attack on exposed heads" if key else "K to assign Trauma Attack")
			Gear.ITEMS.Mace:
				_line("Can knock off helmets")
			Gear.ITEMS.Sword:
				_line("Pairs with a shield or staff")
			Gear.ITEMS.FireboltStaff:
				_line("Mage   ·   Left click to cast", GOLD)
				_line("%d fire damage   ·   %d mana" % [Firebolt.DAMAGE, Firebolt.COST], GOLD)
				_line("Range   %d m   ·   Sets plants alight" % Firebolt.RANGE)
				_line("Other classes strike with the staff")
			Gear.ITEMS.Staff:
				_line("Pair with a sword to alternate")
			Gear.ITEMS.Axe:
				_line("One hand, shield optional")
			Gear.ITEMS.Greatsword, Gear.ITEMS.Greataxe:
				_line("Uses both hands")
	else:
		var column := _illustrate(tile)
		_line("Rain protection   100%" if item == "Cape" else "Cosmetic clothing", IVORY, 16, column)
		_line("Armor        0", IVORY, 16, column)
		if item == "Cape":
			_line("%s cape" % Gear.Tailoring.LENGTHS[gear.cape_length], GOLD, 16, column)
			if not gear.dyes.has(item):
				_line("Matches your chest armor" if cape.is_empty() else "Matches   " + Gear.item_name(cape), GOLD, 16, column)
			_line("Prevents slower stamina recovery in rain", IVORY, 15)
	if Gear.can_dye(item):
		var grade := Gear.Tailoring.condition(gear.durability[item])
		_line("%s    ·    %s    ·    T to tailor" % [Gear.Tailoring.CONDITIONS[grade],
				Gear.Tailoring.DYES[gear.dyes.get(item, 0)]], GOLD, 15)
	_line("Durability   %d / %d" % [gear.durability[item], Gear.MAX_DURABILITY])
	_line("Bag size     %d × %d   (%d cells)" % [cells.x, cells.y, cells.x * cells.y])
	_separator()
	if not Gear.locked(item, gear.worn):
		_line("Click to %s" % ("unequip" if tile.equipped else "equip"), GOLD)
	details.show()
	details.reset_size()
	details.position = tile.position + Vector2(tile.size.x + 10, 0)
	# Leave a 16 px window margin when a wide tooltip needs the outer gutter.
	var left := tile.position.x - 10.0 - details.size.x
	if details.position.x + details.size.x > size.x and global_position.x + left >= 16.0:
		details.position.x = left
	details.position.y = minf(details.position.y, size.y - details.size.y)


func _armor_details(item: String, tile: Tile) -> void:
	var armor: Dictionary = Gear.ARMOR[item]
	var column := _illustrate(tile)
	var rare := item in Gear.RELIC_ITEMS
	if rare:
		_line("Very Rare   ·   " + armor.tier, Color("d2b4ff"), 16, column)
	else:
		_line(armor.tier + " armor", IVORY, 16, column)
	var grade := Gear.Tailoring.condition(gear.durability[item])
	var rating := Gear.piece_rating(item, grade)
	_line("Adds %d%% protection" % rating, IVORY, 16, column)
	if tile.spares:
		_line("%d spare · Replaces at zero durability" % tile.spares, GOLD, 15, column)
	if rating < armor.rating:
		_line("%d%% when mended" % armor.rating, Color("ffac93"), 16, column)
	if not tile.equipped and not Gear.locked(item, gear.worn):
		var replace: int = Gear.SLOT_MASKS[armor.slot]
		if item == "Robes":
			replace |= Gear.SLOT_MASKS.Pants
		var total := gear.protection((gear.worn & ~replace) | Gear.ITEMS[item])
		var current := gear.protection(gear.worn)
		var color := IVORY if total == current else (Color("abe2a6") if total > current else Color("ffac93"))
		_line("Total if equipped   %d%%" % total, color, 16, column)
	if Gear.SETS.has(armor.style):
		var worn := 0
		for piece: String in Gear.SETS[armor.style]:
			if gear.wearing(piece):
				worn += 1
		_line("%s · %d/%d worn" % [Gear.PROFILES[armor.style].name, worn, Gear.PIECES.size()], GOLD, 15, column)
		if worn != Gear.PIECES.size():
			var available := _trial_outfit(armor.style) != 0
			var missing := "Collect all five pieces to preview" if rare else "Recover dropped pieces to preview the set"
			_line("Hold Shift to preview the set" if available else missing, Color("9cebd4") if available else GOLD)
	if item == "Robes":
		_line("Stores pants and locks the leg slot", GOLD)
	elif Gear.locked(item, gear.worn):
		_line("Remove robes to unlock this slot", GOLD)


func _illustrate(tile: Tile) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	_description.add_child(row)
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(108, 108)
	picture.texture = tile.icon
	picture.texture_filter = tile.texture_filter
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(picture)
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	return column


func _separator() -> void:
	var separator := HSeparator.new()
	separator.mouse_filter = MOUSE_FILTER_IGNORE
	_description.add_child(separator)


func _line(text: String, color := IVORY, font_size := 16, parent: Control = _description) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	if font_size > 16:
		label.add_theme_font_override("font", FONT)
	parent.add_child(label)


func _dismiss(item: String) -> void:
	if item == _inspecting:
		_inspecting = ""
		details.hide()


func _cell(at: Vector2, data: Dictionary) -> Vector2i:
	var offset: Vector2 = data.offset
	if data.equipped:
		offset = Vector2(Gear.footprint(data.item)) * CELL / 2
	return Vector2i(((at - BAG - offset) / CELL).round())


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not Gear.ITEMS.has(data.get("item")):
		return false
	if DROP.has_point(at):
		_target = DROP
		_valid = true
	elif at.x < BAG.x:
		_target = Rect2(slot_position(data.item), SLOT_SIZE)
		_valid = not data.equipped and _target.has_point(at)
		if Gear.locked(data.item, gear.worn):
			_valid = false
	else:
		var cell := _cell(at, data)
		_target = Rect2(BAG + Vector2(cell) * CELL, Vector2(Gear.footprint(data.item)) * CELL)
		_valid = gear.fits(data.item, cell)
	queue_redraw()
	return _valid


func _drop_data(at: Vector2, data: Variant) -> void:
	if not _can_drop_data(at, data):
		return
	if DROP.has_point(at):
		drop.emit(data.item)
	elif at.x < BAG.x:
		toggle.emit(data.item)
	else:
		move.emit(data.item, _cell(at, data))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_DRAG_BEGIN:
		finish_trial()
	if what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END:
		helmet.mouse_filter = MOUSE_FILTER_IGNORE if what == NOTIFICATION_DRAG_BEGIN else MOUSE_FILTER_STOP
		details.hide()
		_clear_target()


func _clear_target() -> void:
	_target = Rect2()
	queue_redraw()


func _draw() -> void:
	if not gear:
		return
	var edge := Color("49505a")
	for item in POSITIONS:
		var rect := Rect2(POSITIONS[item], SLOT_SIZE).grow(-2)
		draw_rect(rect, Color("11212c"))
		draw_rect(rect, edge, false)
		if item == "Pants" and gear.worn & Gear.ITEMS.Robes:
			draw_rect(rect, Color("30261c"))
			draw_string(FONT, rect.position + Vector2(0, 48), "Robes", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 16, GOLD)
			continue
		var texture: Texture2D = get_node(item).icon
		var scaled := texture.get_size() * 61.0 / texture.get_height()
		draw_texture_rect(texture, Rect2(rect.get_center() - scaled / 2 - Vector2(0, 10), scaled),
				false, Color(0.75, 0.82, 0.93, 0.33))
	draw_rect(DROP.grow(-2), Color("251f20"))
	draw_rect(DROP.grow(-2), Color("825e48"), false)
	draw_string(FONT, DROP.position + Vector2(0, 28), "Drop item", HORIZONTAL_ALIGNMENT_CENTER,
			DROP.size.x, 17, GOLD)
	for y in Gear.GRID.y:
		for x in Gear.GRID.x:
			var rect := Rect2(BAG + Vector2(x, y) * CELL, Vector2.ONE * CELL).grow(-2)
			draw_rect(rect, Color("10202a"))
			draw_rect(rect, Color("31404a"), false)
	if _target.has_area():
		var color := Color("98ebbd") if _valid else Color("ff8470")
		draw_rect(_target, Color(color, 0.3))
		draw_rect(_target, color, false, 2)
