extends RefCounted

const Style := preload("res://interface/style.gd")


static func field(fill: Color, edge: Color, border := 1) -> StyleBoxFlat:
	var box := Style.box(fill, edge, border)
	box.set_content_margin_all(9)
	return box


static func apply(screen: Control, action: Button) -> void:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", Style.PAPER)
	var normal := field(Color("0b1824db"), Color("94774a"))
	var hover := field(Color("253340"), Style.GOLD)
	var pressed := field(Color("443422"), Style.GOLD, 2)
	var focus := Style.box(Color.TRANSPARENT, Style.PAPER, 2)
	focus.expand_margin_left = 3
	focus.expand_margin_top = 3
	focus.expand_margin_right = 3
	focus.expand_margin_bottom = 3
	theme.set_stylebox("normal", "LineEdit", normal)
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_color("caret_color", "LineEdit", Style.GOLD)
	theme.set_color("font_color", "LineEdit", Style.PAPER)
	for type in ["Button", "OptionButton", "CheckBox"]:
		theme.set_stylebox("focus", type, focus)
		theme.set_color("font_color", type, Style.PAPER)
		theme.set_color("font_focus_color", type, Style.PAPER)
		theme.set_color("font_hover_color", type, Style.GOLD)
		theme.set_color("font_pressed_color", type, Style.GOLD)
		theme.set_color("font_hover_pressed_color", type, Style.GOLD)
		if type != "CheckBox":
			theme.set_stylebox("normal", type, normal)
			theme.set_stylebox("hover", type, hover)
			theme.set_stylebox("pressed", type, pressed)
			theme.set_stylebox("hover_pressed", type, pressed)
	screen.theme = theme
	for button in screen.find_children("*", "BaseButton"):
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	action.add_theme_stylebox_override("normal", field(Color("e5ba77"), Style.GOLD))
	action.add_theme_stylebox_override("hover", field(Style.GOLD, Style.PAPER))
	action.add_theme_stylebox_override("pressed", field(Color("c79a5c"), Style.GOLD))
	action.add_theme_stylebox_override("disabled", normal)
	action.add_theme_color_override("font_disabled_color", Style.DIM)
	for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		action.add_theme_color_override(key, Style.INK)
