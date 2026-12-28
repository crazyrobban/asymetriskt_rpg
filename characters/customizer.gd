extends ColorRect

const Appearance := preload("res://characters/appearance.gd")
const Model := preload("res://player/class_model.gd")
const PREVIEW_SPEED := 1.8  # Upright walking pace in metres per second.
const STARTING_HAIR := {"Warrior": "LongBraid", "Rogue": "TwinBraids", "Mage": "LooseWaves"}
const PAGES := {
	"Body": ["gender", "height", "fat", "fit", "breast_size", "skin"],
	"Face": ["face_shape", "jaw", "chin", "cheeks", "nose", "nose_width", "ears"],
	"Eyes": ["eyes", "eye_size", "eye_spacing", "eye_tilt", "brow_height", "brow_angle"],
	"Details": ["mouth", "lips", "lip_tint", "freckles", "flush", "scar"],
	"Hair": ["hair", "hair_color", "beard"],
}
const LABELS := {
	"fat": "Body fat", "fit": "Fitness", "breast_size": "Breast size", "jaw": "Jaw width", "nose": "Nose size",
	"chin": "Chin length", "cheeks": "Cheekbones", "ears": "Ear size", "eye_tilt": "Eye tilt",
	"lip_tint": "Lip tint", "nose_width": "Nose width", "eye_size": "Eye size",
	"eye_spacing": "Eye spacing", "brow_height": "Brow height", "brow_angle": "Brow angle",
	"mouth": "Mouth width", "lips": "Lip fullness", "flush": "Cheek warmth",
	"eyes": "Eye color", "skin": "Skin tone", "beard": "Facial hair", "hair": "Hairstyle",
	"face_shape": "Face shape", "hair_color": "Hair color",
}

# A preset changes the same individual settings as the face tabs. Characters
# never depend on a preset name, so they keep their look if we edit one later.
const FACES := {
	"Veteran": {
		"jaw": 60, "chin": 38, "cheeks": 63, "nose": 45, "nose_width": 67, "ears": 54,
		"eyes": 5, "eye_size": 53, "eye_tilt": 83, "brow_height": 7, "brow_angle": 98,
		"mouth": 46, "lips": 48, "lip_tint": 31, "freckles": 72, "flush": 46, "scar": "NoseBridge",
		"hair": "Bald", "hair_color": 3, "beard": "Goatee",
	},
	"Ranger": {
		"jaw": 29, "chin": 43, "cheeks": 65, "nose": 52, "nose_width": 27, "ears": 32,
		"eyes": 3, "eye_size": 62, "eye_spacing": 49, "eye_tilt": 67, "brow_height": 32, "brow_angle": 67,
		"mouth": 46, "lips": 56, "lip_tint": 52, "freckles": 59, "flush": 57, "scar": "RightCheek",
		"hair": "Ponytail", "hair_color": 2, "beard": "ShortBeard",
	},
	"Courtier": {
		"jaw": 43, "chin": 63, "cheeks": 37, "nose": 34, "nose_width": 69, "ears": 47,
		"eyes": 1, "eye_size": 51, "eye_spacing": 57, "eye_tilt": 55, "brow_height": 61, "brow_angle": 66,
		"mouth": 67, "lips": 79, "lip_tint": 37, "flush": 32,
		"hair": "Bun", "hair_color": 0, "beard": "None",
	},
	"Scout": {
		"face_shape": "Oval", "eyes": 3, "hair": "Ponytail", "hair_color": 1, "beard": "None",
	},
	"Warden": {
		"face_shape": "Angular", "jaw": 51, "chin": 47, "cheeks": 71, "nose": 58, "nose_width": 42,
		"eyes": 5, "eye_tilt": 60, "brow_height": 28, "brow_angle": 69, "mouth": 51, "lips": 46,
		"scar": "LeftCheek", "freckles": 26, "hair": "LongBraid", "hair_color": 4, "beard": "None",
	},
	"Herbalist": {
		"face_shape": "Round", "jaw": 32, "chin": 41, "cheeks": 58, "nose": 28, "nose_width": 65,
		"eyes": 1, "eye_size": 58, "eye_spacing": 54, "brow_height": 54, "mouth": 59, "lips": 66,
		"freckles": 66, "flush": 57, "hair": "Ringlets", "hair_color": 1, "beard": "None",
	},
	"Seer": {
		"face_shape": "Heart", "jaw": 35, "chin": 51, "cheeks": 60, "nose": 43, "nose_width": 30,
		"eyes": 4, "eye_size": 63, "eye_tilt": 68, "brow_height": 49, "brow_angle": 55,
		"lips": 55, "lip_tint": 63, "hair": "LooseWaves", "hair_color": 6, "beard": "None",
	},
	"Skald": {
		"face_shape": "Oval", "jaw": 41, "chin": 46, "cheeks": 49, "nose": 40, "nose_width": 36,
		"eyes": 2, "eye_size": 50, "eye_tilt": 46, "brow_height": 47, "brow_angle": 44,
		"lips": 49, "freckles": 56, "hair": "CrownBraid", "hair_color": 2, "beard": "None",
	},
}

var _original: Dictionary
var options: Dictionary
var model: Model
var _page := "Body"
var _time := 0.0
var _starting_style := false


func _ready() -> void:
	var tabs := ButtonGroup.new()
	for title in PAGES:
		var tab := _button($Tabs, title, tabs)
		tab.pressed.connect(_show_page.bind(title))
	$Reset.pressed.connect(_reset)
	var menu: PopupMenu = $Presets.get_popup()
	for title in FACES:
		menu.add_item(title)
	menu.add_separator()
	menu.add_item("Restore original face")
	menu.index_pressed.connect(_use_face)


func open(nickname: String, role: String, draft: Dictionary) -> void:
	model = $Portrait.display(nickname, role, draft)
	options = model.appearance
	_original = options.duplicate()
	_starting_style = draft.is_empty()
	_show_page("Body")
	show()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not model:
		return
	var walking: bool = $Portrait.walk.button_pressed
	if walking or model.gait > 0.0:
		model.animate_motion(PREVIEW_SPEED if walking else 0.0, delta, false, false)
		return
	_time = fmod(_time + delta, 4.0)
	var phase := _time * TAU / 4.0
	model.human.apply_pose(0.004 * sin(phase))
	model.human.blink(delta)
	model.human.hair_motion.advance(delta, 0.0)


func _use_face(index: int) -> void:
	_starting_style = false
	var face: Dictionary = FACES.values()[index] if index < FACES.size() else _original
	var draft := face.duplicate()
	for key in PAGES.Body:
		draft[key] = options[key]
	options = Appearance.normalize(model.base_class, draft)
	model.rotation.y = 0.59
	_show_page("Face")


func _reset() -> void:
	_starting_style = true
	options = Appearance.normalize(model.base_class)
	model.rotation.y = 0
	_show_page(_page)


func _show_page(title: String) -> void:
	_page = title
	$Tabs.get_node(title).button_pressed = true
	var contour: bool = title == "Face" and options.gender == "Female"
	var gap := 11 if PAGES[title].size() >= 6 else 19
	$Fields.add_theme_constant_override("separation", 7 if contour else gap)
	for child in $Fields.get_children():
		$Fields.remove_child(child)
		child.queue_free()
	for key in PAGES[title]:
		if key in ["breast_size", "face_shape"] and options.gender != "Female":
			continue
		if key == "beard" and options.gender == "Female":
			continue
		var row := HBoxContainer.new()
		row.name = key
		row.custom_minimum_size.y = 38 if contour else 42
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
	row.add_child(field)
	field.add_theme_constant_override("arrow_margin", 12)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := field.get_theme_stylebox(state).duplicate() as StyleBox
		box.content_margin_left = 12.0
		field.add_theme_stylebox_override(state, box)
	var choices: Array = Appearance.OPTIONS[key]
	for choice in choices:
		field.add_item(choice.capitalize())
	field.select(choices.find(options[key]))
	field.item_selected.connect(func(i): _change(key, choices[i]))


func _change(key: String, value: Variant) -> void:
	options[key] = value
	if key == "hair":
		_starting_style = false
	if key == "gender":
		# A fresh draft may suggest a style. Respect explicit choices and saved slots.
		if _starting_style:
			options.hair = STARTING_HAIR[model.base_class] if value == "Female" else Appearance.BUILDS[model.base_class].hair
		if value == "Female":
			options.beard = "None"
		_show_page(_page)
	else:
		_refresh()


func _refresh() -> void:
	model.appearance = options
	model.human.apply(model.base_class, options)
	if model.gait == 0.0:
		model.animate_motion(0.0, 0.0, false, false)
	$Portrait.frame(_page != "Body", options.height, _page == "Hair")
