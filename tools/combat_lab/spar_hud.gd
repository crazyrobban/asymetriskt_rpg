extends Control
## Keep the sparring readout inside the arena even in clean view.
var hp: Vector2i
var maximum: Vector2i
var lost: Vector2i
var unlimited: bool
var message: String
var decision := ""


func update_score(current: Vector2i, limits: Vector2i, totals: Vector2i, endless: bool, cue: String) -> void:
	hp = current
	maximum = limits
	lost = totals
	unlimited = endless
	message = cue
	queue_redraw()


func _draw() -> void:
	var width := minf(224.0, size.x * 0.29)
	var font := ThemeDB.fallback_font
	for i in 2:
		var x := 14.0 if i == 0 else size.x - width - 14.0
		var tint := Color("71e4c4") if i == 0 else Color("f4b77a")
		draw_rect(Rect2(x - 6, 8, width + 12, 39), Color("0b151fe6"))
		var title := "YOU" if i == 0 else "KNIGHT"
		var amount := "∞   ·   %d taken" % lost[i] if unlimited else "%d / %d" % [hp[i], maximum[i]]
		draw_string(font, Vector2(x, 28), title, HORIZONTAL_ALIGNMENT_LEFT, width, 14, tint)
		draw_string(font, Vector2(x, 28), amount, HORIZONTAL_ALIGNMENT_RIGHT, width, 14)
		draw_rect(Rect2(x, 35, width, 5), Color("354d60"))
		draw_rect(Rect2(x, 35, width * hp[i] / maximum[i], 5), tint)
	if not decision.is_empty():
		var label := decision
		var w := maxf(width + 12, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20)
		draw_rect(Rect2(size.x - 8 - w, 50, w, 26), Color("0b151fe6"))
		draw_string(font, Vector2(size.x - 8 - w, 68), label, HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color("f4c27a"))
	if not message.is_empty():
		var span := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24
		var y := 10 if size.x - width * 2 - 48 > span else 52
		draw_rect(Rect2((size.x - span) / 2, y, span, 31), Color("0b151fe6"))
		draw_string(font, Vector2(0, y + 21), message, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15)
