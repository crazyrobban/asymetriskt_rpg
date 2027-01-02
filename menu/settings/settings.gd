extends Control

signal closed

const Choice := preload("res://menu/settings/choice.gd")
const Drivers := preload("res://menu/settings/graphics_drivers.gd")
const GOLD := Color("efc480")
const IVORY := Color("fff1d5")
const LINE := Color("947643")
const COUNTDOWN_MS := 10000

@onready var prefs := get_node("/root/Preferences")
var in_game := false
var draft: Dictionary
var choices: Array[String] = []
var form: Panel
var tabs: Array[Button] = []
var pages: Array[Array] = []
var driver_button: Button
var driver_panel: Panel
var driver_status: Label
var display_help: Label
var dialog: Panel
var countdown: Label
var warning: Label
var preview_image: TextureRect
var preview: SubViewport
var compare: Button
var deadline := 0
var previous_size: Vector2i
var previous_mode: Window.Mode


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draft = prefs.values.duplicate()
	var sizes: Array = prefs.resolutions()
	if draft.resolution not in sizes:
		draft.resolution = sizes.back()
	form = _panel("Form", Rect2(48, 28, 630, 664))
	_title(form, "Settings", 10, 36)
	_tab("Display", _display_page.bind(sizes))
	_tab("Effects & audio", _effects_page)
	warning = _label(form, "", Rect2(32, 542, 566, 36), 16, GOLD)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(form, "Cancel", Rect2(38, 588, 260, 48), _cancel)
	_button(form, "Apply", Rect2(332, 588, 260, 48), _apply, true)
	_show_page(0)
	_refresh()
	form.get_node("display").grab_focus()
	set_process(false)


func _tab(caption: String, build: Callable) -> void:
	var index := tabs.size()
	var bounds := Rect2(38 + index * 280, 73, 274, 42)
	var tab := _button(form, caption, bounds, _show_page.bind(index))
	tabs.append(tab)
	# All rows share the form's coordinates and one pending draft.
	var first := form.get_child_count()
	build.call()
	pages.append(form.get_children().slice(first))


func _show_page(index: int) -> void:
	var first: Control = form.get_node("display" if index == 0 else "grass")
	first.focus_neighbor_top = first.get_path_to(tabs[index])
	for i in tabs.size():
		_style(tabs[i], i == index)
		tabs[i].focus_neighbor_bottom = tabs[i].get_path_to(first)
		for row in pages[i]:
			row.visible = i == index
	if index == 1:
		_refresh_preview()


func _display_page(sizes: Array) -> void:
	_section("Window", 123)
	_choice("display", "Display mode", 152, prefs.MODES.keys(), 36)
	_choice("resolution", "Resolution", 193, sizes, 36)
	_label(form, "Graphics driver", Rect2(38, 234, 250, 36), 20)
	driver_button = _button(form, "driver", Rect2(286, 234, 306, 36), _open_drivers)
	driver_button.disabled = prefs.drivers.current.is_empty()
	prefs.drivers.checked.connect(_list_drivers)
	_choice("ui_scale", "In-game UI scale", 275, prefs.UI_SCALES, 36)
	_section("Performance", 315)
	_choice("vsync", "VSync", 344, [false, true], 36)
	_choice("fps_limit", "Frame limit", 385, prefs.FRAME_LIMITS, 36)
	_choice("fsr", "FSR 2.2", 426, prefs.FSR_PRESETS.keys(), 36)
	var refresh := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	var screen := "Screen refresh" if refresh <= 0 else "Screen refresh   ·   %d Hz" % roundi(refresh)
	_section(screen, 467)
	display_help = _label(form, "", Rect2(38, 495, 554, 46), 16)
	display_help.add_theme_font_override("font", ThemeDB.fallback_font)


func _open_drivers() -> void:
	form.hide()
	driver_panel = _panel("Drivers", Rect2(330, 147, 620, 426))
	_title(driver_panel, "Graphics driver", 22, 30)
	driver_status = _label(driver_panel, "Checking available drivers…", Rect2(24, 80, 572, 42), 17, GOLD)
	driver_status.add_theme_font_override("font", ThemeDB.fallback_font)
	driver_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back := _button(driver_panel, "Back", Rect2(180, 343, 260, 48), _close_drivers)
	back.grab_focus()
	if prefs.drivers.scanned:
		_list_drivers()
	else:
		prefs.drivers.scan()


func _list_drivers() -> void:
	if not driver_panel:
		return
	var available: Array = prefs.drivers.available
	var running: String = Drivers.LABELS[prefs.drivers.current]
	driver_status.text = "%s is running. Changes take effect after a restart." % running
	if available.size() == 1:
		driver_status.text = "%s is the only verified driver on this system." % running
	for i in available.size():
		var driver: String = available[i]
		var selected: bool = draft.driver == driver
		var y := 202 + (i * 2 - available.size() + 1) * 31
		var button := _button(driver_panel, Drivers.LABELS[driver], Rect2(66, y, 488, 50),
				_select_driver.bind(driver), selected)
		if selected:
			button.grab_focus()


func _select_driver(driver: String) -> void:
	draft.driver = driver
	_close_drivers()


func _close_drivers() -> void:
	driver_panel.hide()
	driver_panel.queue_free()
	driver_panel = null
	form.show()
	_refresh()
	driver_button.grab_focus()
	queue_redraw()


func _effects_page() -> void:
	_section("Graphics", 123)
	_choice("grass", "Grass effect", 154, [false, true], 36)
	_choice("shadows", "Shadows", 195, [false, true], 36)
	_choice("high_quality", "Shadow quality", 236, [false, true], 36)
	_choice("bloom", "Bloom", 277, [false, true], 36)
	_percentage("sharpening", "Sharpening", 318)
	_choice("gore", "Gore", 359, [false, true], 36)
	_choice("compact_hud", "Compact HUD", 400, [false, true], 36)
	_section("Audio", 440)
	_percentage("sfx", "Sound effects", 469)
	_percentage("music", "Music", 507)

	var panel := _panel("EffectsPreview", Rect2(654, 97, 530, 470), form)
	_title(panel, "Effects preview", 9, 26)
	preview_image = TextureRect.new()
	preview_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_image.mouse_filter = MOUSE_FILTER_IGNORE
	_place(panel, preview_image, Rect2(25, 68, 480, 300))
	compare = Button.new()
	compare.text = "Hold for original"
	_style(compare, false)
	_place(panel, compare, Rect2(130, 397, 270, 44))
	compare.button_down.connect(_refresh_preview.bind(true))
	compare.button_up.connect(_refresh_preview)


func _refresh_preview(original := false) -> void:
	if not preview_image.is_visible_in_tree():
		return
	if not preview:
		preview = load("res://menu/settings/effects_preview.tscn").instantiate()
		preview_image.add_child(preview)
		preview_image.texture = preview.get_texture()
		get_viewport().size_changed.connect(_refresh_preview)
	# Match output pixels at any window size. A static shot only needs one frame per edit.
	var pixels := preview_image.size * get_viewport().get_stretch_transform().get_scale()
	preview.size = Vector2i(pixels.round()).maxi(2)
	preview.get_node("WorldEnvironment").configure(
			0 if original else draft.sharpening, false if original else draft.bloom)
	preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	compare.text = "Original" if original else "Hold for original"


func _choice(key: String, caption: String, y: int, options: Array, height := 40) -> void:
	_label(form, caption, Rect2(38, y, 250, height), 20)
	var field := Choice.new()
	field.name = key
	_place(form, field, Rect2(286, y, 306, height))
	_style(field, false)
	choices.append(key)
	field.stepped.connect(func(direction):
		if field.disabled:
			return
		draft[key] = options[posmod(options.find(draft[key]) + direction, options.size())]
		_refresh()
		if key == "bloom":
			_refresh_preview()
	)


func _refresh() -> void:
	var fsr_available: bool = prefs.offers_fsr(draft.driver)
	var upscale: bool = fsr_available and draft.fsr != "Off"
	for key in choices:
		var field: Button = form.get_node(key)
		var value = draft[key]
		match key:
			"resolution":
				field.disabled = upscale and draft.display != "Windowed"
				if field.disabled:
					field.text = "Window size" if draft.display == "Bordered fullscreen" else "Desktop"
				else:
					field.text = "%d × %d" % [value.x, value.y]
			"display": field.text = value
			"ui_scale": field.text = "%d%%" % value
			"fps_limit": field.text = "%d FPS" % value if value > 0 else "Unlimited"
			"fsr":
				field.disabled = not fsr_available
				field.text = "%s   ·   %d%%" % [value, roundi(prefs.FSR_PRESETS[value] * 100)] if upscale else "Off"
			"high_quality": field.text = "High" if value else "Low"
			_: field.text = "On" if value else "Off"
	form.get_node("high_quality").disabled = not draft.shadows
	driver_button.text = Drivers.LABELS.get(draft.driver, "Automatic") + " …"
	_display_note(fsr_available, upscale)


func _display_note(fsr_available: bool, upscale: bool) -> void:
	var running: String = Drivers.LABELS.get(prefs.drivers.current, "Automatic")
	if draft.driver != prefs.drivers.current:
		var next: String = Drivers.LABELS[draft.driver]
		if draft.driver == prefs.values.driver:
			display_help.text = "Running %s. Restart the game to use %s." % [running, next]
		else:
			display_help.text = "Running %s. Apply and restart to use %s." % [running, next]
		if upscale:
			display_help.text += "\nFSR %s will be available on the new driver." % draft.fsr
	elif not prefs.drivers.previous.is_empty():
		display_help.text = "Saved driver   ·   %s\nRunning %s. Apply to keep this driver." % [
				Drivers.LABELS[prefs.drivers.previous], running]
	elif not fsr_available:
		var backend := "Vulkan or DirectX 12" if OS.get_name() == "Windows" else "Vulkan"
		display_help.text = "FSR needs a supported %s driver with Forward+.\n" % backend \
				+ "A lower frame limit still applies with VSync on."
	elif upscale:
		display_help.text = "FSR upscales the 3D world. The HUD stays at full resolution.\n"
		if draft.display == "Windowed":
			display_help.text += "The percentage applies to both width and height."
		else:
			display_help.text += "Turn FSR off to set a custom 3D resolution."
	else:
		display_help.text = "VSync matches the display refresh rate to reduce tearing.\n" \
				+ "A lower frame limit still applies with VSync on."


func _percentage(key: String, caption: String, y: int) -> void:
	_label(form, caption, Rect2(38, y, 240, 36), 20)
	var percent := _label(form, "%d%%" % draft[key], Rect2(518, y, 74, 36), 20, GOLD)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.name = key
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = draft[key]
	slider.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	slider.modulate = GOLD
	_place(form, slider, Rect2(288, y, 226, 36))
	slider.value_changed.connect(func(value):
		draft[key] = int(value)
		percent.text = "%d%%" % value
		if key == "sharpening":
			_refresh_preview()
	)


func _apply() -> void:
	if draft.display == prefs.values.display and draft.resolution == prefs.values.resolution:
		_save()
		return
	previous_size = get_window().size
	previous_mode = get_window().mode
	form.hide()
	dialog = _panel("Confirm", Rect2(330, 220, 620, 280))
	_title(dialog, "Keep display settings?", 22, 28)
	var summary := "%s    ·    %s" % [draft.display, form.get_node("resolution").text]
	_label(dialog, summary, Rect2(0, 85, 620, 34), 21, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown = _label(dialog, "", Rect2(0, 127, 620, 36), 18)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var revert := _button(dialog, "Revert", Rect2(40, 196, 252, 50), _revert)
	_button(dialog, "Keep", Rect2(328, 196, 252, 50), _save, true)
	revert.grab_focus()
	prefs.set_display(draft.display, draft.resolution)
	deadline = Time.get_ticks_msec() + COUNTDOWN_MS
	set_process(true)
	_process(0)


func _process(_delta: float) -> void:
	var remaining := deadline - Time.get_ticks_msec()
	if remaining <= 0:
		_revert()
	else:
		var seconds := ceili(remaining / 1000.0)
		countdown.text = "Reverting in %d second%s" % [seconds, "" if seconds == 1 else "s"]
		dialog.queue_redraw()


func _exit_tree() -> void:
	# A disconnection can remove the whole level during confirmation.
	if deadline and is_instance_valid(prefs) and prefs.is_inside_tree():
		_restore_display()


func _restore_display() -> void:
	draft.display = prefs.values.display
	draft.resolution = prefs.values.resolution
	var size_before: Vector2i = previous_size if draft.display == "Windowed" else draft.resolution
	prefs.set_display(draft.display, size_before)
	# A player may have maximized the window using the title bar.
	if draft.display == "Windowed" and previous_mode == Window.MODE_MAXIMIZED:
		get_window().mode = previous_mode


func _revert() -> void:
	set_process(false)
	deadline = 0
	dialog.hide()
	queue_redraw()
	dialog.queue_free()
	_restore_display()
	form.show()
	_refresh()
	if preview_image.is_visible_in_tree():
		_refresh_preview()
		form.get_node("grass").grab_focus()
	else:
		form.get_node("display").grab_focus()


func _save() -> void:
	if deadline and Time.get_ticks_msec() >= deadline:
		_revert()
		return
	var changed_driver: bool = draft.driver != prefs.values.driver and draft.driver != prefs.drivers.current
	if prefs.save_settings(draft) != OK:
		if deadline:
			_revert()
		warning.text = "Could not save settings. Check write access."
		return
	if deadline:
		dialog.hide()
		dialog.queue_free()
	deadline = 0
	set_process(false)
	if changed_driver:
		_prompt_restart()
	else:
		closed.emit()


func _prompt_restart() -> void:
	form.hide()
	dialog = _panel("Restart", Rect2(330, 232, 620, 256))
	_title(dialog, "Restart required", 22, 30)
	var message := "Start the game again to use %s." % Drivers.LABELS[draft.driver]
	var detail := _label(dialog, message, Rect2(20, 86, 580, 40), 19)
	detail.add_theme_font_override("font", ThemeDB.fallback_font)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if OS.has_feature("editor") or in_game:
		# Keep the editor's debugger and embedded window under the user's control.
		_button(dialog, "Continue", Rect2(180, 164, 260, 50), _cancel, true).grab_focus()
	else:
		_button(dialog, "Later", Rect2(40, 164, 252, 50), _cancel).grab_focus()
		_button(dialog, "Restart now", Rect2(328, 164, 252, 50), _restart, true)


func _restart() -> void:
	OS.set_restart_on_exit(true)
	get_tree().quit()


func _cancel() -> void:
	if driver_panel:
		_close_drivers()
	elif deadline:
		_revert()
	else:
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
	elif form.visible and (event.is_action_pressed("ui_page_up") or event.is_action_pressed("ui_page_down")):
		get_viewport().set_input_as_handled()
		var index := 0 if event.is_action_pressed("ui_page_up") else 1
		_show_page(index)
		tabs[index].grab_focus()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.025, 0.045, 0.55 if not form.visible else 0.14))


func _panel(id: String, bounds: Rect2, parent: Control = self) -> Panel:
	var panel := Panel.new()
	panel.name = id
	panel.add_theme_stylebox_override("panel", _box(Color("09141bf5"), LINE))
	_place(parent, panel, bounds)
	panel.draw.connect(func():
		var inner := Rect2(Vector2.ZERO, panel.size).grow(-6)
		panel.draw_rect(inner, Color(LINE, 0.45), false, 1)
		for point in [inner.position, inner.end, Vector2(inner.end.x, 6), Vector2(6, inner.end.y)]:
			_diamond(panel, point)
		if panel == dialog and deadline:
			var ratio := clampf((deadline - Time.get_ticks_msec()) / float(COUNTDOWN_MS), 0.0, 1.0)
			panel.draw_rect(Rect2(40, 175, 540, 2), Color(LINE, 0.4))
			panel.draw_rect(Rect2(40, 175, 540 * ratio, 2), GOLD)
	)
	queue_redraw()
	return panel


func _title(panel: Panel, caption: String, y: int, font_size: int) -> void:
	var heading := _label(panel, caption, Rect2(0, y, panel.size.x, 56), font_size)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if panel == form:
		var sigil := TextureRect.new()
		sigil.texture = preload("res://assets/menu/sigil.svg")
		sigil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_place(form, sigil, Rect2(193, y + 6, 40, 44))
		heading.position.x += 24


func _section(caption: String, y: int) -> void:
	var title := _label(form, caption, Rect2(38, y, 554, 30), 17, GOLD)
	title.draw.connect(func():
		var start := title.get_theme_font("font").get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18
		title.draw_line(Vector2(start, 15), Vector2(554, 15), LINE)
		_diamond(title, Vector2(554, 15))
	)


func _diamond(target: Control, point: Vector2) -> void:
	target.draw_colored_polygon([point + Vector2.UP * 4, point + Vector2.RIGHT * 4,
			point + Vector2.DOWN * 4, point + Vector2.LEFT * 4], GOLD)


func _place(parent: Control, child: Control, bounds: Rect2) -> void:
	parent.add_child(child)
	child.position = bounds.position
	child.size = bounds.size


func _label(parent: Control, caption: String, bounds: Rect2, font_size: int, color := IVORY) -> Label:
	var label := Label.new()
	label.text = caption
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_place(parent, label, bounds)
	return label


func _button(parent: Control, caption: String, bounds: Rect2, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.name = caption
	button.text = caption
	button.pressed.connect(action)
	_style(button, primary)
	_place(parent, button, bounds)
	return button


func _style(button: Button, primary: bool) -> void:
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", GOLD if primary else IVORY)
	button.add_theme_stylebox_override("normal", _box(Color("392d1e") if primary else Color("14222b"),
			LINE if primary else Color("41423d")))
	button.add_theme_stylebox_override("disabled", _box(Color("10191f"), Color("292f30")))
	button.add_theme_stylebox_override("focus", _box(Color(GOLD, 0.06), GOLD))
	for state in ["hover", "pressed"]:
		button.add_theme_stylebox_override(state, _box(Color("413422"), GOLD))


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	return box
