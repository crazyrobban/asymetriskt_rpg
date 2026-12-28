extends Control
## Local player's overlay. Both corners use the project's 1280 × 720 canvas.

enum Hint { READY, ACTIVE, DISABLED, LOCKED }

const Title := preload("res://assets/menu/cinzel.ttf")
const Crest := preload("res://assets/menu/sigil.svg")
const Icons := preload("res://player/hud_icons.svg")
const INK := Color("0d1924ef")
const GOLD := Color("edc688")
const TRIM := Color("ac8a56")
const PAPER := Color("fff1d7")
const MUTED := Color("b0b4b6")
const NAMES := ["Health", "Stamina", "Mana", "XP"]
const COLORS := [Color("dc5051"), Color("49be87"), Color("4c9fe9"), Color("edb952")]

@onready var player: CharacterBody3D = get_parent()
@onready var nickname: String = player.character.get("name", "Player")
@onready var role: String = player.character.get("base_class", "Warrior")

var level := 1
var _reward := ""
var _reward_time := 0.0
var values := Vector4i.ZERO
var limits := Vector4i.ZERO
var weapon_action := ""
var _spell_hint := ""
var walking := false
var running := false


func show_reward(amount: int, leveled_up: bool) -> void:
	_reward = "+%d XP" % amount
	if leveled_up:
		_reward += "    ·    Level %d reached" % player.progression.level
	_reward_time = 2.5
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	if _reward_time > 0.0:
		_reward_time -= delta
		if _reward_time <= 0.0:
			queue_redraw()
	if player.door:
		var hint := _door_hint()
		if hint != _spell_hint:
			_spell_hint = hint
			queue_redraw()
	var progress = player.progression
	var current := Vector4i(player.health, floori(player.stamina.current), player.mana, progress.xp)
	var maximum := Vector4i(player.MAX_HEALTH, player.stamina.MAXIMUM, player.MAX_MANA, progress.xp_goal)
	var action := ""
	var human = player.model.human
	if human.weapon_id:
		action = "Draw" if human.sheathed else "Sheathe"
	var sprint: bool = Input.is_action_pressed("sprint") and not player.sneaking
	var walk: bool = player.slow_walk_enabled and not sprint and not player.sneaking
	if current != values or maximum != limits or level != progress.level \
			or action != weapon_action or sprint != running or walk != walking:
		level = progress.level
		values = current
		limits = maximum
		weapon_action = action
		running = sprint
		walking = walk
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(22, size.y - 184))
	_frame(348, 162)
	draw_texture_rect(Crest, Rect2(13, 7, 33, 33), false)
	var font_size := 21
	while font_size > 10 and Title.get_string_size(nickname, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 198:
		font_size -= 1
	draw_string(Title, Vector2(53, 31), nickname, HORIZONTAL_ALIGNMENT_LEFT, 198, font_size, PAPER)
	draw_string(Title, Vector2(252, 20), role, HORIZONTAL_ALIGNMENT_RIGHT, 80, 15, PAPER)
	draw_string(get_theme_default_font(), Vector2(250, 38), "Level %d" % level, HORIZONTAL_ALIGNMENT_RIGHT, 82, 14, GOLD)
	draw_line(Vector2(15, 46), Vector2(333, 46), Color("a6885888"))
	for i in NAMES.size():
		_meter(i, 63 + i * 27)

	if player.progression.save_error != OK or _reward_time > 0.0:
		var message := "XP not saved · Check character files" if player.progression.save_error != OK else _reward
		var font := get_theme_default_font()
		var width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_rect(Rect2(0, -39, width + 30, 32), INK)
		draw_rect(Rect2(0, -39, 3, 32), GOLD)
		draw_string(font, Vector2(15, -17), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)

	if values.x <= 0:
		return
	draw_set_transform(Vector2(size.x - 486, size.y - 110))
	_frame(464, 88)
	_hint(18, 12, "V", "Toggle walk", Hint.ACTIVE if walking else Hint.READY)
	_hint(158, 12, "Shift", "Hold to run", Hint.ACTIVE if running else Hint.READY)
	_hint(326, 12, "F", weapon_action if weapon_action else "Sheathe",
		Hint.DISABLED if weapon_action.is_empty() else Hint.READY)
	draw_line(Vector2(16, 44), Vector2(448, 44), Color("a6885888"))
	_hint(18, 55, "I", "Inventory")
	_hint(140, 55, "K", "Skills", Hint.LOCKED)
	_hint(227, 55, "B", "Spell Book", Hint.LOCKED)
	_hint(352, 55, "P", "Character", Hint.LOCKED)


	if player.door:
		draw_set_transform(Vector2(size.x - 486, size.y - 153))
		_frame(464, 38)
		_hint(18, 8, "1", _spell_hint, Hint.ACTIVE if player.spell_ready else Hint.READY)


func _door_hint() -> String:
	var door = player.door
	if not door.armed:
		return "Dimension Door" if player.mana > 0 else "Dimension Door   ·   Recovering mana"
	if not door.channeling:
		if not door.entrance.visible or not player.is_on_floor():
			return "No room for a door   ·   Right-click to cancel"
		return "Hold LMB to open   ·   Wheel for range   ·   RMB cancel"
	if not door.linked:
		return "Path blocked   ·   Aim away from the obstacle" if door.blocked else "Move mouse to link   ·   Wheel for range"
	var status := "Obstructed" if door.blocked else "Linked"
	var range_m := player.global_position.distance_to(door.exit.global_position)
	return "%s   ·   %.1f m   ·   Wheel for range   ·   Release LMB" % [status, range_m]


func _frame(w: int, h: int) -> void:
	var corners := PackedVector2Array([Vector2(9, 0), Vector2(w - 9, 0), Vector2(w, 9),
		Vector2(w, h - 9), Vector2(w - 9, h), Vector2(9, h), Vector2(0, h - 9), Vector2(0, 9)])
	draw_colored_polygon(corners, INK)
	corners.append(corners[0])
	draw_polyline(corners, Color("10161ccc"), 3, true)
	draw_polyline(corners, TRIM, 1, true)
	for x in [9, w - 9]:
		draw_circle(Vector2(x, 9), 1.5, GOLD, true, -1, true)
		draw_circle(Vector2(x, h - 9), 1.5, GOLD, true, -1, true)


func _meter(i: int, y: int) -> void:
	draw_texture_rect_region(Icons, Rect2(15, y - 9, 18, 18), Rect2(i * 32, 0, 32, 32))
	draw_string(get_theme_default_font(), Vector2(41, y + 5), NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)
	var ratio := clampf(float(values[i]) / maxi(1, limits[i]), 0, 1)
	draw_rect(Rect2(105, y - 6, 148, 12), Color("070d13"))
	draw_rect(Rect2(105, y - 6, 148, 12), Color("72634c"), false)
	var width := roundi(144 * ratio)
	if width > 0:
		draw_rect(Rect2(107, y - 4, width, 8), COLORS[i])
		draw_rect(Rect2(107, y - 4, width, 2), COLORS[i].lightened(0.35))
		draw_rect(Rect2(107, y + 2, width, 2), COLORS[i].darkened(0.28))
	for tick in range(1, 4):
		draw_rect(Rect2(107 + tick * 36, y - 4, 1, 8), Color("0a141e66"))
	var amount := "%d / %d" % [values[i], limits[i]]
	var font := get_theme_default_font()
	var font_size := 14
	if font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 75:
		amount = "%d/%d" % [values[i], limits[i]]
		while font_size > 8 and font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 75:
			font_size -= 1
	draw_string(font, Vector2(257, y + 5), amount, HORIZONTAL_ALIGNMENT_RIGHT, 75, font_size, PAPER)


func _hint(x: int, y: int, key: String, caption: String, state := Hint.READY) -> void:
	var active := state == Hint.ACTIVE
	var disabled := state == Hint.LOCKED or state == Hint.DISABLED
	var width := 48 if key == "Shift" else 23
	var edge := Color("70777c") if disabled else GOLD
	var font := get_theme_default_font()
	draw_rect(Rect2(x, y, width, 22), GOLD if active else Color("ffffff0b"))
	draw_rect(Rect2(x, y, width, 22), edge, false)
	draw_string(font, Vector2(x, y + 16), key, HORIZONTAL_ALIGNMENT_CENTER, width, 14,
		INK if active else (MUTED if disabled else GOLD))
	draw_string(font, Vector2(x + width + 7, y + 16), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
		MUTED if disabled else PAPER)
	if state == Hint.LOCKED:
		draw_texture_rect_region(Icons, Rect2(x + 16, y + 13, 12, 12), Rect2(128, 0, 32, 32))
