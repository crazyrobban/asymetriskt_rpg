extends ColorRect

const Appearance := preload("res://characters/appearance.gd")
const Model := preload("res://player/class_model.gd")
const PAGES := {
	"Body": ["gender", "height", "fat", "fit", "skin"],
	"Face": ["jaw", "chin", "cheeks", "nose", "nose_width", "ears"],
	"Eyes": ["eyes", "eye_size", "eye_spacing", "eye_tilt", "brow_height", "brow_angle"],
	"Details": ["mouth", "lips", "lip_tint", "freckles", "flush", "scar"],
	"Hair": ["hair", "hair_color", "beard"],
}
const LABELS := {
	"fat": "Body fat", "fit": "Fitness", "jaw": "Jaw width", "nose": "Nose size",
	"chin": "Chin length", "cheeks": "Cheekbones", "ears": "Ear size", "eye_tilt": "Eye tilt",
	"lip_tint": "Lip tint", "nose_width": "Nose width", "eye_size": "Eye size",
	"eye_spacing": "Eye spacing", "brow_height": "Brow height", "brow_angle": "Brow angle",
	"mouth": "Mouth width", "lips": "Lip fullness", "flush": "Cheek warmth",
	"eyes": "Eye color", "skin": "Skin tone", "beard": "Facial hair", "hair": "Hairstyle",
}

var options: Dictionary
var model: Model
var _page := "Body"
var _time := 0.0


func _ready() -> void:
	var tabs := ButtonGroup.new()
	for title in PAGES:
		var tab := _button($Tabs, title, tabs)
		tab.pressed.connect(_show_page.bind(title))
	$Reset.pressed.connect(_reset)


func open(nickname: String, role: String, draft: Dictionary) -> void:
	model = $Portrait.display(nickname, role, draft)
	options = model.appearance
	_show_page("Body")
	show()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not model:
		return
	_time = fmod(_time + delta, 4.0)
	var phase := _time * TAU / 4.0
	model.human.apply_pose(0.004 * sin(phase))
	model.human.blink(delta)


func _reset() -> void:
	options = Appearance.normalize(model.base_class)
	model.rotation.y = 0
	_show_page(_page)


func _show_page(title: String) -> void:
	_page = title
	$Tabs.get_node(title).button_pressed = true
	$Fields.add_theme_constant_override("separation", 11 if PAGES[title].size() == 6 else 19)
	for child in $Fields.get_children():
		$Fields.remove_child(child)
		child.queue_free()
	for key in PAGES[title]:
		if key == "beard" and options.gender == "Female":
			continue
		var row := HBoxContainer.new()
		row.name = key
		row.custom_minimum_size.y = 42
		row.add_theme_constant_override("separation", 10)
		$Fields.add_child(row)
		_label(row, LABELS.get(key, key.capitalize()), 144)
		if Appearance.LIMITS.has(key):
			_slider(row, key)
		elif Appearance.PALETTES.has(key):
			_palette(row, key)
		elif key == "gender":
			var group := ButtonGroup.new()
			for gender in Appearance.OPTIONS.gender:
				var button := _button(row, gender, group)
				button.button_pressed = options.gender == gender
				button.pressed.connect(_change.bind(key, gender))
		else:
			_styles(row, key)
	_refresh()


func _label(row: Control, title: String, width: int) -> Label:
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = width
	row.add_child(label)
	return label


func _button(row: Control, title: String, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.name = title
	button.text = title
	button.toggle_mode = true
	button.button_group = group
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	row.add_child(button)
	return button


func _slider(row: Control, key: String) -> void:
	var slider := HSlider.new()
	slider.name = "Slider"
	slider.min_value = Appearance.LIMITS[key][0]
	slider.max_value = Appearance.LIMITS[key][1]
	slider.value = options[key]
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	for state in ["slider", "grabber_area", "grabber_area_highlight"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color("334958") if state == "slider" else Color("daae6b")
		track.content_margin_top = 3
		track.content_margin_bottom = 3
		track.set_corner_radius_all(3)
		slider.add_theme_stylebox_override(state, track)
	row.add_child(slider)
	var unit := " cm" if key == "height" else "%"
	var value := _label(row, str(options[key]) + unit, 80)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.modulate = Color("f1c47d")
	slider.value_changed.connect(func(amount):
		value.text = str(int(amount)) + unit
		_change(key, int(amount)))


func _palette(row: Control, key: String) -> void:
	var group := ButtonGroup.new()
	var colors: Array = Appearance.PALETTES[key]
	for i in colors.size():
		var button := _button(row, str(i), group)
		button.text = ""
		button.tooltip_text = "#%s" % colors[i]
		button.button_pressed = options[key] == i
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var swatch := StyleBoxFlat.new()
			swatch.bg_color = Color(colors[i])
			swatch.border_color = Color("ffda91") if state.ends_with("pressed") else Color.WHITE
			swatch.set_border_width_all(0 if state == "normal" else 4)
			swatch.set_corner_radius_all(5)
			button.add_theme_stylebox_override(state, swatch)
		button.pressed.connect(_change.bind(key, i))


func _styles(row: Control, key: String) -> void:
	var field := OptionButton.new()
	field.name = "Style"
	field.size_flags_horizontal = SIZE_EXPAND_FILL
	var choices: Array = Appearance.OPTIONS[key]
	for choice in choices:
		field.add_item(choice.capitalize())
	field.select(choices.find(options[key]))
	field.item_selected.connect(func(i): _change(key, choices[i]))
	row.add_child(field)


func _change(key: String, value: Variant) -> void:
	options[key] = value
	if options.gender == "Female":
		options.beard = "None"
	_refresh()


func _refresh() -> void:
	model.appearance = options
	model.human.apply(model.base_class, options)
	$Portrait.frame(_page != "Body", options.height)
