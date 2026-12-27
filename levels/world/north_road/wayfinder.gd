extends Control
## A short-range sign reader for all three approaches to a fork. Keep the
## labels still as the camera moves, and rotate their pointers instead.

const Route := preload("res://levels/world/north_road/route.gd")
const Typeface := preload("res://assets/menu/cinzel.ttf")
const INK := Color("0d1822ee")
const GOLD := Color("edbd73")
const PAPER := Color("fff0d6")
const RANGE := 25.0
const SPACING := 206.0

var junction: Route.Junction
var heading := 0.0
var columns: Array[Vector2] = []


func update_bearings(plan: Route, p: Vector3, yaw: float, sneaking: bool, prompt: Label) -> void:
	var nearest: Route.Junction
	for choice in plan.junctions:
		if p.distance_squared_to(choice.position) < RANGE * RANGE:
			nearest = choice
			break
	visible = nearest != null
	if nearest:
		var distance := p.distance_to(nearest.position)
		modulate.a = 1.0 - smoothstep(RANGE - 6, RANGE, distance)
		var right_edge := get_viewport_rect().size.x * 0.5 + (SPACING * 1.5 + 28) * scale.x
		var text_start := prompt.position.x + prompt.size.x - prompt.get_minimum_size().x
		offset_top = -97 if sneaking or (prompt.visible and text_start < right_edge) else -40
		offset_bottom = offset_top
		if nearest != junction:
			columns = _approach(nearest.turn, yaw)
		if nearest != junction or not is_equal_approx(heading, yaw):
			heading = yaw
			queue_redraw()
	junction = nearest


# Match left and right when first entering the fork. While looking around
# only the arrows move, so the player can keep following a particular name.
func _approach(side: int, yaw: float) -> Array[Vector2]:
	var branch := Vector2(side, 0)
	var forward := Vector2.UP.rotated(-yaw)
	if absf(forward.x) > absf(forward.y):
		var left := Vector2.UP if forward.x > 0 else Vector2.DOWN
		return [left, branch, -left]
	var straight := Vector2.UP if forward.y < 0 else Vector2.DOWN
	if branch.rotated(yaw).x < 0:
		return [branch, straight, -straight]
	return [-straight, straight, branch]


func _draw() -> void:
	if not junction:
		return
	var edge := SPACING * 1.5
	var ends := PackedVector2Array([Vector2(-edge - 18, 0), Vector2(-edge, -21), Vector2(edge, -21),
			Vector2(edge + 18, 0), Vector2(edge, 21), Vector2(-edge, 21)])
	draw_colored_polygon(ends, INK)
	ends.append(ends[0])
	draw_polyline(ends, Color("c29b62"), 1.3, true)
	var column := 0
	for axis in columns:
		var x := SPACING * (column - 1)
		var text := junction.caption(axis)
		var font_size := 16 if axis == junction.market_direction else 18
		var span := Typeface.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var center := Vector2(x - span.x / 2 - 12, 0)
		var arrow := axis.rotated(heading)
		var across := arrow.orthogonal()
		draw_colored_polygon(PackedVector2Array([center + arrow * 10, center - arrow * 7 + across * 6,
				center - arrow * 3, center - arrow * 7 - across * 6]), GOLD)
		draw_string(Typeface, center + Vector2(18, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PAPER)
		if column < 2:
			draw_line(Vector2(x + SPACING / 2, -10), Vector2(x + SPACING / 2, 10), Color("c29b6277"), 1)
		column += 1
