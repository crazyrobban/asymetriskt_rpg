extends Control
## All measurements are in 60 Hz simulation ticks. The last tick of a window
## is exclusive, matching the playable controller.
signal seek(frame: int)
signal edited(bounds: Vector2i)
const MINT := Color("71e4c4")
const GOLD := Color("f6c478")
const MUTED := Color("a6bbce")
const BUFFER := Color("78bcff")
const MOVE := Color("efb769")
var leads := Vector2i.ZERO
var ready_tick := 0
const COLORS := ["435770", "55678a", "426f90", "b67e46", "367c79", "44586b"]
var total := 1
var cursor := 0
var phases := PackedFloat32Array()
var names := PackedStringArray()
var bounds := Vector2i.ZERO
var limits := Vector2i.ZERO
var reaction := ""
var _drag := -1


func _ready() -> void:
	custom_minimum_size = Vector2(260, 76)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _x(t: float) -> float:
	return 8.0 + (size.x - 16.0) * t / maxf(total, 1)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink := Color("263645")
	var end := _x(total)
	var track := Rect2(8, 18, size.x - 16, 24)
	draw_rect(track, ink)
	var elapsed := 0.0
	for i in phases.size():
		var x := _x(elapsed)
		elapsed += phases[i]
		var width := minf(end, _x(elapsed)) - x
		if width > 1:
			draw_rect(Rect2(x, 18, width - 1, 24), Color(COLORS[i % COLORS.size()]))
			if i < names.size() and font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x < width - 6:
				draw_string(font, Vector2(x, 34), names[i], HORIZONTAL_ALIGNMENT_CENTER, width, 12, Color.WHITE)
	for i in 11:
		var x := _x(total * i / 10.0)
		draw_line(Vector2(x, 10), Vector2(x, 15), MUTED)
	draw_rect(Rect2(8, 50, size.x - 16, 16), ink)
	if limits.y or reaction:
		var a := _x(bounds.x)
		var b := _x(bounds.y)
		draw_rect(Rect2(a, 50, b - a, 16), Color("286c60"))
		for x in [a, b]:
			if reaction:
				draw_line(Vector2(x, 49), Vector2(x, 67), MINT, 2)
				continue
			draw_rect(Rect2(x - 4, 46, 8, 24), MINT)
			draw_line(Vector2(x, 53), Vector2(x, 63), ink, 2)
		var caption := "RMB   /   " + reaction if reaction else "RMB   /   CHAIN"
		if font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > b - a - 10:
			caption = "RMB"
		if b - a > 35:
			draw_string(font, Vector2(a, 62), caption, HORIZONTAL_ALIGNMENT_CENTER, b - a, 11, Color.WHITE)
	if leads != Vector2i.ZERO:
		var right := _x(ready_tick)
		var left := _x(ready_tick - maxi(leads.x, leads.y))
		var available := left - _x(bounds.y) - 12
		if leads.x:
			draw_rect(Rect2(_x(ready_tick - leads.x), 48, right - _x(ready_tick - leads.x), 9), BUFFER)
			if available >= 54:
				draw_string(font, Vector2(left - 58, 56), "BUFFER", HORIZONTAL_ALIGNMENT_RIGHT, 52, 10, BUFFER)
		if leads.y:
			draw_rect(Rect2(_x(ready_tick - leads.y), 60, right - _x(ready_tick - leads.y), 9), MOVE)
			if available >= 54:
				draw_string(font, Vector2(left - 58, 69), "MOVE", HORIZONTAL_ALIGNMENT_RIGHT, 52, 10, MOVE)
	var head := _x(clampi(cursor, 0, total))
	draw_line(Vector2(head, 8), Vector2(head, 73), GOLD, 2)
	draw_colored_polygon(PackedVector2Array([Vector2(head - 5, 4), Vector2(head + 5, 4), Vector2(head, 12)]), GOLD)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = -1
		if not event.pressed:
			return
		_drag = 2
		if limits.y and event.position.y >= 44 and event.position.x <= _x(limits.y) + 6:
			_drag = 0 if event.position.x < _x((bounds.x + bounds.y) * 0.5) else 1
	elif not event is InputEventMouseMotion or _drag == -1:
		return
	var tick := clampi(roundi((event.position.x - 8) * total / (size.x - 16)), 0, total)
	if _drag == 2:
		seek.emit(tick)
	else:
		if _drag == 0:
			bounds.x = clampi(tick, limits.x, bounds.y - 1)
		else:
			bounds.y = clampi(tick, bounds.x + 1, limits.y)
		edited.emit(bounds)
	queue_redraw()
	accept_event()
