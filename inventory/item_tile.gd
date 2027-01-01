extends Control
## One focusable tile follows its item between the bag and the body.

signal activated
signal drop_requested

const CELL := 21
# Column order in the 3-row atlas rendered by tools/weapons/icons.gd.
const WEAPON_ICONS := ["Sword", "Greatsword", "Dagger", "Axe", "Greataxe", "Mace", "Staff", "Shield", "RoundShield"]

static var _weapons: Dictionary[Vector2i, AtlasTexture] = {}

var icon: Texture2D
var original: Texture2D
var rating := 0
var rare := false
var damaged := false
var dye := Color.TRANSPARENT
var equipped := false
var suggested := false
var previewed := false
var _held := false
var _hovered := false


static func weapon_icon(item: String, grade: int) -> Texture2D:
	if item == "Torch":
		return preload("res://assets/inventory/torch.svg")
	var slot := Vector2i(WEAPON_ICONS.find("Dagger" if item == "SecondDagger" else item), grade)
	if not _weapons.has(slot):
		var picture := AtlasTexture.new()
		picture.atlas = load("res://assets/inventory/weapons.webp")
		var cell := picture.atlas.get_width() / WEAPON_ICONS.size()
		picture.region = Rect2(Vector2(slot) * cell, Vector2.ONE * cell)
		picture.filter_clip = true
		_weapons[slot] = picture
	return _weapons[slot]


# A dye sheet contains two rows of four transparent renderings. The sheet
# is loaded only while a matching icon is displayed.
func dyed_icon(shade: int, cut: String) -> Texture2D:
	if not shade:
		return original
	var item := String(name)
	if item == "Cape":
		item += cut
	var picture := AtlasTexture.new()
	picture.atlas = load("res://assets/inventory/dyes/%s.webp" % item.to_snake_case())
	var extent := picture.atlas.get_width() / 4
	picture.region = Rect2(((shade - 1) % 4) * extent, ((shade - 1) / 4) * extent, extent, extent)
	picture.filter_clip = true
	return picture


func _ready() -> void:
	original = icon
	focus_mode = FOCUS_ALL
	visibility_changed.connect(_clear_pointer)
	mouse_filter = MOUSE_FILTER_PASS
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _clear_pointer() -> void:
	if not is_visible_in_tree():
		_held = false
		_hover(false)


func _hover(value: bool) -> void:
	_hovered = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed and _held and Rect2(Vector2.ZERO, size).has_point(event.position):
				activated.emit()
			_held = event.pressed
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			drop_requested.emit()
	elif event.is_action_pressed("ui_accept"):
		activated.emit()
		accept_event()
	elif event is InputEventKey and event.keycode == KEY_DELETE and event.pressed and not event.echo:
		drop_requested.emit()
		accept_event()


func _get_drag_data(at: Vector2) -> Variant:
	_held = false
	var preview := Control.new()
	var image := TextureRect.new()
	image.texture = icon
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.size = size - Vector2(8, 8)
	image.position = Vector2(4, 4) - at
	preview.add_child(image)
	set_drag_preview(preview)
	return {"item": str(name), "offset": at, "equipped": equipped}


func _draw() -> void:
	var bright := _hovered or has_focus()
	var bounds := Rect2(Vector2.ZERO, size).grow(-2)
	var fill := Color("393023") if equipped else Color("1a2830")
	var edge := Color("cd9d56") if equipped else Color("657078")
	if rare:
		fill = Color("392f3d") if equipped else Color("292135")
		edge = Color("b18bd4")
	draw_rect(bounds, fill.lightened(0.08) if bright else fill)
	draw_rect(bounds, Color("ffd58c") if bright else edge, false, 1.5 if bright else 1.0)
	if previewed:
		draw_rect(bounds, Color("72d2bb42"))
		draw_rect(bounds, Color("9cebd4"), false, 2.0)
	elif suggested:
		draw_rect(bounds, Color("f6c3672c"))
		draw_rect(bounds, Color("fff1bf") if bright else Color("f8c569"), false, 2.0)
	var area := bounds.grow(-6 if equipped else -1)
	if equipped:
		area.size.y -= 21
	else:
		if rating:
			area.size.y -= 11
			draw_string(ThemeDB.fallback_font, Vector2(0, bounds.end.y - 2), "%d%%" % rating,
					HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color("ffac93") if damaged else Color("f1c782"))
		# Short marks keep the underlying cell dimensions legible.
		for x in [bounds.position.x, bounds.end.x - 6]:
			for y in range(CELL, int(size.y), CELL):
				draw_line(Vector2(x, y), Vector2(x + 6, y), edge)
		for y in [bounds.position.y, bounds.end.y - 6]:
			draw_line(Vector2(size.x / 2, y), Vector2(size.x / 2, y + 6), edge)
	var ratio := area.size / icon.get_size()
	var scaled := icon.get_size() * minf(ratio.x, ratio.y)
	draw_texture_rect(icon, Rect2(area.get_center() - scaled / 2, scaled), false)
	if damaged:
		var chip := bounds.position + Vector2(7, 7)
		draw_circle(chip, 6, Color("351917"))
		draw_circle(chip, 5, Color("ff946b"))
		draw_line(chip - Vector2(0, 3.5), chip + Vector2(0, 0.75), Color("351917"), 2)
		draw_circle(chip + Vector2(0, 2.8), 1, Color("351917"))
	if dye.a > 0.0:
		var center := Vector2(bounds.end.x - 7, bounds.position.y + 7)
		draw_circle(center, 6, Color("f5e1b4"))
		draw_circle(center, 5, dye)
