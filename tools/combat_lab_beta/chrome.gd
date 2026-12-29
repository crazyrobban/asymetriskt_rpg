extends Control

const INK := Color("eaf2f8")
const DIM := Color("9cb2c5")
const MINT := Color("66e5c4")
const GOLD := Color("ffc37e")
const PANEL := Color("111d29")
const RAISED := Color("213344")
const ACTIVE := Color("174d48")


func style(color: Color, radius := 5, margin := 6) -> StyleBoxFlat:
	var paint := StyleBoxFlat.new()
	paint.bg_color = color
	paint.set_corner_radius_all(radius)
	paint.set_content_margin_all(margin)
	return paint


func put(parent: Node, child: Control, rect: Rect2) -> void:
	parent.add_child(child)
	child.position = rect.position
	child.size = rect.size


func surface(rect: Rect2, color := PANEL) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style(color, 0, 0))
	put(self, panel, rect)
	return panel


func label(parent: Node, rect: Rect2, title: String, px := 14, color := INK) -> Label:
	var item := Label.new()
	item.text = title
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.clip_text = true
	item.add_theme_font_size_override("font_size", px)
	item.add_theme_color_override("font_color", color)
	put(parent, item, rect)
	return item


func tint(item: Button, active: bool) -> void:
	item.add_theme_stylebox_override("normal", style(ACTIVE if active else RAISED))
	item.add_theme_color_override("font_color", MINT if active else INK)


func button(parent: Node, rect: Rect2, title: String, callback: Callable) -> Button:
	var item := Button.new()
	item.text = title
	item.focus_mode = Control.FOCUS_NONE
	item.add_theme_font_size_override("font_size", 14)
	item.add_theme_stylebox_override("hover", style(Color("335064")))
	item.add_theme_stylebox_override("pressed", style(ACTIVE))
	tint(item, false)
	item.pressed.connect(callback)
	put(parent, item, rect)
	return item


func options(parent: Node, rect: Rect2, items: Array, current: int, callback: Callable) -> OptionButton:
	var field := OptionButton.new()
	field.fit_to_longest_item = false
	field.focus_mode = Control.FOCUS_NONE
	field.add_theme_font_size_override("font_size", 14)
	field.get_popup().add_theme_font_size_override("font_size", 14)
	for title in items:
		field.add_item(title)
	field.select(current)
	tint(field, false)
	field.item_selected.connect(callback)
	put(parent, field, rect)
	return field


func reset_button(parent: Node, rect: Rect2, field: SpinBox, stock: int) -> Button:
	var value := "%d %s" % [stock, field.suffix]
	var reset := button(parent, rect, "Reset " + value, func():
		get_viewport().gui_release_focus()
		field.value = stock)
	reset.add_theme_font_size_override("font_size", 12)
	reset.tooltip_text = "Default %s. Restore this value only. Save changes to keep it." % value
	return reset
