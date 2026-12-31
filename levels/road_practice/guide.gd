extends Control
## Keyboard shortcuts and pointer hits share the same selection and actions.

signal selected(index: int)
signal fight(gauntlet: bool)
signal back

const Style := preload("res://interface/style.gd")
const Portrait := preload("res://levels/road_practice/portrait.gd")
const Roster := preload("res://levels/road_practice/roster.gd")
const GOLD := Style.GOLD
const PALE := Style.PAPER
const MUTED := Color("bdc9d4")
const CENTRE := HORIZONTAL_ALIGNMENT_CENTER
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const NEUTRAL := Color("0d1b27e6")
const RETURN := Rect2(48, 23, 194, 44)
const DUEL := Rect2(56, 591, 202, 56)
const GROUP := Rect2(274, 591, 202, 56)

var page := 0
var _drag := false
var _hover := Rect2()
@onready var portrait: Portrait = $"../../Portrait"


func _ready() -> void:
	portrait.speed_changed.connect(queue_redraw)


func open(index: int) -> void:
	page = index
	portrait.present(index)
	queue_redraw()


func _card(index: int) -> Rect2:
	return Rect2(56 + 87 * index, 190, 72, 72)


func _tab(index: int) -> Rect2:
	if index >= Portrait.Pose.HIT:
		return Rect2(56 + 214 * (index - Portrait.Pose.HIT), 534, 206, 39)
	return Rect2(56 + 107 * index, 488, 99, 39)


func _draw() -> void:
	var enemy := portrait.actor
	if not enemy:
		return
	var info: Dictionary = Roster.FOES[page]
	Style.key(self, "8", 56, 45, 28, _hover == RETURN)
	Style.text(self, "Combat Practice", 96, 45, 150, 16, PALE if _hover == RETURN else MUTED)
	Style.mark(self, Style.Mark.BOOK, Vector2(70, 101), 31)
	Style.text(self, "BLACKPINE PASS", 96, 101, 182, 16, GOLD, LEFT, Style.TITLE)
	Style.rule(self, 258, 101, 216)
	Style.text(self, "Bestiary", 54, 147, 420, 53, PALE, LEFT, Style.TITLE)
	for i in Roster.FOES.size():
		var box := _card(i)
		var focus := i == page
		var hot := _hover == box
		draw_texture_rect(Roster.FOES[i].icon, box, false,
				Color.WHITE if focus or hot else Color("b3b3bd"))
		draw_rect(box.grow(2), GOLD if focus or hot else Color("665944"), false, 2.0 if focus else 1.0)
		var badge := Rect2(box.position + Vector2(0, 52), Vector2(19, 20))
		draw_rect(badge, GOLD if focus else Style.INK)
		Style.text(self, str(i + 1), badge.position.x, 252, 19, 14, Style.INK if focus else PALE, CENTRE)
		if focus:
			Style.diamond(self, Vector2(box.get_center().x, 273), 5)
	Style.text(self, enemy.display_name, 55, 314, 435, 36, PALE, LEFT, Style.TITLE)
	Style.text(self, "%s     ·     %d HP     ·     %d damage" % [info.weapon, enemy.max_health, enemy.damage],
			57, 354, 444, 18, GOLD)
	var second := portrait.pose == Portrait.Pose.ALTERNATE
	var tell: String = info.second if second else info.tell
	var counter: String = info.respond if second else info.counter
	if portrait.pose == Portrait.Pose.HIT:
		tell = "A hit can make an enemy flinch."
		counter = "Watch the attack. It can still land."
	elif portrait.pose == Portrait.Pose.FALL:
		tell = "Use Sweep to knock an enemy down."
		counter = "Follow with an overhead strike or a low stab."
	Style.text(self, tell, 57, 400, 460, 17)
	Style.text(self, counter, 57, 426, 460, 17, MUTED)
	Style.text(self, "ANIMATION", 57, 466, 107, 14, GOLD, LEFT, Style.TITLE)
	Style.rule(self, 166, 466, 235)
	Style.key(self, "Space", 416, 466, 60)
	var clips := ["Idle", "Run", enemy.attack_name, enemy.alternate_name, "Hit reaction", "Knockdown"]
	for i in clips.size():
		var tab := _tab(i)
		var active := i == portrait.pose
		draw_rect(tab, Color("433528") if active else NEUTRAL)
		draw_rect(tab, GOLD if active or tab == _hover else Color("526270"), false)
		Style.text(self, clips[i], tab.position.x, tab.get_center().y, tab.size.x, 17,
				GOLD if active else PALE, CENTRE)
	_button(DUEL, "Duel", "Enter", true)
	_button(GROUP, "Gauntlet", "G", false)
	Style.text(self, "Five foes in three rounds. Heal %d HP between rounds." % Roster.RESTORE, 56, 675, 447, 15, MUTED)
	var hint := Rect2(638, 654, 523, 42)
	draw_rect(hint, Color("07131fc9"))
	Style.text(self, "Drag to rotate   ·   Scroll to zoom", 642, 675, 304, 16, PALE, CENTRE)
	Style.key(self, "Shift", 957, 675, 49, portrait.slow)
	Style.text(self, "Quarter speed", 1015, 675, 137, 16, GOLD if portrait.slow else PALE)


func _button(box: Rect2, label: String, key: String, filled: bool) -> void:
	var active := box == _hover
	var color := PALE if active else GOLD
	draw_rect(box, color if filled else NEUTRAL)
	draw_rect(box, color, false, 1)
	var x := box.position.x
	var y := box.get_center().y
	Style.text(self, label, x + 24, y, 117, 21, Style.INK if filled else color, LEFT, Style.TITLE)
	Style.key(self, key, box.end.x - (68 if filled else 52), y, 51 if filled else 32)


func _at(point: Vector2) -> Rect2:
	for box: Rect2 in [RETURN, DUEL, GROUP]:
		if box.has_point(point):
			return box
	for i in Roster.FOES.size():
		if _card(i).has_point(point):
			return _card(i)
	for i in Portrait.Pose.size():
		if _tab(i).has_point(point):
			return _tab(i)
	return Rect2()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var box := _at(event.position)
	if box != _hover:
		_hover = box
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if box.has_area() else CURSOR_ARROW
		queue_redraw()
	if event is InputEventMouseMotion:
		if _drag and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			portrait.turn(event.relative)
		return
	if not event is InputEventMouseButton:
		return
	_drag = false
	if not event.pressed:
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			portrait.zoom(1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
		MOUSE_BUTTON_LEFT:
			if not box.has_area():
				_drag = true
			elif box == RETURN:
				back.emit()
			elif box in [DUEL, GROUP]:
				fight.emit(box == GROUP)
			else:
				for i in Roster.FOES.size():
					if box == _card(i):
						selected.emit(i)
				for i in Portrait.Pose.size():
					if box == _tab(i):
						portrait.play(i)
						queue_redraw()


func shortcut(key: Key) -> void:
	match key:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			selected.emit(key - KEY_1)
		KEY_LEFT, KEY_RIGHT:
			selected.emit(posmod(page + (1 if key == KEY_RIGHT else -1), Roster.FOES.size()))
		KEY_SPACE:
			portrait.play((portrait.pose + 1) % Portrait.Pose.size())
			queue_redraw()
		KEY_ENTER, KEY_KP_ENTER, KEY_G:
			fight.emit(key == KEY_G)
