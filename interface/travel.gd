extends Control
## The map's north is world -Z. Show the camera heading even when backing up.

const Style := preload("res://interface/style.gd")
const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const RISK := {"Safe": Style.AQUA, "Low": Color("a6dbb9"), "Medium": Style.GOLD, "High": Style.RED}
var shared := false
var bearing := 0.0
var _title := ""
var _subtitle := ""
var _danger := ""
var _seed := 0
var _map := false


func _ready() -> void:
	get_node("/root/Preferences").applied.connect(queue_redraw)


func valley(place: String, world_seed: int) -> void:
	_title = place + " Valley"
	_subtitle = "Explore Valley"
	_seed = world_seed
	queue_redraw()


func area(index: int, zone: Dictionary, world_seed: int) -> void:
	_title = "%02d   %s" % [index + 1, zone.name]
	_subtitle = zone.type
	_danger = zone.danger
	_seed = world_seed
	_map = true
	queue_redraw()


func face(yaw: float) -> void:
	var direction := fposmod(-rad_to_deg(yaw), 360.0)
	if not is_equal_approx(direction, bearing):
		bearing = direction
		queue_redraw()


func _draw() -> void:
	# Keep the party list clear and never advertise a solo-only reroll.
	var factor: float = get_node("/root/Preferences").window_factor()
	var right := size.x * (1.0 - factor)
	var zoom := Vector2.ONE * factor
	var origin := Vector2(right, 0) + Vector2(906, 57) * factor if shared else Vector2.ZERO
	draw_set_transform(origin, 0, zoom)
	Style.panel(self, Rect2(20, 20, 334, 73))
	Style.mark(self, Style.Mark.CROWN if _danger == "Safe" else Style.Mark.STAR,
			Vector2(58, 56), 42, RISK.get(_danger, Style.GOLD))
	var pixels := Style.fit(Style.TITLE, _title, 248, 22)
	Style.text(self, _title, 90, 42, 248, pixels, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, _subtitle, 90, 70, 145, 15, Style.DIM)
	if _danger:
		var warning := "Safe" if _danger == "Safe" else _danger + " danger"
		Style.text(self, warning, 221, 70, 115, 15, RISK[_danger], HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(Vector2(right + (84 * factor if shared else 0), 0), 0, zoom)
	var left := 906 if shared else (909 if _map else 1030)
	Style.panel(self, Rect2(left, 20, (1176 if shared else 1260) - left, 46))
	Style.text(self, "Seed %d" % _seed, left + 18, 43, 122, 15, Style.DIM)
	if _map:
		Style.key(self, "M", 1051, 43, 23)
		Style.text(self, "Map (hold)", 1080, 43, 81, 14)
	if not shared:
		Style.key(self, "R", 1164, 43, 23)
		Style.text(self, "Reroll", 1195, 43, 56, 15)
	draw_set_transform(Vector2(right * 0.5, 0), 0, zoom)
	_compass()


func _compass() -> void:
	# One tick every 15 degrees. Show the closest labels on both sides of
	# the wrap between NW and N, fading at the ends instead of popping in.
	var ink := Color(Style.INK, 0.79)
	var clear := Color(Style.INK, 0.0)
	draw_rect(Rect2(481, 20, 318, 43), ink)
	for side in [-1, 1]:
		var inner := Vector2(640 + side * 159, 20)
		var outer := Vector2(640 + side * 216, 20)
		var down := Vector2(0, 43)
		draw_polygon(PackedVector2Array([inner, outer, outer + down, inner + down]),
				PackedColorArray([ink, clear, clear, ink]))
	draw_line(Vector2(443, 62), Vector2(837, 62), Color(Style.BRASS, 0.8), 1.0)
	for i in 24:
		var offset := wrapf(15.0 * i - bearing, -180.0, 180.0)
		if absf(offset) >= 70.0:
			continue
		var x := roundf(640.0 + offset * 3.0)
		var strength := 1.0 - smoothstep(51.0, 70.0, absf(offset))
		var tint := Color(Style.GOLD if i == 0 else Style.PAPER, strength)
		if i % 3 == 0:
			Style.text(self, DIRECTIONS[i / 3], x - 25, 38, 50, 18, tint, HORIZONTAL_ALIGNMENT_CENTER, Style.TITLE)
		var tick := 11.0 if i % 3 == 0 else 6.0
		draw_line(Vector2(x, 62 - tick), Vector2(x, 62), tint, 1.5)
	Style.diamond(self, Vector2(640, 62), 9, Style.INK)
	Style.diamond(self, Vector2(640, 62), 6, Style.GOLD)
