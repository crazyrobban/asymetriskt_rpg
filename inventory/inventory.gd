extends CanvasLayer

const Skills := preload("res://characters/skill_slots.gd")
const Nav := preload("res://interface/navigation.gd")
const Wounds := preload("res://enemies/gore/wounds.gd")
const Gear := preload("res://inventory/gear.gd")
const Bundle := preload("res://inventory/bundle.gd")
const DEFAULT_HINT := "Click to equip / remove  ·  Drag to move  ·  Right-click or Del to drop"

@export var travel_kit := false
var gear: Gear
var online := false
var _focused: Bundle
var _notice := ""
var _notice_until := 0

@onready var bundles := $"../Drops"
@onready var player: CharacterBody3D = $"../Player"
@onready var menu: CanvasLayer = $"../EscapeMenu"
@onready var screen := $Screen
@onready var preview := $Screen/Portrait
@onready var board := $Screen/Kit/Board


func _ready() -> void:
	gear = Gear.new(player.character, travel_kit)
	player.gear = gear
	screen.navigation.closed.connect(close)
	screen.navigation.selected.connect(open)
	screen.sheet.inspect.connect(_inspect_equipment)
	screen.spell_book.prepare_requested.connect(_prepare_spell)
	$Prompt.position.y = 687 - player.hud.loadout_height
	board.setup(gear, player.model.base_class == "Rogue", player.skill_slots)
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
	_update_view()


func _update_view() -> void:
	# Opening a read-only page must not re-fit the live character mid-attack.
	if preview.model and screen.visible and preview.visible:
		if preview.model.human.equipment != gear.worn:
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
	board.refresh()
	screen.refresh(board)
	$Screen/Kit/Ground.display(gear, player.position, player.orbit.rotation.y)
	for item in Gear.ITEMS:
		if gear.ground.has(item):
			if not bundles.has_node(item):
				var bundle := Bundle.new(item)
				bundle.position = gear.ground[item]
				bundles.add_child(bundle)
		elif bundles.has_node(item):
			bundles.get_node(item).free()


func _toggle(item: String) -> void:
	var main := Gear.main_hand(gear.worn)
	if Gear.locked(item, gear.worn):
		$Screen/Kit/Hint.text = "Remove the robes to equip pants."
	elif Gear.SHIELD_STATS.has(item) and not main & Gear.SHIELD_PARTNERS:
		$Screen/Kit/Hint.text = "Equip a sword, axe or mace before adding a shield."
	elif item == "SecondDagger" and main != Gear.ITEMS.Dagger:
		$Screen/Kit/Hint.text = "Equip a dagger before adding the second one."
	else:
		_finish(gear.toggle(item))


func _finish(ok: bool) -> void:
	if not ok:
		$Screen/Kit/Hint.text = "Could not move item. Check bag space, ground clearance or save access."
		return
	$Screen/Kit/Hint.text = DEFAULT_HINT
	_refresh()


func _input(event: InputEvent) -> void:
	if menu.visible or (player.health <= 0 and not screen.visible):
		return
	if screen.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	var page := Nav.KEYS.find(key)
	if page >= 0:
		get_viewport().set_input_as_handled()
		if screen.visible and screen.page == page:
			close()
		else:
			open(page)
	elif screen.visible and screen.page == Nav.Page.SKILLS and key in Skills.KEYS:
		get_viewport().set_input_as_handled()
		screen.skills.assign_selected(Skills.KEYS.find(key))
	elif screen.visible and screen.page == Nav.Page.SPELL_BOOK and event.is_action_pressed("dimension_door"):
		get_viewport().set_input_as_handled()
		screen.spell_book.request_spell()
	elif key == KEY_F and not screen.visible and not player.spell_ready:
		get_viewport().set_input_as_handled()
		var item := gear.nearest(player.position)
		if not item.is_empty():
			if gear.pickup(item, player.position):
				_refresh()
				_notice = "Picked up " + Gear.item_name(item).to_lower()
			else:
				_notice = "Check bag space or save access"
			_notice_until = Time.get_ticks_msec() + 1200


func _process(_delta: float) -> void:
	if online and screen.visible and player.health <= 0:
		close()
	if screen.visible or menu.visible or player.health <= 0 or not player.hud.visible or player.spell_ready:
		$Prompt.hide()
		return
	var item := gear.nearest(player.position)
	var focus: Bundle = bundles.get_node_or_null(item) if item else null
	if focus != _focused:
		if is_instance_valid(_focused):
			_focused.highlight(false)
		_focused = focus
		if _focused:
			_focused.highlight(true)
	var hints := PackedStringArray()
	if player.target_lock.target:
		hints.append("[Tab]   Next    ·    [MMB]   Unlock")
	elif player.target_lock.has_candidate():
		hints.append("[Tab]   Target")
	var trauma_key: String = player.skill_slots.key_for(Skills.TRAUMA)
	if not trauma_key.is_empty() and player.hud.trauma_ready:
		hints.append("[%s]   Trauma Attack" % trauma_key)
	if Time.get_ticks_msec() < _notice_until:
		hints.append(_notice)
	elif not item.is_empty():
		hints.append("[F]   Pick up %s" % Gear.item_name(item).to_lower())
	var text := "\n".join(hints)
	var drawn_shield: String = player.drawn_shield
	if not drawn_shield.is_empty() and item.is_empty() and Time.get_ticks_msec() >= _notice_until:
		var remaining := gear.durability[drawn_shield]
		if remaining == 0:
			text = "Shield broken   ·   [I]   Change equipment"
		elif player.is_blocking:
			var stats: Dictionary = Gear.SHIELD_STATS[drawn_shield]
			text = "Blocking   %d%%    ·    Shield   %d / %d" % [stats.rating, remaining, Gear.MAX_DURABILITY]
	if $Prompt.text != text:
		$Prompt.text = text
		$Prompt.reset_size()
	$Prompt.visible = not text.is_empty()


func _prepare_spell() -> void:
	if not screen.visible or screen.page != Nav.Page.SPELL_BOOK:
		return
	# Release the menu click before arming. Only the next click can channel.
	await close()
	player.ready_spell_from_book()


func _inspect_equipment(item: String) -> void:
	open(Nav.Page.INVENTORY)
	if not item.is_empty():
		board.get_node(item).grab_focus()


func _leave_page() -> void:
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	board.details.hide()


func open(page := Nav.Page.INVENTORY) -> void:
	if screen.visible:
		if page == screen.page:
			return
		_leave_page()
	else:
		player.set_controls_enabled(false)
		if not online:
			get_tree().paused = true
	$Prompt.hide()
	$Screen/Kit/Hint.text = DEFAULT_HINT
	screen.display(page, player, online)
	if page != Nav.Page.SPELL_BOOK:
		_update_view()


func close() -> void:
	if not screen.visible:
		return
	_leave_page()
	screen.hide()
	if not online:
		get_tree().paused = false
	# A click that closed the panel must not start an attack.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not screen.visible and not menu.visible:
		player.set_controls_enabled(true)
