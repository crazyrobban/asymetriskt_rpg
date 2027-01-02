extends Control
## Compare the same input across every series. Undefined samples leave gaps.
const Math := preload("res://game_data/formula_math.gd")
const COLORS := [Color("64e5c4"), Color("ffbf70"), Color("92baff"), Color("e4a6ff")]
const N := 80
const AREA := Rect2(66, 20, 455, 163)
var series := []
var lo := 0.0
var hi := 1.0
var start := 0.0
var end := 100.0
var sample := 0.0
var cursor := -1
signal picked(x: float)


func configure(curves: Array, first: float, last: float, current: float) -> void:
	start = first
	end = last
	sample = current
	series.clear()
	lo = 0.0
	hi = 0.0
	for curve in curves:
		var points := []
		for i in N + 1:
			var x := lerpf(start,end,float(i) / N)
			var result := Math.evaluate(curve.program, x)
			if result.error:
				points.append(null)
				continue
			lo = minf(lo,result.value)
			hi = maxf(hi,result.value)
			points.append(result.value)
		series.append(points)
	if lo == hi: hi = lo + 1.0
	mouse_default_cursor_shape = CURSOR_CROSS
	mouse_exited.connect(func(): cursor = -1; queue_redraw())
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		cursor = clampi(roundi((event.position.x - AREA.position.x) / AREA.size.x * N), 0, N)
		queue_redraw()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(lerpf(start,end,float(cursor) / N))


func _number(value: float) -> String:
	return str(value) if absf(value) >= 100000 else String.num(value,2)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var dim := Color("9cb2c5")
	var grid := Color("2a4256")
	draw_rect(Rect2(Vector2.ZERO,size),Color("0c1722"))
	for i in 5:
		var t := i / 4.0
		var y := lerpf(AREA.end.y,AREA.position.y,t)
		var x := lerpf(AREA.position.x,AREA.end.x,t)
		draw_line(Vector2(AREA.position.x,y),Vector2(AREA.end.x,y),grid)
		draw_string(font, Vector2(3,y + 4), _number(lerpf(lo,hi,t)), HORIZONTAL_ALIGNMENT_RIGHT, 55, 12, dim)
		draw_string(font, Vector2(x - 29,AREA.end.y + 19),_number(lerpf(start,end,t)),HORIZONTAL_ALIGNMENT_CENTER,58,12,dim)
	var marker := cursor if cursor >= 0 else roundi(inverse_lerp(start,end,sample) * N)
	var guide := AREA.position.x + AREA.size.x * marker / N
	if marker >= 0 and marker <= N:
		draw_line(Vector2(guide,AREA.position.y),Vector2(guide,AREA.end.y),dim)
		draw_string(font, Vector2(8,229), "x = " + _number(lerpf(start,end,float(marker) / N)), HORIZONTAL_ALIGNMENT_LEFT,110,13,dim)
	for j in series.size():
		var previous := Vector2.ZERO
		for i in N + 1:
			var v = series[j][i]
			if v == null: continue
			var point := Vector2(AREA.position.x + AREA.size.x * i / N, lerpf(AREA.end.y,AREA.position.y,inverse_lerp(lo,hi,v)))
			if i and series[j][i-1] != null: draw_line(previous,point,COLORS[j],2.2,true)
			if i == marker:
				draw_circle(point,4,COLORS[j])
				draw_string(font,Vector2(122 + 105*j,229),_number(v),HORIZONTAL_ALIGNMENT_LEFT,101,13,COLORS[j])
			previous = point
