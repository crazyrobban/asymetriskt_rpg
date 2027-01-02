extends Control
## Painted to the same 1280 × 720 canvas as the HUD. The counter stays in
## the 3D view so everyone can see the same tankards being served.

signal selected(action: int)
signal leave

const Tab := preload("res://levels/world/tavern/tab.gd")
const Style := preload("res://interface/style.gd")
const HART := preload("res://assets/tavern/hart.svg")
const TITLE := Style.TITLE
const PAPER := Color("fff1d7")
const HONEY := Color("f5cd80")
const OAK := Color("bd8951")
const DIM := Color("dcc5a7")
const DARK := Color("161114f7")
const MIDDLE := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT

var venue := "The Amber Hart"
var innkeeper := "Astrid"
var one := Button.new()
var rounds := Button.new()
var collect := Button.new()
var back := Button.new()
var _open := false
var _serving := false
var _ready_to_take := false
var _purse := 0
var _count := 1
var _in_line := 0
var _reason := ""
var _hint := ""
var _drink := false
var _marker := Vector3.INF
var _coaster := Vector3.INF
var _note := ""
var _fade := 0.0


func _ready() -> void:
	name = "AleMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("/root/Preferences").fit_window(self, Vector2(640, 720))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for button in [one, rounds, collect, back]:
		add_child(button)
		button.hide()
		_skin(button)
	one.name = "Personal"
	rounds.name = "Round"
	collect.name = "Collect"
	back.name = "Leave"
	one.position = Vector2(854, 350)
	rounds.position = Vector2(854, 426)
	one.text = "Just for me"
	one.pressed.connect(selected.emit.bind(Tab.Action.ONE))
	rounds.pressed.connect(selected.emit.bind(Tab.Action.ROUND))
	collect.pressed.connect(selected.emit.bind(Tab.Action.TAKE))
	back.pressed.connect(leave.emit)
	one.draw.connect(_price.bind(one, "1"))
	rounds.draw.connect(_price.bind(rounds, "2"))
	collect.text = "F    Take ale"
	collect.position = Vector2(727, 610)
	collect.size = Vector2(165, 52)
	close()


func _skin(button: Button) -> void:
	var offer := button == one or button == rounds
	button.size = Vector2(344, 62)
	button.add_theme_font_size_override("font_size", 18 if offer else 17)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", PAPER)
	button.add_theme_color_override("font_pressed_color", HONEY)
	button.add_theme_color_override("font_disabled_color", Color("aa9683"))
	if offer:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var fill := Color("36231e")
		var edge := OAK
		match state:
			"hover":
				fill = Color("66391e")
				edge = HONEY
			"pressed":
				fill = Color("201b19")
				edge = HONEY
			"disabled":
				fill = Color("211c1d")
				edge = Color("554337")
			"focus":
				fill = Color.TRANSPARENT
				edge = HONEY
		var style := Style.box(fill, edge, 2 if state == "focus" else 1, 4)
		if offer:
			style.content_margin_left = 61
			style.content_margin_right = 92
		button.add_theme_stylebox_override(state, style)


func refresh(tab: Tab, id: int, within_reach: bool) -> void:
	_purse = tab.coins[id]
	_count = tab.coins.size()
	_in_line = tab.line.size()
	_serving = tab.mug(id) != Tab.Mug.NONE
	_ready_to_take = tab.mug(id) == Tab.Mug.SERVED
	var single := tab.unavailable(id, false)
	var round_reason := tab.unavailable(id, true)
	_reason = single if single else round_reason
	if _count == 1 and not single:
		_reason = "Invite a friend to buy a round."
	rounds.text = "Party round" if _count == 1 else "Round for %d" % _count
	one.disabled = not single.is_empty()
	rounds.disabled = not round_reason.is_empty()
	one.visible = not _serving
	rounds.visible = not _serving
	collect.visible = _ready_to_take
	collect.disabled = not within_reach
	back.text = "Esc    Leave" if _serving else "Esc    Leave the bar"
	back.position = Vector2(907, 610) if _serving else Vector2(854, 570)
	back.size = Vector2(152 if _serving else 344, 52)
	if _open and _serving and collect.visible and not collect.disabled:
		collect.grab_focus()
	queue_redraw()


func open() -> void:
	get_node("/root/Preferences").fit_window(self)
	_open = true
	_fade = 0.0
	back.show()
	if one.visible and not one.disabled:
		one.grab_focus()
	elif collect.visible and not collect.disabled:
		collect.grab_focus()
	else:
		back.grab_focus()
	queue_redraw()


func close() -> void:
	get_node("/root/Preferences").fit_window(self, Vector2(640, 720))
	_open = false
	for button in [one, rounds, collect, back]:
		button.hide()
	queue_redraw()


func prompt(hint: String, drink := false, point := Vector3.INF) -> void:
	if _hint != hint or drink != _drink or point != _marker:
		_hint = hint
		_drink = drink
		_marker = point
		queue_redraw()


func tag_ale(point: Vector3) -> void:
	if _coaster != point:
		_coaster = point
		queue_redraw()


func notify(message: String) -> void:
	_note = message
	_fade = 3.2
	queue_redraw()


func _process(delta: float) -> void:
	if _fade > 0.0:
		_fade = maxf(0.0, _fade - delta)
		queue_redraw()
	elif _coaster.is_finite() or (_marker.is_finite() and not _open):
		queue_redraw()


static func _coin(c: Control, p: Vector2, r: float, tint: Color) -> void:
	c.draw_circle(p + Vector2.DOWN * 1.8, r + 0.8, Color("783d20"), true, -1.0, true)
	c.draw_circle(p, r, tint, true, -1.0, true)
	c.draw_arc(p, r * 0.76, 0.0, TAU, 28, Color("945632"), 1.2, true)
	Style.diamond(c, p, r * 0.5, Color("88421d"))


func _price(button: Button, key: String) -> void:
	var amount := Tab.PRICE if button == one else Tab.PRICE * _count
	var tint := Color("997463") if button.disabled else HONEY
	Style.key(button, key, 18, 31, 28, false, not button.disabled)
	if button == rounds and _count == 1:
		Style.text(button, "Co-op", 229, 31, 94, 16, tint, RIGHT)
	else:
		Style.text(button, str(amount), 225, 31, 67, 21, tint, RIGHT, TITLE)
		_coin(button, Vector2(313, 31), 10.5, tint)


func _draw() -> void:
	if _open:
		if _serving:
			_receipt()
		else:
			_card()
	else:
		_prompt()
	if _coaster.is_finite():
		var camera := get_viewport().get_camera_3d()
		if camera and not camera.is_position_behind(_coaster):
			var pos := (get_global_transform().affine_inverse() * camera.unproject_position(_coaster)).round()
			Style.panel(self, Rect2(pos + Vector2(-40, -36), Vector2(80, 29)), HONEY, DARK)
			Style.text(self, "Yours", pos.x - 39, pos.y - 22, 78, 16, PAPER, MIDDLE)
			Style.diamond(self, pos + Vector2.UP * 6, 5, HONEY)
	if _fade > 0.0:
		var y := 523.0 if not _open else 65.0
		var alpha := minf(1.0, _fade * 2.0)
		var w := get_theme_default_font().get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 54
		Style.panel(self, Rect2(640 - w / 2.0, y - 20, w, 40), Color(OAK, alpha), Color(DARK, alpha * 0.95))
		Style.text(self, _note, 140, y, 1000, 17, Color(PAPER, alpha), MIDDLE)


func _card() -> void:
	const PANEL := Rect2(821, 61, 410, 595)
	Style.panel(self, PANEL.grow(3), Color("4c2b19"), DARK)
	Style.panel(self, PANEL, HONEY, DARK)
	draw_rect(PANEL.grow(-8), Color("8c653c99"), false, 1, true)
	for x in [854, 1092]:
		Style.rule(self, x, 139, 106, OAK)
	var center := Vector2(1026, 139)
	draw_circle(center, 51, Color("132c29"), true, -1.0, true)
	draw_arc(center, 51, 0.0, TAU, 70, HONEY, 1.5, true)
	draw_arc(center, 46, 0.0, TAU, 70, OAK, 0.8, true)
	draw_texture_rect(HART, Rect2(982, 95, 88, 88), false)
	Style.text(self, venue, 821, 221, 410, 32, PAPER, MIDDLE, TITLE)
	Style.text(self, innkeeper + "    ·    Innkeeper", 821, 254, 410, 17, DIM, MIDDLE)
	Style.rule(self, 854, 279, 344, OAK)
	Style.text(self, "Honeygold Ale", 854, 313, 227, 22, HONEY, HORIZONTAL_ALIGNMENT_LEFT, TITLE)
	Style.text(self, "%d copper" % _purse, 1072, 313, 126, 16, PAPER, RIGHT)
	_coin(self, Vector2(1096, 313), 9, HONEY)
	var tip := _reason if _reason else "One tankard for each adventurer."
	Style.text(self, tip, 842, 514, 368, 16, DIM, MIDDLE)
	Style.rule(self, 854, 544, 344, OAK)


func _receipt() -> void:
	Style.panel(self, Rect2(199, 588, 882, 96), OAK, DARK)
	draw_texture_rect(HART, Rect2(220, 605, 60, 60), false)
	var line := innkeeper + " is pouring your ale"
	if _ready_to_take:
		line = "Your ale is on the bar" if not collect.disabled else "Move closer to your ale"
	Style.text(self, line, 302, 619, 428, 22, HONEY, HORIZONTAL_ALIGNMENT_LEFT, TITLE)
	var note := "Purse   %d copper" % _purse
	if _in_line:
		note += "      ·      %d to serve" % _in_line
	Style.text(self, note, 302, 652, 421, 16, DIM)


func _prompt() -> void:
	if _marker.is_finite():
		var camera := get_viewport().get_camera_3d()
		if camera and not camera.is_position_behind(_marker):
			var pos := get_global_transform().affine_inverse() * camera.unproject_position(_marker)
			Style.diamond(self, pos, 8.0, DARK)
			Style.diamond(self, pos, 6.0, HONEY)
			Style.diamond(self, pos, 3.0, DARK)
	if _hint.is_empty() and not _drink:
		return
	var w := 0.0
	if _hint:
		w = get_theme_default_font().get_string_size(_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 71
	if _drink:
		w += 118
	var x := roundf(640 - w * 0.5)
	var y := 652 if _drink or _hint == "Stand up" else 568
	Style.panel(self, Rect2(x, y - 23, w, 46), OAK, DARK)
	if _hint:
		Style.key(self, "F", x + 17, y, 26)
		Style.text(self, _hint, x + 53, y, w - 61, 17, PAPER)
	if _drink:
		Style.key(self, "G", x + w - 102, y, 26)
		Style.text(self, "Drink", x + w - 65, y, 62, 17, PAPER)
