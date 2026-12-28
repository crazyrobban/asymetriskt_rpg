extends Control
## A spell belongs to the caster. Ready it here or press its own shortcut in play.

signal prepare_requested

const Style := preload("res://interface/style.gd")
const Door := preload("res://spells/dimension_door.gd")
const EMPTY := "No spells found yet"

var _player: CharacterBody3D
var _mana := -1
var _prepare := Button.new()


func _ready() -> void:
	_prepare.name = "Ready"
	_prepare.position = Vector2(72, 577)
	_prepare.size = Vector2(358, 49)
	_prepare.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_prepare.pressed.connect(request_spell)
	add_child(_prepare)


func display(player: CharacterBody3D) -> void:
	_player = player
	_prepare.visible = _player.door != null
	_sync()
	queue_redraw()


func request_spell() -> void:
	if _prepare.is_visible_in_tree() and _player.door.can_prepare(_player):
		prepare_requested.emit()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _player:
		_sync()


func _sync() -> void:
	if _mana != _player.mana:
		_mana = _player.mana
		queue_redraw()
	if _player.door:
		_prepare.disabled = not _player.door.can_prepare(_player)
		if _prepare.disabled:
			_prepare.text = "Recover mana first" if not _mana else "Finish your move first"
		else:
			_prepare.text = "Ready spell   ·   1"


func _draw() -> void:
	if not _player:
		return
	var nameplate := "%s   ·   %s" % [_player.character.get("name", "Player"), _player.model.base_class]
	var font := get_theme_default_font()
	var y := 115 if _player.door else 172
	Style.text(self, nameplate, 72, y, 390, Style.fit(font, nameplate, 390, 18), Style.GOLD)
	Style.text(self, "Spell Book", 69, y + 55, 426, 57, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.rule(self, 72, y + 105, 354)
	if _player.door:
		_door()
	else:
		Style.text(self, EMPTY, 72, 337, 395, 24)
		Style.text(self, "Spells you discover will appear here.", 72, 375, 396, 18, Style.DIM)
	draw_texture_rect_region(Style.RESOURCES, Rect2(72, 480, 23, 23), Rect2(64, 0, 32, 32))
	Style.text(self, "Mana", 103, 491, 120, 19, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "%d / %d" % [_mana, _player.MAX_MANA], 242, 491, 184, 18,
			Style.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.bar(self, Rect2(74, 519, 350, 10), float(_mana) / _player.MAX_MANA, Style.TINT[2])


func _door() -> void:
	Style.mark(self, Style.Mark.DOOR, Vector2(96, 278), 51, Style.AQUA)
	Style.text(self, "Dimension Door", 136, 262, 310, 27, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "Channel   ·   %d mana per second" % Door.DRAIN, 137, 295, 308, 17, Style.AQUA)
	Style.text(self, "Open a two-way path for your party.", 72, 348, 395, 19)
	Style.text(self, "Hold left-click to anchor the first door.", 72, 385, 395, 17, Style.DIM)
	Style.text(self, "Aim and scroll to place the other end.", 72, 410, 395, 17, Style.DIM)
	Style.text(self, "Release to close both doors.", 72, 435, 395, 17, Style.DIM)
