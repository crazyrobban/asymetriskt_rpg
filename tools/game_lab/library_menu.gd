extends RefCounted
## Section expansion and visibility are session preferences, never draft edits.
const Catalog := preload("res://tools/game_lab/library_catalog.gd")
var desk
var tree := Control.new()
var settings := MenuButton.new()
var sections := {}
var folded := {}
var options := {}
var show_planned := false
var indicators := true


func setup(host) -> void:
	desk = host
	desk.categories.add_child(tree)
	desk.categories.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	settings.text = "View ▾"
	settings.tooltip_text = "Library settings"
	settings.add_theme_font_size_override("font_size",12)
	settings.add_theme_stylebox_override("normal",desk.style(desk.RAISED,4,2))
	desk.put(desk.side,settings,Rect2(72,6,56,32))
	var popup := settings.get_popup()
	popup.add_check_item("Show planned categories",0)
	popup.add_check_item("Show development indicators",1)
	popup.set_item_checked(1,true)
	popup.id_pressed.connect(_setting)
	for group in Catalog.SECTIONS:
		if group == Catalog.ITEMS[0]: _header("Items")
		_header(group)
		for kind in Catalog.SECTIONS[group]:
			var entry: Button = desk.button(tree,Rect2(),"",desk.library_nav.category.bind(kind))
			entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
			entry.focus_mode = Control.FOCUS_ALL
			entry.clip_text = true
			entry.text = kind
			entry.add_theme_font_size_override("font_size",14)
			desk.category_buttons[kind] = entry
			var state: String = Catalog.PAGES[kind].state
			if state:
				var indicator: Label = desk.label(entry,Rect2(),"",11,desk.BLUE if state=="Planned" else desk.GOLD)
				indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
				options[kind] = indicator
	reflow()


func _header(group: String) -> void:
	folded[group] = group not in ["Core","Items","Base types","Item definitions"]
	var button: Button = desk.button(tree,Rect2(),"",_toggle.bind(group))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size",12)
	button.add_theme_color_override("font_color",desk.GOLD)
	button.add_theme_stylebox_override("normal",desk.style(desk.PANEL,4,3))
	sections[group] = button


func _toggle(group: String) -> void:
	folded[group] = not folded[group]
	reflow()


func _setting(index: int) -> void:
	var popup := settings.get_popup()
	popup.set_item_checked(index,not popup.is_item_checked(index))
	show_planned = popup.is_item_checked(0)
	indicators = popup.is_item_checked(1)
	if not show_planned and Catalog.PAGES.get(desk.category,{}).get("state","")=="Planned":
		desk.library_nav.start_library()
		desk.redraw_all()
	reflow()
	desk.library_nav.refresh_intro()


func reflow() -> void:
	if not desk: return
	var y := 0
	var width := int(desk.side.size.x)-26
	var narrow := width<180
	settings.position.x = 60 if narrow else 72
	settings.size.x = 44 if narrow else 56
	for group in sections:
		var header: Button = sections[group]
		var sub: bool = group in Catalog.ITEMS
		header.visible = not sub or not folded.Items
		if not header.visible:
			for kind in Catalog.SECTIONS[group]: desk.category_buttons[kind].hide()
			continue
		var indent := 8 if sub else 0
		header.position = Vector2(indent,y)
		header.size = Vector2(width-indent,32)
		header.text = ("+  " if folded[group] else "−  ")+group
		header.add_theme_font_size_override("font_size",11 if narrow else 12)
		header.tooltip_text = ("Expand " if folded[group] else "Collapse ")+group
		y += 34
		if group=="Items": continue
		for kind in Catalog.SECTIONS[group]:
			var page: Dictionary = Catalog.PAGES[kind]
			var entry: Button = desk.category_buttons[kind]
			entry.visible = not folded[group] and (page.state!="Planned" or show_planned)
			if not entry.visible: continue
			var w := width-indent
			var marked: bool = indicators and not page.state.is_empty()
			var stacked: bool = marked and (kind.length()+page.state.length())*7 > w-18
			entry.position = Vector2(indent,y)
			entry.size = Vector2(w,46 if stacked else 31)
			entry.add_theme_font_size_override("font_size",13 if narrow else 14)
			entry.tooltip_text = page.purpose
			desk.tint(entry,desk.category==kind and not desk.library_nav.in_library())
			if options.has(kind):
				var tag: Label = options[kind]
				tag.visible = marked
				tag.text = page.state if marked else ""
				tag.position = Vector2(6,23 if stacked else 0)
				tag.size = Vector2(w-14,20 if stacked else 31)
				tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if stacked else HORIZONTAL_ALIGNMENT_RIGHT
				for state in ["normal","hover","pressed"]:
					var style := entry.get_theme_stylebox(state).duplicate()
					style.content_margin_top = 3
					style.content_margin_bottom = 22 if stacked else 3
					entry.add_theme_stylebox_override(state,style)
			y += int(entry.size.y)+3
		if not folded[group]: y += 4
	tree.custom_minimum_size = Vector2(width-1,y)
