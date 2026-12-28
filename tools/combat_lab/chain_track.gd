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


const Rules := preload("res://tools/combat_lab/cancel_rules.gd")
const BAND_INK := ["71e4c4", "83bfff", "ffca74", "d3a6ff", "ff9185"]
var show_cancels := false
var bands := {}


func _add_band(target: String, start: int, end: int) -> void:
	if end > start:
		if not bands.has(target):
			bands[target] = []
		bands[target].append(Vector2i(start, end))


# The heavy pull slows pose time, so invert the same clock used by
# Playtest when locating a cutoff on the real-time scrubber.
func _cutoff(lab, wind: bool, pct: int) -> int:
	var f := pct * 0.01
	var a = lab.Action
	if lab.action == a.BASH:
		var drive: int = lab.Bash.DRIVE
		var point := lerpf(drive, lab.SteppingBash.PLANT, f) if wind else drive * f
		return ceili(point - 0.00001)
	var draw: int = lab.Swing.LIGHT_LOAD if lab.action in [a.DRAW, a.RISE] else 0
	var prepare: float = lab.tuning.profiles[3][0] if lab.action == a.DRAW else lab.attack.timing.durations[0]
	if not wind:
		var length := prepare * 0.06 + draw
		var prefix := 0 if lab.action == a.DRAW else draw
		return maxi(0, ceili(length * f - 0.00001) - prefix) + lab._delay
	if lab.action == a.DRAW:
		return draw
	var ms: float = prepare + lab.attack.timing.durations[1] * f
	if lab.swing.duration_ms:
		var lo := ms
		var hi: float = ms + lab.swing.duration_ms
		for i in 18:
			var mid := 0.5 * (lo + hi)
			if lab.swing.mapped_ms(mid) < ms:
				lo = mid
			else:
				hi = mid
		ms = lo
	return lab._delay + ceili(ms * 0.06 - 0.00001)


func cancel_bands(lab) -> void:
	bands.clear()
	var v: Dictionary = lab.tuning.values
	var source: String = lab.cancel_source()
	if source.is_empty() or not lab.refined or not v.cancels or lab.queued or lab.cancel_count >= Rules.cap(v):
		return
	var span: Vector2i = lab.recovery_span()
	var offset: int = cursor - lab.frame
	var first: int = lab.handoff_end
	for target in Rules.TARGETS:
		if not Rules.enabled(v, source, target):
			continue
		if not lab.committed_chain and lab.action != lab.Action.RETURN:
			if target == "dodge" and v.cancel_grip:
				_add_band(target, 0, first)
			var stop := _cutoff(lab, false, v[Rules.key(source, target, "prep")])
			var wind := _cutoff(lab, true, 0)
			var end := _cutoff(lab, true, v[Rules.key(source, target, "wind")])
			if lab.action == lab.Action.BASH and lab.swing.bash.contact >= 0:
				end = mini(end, lab.swing.bash.contact)
			_add_band(target, first, stop)
			if target == "heavy" and bounds.y > bounds.x:
				_add_band(target, maxi(first, wind), mini(end, bounds.x))
				_add_band(target, maxi(first, maxi(wind, bounds.y)), end)
			else:
				_add_band(target, maxi(first, wind), end)
		if lab.swing.regrip:
			if target == "dodge" and v.cancel_grip and not lab.committed_chain:
				var duration: float = lab._return_ms() * 0.06
				_add_band(target, offset + span.x + ceili(0.22 * duration), offset + span.x + ceili(0.76 * duration))
		else:
			var start: int = lab.recovery_cancel_start(span)
			if start >= 0:
				_add_band(target, offset + start, offset + span.y)


func _draw_cancels(font: Font) -> void:
	var x := 10.0
	draw_string(font, Vector2(x, 13), "CANCEL INTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	x += 102
	if bands.is_empty():
		draw_string(font, Vector2(x, 13), "No available transitions", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	var y := 46.0
	for i in Rules.TARGETS.size():
		var target: String = Rules.TARGETS[i]
		if not bands.has(target):
			continue
		var color := Color(BAND_INK[i])
		draw_rect(Rect2(x, 5, 9, 8), color)
		draw_string(font, Vector2(x + 15, 13), Rules.TITLES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
		x += 94
		draw_rect(Rect2(8, y, size.x - 16, 5), Color("283848"))
		for span in bands[target]:
			var left := _x(span.x)
			var right := _x(mini(total, span.y))
			if right > left:
				draw_rect(Rect2(left, y, right - left, 5), color)
		y += 7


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
	if show_cancels:
		_draw_cancels(font)
	else:
		_draw_windows(font, ink)
	var head := _x(clampi(cursor, 0, total))
	draw_line(Vector2(head, 8), Vector2(head, 73), GOLD, 2)
	draw_colored_polygon(PackedVector2Array([Vector2(head - 5, 4), Vector2(head + 5, 4), Vector2(head, 12)]), GOLD)


func _draw_windows(font: Font, ink: Color) -> void:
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


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = -1
		if not event.pressed:
			return
		_drag = 2
		if not show_cancels and limits.y and event.position.y >= 44 and event.position.x <= _x(limits.y) + 6:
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
