extends ColorRect

const Appearance := preload("res://characters/appearance.gd")
const Model := preload("res://player/class_model.gd")
const PAGES := {
	"Body": ["gender", "height", "fat", "fit", "skin"],
	"Face": ["jaw", "nose", "eyes"],
	"Hair": ["hair", "hair_color", "beard"],
}
const LABELS := {
	"fat": "Body fat", "fit": "Fitness", "jaw": "Jaw width", "nose": "Nose size",
	"eyes": "Eye color", "skin": "Skin tone", "beard": "Facial hair", "hair": "Hairstyle",
}

var options: Dictionary
var model: Model
var _page := "Body"
@onready var camera: Camera3D = $View/Stage/Camera


func _ready() -> void:
	var tabs := ButtonGroup.new()
	for title in PAGES:
		var tab := _button($Tabs, title, tabs)
		tab.pressed.connect(_show_page.bind(title))
	$Reset.pressed.connect(_reset)
	$Left.pressed.connect(func(): model.rotate_y(-PI / 6))
	$Right.pressed.connect(func(): model.rotate_y(PI / 6))
	$View.gui_input.connect(_rotate)


func open(nickname: String, role: String, draft: Dictionary) -> void:
	if model:
		model.free()
	model = Model.new(role, draft)
	$View/Stage.add_child(model)
	$Title.text = "%s   ·   %s" % [nickname, role]
	options = model.appearance
	$Tabs/Body.button_pressed = true
	_show_page("Body")
	show()


func _rotate(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		model.rotate_y(-event.relative.x * 0.012)


func _reset() -> void:
	options = Appearance.normalize(model.base_class)
	model.rotation.y = 0
	_show_page(_page)


func _show_page(title: String) -> void:
	_page = title
	for child in $Fields.get_children():
		$Fields.remove_child(child)
		child.queue_free()
	for key in PAGES[title]:
		if key == "beard" and options.gender == "Female":
			continue
		var row := HBoxContainer.new()
		row.name = key
		row.custom_minimum_size.y = 46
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
	var face := _page != "Body"
	var center: float = 1.655 * options.height / 180.0 if face else 1.02
	camera.position = Vector3(0, center + (0.03 if face else 0.29), -1.26 if face else -4.65)
	camera.look_at(Vector3(0, center, 0))
