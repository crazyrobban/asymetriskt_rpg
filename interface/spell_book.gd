extends Control
## A spell belongs to the caster. Ready it here or press its own shortcut in play.

signal prepare_requested(spell: StringName)

const Style := preload("res://interface/style.gd")
const Stasis := preload("res://spells/stasis.gd")
const Firebolt := preload("res://spells/firebolt_staff.gd")
const FireIcon := preload("res://assets/inventory/firebolt_staff.png")
const Door := preload("res://spells/dimension_door.gd")
const EMPTY := "No spells found yet"

var _player: CharacterBody3D
var _mana := -1
var _door := Button.new()
var _stasis := Button.new()


func _ready() -> void:
	_button(_door, "Ready", 218, &"dimension_door")
	_button(_stasis, "ReadyStasis", 354, &"stasis")


func _button(button: Button, label: String, y: int, spell: StringName) -> void:
	button.name = label
	button.position = Vector2(327, y)
	button.size = Vector2(105, 40)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(request_spell.bind(spell))
	add_child(button)


func display(player: CharacterBody3D) -> void:
	_player = player
	_door.visible = player.door != null
	_stasis.visible = player.stasis != null
	_sync()
	queue_redraw()


func request_spell(spell: StringName) -> void:
	if is_visible_in_tree() and _player.can_prepare_spell():
		prepare_requested.emit(spell)


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _player:
		_sync()


func _sync() -> void:
	if _mana != _player.mana:
		_mana = _player.mana
		queue_redraw()
	_door.disabled = not _player.can_prepare_spell()
	_stasis.disabled = _door.disabled
	_door.text = "Ready  ·  1"
	_stasis.text = "Ready  ·  2"


func _draw() -> void:
	if not _player:
		return
	var nameplate := "%s   ·   %s" % [_player.character.get("name", "Player"), _player.model.base_class]
	var font := get_theme_default_font()
	var y := 108 if _player.door else 172
	Style.text(self, nameplate, 72, y, 390, Style.fit(font, nameplate, 390, 18), Style.GOLD)
	Style.text(self, "Spell Book", 69, y + 47, 426, 52, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.rule(self, 72, y + 91, 354)
	if _player.door:
		_entry(232, Style.Mark.DOOR, "Dimension Door", Door.DRAIN)
		Style.text(self, "Hold left-click to anchor a two-way door.", 72, 294, 375, 17)
		Style.text(self, "Aim and scroll to place the other end.", 72, 317, 375, 17, Style.DIM)
		Style.rule(self, 72, 340, 358)
		_entry(368, Style.Mark.STAR, "Stasis", Stasis.DRAIN)
		Style.text(self, "Hold left-click to freeze a foe within %d m." % Stasis.RANGE, 72, 430, 384, 17)
		Style.text(self, "You stay rooted while channeling.", 72, 453, 380, 17, Style.DIM)
		Style.rule(self, 72, 476, 358)
		draw_texture_rect(FireIcon, Rect2(74, 490, 38, 57), false)
		Style.text(self, "Firebolt", 126, 505, 195, 21, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
		Style.text(self, "%d mana per shot" % Firebolt.COST, 127, 534, 195, 16, Style.AQUA)
		Style.text(self, "%d fire   ·   %d m" % [Firebolt.DAMAGE, Firebolt.RANGE], 298, 518, 130, 16,
				Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		Style.text(self, "Left-click with the Firebolt Staff drawn.", 72, 567, 384, 17)
	else:
		Style.text(self, EMPTY, 72, 337, 395, 24)
		Style.text(self, "Spells you discover will appear here.", 72, 375, 396, 18, Style.DIM)
	var bar := 625 if _player.door else 568
	draw_texture_rect_region(Style.RESOURCES, Rect2(72, bar - 11, 23, 23), Rect2(64, 0, 32, 32))
	Style.text(self, "Mana", 103, bar, 120, 19, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "%d / %d" % [_mana, _player.MAX_MANA], 242, bar, 184, 18,
			Style.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.bar(self, Rect2(74, bar + 28, 350, 10), float(_mana) / _player.MAX_MANA, Style.TINT[2])


func _entry(y: int, icon: int, title: String, rate: float) -> void:
	Style.mark(self, icon, Vector2(94, y + 15), 42, Style.AQUA)
	Style.text(self, title, 126, y, 195, 21, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "%d mana per second" % rate, 127, y + 29, 195, 16, Style.AQUA)
