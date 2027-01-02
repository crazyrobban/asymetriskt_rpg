extends Control
## Local character summary. The inventory owns all equipment changes.

signal inspect(item: String, slot: String)

const Style := preload("res://interface/style.gd")
const Portraits := preload("res://interface/class_portraits.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const Progression := preload("res://characters/progression.gd")
const Gear := preload("res://inventory/gear.gd")
const Melee := preload("res://player/melee.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Firebolt := preload("res://spells/firebolt_staff.gd")
const Dodge := preload("res://player/dodge.gd")
const SLOTS := ["Sword", "Shield", "Hat", "Cape", "Shirt", "Gloves", "Pants", "Shoes"]
const VITALS := ["Health", "Stamina", "Mana", "Experience"]
const DODGES := ["", "Side hop", "Combat roll", "Sidestep", "Teleport dodge"]


class WornItem extends BaseButton:
	var slot: String
	var item: String
	var title: String
	var icon: Texture2D
	var detail: String

	func _init(key: String) -> void:
		slot = key
		name = key
		size = Vector2(314, 54)
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND

	func show_item(bit: int, board: Control, mage: bool) -> void:
		item = Gear.ITEMS.find_key(bit) if bit else ""
		title = Gear.item_name(item) if bit else "Empty"
		icon = board.get_node(item).icon if bit else null
		detail = ""
		if bit and Gear.ARMOR.has(item):
			detail = "%d%%" % board.gear.protection(bit)
		elif bit & Gear.SHIELDS:
			detail = "%d/%d" % [board.gear.durability[item], Gear.MAX_DURABILITY]
		elif mage and bit == Gear.ITEMS.FireboltStaff:
			detail = "%d fire" % Firebolt.DAMAGE
		elif bit & Gear.WEAPONS:
			detail = "%d dmg" % Blade.base_damage(bit)
		elif slot == "Sword" and not bit:
			title = "Unarmed"
		elif slot == "Pants" and board.gear.worn & Gear.ITEMS.Robes:
			title = "Covered by robes"
		elif slot == "Cape" and bit:
			var chest: int = Gear.SLOT_MASKS.Shirt & board.gear.worn
			if chest:
				title = Gear.item_name(Gear.ITEMS.find_key(chest)) + " cloak"
		accessibility_name = Gear.SLOTS[slot] + ", " + title
		tooltip_text = "Inspect in inventory" if bit else "Find matching gear in inventory"
		if not bit and Gear.locked(slot, board.gear.worn):
			tooltip_text = "Inspect the robes covering this slot"
		queue_redraw()

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		if hot:
			draw_rect(Rect2(Vector2.ZERO, size), Color("e6c17d14"))
			draw_rect(Rect2(0, 3, 2, 48), Style.GOLD)
		draw_line(Vector2(0, 53), Vector2(size.x, 53), Color("cba1613b"))
		if icon:
			draw_texture_rect(icon, Rect2(4, 2, 50, 50), false)
		else:
			Style.diamond(self, Vector2(29, 27), 8, Color("7e765c"))
			Style.diamond(self, Vector2(29, 27), 6, Style.INK)
		var heading: String = "Main hand" if slot == "Sword" else Gear.SLOTS[slot]
		Style.text(self, heading, 63, 14, 155, 13, Style.GOLD if hot else Style.DIM)
		var pixels := Style.fit(get_theme_default_font(), title, 246, 17)
		Style.text(self, title, 63, 34, 246, pixels, Style.PAPER if icon else Style.DIM)
		Style.text(self, detail, 214, 14, 96, 13, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


class SubclassLink extends BaseButton:
	var title := ""
	var hint := ""
	var art: AtlasTexture
	var available := false

	func _init() -> void:
		name = "Subclasses"
		position = Vector2(56, 176)
		size = Vector2(316, 48)
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func display(role: String, progress: Progression) -> void:
		available = progress.can_choose_subclass()
		if progress.subclass:
			title = Subclasses.title(progress.subclass)
			hint = "Subclass"
			art = Portraits.for_character(role, progress.subclass)
		else:
			title = "Choose subclass" if available else "Subclasses"
			hint = "Ready" if available else "Level %d" % Subclasses.UNLOCK_LEVEL
			if progress.subclass_error == ERR_FILE_CORRUPT or progress.save_error != OK:
				hint = "Unavailable"
			art = null
		accessibility_name = title + ", " + hint
		accessibility_description = "Open the subclass choices for your " + role + "."
		queue_redraw()

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		var bounds := Rect2(Vector2.ZERO, size)
		draw_rect(bounds, Color("51361f") if hot or available else Color("0d1e2c"))
		draw_rect(bounds, Style.GOLD if hot or available else Style.BRASS, false, 2 if hot else 1)
		if art:
			draw_texture_rect(art, Rect2(6, 6, 36, 36), false)
		else:
			Style.mark(self, Style.Mark.STAR, Vector2(24, 24), 26, Style.GOLD)
		Style.text(self, title, 51, 24, 164, 18, Style.PAPER)
		Style.text(self, hint, 196, 24, 86, 14, Style.GOLD if hot or available else Style.DIM,
				HORIZONTAL_ALIGNMENT_RIGHT)
		draw_polyline(PackedVector2Array([Vector2(295, 18), Vector2(301, 24), Vector2(295, 30)]),
				Style.GOLD, 2, true)


var subclass_button := SubclassLink.new()
var _player: CharacterBody3D
var _items: Array[WornItem] = []
var _values := Vector4i.ZERO
var _role := ""
var _nickname := ""
var _dodge := Dodge.Kind.NONE
var _manage := Button.new()


func _ready() -> void:
	add_child(subclass_button)
	for slot: String in SLOTS:
		var row := WornItem.new(slot)
		row.position = Vector2(910, 160 + _items.size() * 54)
		row.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		row.pressed.connect(func(): inspect.emit(row.item, row.slot))
		_items.append(row)
		add_child(row)
	_manage.name = "Manage"
	_manage.text = "Manage equipment"
	_manage.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_manage.position = Vector2(910, 615)
	_manage.size = Vector2(314, 43)
	_manage.pressed.connect(inspect.emit.bind("", ""))
	add_child(_manage)


func display(player: CharacterBody3D, board: Control) -> void:
	_player = player
	_role = player.model.base_class
	_nickname = player.character.get("name", "Player")
	_dodge = Dodge.kind_for(_role, player.character.get("teleport_dodge", false))
	var worn: int = player.gear.worn
	for row in _items:
		var bit: int
		match row.slot:
			"Sword": bit = Gear.main_hand(worn)
			"Shield": bit = Gear.off_hand(worn)
			"Cape": bit = worn & Gear.ITEMS.Cape
			_: bit = worn & Gear.SLOT_MASKS[row.slot]
		row.show_item(bit, board, _role == "Mage")
	_sync()
	subclass_button.display(_role, _player.progression)
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _player:
		_sync()


func _sync() -> void:
	# A companion can earn the entire party XP while this page is open.
	var live := Vector4i(_player.health, floori(_player.stamina.current), _player.mana,
			_player.progression.total_xp)
	if live != _values:
		if live.w != _values.w:
			subclass_button.display(_role, _player.progression)
		_values = live
		queue_redraw()


func _draw() -> void:
	if not _player:
		return
	var progress = _player.progression
	var center := Vector2(88, 124)
	Style.diamond(self, center, 43, Style.BRASS)
	Style.diamond(self, center, 41, Style.INK)
	Style.diamond(self, center, 37, Color(Style.ROLE[_role], 0.18))
	Style.mark(self, Style.role_icon(_role), center, 42, Style.GOLD)
	var pixels := Style.fit(Style.TITLE, _nickname, 251, 33)
	Style.text(self, _nickname, 145, 110, 251, pixels, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "%s   ·   Level %d" % [_role, progress.level], 146, 144, 246, 18, Style.GOLD)
	var limits := Vector4i(_player.MAX_HEALTH, _player.stamina.MAXIMUM, _player.MAX_MANA, progress.xp_goal)
	for i in 4:
		_meter(i, 250 + 44 * i, progress.xp if i == 3 else _values[i], limits[i])
	var hint := "%d XP to level %d" % [progress.xp_goal - progress.xp, progress.level + 1]
	Style.text(self, hint, 56, 427, 205, 14, Style.DIM)
	Style.text(self, "%d total" % progress.total_xp, 246, 427, 126, 14, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	if progress.save_error != OK:
		Style.text(self, "XP could not be saved", 56, 449, 316, 14, Style.RED)
	_combat()
	Style.text(self, "Equipment", 910, 124, 314, 25, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.rule(self, 910, 154, 314)


func _meter(i: int, y: int, amount: int, maximum: int) -> void:
	draw_texture_rect_region(Style.RESOURCES, Rect2(56, y - 10, 20, 20), Rect2(i * 32, 0, 32, 32))
	Style.text(self, VITALS[i], 85, y, 128, 16)
	Style.text(self, "%d / %d" % [amount, maximum], 190, y, 182, 16, Style.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.bar(self, Rect2(58, y + 17, 312, 7), float(amount) / maximum, Style.TINT[i])


func _combat() -> void:
	var human = _player.model.human
	var attack: int = human.drawn_id
	var shield: String = _player.drawn_shield
	var block := "%d%%" % _player.ORDINARY_BLOCK
	if shield:
		block = "%d%%" % Gear.SHIELD_STATS[shield].rating if _player.gear.durability[shield] else "Broken"
	var damage := Blade.base_damage(attack) if attack else Melee.DAMAGE
	var cooldown := Melee.attack_cooldown(attack, _role == "Rogue")
	var weapon := Gear.item_name(Gear.ITEMS.find_key(attack)) if attack else "Punch"
	Style.text(self, "Combat", 56, 486, 316, 25, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.rule(self, 56, 511, 316)
	if _role == "Mage" and attack == Gear.ITEMS.FireboltStaff:
		_stat(539, weapon, "%d fire   ·   %d mana" % [Firebolt.DAMAGE, Firebolt.COST])
	else:
		_stat(539, weapon, "%d dmg   ·   %.2f s" % [damage, cooldown])
	_stat(572, "Armor protection", "%d%%" % Gear.armor_rating(human.equipment, human.tailoring))
	_stat(605, "Block reduction", block)
	_stat(638, DODGES[_dodge], "%d stamina" % Dodge.COST)


func _stat(y: int, label: String, value: String) -> void:
	Style.text(self, label, 56, y, 185, 16, Style.DIM)
	Style.text(self, value, 224, y, 148, 16, Style.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
