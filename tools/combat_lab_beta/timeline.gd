extends Control

signal scrub(tick: int)
signal resize_phase(index: int, delta_ms: int)
signal resize_combo(edge: int, tick: int)

const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const LEFT := 142.0
const COLORS := {"Hit": "ff926d", "Combo": "57ddbe", "Input buffer": "91b5fe",
	"Movement": "83c9e6", "Parry cancel": "e5b870", "Dodge cancel": "c1a0ff",
	"Light attack cancel": "69d3ef", "Shaft bash cancel": "ed93b2", "Heavy attack cancel": "c0d987",
	"Counter": "55dfc2", "Evade": "c1a0ff", "Parry": "e5b870"}
const PHASE_COLORS := ["344b60", "42627b", "396c79", "347c70", "395b70", "374560"]
var preview: Preview
var handles := []
var dragging := {}
var pointer := 0.0


func _x(tick: int) -> float:
	return LEFT + (size.x - LEFT - 16) * tick / preview.length


func _label(at: Vector2, title: String, color: Color, width := -1.0) -> void:
	draw_string(get_theme_default_font(), at, title, HORIZONTAL_ALIGNMENT_LEFT, width, 12 if title.ends_with(" cancel") else 13, color)


func _handle(x: float, y: float, h: float, kind: String, index: int) -> void:
	handles.append({"rect": Rect2(x - 5, y, 10, h), "kind": kind, "index": index})
	draw_rect(Rect2(x - 1, y + 2, 2, h - 4), Color("dbeaf2"))


func _draw() -> void:
	handles.clear()
	if not preview or preview.length == 0:
		return
	var end := preview.length
	var muted := Color("a5bacd")
	var interval := maxi(6, ceili(end / 60.0) * 6)
	_label(Vector2(17, 15), "TIME  /  ms", muted)
	for tick in range(0, end, interval):
		var x := _x(tick)
		draw_line(Vector2(x, 19), Vector2(x, size.y), Color("283848"))
		_label(Vector2(x, 15), str(roundi(tick / 0.06)), muted)
	_label(Vector2(17, 41), "Animation", Color.WHITE)
	var start := 0
	var segment := 0
	var names := preview.phase_names()
	for i in range(1, end + 1):
		if i < end and preview.phases[i] == preview.phases[start]:
			continue
		var title := preview.phases[start]
		var index := names.find(title)
		var w := _x(i) - _x(start)
		draw_rect(Rect2(_x(start), 22, w - 1, 26), Color(PHASE_COLORS[segment % 6]))
		if title == "Follow-through" and w < 121:
			title = "Follow"
		if get_theme_default_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > w - 12:
			title = title.left(3)
		if w > 33:
			_label(Vector2(_x(start) + 7, 40), title, Color.WHITE, w - 12)
		if preview.profile >= 0 and index in range(5) and i < end and preview.phases[i] == names[index + 1]:
			_handle(_x(i), 22, 26, "phase", index)
		start = i
		segment += 1
	var y := 50.0
	if not preview.stamina.is_empty():
		var ink := Color("ffc37e")
		_label(Vector2(17, y + 13), "Stamina spent", ink)
		draw_rect(Rect2(LEFT, y + 1, _x(end) - LEFT, 16), Color("182838"))
		var last := 0
		for i in preview.stamina.size():
			var paid: int = preview.stamina[i][3]
			if paid > last:
				var x := _x(i)
				draw_rect(Rect2(x, y + 3, 3, 12), ink)
				_label(Vector2(minf(x + 6, size.x - 55), y + 13), "−%d" % (paid - last), ink)
				last = paid
		y += 18
	var spacing := minf(19, (size.y - y) / maxf(1, preview.tracks.size()))
	var height := spacing - 4
	for key in preview.tracks:
		var color := Color(COLORS[key])
		var samples: Array = preview.tracks[key]
		_label(Vector2(17, y + spacing / 2 + 5), key, color)
		draw_rect(Rect2(LEFT, y + 2, _x(end) - LEFT, height), Color("223343"))
		start = -1
		for i in range(end + 1):
			if i < end and samples[i]:
				if start < 0:
					start = i
			elif start >= 0:
				draw_rect(Rect2(_x(start), y + 2, _x(i) - _x(start), height), color)
				if key == "Combo" and (preview.profile != 0 or preview.tuning.values.early):
					_handle(_x(start), y, spacing, "combo", 0)
					_handle(_x(i), y, spacing, "combo", 1)
				start = -1
		if key == "Hit" and preview.contact >= 0:
			draw_circle(Vector2(_x(preview.contact), y + spacing / 2), 5, Color.WHITE)
		y += spacing
	var playhead := _x(preview.cursor)
	draw_line(Vector2(playhead, 17), Vector2(playhead, size.y), Color.WHITE, 2)
	draw_colored_polygon([Vector2(playhead - 5, 16), Vector2(playhead + 5, 16),
		Vector2(playhead, 23)], Color.WHITE)
	if not dragging.is_empty() and dragging.kind != "seek":
		draw_line(Vector2(pointer, 20), Vector2(pointer, size.y), Color("ffca86"), 2)


func _at(point: Vector2) -> Dictionary:
	for item in handles:
		if item.rect.has_point(point):
			return item
	return {"kind": "seek"}


func _gui_input(event: InputEvent) -> void:
	if not preview or not preview.length:
		return
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if _at(event.position).kind == "seek" else CURSOR_HSIZE
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = _at(event.position)
	else:
		return
	if dragging.is_empty():
		return
	pointer = clampf(event.position.x, LEFT, _x(preview.length))
	var tick := roundi((pointer - LEFT) / (_x(1) - LEFT))
	if dragging.kind == "seek":
		scrub.emit(tick)
	if event is InputEventMouseButton and not event.pressed:
		if dragging.kind == "phase":
			var delta: float = pointer - dragging.rect.get_center().x
			resize_phase.emit(dragging.index, roundi(delta / (_x(1) - LEFT) / 0.06))
		elif dragging.kind == "combo":
			resize_combo.emit(dragging.index, tick)
		dragging = {}
	queue_redraw()
