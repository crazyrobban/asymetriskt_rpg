extends Control
## Share a single Visit button between the solo menu and the host's lobby.
## The arrows only change the starting point. The middle launches the trip.

const STOPS := preload("res://levels/world/north_road/biomes.gd").STOPS
const GUIDE := [
	"The Amber Hart in Highhaven",
	"Highhaven market and the surrounding farms",
	"Ashwick's forge and the rebuilding quarter",
	"The southern gate of besieged Dunmourn",
]
const GOLD := Color("e6bc7e")

var _index := 0
var _button: Button
var _tavern: String
var _compact: bool


class Arrow extends Button:
	var direction: int

	func _init(side: int) -> void:
		direction = side
		name = "Previous" if direction < 0 else "Next"
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "pressed", "hover"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _draw() -> void:
		var c := size * 0.5
		var point := c + Vector2(direction * (2 if button_pressed else 4), 0)
		var upper := c + Vector2(-direction * 3, -7)
		var lower := c + Vector2(-direction * 3, 7)
		var tone := Color("fff3d4") if is_hovered() else GOLD
		if is_hovered():
			draw_circle(c, 15, Color(GOLD, 0.11), true, -1.0, true)
		draw_polyline(PackedVector2Array([upper, point, lower]), tone, 2.0, true)


func attach(button: Button, compact := false) -> void:
	_button = button
	_tavern = button.text
	_compact = compact
	name = "Sanctuaries"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: int in [-1, 1]:
		var arrow := Arrow.new(side)
		add_child(arrow)
		var align := 0.0 if side < 0 else 1.0
		arrow.anchor_left = align
		arrow.anchor_right = align
		arrow.anchor_bottom = 1.0
		var inset := 3.0 if compact else 24.0
		var width := 36.0 if compact else 49.0
		arrow.offset_left = inset if side < 0 else -inset-width
		arrow.offset_right = arrow.offset_left+width
		arrow.pressed.connect(cycle.bind(side))
	button.gui_input.connect(_key)
	_update_label()


func destination() -> String:
	return STOPS[_index]


func cycle(step: int) -> void:
	_index = posmod(_index + step, STOPS.size())
	_update_label()
	_button.grab_focus()


func _key(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		cycle(-1 if event.is_action_pressed("ui_left") else 1)
		_button.accept_event()


func _update_label() -> void:
	var prefix := "" if _compact else "Visit "
	_button.text = _tavern if _index == 0 else prefix+destination().capitalize()
	_button.tooltip_text = GUIDE[_index] + "\nUse the arrows to choose a starting point."
	$Next.tooltip_text = GUIDE[(_index+1) % STOPS.size()]
	$Previous.tooltip_text = GUIDE[_index-1]
