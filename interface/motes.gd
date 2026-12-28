extends Control
## Small independent sparks. The background stays still.

enum Scene { HALL, BOOK, CAMP }
const CENTERS := [Vector2(640, 590), Vector2(885, 431), Vector2(951, 553)]
const WIDTHS := [480, 402, 191]
const HEIGHTS := [495, 322, 190]
const COLORS := [Color("ffdb9c"), Color("c1faff"), Color("ffac51")]

@export var scene := Scene.HALL
var _clock := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_clock += delta
		queue_redraw()


func _draw() -> void:
	for i in 37:
		var cycle := 0.085 + fposmod(i * 0.239, 0.12)
		var t := fposmod(_clock * cycle + i * 0.618, 1.0)
		var drift := cos(8.7 * i + t * 5.3) * t * 27.0
		var point: Vector2 = CENTERS[scene] + Vector2(WIDTHS[scene] * (fposmod(i * 0.2127, 1.0) - 0.5)
				+ drift, -t * HEIGHTS[scene])
		var strength := sin(t * PI) * (0.53 + 0.3 * sin(i + _clock * 2.4))
		var color: Color = COLORS[scene] if i % 3 else Color("ffdc86")
		var r := 0.7 + fposmod(i * 0.472, 0.85)
		draw_circle(point, r * 2.4, Color(color, strength * 0.13), true, -1.0, true)
		draw_circle(point, r, Color(color, strength), true, -1.0, true)
