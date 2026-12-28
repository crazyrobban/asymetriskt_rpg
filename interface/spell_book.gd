extends Control
## Reservations in SPELL_BOOK.md are design ideas. Only display the character's
## mana until the game has a way to discover spells.

const Style := preload("res://interface/style.gd")
const EMPTY := "No spells found yet"

var _player: CharacterBody3D
var _mana := -1


func display(player: CharacterBody3D) -> void:
	_player = player
	_mana = player.mana
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _player and _mana != _player.mana:
		_mana = _player.mana
		queue_redraw()


func _draw() -> void:
	if not _player:
		return
	var left := 72
	var nameplate := "%s   ·   %s" % [_player.character.get("name", "Player"), _player.model.base_class]
	var font := get_theme_default_font()
	Style.text(self, nameplate, left, 172, 390, Style.fit(font, nameplate, 390, 18), Style.GOLD)
	Style.text(self, "Spell Book", left - 3, 227, 426, 57, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.rule(self, left, 277, 354)
	Style.text(self, EMPTY, left, 337, 395, 24)
	Style.text(self, "Spells you discover will appear here.", left, 375, 396, 18, Style.DIM)
	draw_texture_rect_region(Style.RESOURCES, Rect2(left, 480, 23, 23), Rect2(64, 0, 32, 32))
	Style.text(self, "Mana", left + 31, 491, 120, 19, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "%d / %d" % [_mana, _player.MAX_MANA], left + 170, 491, 184, 18,
			Style.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.bar(self, Rect2(left + 2, 519, 350, 10), float(_mana) / _player.MAX_MANA, Style.TINT[2])
