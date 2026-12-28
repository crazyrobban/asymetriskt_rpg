extends BaseButton
## A key can be filled from the list, swapped with its neighbor or cleared.

signal placed(index: int, skill: String)
const Style := preload("res://interface/style.gd")
const Skills := preload("res://characters/skill_slots.gd")

class Token extends Control:
	var skill: String

	func _init(id: String) -> void:
		skill = id
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var color := Style.GOLD if skill == Skills.SWEEP else Style.RED
		Style.panel(self, Rect2(-94, -86, 187, 43), color)
		Style.mark(self, Style.skill_mark(skill), Vector2(-66, -65), 31, color)
		Style.text(self, Skills.NAMES[skill], -43, -65, 128, 16)


var index: int
var skill := ""
var key_label: String


func _init(id: int) -> void:
	index = id
	key_label = OS.get_keycode_string(Skills.KEYS[index])
	name = key_label
	size = Vector2(151, 70)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_mode = FOCUS_ALL


func display(assigned: String) -> void:
	skill = assigned
	accessibility_name = key_label + ", " + Skills.NAMES.get(skill, "Empty")
	# The panel already explains the controls. A second popup covers the
	# other key and the assignment confirmation on small windows.
	accessibility_description = "Assign the selected active skill."
	if skill:
		accessibility_description += " Right-click or press Delete to clear."
	queue_redraw()


static func drag(from: Control, id: String) -> Variant:
	if id.is_empty():
		return null
	from.set_drag_preview(Token.new(id))
	return {"skill": id}


func _notification(what: int) -> void:
	if what in [NOTIFICATION_DRAG_BEGIN, NOTIFICATION_DRAG_END]:
		queue_redraw()


func _get_drag_data(_at: Vector2) -> Variant:
	return drag(self, skill)


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("skill") in Skills.NAMES


func _drop_data(_at: Vector2, data: Variant) -> void:
	placed.emit(index, data.skill)


func _gui_input(event: InputEvent) -> void:
	var right: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT
	var remove: bool = event is InputEventKey and event.keycode == KEY_DELETE and not event.echo
	if (right or remove) and event.pressed:
		placed.emit(index, "")
		accept_event()


func _draw() -> void:
	var dragging := _can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data())
	var hot := is_hovered() or (has_focus() and not dragging)
	draw_rect(Rect2(Vector2.ZERO, size), Color("30261c") if hot else Color("0d1f2c"))
	draw_rect(Rect2(Vector2.ZERO, size), Style.GOLD if hot or dragging else Style.BRASS,
			false, 2 if hot or dragging else 1)
	if dragging:
		for x in [9, size.x - 9]:
			Style.diamond(self, Vector2(x, 9), 3)
	Style.key(self, key_label, 13, 23, 24, hot)
	var color := Style.DIM
	if skill:
		color = Style.PAPER
		var icon := Style.skill_mark(skill)
		Style.mark(self, icon, Vector2(76, 24), 37, Style.GOLD if skill == Skills.SWEEP else Style.RED)
	else:
		Style.diamond(self, Vector2(76, 24), 10, Style.BRASS)
		Style.diamond(self, Vector2(76, 24), 8, Style.INK)
	Style.text(self, Skills.NAMES.get(skill, "Empty"), 0, 52, size.x, 16, color, HORIZONTAL_ALIGNMENT_CENTER)
