extends Control
## A personal test rack, separate from the shared, finite farm caches.
## Draw beside the live inventory so the result of a transfer is visible.

signal transfer(item: String)
signal closed

const Gear := preload("res://inventory/gear.gd")
const Style := preload("res://interface/style.gd")
const TABS := ["Gear", "Armor", "Rare", "In bag"]
const ROWS := 6
const CENTER := HORIZONTAL_ALIGNMENT_CENTER

var _board: Control
var _items: Array[String] = []
var _rows: Array[Button] = []
var _tabs: Array[Button] = []
var _page := 0
var _group := 0
var _previous: Button
var _next: Button


func _ready() -> void:
	name = "DebugStock"
	position = Vector2(835, 89)
	size = Vector2(409, 588)
	for i in TABS.size():
		var tab := _button(TABS[i], Rect2(14 + i * 96, 59, 92, 33))
		tab.pressed.connect(select.bind(i))
		_tabs.append(tab)
	for i in ROWS:
		var row := _button("", Rect2(14, 105 + i * 65, 381, 60))
		row.pressed.connect(_take.bind(i))
		row.draw.connect(_draw_item.bind(i))
		_rows.append(row)
	_previous = _button("‹", Rect2(14, 536, 48, 36))
	_previous.accessibility_name = "Previous page"
	_previous.pressed.connect(turn.bind(-1))
	_next = _button("›", Rect2(176, 536, 48, 36))
	_next.accessibility_name = "Next page"
	_next.pressed.connect(turn.bind(1))
	_button("Close   [Esc]", Rect2(243, 536, 152, 36)).pressed.connect(closed.emit)
	hide()


func _button(caption: String, area: Rect2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = area.position
	button.size = area.size
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Style.PAPER)
	button.add_theme_color_override("font_disabled_color", Style.DIM)
	for state in ["normal", "pressed", "hover", "disabled", "focus"]:
		var hot: bool = state in ["hover", "focus", "pressed"]
		button.add_theme_stylebox_override(state, Style.box(Color("1d3441") if hot else Color("11222e"),
				Style.GOLD if hot else Color("435363")))
	add_child(button)
	return button


func present(board: Control) -> void:
	_board = board
	show()
	select(0)


func select(group: int) -> void:
	_group = group
	_page = 0
	refresh()


func turn(direction: int) -> void:
	_page = maxi(0, _page + direction)
	refresh()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		turn(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		accept_event()


func _take(row: int) -> void:
	var index := _page * ROWS + row
	if index < _items.size():
		transfer.emit(_items[index])


func refresh() -> void:
	if not visible:
		return
	var gear: Gear = _board.gear
	_items.clear()
	for item: String in Gear.EXTRAS + Gear.ARMOR.keys():
		var group := 2 if item in Gear.RELIC_ITEMS else (1 if Gear.ARMOR.has(item) else 0)
		if _group == group or (_group == 3 and gear.cells.has(item)):
			_items.append(item)
	for i in TABS.size():
		_tabs[i].modulate = Style.GOLD if _group == i else Color.WHITE
	var last := maxi(0, ceili(float(_items.size()) / ROWS) - 1)
	_page = mini(_page, last)
	_previous.disabled = _page == 0
	_next.disabled = _page == last
	for i in ROWS:
		var row := _rows[i]
		var index := _page * ROWS + i
		row.visible = index < _items.size()
		if not row.visible:
			continue
		var item := _items[index]
		row.disabled = gear.wearing(item) or gear.ground.has(item)
		row.accessibility_name = _action(gear, item) + " " + Gear.item_name(item)
		row.tooltip_text = "Unequip first" if gear.wearing(item) else ("Pick up the dropped piece first" if row.disabled else "")
		row.queue_redraw()
	queue_redraw()


func _action(gear: Gear, item: String) -> String:
	if gear.wearing(item):
		return "Worn"
	if gear.ground.has(item):
		return "Dropped"
	if gear.cells.has(item):
		return "Store"
	return "Take" if gear.owns(item) else "Borrow"


func _draw_item(i: int) -> void:
	var index := _page * ROWS + i
	if not visible or index >= _items.size():
		return
	var item := _items[index]
	var row := _rows[i]
	var gear: Gear = _board.gear
	var tile: Control = _board.get_node(item)
	var tint := Style.DIM if row.disabled else Style.PAPER
	var pretty := Gear.item_name(item)
	var foot := Gear.footprint(item)
	var detail := "%d × %d   ·   %d / 100" % [foot.x, foot.y, gear.durability[item]]
	var tex: Texture2D = tile.icon
	var image_size := tex.get_size() * 49.0 / maxf(tex.get_width(), tex.get_height())
	row.draw_texture_rect(tex, Rect2(Vector2(33, 30) - image_size / 2, image_size), false, tint)
	Style.text(row, pretty, 68, 20, 224, Style.fit(get_theme_default_font(), pretty, 224, 16), tint)
	Style.text(row, detail, 68, 42, 226, 14, Style.DIM)
	Style.text(row, _action(gear, item), 290, 30, 78, 15, Style.DIM if row.disabled else (
			Style.AQUA if gear.cells.has(item) else Style.GOLD), HORIZONTAL_ALIGNMENT_RIGHT)


func _draw() -> void:
	Style.panel(self, Rect2(Vector2.ZERO, size))
	Style.mark(self, Style.Mark.BAG, Vector2(39, 31), 27)
	Style.text(self, "Debug chest", 64, 31, 300, 24, Style.PAPER, CENTER, Style.TITLE)
	if _items.is_empty():
		Style.text(self, "Your backpack is empty", 0, 266, size.x, 17, Style.DIM, CENTER)
	var note := "Store items to free up space in your bag."
	if _group == 2:
		note = "Borrowed relics last for this session only."
	Style.text(self, note, 0, 513, size.x, 15, Style.DIM, CENTER)
	Style.text(self, "%d / %d" % [_page + 1, maxi(1, ceili(float(_items.size()) / ROWS))],
			62, 554, 114, 16, Style.GOLD, CENTER)
