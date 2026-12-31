extends Control

const Departure := preload("res://menu/departure.gd")
const Settings := preload("res://menu/settings/settings.gd")
const Slots := preload("res://characters/slots.gd")
const Progression := preload("res://characters/progression.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const SanctuaryPicker := preload("res://menu/sanctuary_picker.gd")
const LOBBY := "res://multiplayer/lobby.tscn"
const PRACTICE := "res://levels/block_practice.tscn"
const TAVERN := "res://levels/world/tavern/visit.tscn"
const NORTH_ROAD := "res://levels/world/north_road/north_road.tscn"
const VALLEY := "res://levels/world/valley.tscn"
const LEVEL := "res://levels/test_level.tscn"

var destination := ""
var stops := SanctuaryPicker.new()


func _ready() -> void:
	# A playtester can try the lesson in a release build without reserving
	# a character slot. Returning through Escape must still open this menu.
	var tree := get_tree()
	if "--rooftops" in OS.get_cmdline_user_args() and not tree.has_meta(&"opened_rooftops"):
		tree.set_meta(&"opened_rooftops", true)
		tree.change_scene_to_file.call_deferred("res://levels/rooftops/practice.tscn")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var explore: Button = $Actions/Play.duplicate()
	explore.name = "Explore"
	explore.text = "Explore Valley"
	$Actions.add_child(explore)
	$Actions.move_child(explore, 1)
	var road: Button = $Actions/Play.duplicate()
	road.name = "NorthRoad"
	road.text = "North Road"
	$Actions.add_child(road)
	$Actions.move_child(road, 1)
	road.pressed.connect(_choose.bind(NORTH_ROAD))
	var tavern: Button = $Actions/Play.duplicate()
	tavern.name = "Tavern"
	tavern.text = "Visit Tavern"
	$Actions.add_child(tavern)
	$Actions.move_child(tavern, 2)
	stops.attach(tavern)
	tavern.pressed.connect(_choose.bind(TAVERN))
	var settings: Button = $Actions/Play.duplicate()
	settings.name = "Settings"
	settings.text = "Settings"
	$Actions.add_child(settings)
	$Actions.move_child(settings, $Actions/Quit.get_index())
	settings.pressed.connect(_open_settings)
	$Actions.add_theme_constant_override("separation", 2)
	for button in $Actions.get_children():
		button.add_theme_font_size_override("font_size", 22)
		button.custom_minimum_size.y = 37
	explore.pressed.connect(_choose.bind(VALLEY))
	$Actions/Play.pressed.connect(_choose.bind(LEVEL))
	$Actions/Lobby.pressed.connect(_choose.bind(LOBBY))
	$Actions/Practice.pressed.connect(_choose.bind(PRACTICE))
	$Actions/Characters.pressed.connect(_choose.bind(""))
	$Picker.selected.connect(_selected)
	$Picker.cancelled.connect(_close_picker)
	$Actions/Controls.pressed.connect(_show_help.bind(true))
	$Actions/Quit.pressed.connect(get_tree().quit)
	$Help/Back.pressed.connect(_show_help.bind(false))
	$Header.draw.connect(_draw_divider)
	# Start on the home screen even if another panel was visible in the editor.
	$Help.hide()
	$Picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_close_picker()


func _open_settings() -> void:
	$Actions.hide()
	$Header.hide()
	$Active.hide()
	var panel := Settings.new()
	panel.name = "Settings"
	add_child(panel)
	panel.closed.connect(func():
		panel.queue_free()
		$Actions.show()
		$Header.show()
		$Active.show()
		$Actions/Settings.grab_focus()
	)


func _show_active() -> void:
	$Active.add_theme_font_override("font", ThemeDB.fallback_font)
	if not Slots.active.is_empty():
		var progress := Progression.new(Slots.active)
		var role := Subclasses.label(Slots.active.base_class, progress.subclass)
		$Active.text = "%s    ·    %s" % [Slots.active.name, role]


func _choose(scene: String) -> void:
	destination = scene
	if not scene.is_empty() and not Slots.active.is_empty():
		_selected()
		return
	$Actions.hide()
	$Header.hide()
	$Active.hide()
	$Picker.open()


func _selected() -> void:
	if destination.is_empty():
		_close_picker()
	elif destination == TAVERN and not stops.destination().is_empty():
		var road := (load(NORTH_ROAD) as PackedScene).instantiate()
		road.sanctuary = stops.destination()
		get_tree().change_scene_to_node(road)
	elif destination in [NORTH_ROAD, VALLEY]:
		if not get_tree().root.has_node("Departure"):
			Departure.new().depart(get_tree(), destination, destination == NORTH_ROAD)
	else:
		get_tree().change_scene_to_file(destination)


func _close_picker() -> void:
	$Picker.hide()
	$Header.show()
	$Active.show()
	$Actions.show()
	_show_active()
	$Actions/Play.grab_focus()


func _show_help(enabled: bool) -> void:
	$Actions.visible = not enabled
	$Header.visible = not enabled
	$Active.visible = not enabled
	if enabled:
		$Help.open()
	else:
		$Help.hide()
		$Actions/Controls.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if $Picker.visible:
			$Picker.go_back()
		elif $Help.visible:
			_show_help(false)


func _draw_divider() -> void:
	var gold := Color("e1b977")
	var header := $Header as Control
	for side in [-1, 1]:
		var start := Vector2(290 + side * 68, 196)
		header.draw_line(start, start + Vector2(side * 118, 0), gold, 1, true)
		header.draw_colored_polygon(PackedVector2Array([
			start + Vector2(-5, 0), start + Vector2(0, -3),
			start + Vector2(5, 0), start + Vector2(0, 3)
		]), gold)
