extends CanvasLayer

const Wounds := preload("res://enemies/gore/wounds.gd")
const Gear := preload("res://inventory/gear.gd")
const Bundle := preload("res://inventory/bundle.gd")
const DEFAULT_HINT := "Click to equip / remove  ·  Drag to move  ·  Right-click or Del to drop"

@export var travel_kit := false
var gear: Gear
var online := false
var _notice := ""
var _notice_until := 0

@onready var bundles := $"../Drops"
@onready var player: CharacterBody3D = $"../Player"
@onready var menu: CanvasLayer = $"../EscapeMenu"
@onready var preview := $Screen/Portrait
@onready var board := $Screen/Board


func _ready() -> void:
	gear = Gear.new(player.character, travel_kit)
	player.gear = gear
	$Screen/Close.pressed.connect(close)
	board.setup(gear, player.model.base_class == "Rogue")
	board.toggle.connect(_toggle)
	board.drop.connect(func(item): _finish(gear.drop(item, player.position, player.model.rotation.y)))
	board.move.connect(func(item, cell): _finish(gear.move_to_bag(item, cell)))
	_refresh()


func reset_travel_drops() -> void:
	if travel_kit:
		gear.recover_drops()
		_refresh()


func _refresh() -> void:
	if (player.model.human.equipment & Gear.WEAPONS) != (gear.worn & Gear.WEAPONS):
		player.attack.cancel()
	player.model.human.wear(gear.worn)
	if preview.model:
		preview.model.human.wear(gear.worn)
		# The portrait shares the actual blade's stain, including off-hand daggers.
		for item in ["Sword", "Greatsword", "Dagger", "SecondDagger", "Axe", "Greataxe"]:
			if gear.worn & Gear.ITEMS[item]:
				var mesh: MeshInstance3D = player.model.human.weapons[item].get_child(0)
				preview.model.human.weapons[item].get_child(0).material_overlay = mesh.material_overlay
		preview.model.human.sheathed = player.model.human.sheathed
		preview.model.human.stow = 1.0 if player.model.human.sheathed else 0.0
		preview.model.animate_motion(0.0, 0.0, false, false)
		Wounds.preview(player.model.human.skeleton, preview.model.human.skeleton)
		var long_weapon := bool(gear.worn & (Gear.HEAVY | Gear.ITEMS.Staff))
		if gear.worn & Gear.ITEMS.Greatsword and not preview.model.human.sheathed:
			# Leave room for the tip when rotating the side guard towards the camera.
			preview.camera.fov = 55.0
		else:
			preview.camera.fov = 44.0 if long_weapon else (36.0 if preview.model.human.weapon.visible else 30.0)
	board.refresh()
	var drops := PackedStringArray()
	for item in Gear.ITEMS:
		if gear.ground.has(item):
			var offset := gear.ground[item] - player.position
			var relative := offset.rotated(Vector3.UP, -player.orbit.rotation.y)
			var direction := roundi(atan2(relative.x, -relative.z) / (PI / 4))
			var arrows := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
			drops.append("%s  %s  %.1f m" % [Gear.item_name(item), arrows[direction], offset.length()])
			if not bundles.has_node(item):
				var bundle := Bundle.new(item)
				bundle.position = gear.ground[item]
				bundles.add_child(bundle)
		elif bundles.has_node(item):
			bundles.get_node(item).free()
	$Screen/Ground.text = "" if drops.is_empty() else "Ground    ·    " + "      ".join(drops)


func _toggle(item: String) -> void:
	var main := Gear.main_hand(gear.worn)
	if Gear.locked(item, gear.worn):
		$Screen/Hint.text = "Remove the robes to equip pants."
	elif Gear.SHIELD_STATS.has(item) and not main & Gear.SHIELD_PARTNERS:
		$Screen/Hint.text = "Equip a sword, axe or mace before adding a shield."
	elif item == "SecondDagger" and main != Gear.ITEMS.Dagger:
		$Screen/Hint.text = "Equip a dagger before adding the second one."
	else:
		_finish(gear.toggle(item))


func _finish(ok: bool) -> void:
	if not ok:
		$Screen/Hint.text = "Could not move item. Check bag space, ground clearance or save access."
		return
	$Screen/Hint.text = DEFAULT_HINT
	_refresh()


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
		if player.request_trauma():
			return
		var item := gear.nearest(player.position)
		if not item.is_empty():
			if gear.pickup(item, player.position):
				_refresh()
				_notice = "Picked up " + Gear.item_name(item).to_lower()
			else:
				_notice = "Check bag space or save access"
			_notice_until = Time.get_ticks_msec() + 1200


func _process(delta: float) -> void:
	if $Screen.visible and preview.model:
		preview.model.animate_motion(0.0, delta, false, false)
	if $Screen.visible or menu.visible or player.health <= 0:
		$Prompt.hide()
		return
	var item := gear.nearest(player.position)
	var hints := PackedStringArray()
	if player.target_lock.target:
		hints.append("[Tab]   Next    ·    [MMB]   Unlock")
	elif player.target_lock.has_candidate():
		hints.append("[Tab]   Target")
	if player.trauma_move() >= 0:
		hints.append("[E]   Trauma Attack")
	elif Time.get_ticks_msec() < _notice_until:
		hints.append(_notice)
	elif not item.is_empty():
		hints.append("[E]   Pick up %s" % Gear.item_name(item).to_lower())
	var text := "      ·      ".join(hints)
	var drawn_shield: String = player.drawn_shield
	if not drawn_shield.is_empty() and item.is_empty() and Time.get_ticks_msec() >= _notice_until:
		var remaining := gear.durability[drawn_shield]
		if remaining == 0:
			text = "Shield broken   ·   [I]   Change equipment"
		elif player.is_blocking:
			var stats: Dictionary = Gear.SHIELD_STATS[drawn_shield]
			text = "Blocking   %d%%    ·    Shield   %d / %d" % [stats.rating, remaining, Gear.MAX_DURABILITY]
	$Prompt.text = text
	$Prompt.visible = not text.is_empty()


func open() -> void:
	player.set_controls_enabled(false)
	if not online:
		get_tree().paused = true
	if not preview.model:
		preview.display(player.character.get("name", "Player"), player.model.base_class, player.model.appearance)
	$Screen/Hint.text = DEFAULT_HINT
	$Screen.show()
	_refresh()
	$Screen/Close.grab_focus()


func close() -> void:
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	board.details.hide()
	$Screen.hide()
	if not online:
		get_tree().paused = false
	# A click that closed the panel must not start an attack.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not $Screen.visible and not menu.visible:
		player.set_controls_enabled(true)
