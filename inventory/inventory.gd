extends CanvasLayer

const Gear := preload("res://inventory/gear.gd")
const Bundle := preload("res://inventory/bundle.gd")
const ICONS := preload("res://inventory/items.svg")
const DEFAULT_HINT := "Dropped items are personal. Press E nearby to pick them up."

@export var travel_kit := false
var gear: Gear
var online := false
var _notice := ""
var _notice_until := 0

@onready var bundles := $"../Drops"
@onready var player: CharacterBody3D = $"../Player"
@onready var menu: CanvasLayer = $"../EscapeMenu"
@onready var preview := $Screen/Portrait
@onready var rows := $Screen/Rows


func _ready() -> void:
	gear = Gear.new(player.character)
	if travel_kit:
		# A fresh landscape cannot share saved drop coordinates with the test plane.
		var equipped := gear.worn
		gear = Gear.new({})
		gear.worn = equipped
	$Screen/Close.pressed.connect(close)
	for item in Gear.ITEMS:
		_add_row(item)
	_refresh()


func reset_travel_drops() -> void:
	if travel_kit:
		gear.ground.clear()
		_refresh()


func _item_name(item: String) -> String:
	return {"Sword": "Arming sword", "Mace": "Flanged mace", "Dagger": "Dagger"}.get(item, "Brown " + item.to_lower())


func _add_row(item: String) -> void:
	var row := HBoxContainer.new()
	row.name = item
	row.custom_minimum_size.y = 46
	row.add_theme_constant_override("separation", 14)
	rows.add_child(row)
	var icon := TextureRect.new()
	var texture := AtlasTexture.new()
	texture.atlas = ICONS
	texture.region = Rect2(row.get_index() * 64, 0, 64, 64)
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(46, 46)
	icon.name = "Icon"
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var details := VBoxContainer.new()
	details.name = "Details"
	details.add_theme_constant_override("separation", 0)
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	var title := Label.new()
	title.text = _item_name(item)
	title.add_theme_font_size_override("font_size", 18)
	details.add_child(title)
	var status := Label.new()
	status.name = "Status"
	status.add_theme_font_size_override("font_size", 14)
	details.add_child(status)
	for action in ["Equip", "Drop"]:
		var button := Button.new()
		button.name = action
		button.text = action
		button.custom_minimum_size = Vector2(130 if action == "Equip" else 104, 45)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_act.bind(item, action))
		row.add_child(button)


func _refresh() -> void:
	if (player.model.human.equipment & Gear.WEAPONS) != (gear.worn & Gear.WEAPONS):
		player.attack.cancel()
	player.model.human.wear(gear.worn)
	if preview.model:
		preview.model.human.wear(gear.worn)
		preview.model.animate_motion(0.0, 0.0, false, false)
		preview.camera.fov = 36.0 if preview.model.human.weapon.visible else 30.0
	var equipped := 0
	for item in Gear.ITEMS:
		var row := rows.get_node(item)
		var dropped := gear.ground.has(item)
		var worn := bool(gear.worn & Gear.ITEMS[item])
		if worn:
			equipped += 1
		row.get_node("Equip").text = "Unequip" if worn else "Equip"
		row.get_node("Equip").visible = not dropped
		row.get_node("Drop").visible = not dropped
		row.get_node("Icon").modulate.a = 0.4 if dropped else 1.0
		var status: Label = row.get_node("Details/Status")
		status.text = "Equipped" if worn else "In bag"
		status.modulate = Color("98ebbd") if worn else Color("c2cbd8")
		if dropped:
			var offset := gear.ground[item] - player.position
			var relative := offset.rotated(Vector3.UP, -player.orbit.rotation.y)
			var direction := roundi(atan2(relative.x, -relative.z) / (PI / 4))
			var arrows := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
			status.text = "On ground   ·   %s  %.1f m" % [arrows[direction], offset.length()]
			if not bundles.has_node(item):
				var bundle := Bundle.new(item)
				bundle.position = gear.ground[item]
				bundles.add_child(bundle)
		elif bundles.has_node(item):
			bundles.get_node(item).free()
	$Screen/Count.text = "%d in bag    ·    %d equipped" % [
			Gear.ITEMS.size() - gear.ground.size() - equipped, equipped]


func _act(item: String, action: String) -> void:
	var ok: bool
	if action == "Drop":
		ok = gear.drop(item, player.position, player.model.rotation.y)
	else:
		ok = gear.toggle(item)
	if not ok:
		$Screen/Hint.text = "Could not move item. Check your save folder or try another spot."
		return
	$Screen/Hint.text = DEFAULT_HINT
	_refresh()
	if action == "Drop":
		$Screen/Close.grab_focus()


func _input(event: InputEvent) -> void:
	if menu.visible or player.health <= 0:
		return
	if $Screen.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_I:
		get_viewport().set_input_as_handled()
		if $Screen.visible:
			close()
		else:
			open()
	elif key == KEY_E and not $Screen.visible:
		get_viewport().set_input_as_handled()
		var item := gear.nearest(player.position)
		if not item.is_empty():
			if gear.pickup(item, player.position):
				_refresh()
				_notice = "Picked up " + _item_name(item).to_lower()
			else:
				_notice = "Could not save pickup"
			_notice_until = Time.get_ticks_msec() + 1200


func _process(_delta: float) -> void:
	$Prompt.visible = not $Screen.visible and not menu.visible and player.health > 0
	if not $Prompt.visible:
		return
	var item := gear.nearest(player.position)
	var text := "[I]   Inventory"
	if not item.is_empty():
		text = "[E]   Pick up %s      ·      " % _item_name(item).to_lower() + text
	elif Time.get_ticks_msec() < _notice_until:
		text = _notice + "      ·      " + text
	$Prompt.text = text


func open() -> void:
	player.set_controls_enabled(false)
	if not online:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not preview.model:
		preview.display(player.character.get("name", "Player"), player.model.base_class, player.model.appearance)
	$Screen/Hint.text = DEFAULT_HINT
	$Screen.show()
	_refresh()
	$Screen/Close.grab_focus()
	for row in rows.get_children():
		if row.get_node("Equip").visible:
			row.get_node("Equip").grab_focus()
			break


func close() -> void:
	$Screen.hide()
	if not online:
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# A click that closed the panel must not start an attack.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not $Screen.visible and not menu.visible:
		player.set_controls_enabled(true)
