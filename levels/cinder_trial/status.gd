extends Control
## The two horns mirror the crown in the model. The centre notch is the
## half-health transition. A delayed gold fill shows the latest counter.

const Style := preload("res://interface/style.gd")
const King := preload("res://enemies/cinder_king/king.gd")
const Assault := preload("res://enemies/cinder_king/assault.gd")
const Entrance := preload("res://levels/cinder_trial/entrance.gd")
const DIM := Color("060508")
const HOT := Color("ff9c50")
const BAR := Rect2(345, 47, 590, 12)
const CAPTIONS := {
	Assault.REAP: "King’s Reap",
	Assault.SUNDER: "Worldsplitter",
	Assault.ASHFALL: "Ashfall",
	King.SLEEP: "Approach or press Enter to challenge him",
	King.FURY: "Enraged",
}
const HINTS := {
	Assault.REAP: "When locked on, double-tap A to dodge into the sweep.",
	Assault.SUNDER: "Step outside the marked lane before the sword lands.",
	Assault.ASHFALL: "Keep moving. Each wingbeat marks your current position.",
}

var _last := 0
var _damage := 0
var _flash := 0.0
var _counter := false
var _trailing := 1.0
var _hold := 0.0
var _message := ""
var _message_x := 640.0
var _damage_taken := false
var _feedback := 0.0
var _down := 0.0
var _victory := false
var _last_attack: StringName

@onready var king: King = $"../../CinderKing"
@onready var hero: CharacterBody3D = $"../../Player"
@onready var entrance: Entrance = $"../../Entrance"


func _ready() -> void:
	_last = king.health
	king.strike.connect(_outcome)
	king.burned_out.connect(func(_where: Vector3): _victory = true)


func _outcome(result: String) -> void:
	if hero.health <= 0:
		_last_attack = king.action
	if result != "Miss":
		_damage_taken = result.begins_with("-")
		_message = "Guard   " + result if _damage_taken and hero.is_blocking else result
		# The regular block badge follows the hero's feet. Pick a clear
		# side when the strike lands and hold it while the caption fades.
		_message_x = 640.0
		if hero.shield.visible:
			var badge: Rect2 = hero.shield.get_global_rect()
			if badge.get_center().x <= 596:
				_message_x = maxf(_message_x, badge.end.x + 110)
			else:
				_message_x = minf(_message_x, badge.position.x - 110)
		_feedback = 0.76


func _process(delta: float) -> void:
	visible = hero.hud.visible or hero.health <= 0 or entrance.playing
	if not visible:
		return
	if king.health < _last:
		_hold = 0.25
		_damage = _last - king.health
		_counter = king.state == King.State.RECOVER
		_flash = 0.82
	elif king.health > _last:
		_flash = 0.0
		_trailing = float(king.health) / king.max_health
	_last = king.health
	_flash = maxf(0.0, _flash - delta)
	_hold = maxf(0.0, _hold - delta)
	_feedback = maxf(0.0, _feedback - delta)
	if _hold == 0.0:
		_trailing = move_toward(_trailing, float(_last) / king.max_health, 0.41 * delta)
	if hero.health <= 0 or _victory:
		_down += delta
	queue_redraw()


func _draw() -> void:
	if entrance.playing:
		_reveal()
		return
	if _down > 0.0:
		_conclusion()
		return
	if king.health <= 0:
		return
	_top_bar()
	_title(king.display_name, 640, 26, 22, Style.PAPER)
	_health()
	var tag: String = CAPTIONS.get(king.action, "")
	if king.state == King.State.RECOVER:
		_title("Exposed   ×2 damage", 640, 82, 17, Style.GOLD)
		_meter(king.exposure_remaining(), Style.GOLD)
	elif tag:
		var tint := HOT if king.furious or king.action == King.FURY else Style.PAPER
		_title(tag, 640, 82, 17, tint)
		if king.action == Assault.ASHFALL:
			_volleys()
		elif king.state == King.State.SWING:
			_meter(king.assault.windup(), HOT)
	if _feedback > 0.0:
		_anchor(Vector2(_message_x, 543))
		_result()


func _anchor(point: Vector2) -> void:
	var factor: Vector2 = hero.hud.scale
	draw_set_transform(point * (Vector2.ONE - factor), 0, factor)


func _top_bar() -> void:
	_shade()
	_anchor(Vector2.ZERO)
	_keys(23, 33)
	_anchor(Vector2(640, 0))


func _result() -> void:
	var tone := Style.RED if _damage_taken else Style.AQUA
	var y := 543.0 - (0.76 - _feedback) * 31.0
	var fade := minf(1.0, 3.8 * _feedback)
	var ink := Color(DIM, 0.75 * fade)
	var clear := Color(DIM, 0.0)
	draw_rect(Rect2(_message_x - 49, y - 15, 98, 30), ink)
	for side: int in [-1, 1]:
		var edge := _message_x + side * 104
		var near := _message_x + side * 49
		draw_polygon(PackedVector2Array([Vector2(near, y - 15), Vector2(edge, y - 15),
				Vector2(edge, y + 15), Vector2(near, y + 15)]),
				PackedColorArray([ink, clear, clear, ink]))
		Style.diamond(self, Vector2(_message_x + side * 89, y), 3, Color(tone, 0.74 * fade))
	_title(_message, _message_x, y, 19, Color(tone, fade))


func _meter(fraction: float, color: Color) -> void:
	var width := fraction * 77.0
	draw_rect(Rect2(561, 95, 158, 6), DIM)
	draw_rect(Rect2(563, 97, 154, 2), Style.BRASS.darkened(0.56))
	draw_rect(Rect2(640 - width, 97, width * 2.0, 2), color)
	for side: int in [-1, 1]:
		Style.diamond(self, Vector2(640 + side * width, 98), 3.4, color)


func _volleys() -> void:
	# One pip per beat. It lights on launch and burns out on impact.
	var frame := king.assault.frame
	for i in Assault.LAUNCH.size():
		var age: float = frame - Assault.LAUNCH[i]
		var at := Vector2(617 + i * 23, 101)
		var spent := age >= Assault.Meteor.FLIGHT
		Style.diamond(self, at, 8, DIM)
		Style.diamond(self, at, 6, Style.BRASS.darkened(0.65) if spent else Style.GOLD)
		Style.diamond(self, at, 4, HOT if age >= 0.0 and not spent else DIM)


func _reveal() -> void:
	var t := entrance.clock
	var shade := Color(DIM, 0.92)
	draw_rect(Rect2(0, 0, 1280, 51), shade)
	draw_rect(Rect2(0, 669, 1280, 51), shade)
	Style.key(self, "Enter", 1152, 694, 54)
	Style.text(self, "Skip", 1216, 694, 50, 15, Style.PAPER)
	var alpha := smoothstep(Entrance.WIDE, 1.79, t) * (1.0 - smoothstep(2.52, 2.86, t))
	if alpha > 0.0:
		_title(king.display_name, 640, 694, 26, Color(Style.GOLD, alpha))


func _health() -> void:
	draw_rect(BAR.grow(4), DIM)
	draw_rect(BAR.grow(3), Style.BRASS, false)
	draw_rect(BAR, Color("371820"))
	var filled := BAR
	filled.size.x *= _trailing
	draw_rect(filled, Style.GOLD)
	filled.size.x = BAR.size.x * king.health / king.max_health
	var red := Color("d14722") if king.furious else Color("ad2331")
	draw_rect(filled, red.darkened(0.36))
	filled.size.y = 8.0
	draw_rect(filled, red)
	filled.size.y = 2.0
	draw_rect(filled, red.lightened(0.46))
	for i in range(1, 10):
		var x := BAR.position.x + BAR.size.x * i / 10.0
		draw_line(Vector2(x, BAR.position.y), Vector2(x, BAR.end.y), Color(DIM, 0.52), 1.0)
	Style.diamond(self, Vector2(640, 62), 5, Style.GOLD)
	for side: int in [-1, 1]:
		_horn(side)
	_title("%d / %d" % [king.health, king.max_health], 1028, 53, 14, Style.PAPER, false)
	if _flash > 0.0:
		var color := Style.GOLD if _counter else Style.PAPER
		var y := 89.0 - 12.0 * _flash
		_title("−%d" % _damage, 1028, y, 22 if _counter else 17, Color(color, minf(1.0, _flash * 2.5)), false)
	if hero.target_lock.target == king:
		Style.mark(self, Style.Mark.TARGET, Vector2(297, 53), 21, Style.GOLD)


func _horn(side: float) -> void:
	var p := Vector2(640 + side * (BAR.size.x * 0.5 + 6.0), 53)
	var crest := PackedVector2Array()
	for bend: Vector2 in [Vector2(-1, 7), Vector2(-14, -9), Vector2(3, -6),
			Vector2(16, -12), Vector2(25, -25), Vector2(20, -8), Vector2(9, 2), Vector2(-1, 7)]:
		crest.append(p + bend * Vector2(side, 1))
	draw_colored_polygon(crest, DIM)
	draw_polyline(crest, Style.BRASS, 1.6, true)
	Style.diamond(self, p, 10, Style.GOLD)
	Style.diamond(self, p, 8, DIM)
	Style.diamond(self, p, 5, HOT if king.furious else Color("b82c34"))


func _title(value: String, x: float, y: float, px: int, color: Color, title := true) -> void:
	var font: Font = Style.TITLE if title else get_theme_default_font()
	var baseline := y + 0.5 * (font.get_ascent(px) - font.get_descent(px))
	var at := Vector2(x - 350.0, roundf(baseline))
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_CENTER, 700, px, 5, Color(DIM, color.a * 0.91))
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_CENTER, 700, px, color)


func _shade() -> void:
	var dark := Color(DIM, 0.83)
	var clear := Color(DIM, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 132), Vector2(0, 132)]),
			PackedColorArray([dark, dark, clear, clear]))


func _keys(x: float, y: float) -> void:
	Style.key(self, "R", x, y, 22)
	Style.text(self, "Retry", x + 30, y, 66, 15, Style.PAPER)
	Style.key(self, "7", x + 90, y, 22)
	Style.text(self, "Combat Practice", x + 120, y, 145, 15, Style.PAPER)


func _conclusion() -> void:
	if _victory:
		# Keep the middle of the screen clear for the chest and free movement.
		_top_bar()
		var alpha := smoothstep(0.0, 0.46, _down)
		_title("Cinder King defeated", 640, 39, 32, Color(Style.GOLD, alpha))
		Style.rule(self, 418, 71, 444, Color(Style.BRASS, alpha))
		return
	var fade := smoothstep(0.18, 0.88, _down)
	draw_rect(Rect2(0, 534, 1280, 186), Color(DIM, 0.82 * fade))
	_anchor(Vector2(640, 624))
	_title("You have fallen", 640, 575, 37, Color(Style.RED, fade))
	if _last_attack in HINTS:
		_title(CAPTIONS[_last_attack] + "   ·   " + HINTS[_last_attack],
				640, 624, 17, Color(Style.PAPER, fade), false)
	if _down > 0.58:
		_keys(514, 676)
