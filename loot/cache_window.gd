extends Control
## Keyboard and pointer share the same visible lock and chest controls.

signal attempt(value: int)
signal withdraw(index: int)
signal closed

const Cache := preload("res://loot/farm_cache.gd")
const Gear := preload("res://inventory/gear.gd")
const Style := preload("res://interface/style.gd")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const BAR := Rect2(60, 173, 400, 23)

var stock: Cache
var cursor := 0
var _time := 0.0
var _rows: Array[Button] = []
var _pick: Button
var _icons: Array[Texture2D] = []


func _ready() -> void:
	name = "CacheWindow"
	size = Vector2(520, 348)
	set_anchors_preset(Control.PRESET_CENTER)
	position = (get_viewport_rect().size - size) / 2.0
	get_node("/root/Preferences").fit_window(self, position + size * 0.5)
	for i in 2:
		var row := _button("", Vector2(26, 88 + 76 * i), Vector2(468, 67))
		row.pressed.connect(withdraw.emit.bind(i))
		row.draw.connect(_item.bind(i))
		_rows.append(row)
	_pick = _button("F    Set pin", Vector2(49, 276), Vector2(201, 46))
	_pick.pressed.connect(func(): attempt.emit(cursor))
	_button("Esc    Leave", Vector2(270, 276), Vector2(201, 46)).pressed.connect(closed.emit)
	hide()
	set_process(false)


func _button(caption: String, at: Vector2, extent: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = extent
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Style.PAPER)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal", "pressed", "hover", "disabled", "focus"]:
		var hot: bool = state in ["hover", "focus", "pressed"]
		var fill := Color("274153") if hot else Color("122536")
		if state == "disabled":
			fill = Color("101b26")
		button.add_theme_stylebox_override(state, Style.box(fill, Style.GOLD if hot else Color("5f6663")))
	add_child(button)
	return button


func present(cache: Cache, board: Control) -> void:
	if not cache:
		hide()
		set_process(false)
		stock = null
		return
	if cache != stock:
		_time = 0.0
		cursor = 0
		_icons.clear()
		for item in cache.items:
			_icons.append(board.get_node(item).original)
	stock = cache
	show()
	set_process(stock.locked)
	for i in _rows.size():
		_rows[i].visible = not stock.locked
		_rows[i].disabled = stock.taken[i] != 0
		_rows[i].queue_redraw()
	_pick.visible = stock.locked
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	cursor = roundi(1000 * pingpong(_time * 0.76, 1.0))
	queue_redraw()


func _draw() -> void:
	if not stock:
		return
	var outer := Rect2(Vector2.ZERO, size)
	draw_rect(outer.grow(6), Color("00000055"))
	Style.panel(self, outer)
	Style.mark(self, Style.Mark.DOOR if stock.locked else Style.Mark.BAG, Vector2(54, 43), 38)
	Style.text(self, "Pick the lock" if stock.locked else "Farm supplies",
			0, 40, size.x, 26, Style.PAPER, CENTER, Style.TITLE)
	Style.rule(self, 25, 72, size.x - 50)
	if stock.locked:
		_lock()
	else:
		var caption := "Leather spares replace worn-out pieces on this trip."
		if not stock.taken.has(0):
			caption = "Chest empty. Leave to finish looting."
		Style.text(self, caption, 0, 252, size.x, 15, Style.DIM, CENTER)
		Style.text(self, "1 / 2    Take item", 49, 299, 201, 17, Style.GOLD, CENTER)


func _lock() -> void:
	Style.text(self, "Set each pin as the pointer crosses the gold band.", 20, 98, 480, 17, Style.PAPER, CENTER)
	for i in stock.targets.size():
		var p := Vector2(218 + 42*i, 136)
		var gold := i == stock.pins
		draw_circle(p, 14, Style.GOLD if gold else Style.BRASS)
		draw_circle(p, 12, Color("153142") if not gold else Color("5a4024"))
		if i < stock.pins:
			Style.diamond(self, p, 6, Style.AQUA)
		else:
			Style.text(self, str(i+1), p.x-10, p.y, 20, 15, Style.PAPER, CENTER)
	draw_rect(BAR, Color("233544"))
	var left := BAR.position.x + (stock.targets[stock.pins] - Cache.TOLERANCE) * BAR.size.x * 0.001
	draw_rect(Rect2(left, BAR.position.y, Cache.TOLERANCE * 0.002 * BAR.size.x, BAR.size.y), Style.GOLD)
	for i in 41:
		var a := BAR.position + Vector2(i * 10, 0)
		draw_line(a, a + Vector2.DOWN * (10 if i % 5 == 0 else 4), Color("00000083"), 1.5)
	draw_rect(BAR, Style.BRASS, false)
	var x := BAR.position.x + cursor * BAR.size.x * 0.001
	draw_rect(Rect2(x - 3, BAR.position.y - 7, 6, 37), Style.INK)
	draw_rect(Rect2(x - 1, BAR.position.y - 6, 2, 35), Color.WHITE)
	Style.diamond(self, Vector2(x, BAR.end.y + 7), 7, Color.WHITE)
	Style.text(self, "A miss resets all three pins.", 0, 240, size.x, 16, Style.DIM, CENTER)


func _item(i: int) -> void:
	if not stock or stock.locked:
		return
	var row := _rows[i]
	var item := stock.items[i]
	var tint := Color("91a3ae") if row.disabled else Style.PAPER
	Style.key(row, str(i+1), 413, 33, 32, false, not row.disabled)
	row.draw_texture_rect(_icons[i], Rect2(13, 6, 55, 55), false, tint)
	Style.text(row, Gear.item_name(item), 86, 21, 316, 18, tint)
	var summary := "Light armor   ·   %d%% protection" % Gear.ARMOR[item].rating
	Style.text(row, "Taken" if row.disabled else summary, 86, 46, 316, 15, Style.DIM)
