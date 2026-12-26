extends Button
## One keyboard focus stop per row. Click either end or use the arrow keys.

signal stepped(direction: int)

var _direction := 1


func _ready() -> void:
	pressed.connect(func(): stepped.emit(_direction))


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	if event.is_action_pressed("ui_accept"):
		_direction = 1
	elif event is InputEventMouseButton and event.pressed:
		_direction = -1 if event.position.x < size.x * 0.25 else 1
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		stepped.emit(-1 if event.is_action_pressed("ui_left") else 1)
		accept_event()


func _draw() -> void:
	var color := Color("ffda91") if not disabled else Color("76736b")
	for side in [-1, 1]:
		var tip := size * 0.5 + Vector2(side * (size.x * 0.5 - 16), 0)
		draw_polyline([tip + Vector2(-side * 6, -6), tip, tip + Vector2(-side * 6, 6)],
				color, 1.7, true)
