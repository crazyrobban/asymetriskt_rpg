extends Button

const GOLD := Color("ffda91")


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(grab_focus)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color("f1e7d4"))
	for state in ["focus", "hover", "pressed"]:
		add_theme_color_override("font_" + state + "_color", GOLD)


func _draw() -> void:
	if not has_focus():
		return
	var center := size / 2.0
	for side in [-1, 1]:
		var tip := Vector2(center.x * (1 + side), center.y)
		var inner := Vector2(center.x + side * 155, center.y)
		var shadow := Color(GOLD, 0)
		var light := Color(GOLD, 0.16)
		var rise := Vector2(0, minf(center.y + 1.0, 26.0))
		draw_polygon([center - rise, inner - rise, tip, inner + rise, center + rise],
			[light, light, shadow, light, light])
		for offset in [-rise, rise]:
			draw_polyline_colors([center + offset, inner + offset, tip],
				[GOLD, Color(GOLD, 0.6), shadow], 1, true)
		draw_colored_polygon([inner + Vector2(-8, 0), inner + Vector2(0, -5),
			inner + Vector2(8, 0), inner + Vector2(0, 5)], GOLD)
