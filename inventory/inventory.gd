extends CanvasLayer

const Skills := preload("res://characters/skill_slots.gd")
const Nav := preload("res://interface/navigation.gd")
const Wounds := preload("res://enemies/gore/wounds.gd")
const Gear := preload("res://inventory/gear.gd")
const Tailor := preload("res://inventory/tailor.gd")
const Bundle := preload("res://inventory/bundle.gd")
const DebugStock := preload("res://inventory/debug_stock.gd")
const Chest := preload("res://loot/loot_chest.gd")
const LOAN_CONDITION := {Gear.Tailoring.DAMAGED: 20, Gear.Tailoring.NORMAL: 60, Gear.Tailoring.PRISTINE: 100}
const OFFER := "Borrow three Very Rare sets. Changes are temporary and rewards pause until you return the gear."
const TRIAL_HINT := "Borrowed gear   ·   XP and loot paused"
const DEFAULT_HINT := "Click to equip / remove  ·  Drag to move  ·  Right-click or Del to drop"

@export var travel_kit := false
var gear: Gear
var debug_chest: Chest
var stock: DebugStock
var online := false
var tailor := Tailor.new()
var _facing := 0.0
var drop_visible: Callable
var _owned_kit: Gear
var _owned_sheathed := false
var _loot := RandomNumberGenerator.new()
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
	player.equipment_worn.connect(_show_wear)
	screen.visibility_changed.connect(func(): $Shade.visible = screen.visible)
	screen.navigation.closed.connect(_cancel)
	screen.navigation.selected.connect(open)
	screen.sheet.inspect.connect(_inspect_equipment)
	screen.spell_book.prepare_requested.connect(_prepare_spell)
	board.setup(gear, player.model.base_class == "Rogue", player.skill_slots)
	screen.add_child(tailor)
	tailor.preview.connect(_fit_preview)
	tailor.finished.connect(_leave_tailor)
	$Screen/Kit/Tailor.pressed.connect(_open_tailor)
	board.toggle.connect(_toggle)
	board.helmet.toggled.connect(_hide_helmet)
	board.preview_outfit.connect(_preview_outfit)
	board.drop.connect(func(item): _finish(gear.drop(item, player.position, player.model.rotation.y)))
	board.move.connect(func(item, cell): _finish(gear.move_to_bag(item, cell)))
	_refresh()


func place_debug_chest(parent: Node, at: Vector3, yaw := 0.0) -> void:
	debug_chest = preload("res://loot/loot_chest.tscn").instantiate()
	debug_chest.name = "DebugChest"
	debug_chest.position = at
	debug_chest.rotation.y = yaw
	parent.add_child(debug_chest)
	var label := Label3D.new()
	label.text = "Debug chest"
	label.font_size = 34
	label.modulate = Color("ffe6ad")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.06
	label.visibility_range_end = 12.0
	debug_chest.add_child(label)
	if not stock:
		stock = DebugStock.new()
		$Screen/Kit.add_child(stock)
		stock.transfer.connect(_transfer)
		stock.closed.connect(close)


func _near_chest() -> bool:
	return is_instance_valid(debug_chest) and not _owned_kit \
			and player.global_position.distance_squared_to(debug_chest.global_position) <= 2.6 * 2.6


func _transfer(item: String) -> void:
	if not _near_chest() or not stock.visible or get_viewport().gui_is_dragging():
		return
	if not gear.transfer(item):
		$Screen/Kit/Hint.text = "No room for %s. Store another item or rearrange your bag." % Gear.item_name(item)
		return
	_refresh()
	var text := "Packed" if gear.cells.has(item) else "Stored"
	$Screen/Kit/Hint.text = "%s   ·   %s" % [text, Gear.item_name(item)]


func _open_chest() -> void:
	open()
	debug_chest.set_open(true)
	preview.hide()
	$Screen/Kit/Armor.hide()
	$Screen/Kit/Tailor.disabled = true
	$Screen/Kit/Relics.disabled = true
	stock.present(board)


# Solo Combat Practice offers a throwaway inventory. Keep the saved
# kit and all its dropped items intact, even if the player leaves early.
func offer_relics() -> void:
	var button: Button = $Screen/Kit/Relics
	button.show()
	button.tooltip_text = OFFER
	button.pressed.connect(_switch_kit)
	var choices: PopupMenu = $Screen/Kit/Rack/Condition.get_popup()
	for grade: int in LOAN_CONDITION:
		choices.add_item("%s   ·   %d / 100" % [Gear.Tailoring.CONDITIONS[grade], LOAN_CONDITION[grade]], grade)
	choices.id_pressed.connect(_try_condition)
	for style: String in Gear.RELICS:
		var option := Button.new()
		option.name = style
		option.text = style
		option.custom_minimum_size.x = 130
		option.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		option.pressed.connect(_borrow.bind(style))
		$Screen/Kit/Rack.add_child(option)


func _switch_kit() -> void:
	if online or travel_kit or tailor.visible or get_viewport().gui_is_dragging():
		return
	board.finish_trial()
	var borrowing := _owned_kit == null
	if borrowing:
		_owned_kit = gear
		_owned_sheathed = player.model.human.sheathed
		gear = Gear.new({})
		gear.relics.assign(Gear.RELIC_ITEMS)
		gear.worn = _owned_kit.worn
		gear.dyes = _owned_kit.dyes.duplicate()
		gear.cape_length = _owned_kit.cape_length
		gear.hide_helmet = _owned_kit.hide_helmet
	else:
		gear = _owned_kit
		_owned_kit = null
	player.gear = gear
	board.gear = gear
	$Screen/Kit/Relics.text = "End trial" if borrowing else "Try relics"
	$Screen/Kit/Relics.tooltip_text = "Return the loan and restore your own gear." if borrowing else OFFER
	$Screen/Kit/Rack.visible = borrowing
	$Screen/Kit/Hint.visible = not borrowing
	$Screen/Kit/Hint.text = DEFAULT_HINT
	_notice_until = 0
	if borrowing:
		_borrow(Gear.RELICS[0])
	else:
		_refresh(true)


func _borrow(style: String) -> void:
	if not _owned_kit or style not in Gear.RELICS or get_viewport().gui_is_dragging():
		return
	board.finish_trial()
	gear.worn &= Gear.WEAPONS | Gear.ITEMS.Cape
	for item: String in Gear.SETS[style]:
		gear.worn |= Gear.ITEMS[item]
	gear.cells.clear()
	gear.ground.clear()
	gear._pack(Gear.STARTER)
	_refresh()


# This menu exists only in solo practice. Every borrowed garment can be
# tested at the same grade, even after changing families or mixing pieces.
func _try_condition(grade: int) -> void:
	if not _owned_kit or not LOAN_CONDITION.has(grade) or get_viewport().gui_is_dragging():
		return
	board.finish_trial()
	for item in gear.durability:
		if Gear.can_dye(item):
			gear.durability[item] = LOAN_CONDITION[grade]
	player.model.human.refinish(gear.tailoring(gear.worn))
	_update_view()


# Pay XP and roll a personal drop on the same one-shot defeat.
# Party practice guards this with its host migration kill counter.
func combat_reward(xp: int, enemy: Node3D) -> void:
	if xp <= 0 or _owned_kit:
		return
	player.gain_xp(xp)
	if travel_kit:
		return
	var piece := gear.roll_relic(_loot)
	if piece.is_empty():
		return
	var at := enemy.global_position
	at.y = 0.0
	if gear.discover(piece, at, _loot.randi_range(18, Gear.MAX_DURABILITY)):
		refresh_drops()
		if screen.visible:
			$Screen/Kit/Ground.display(gear, player.position, player.orbit.rotation.y)
		_notice = "Very Rare drop   ·   " + Gear.item_name(piece)
	else:
		_notice = "Could not save rare drop"
	_notice_until = Time.get_ticks_msec() + 4200


func receive_leather(item: String) -> void:
	if travel_kit:
		gear.collect_leather(item)
		_refresh()


func reset_travel_drops() -> void:
	if travel_kit:
		gear.recover_drops()
		_refresh()


func _refresh(returning_loan := false) -> void:
	if (player.model.human.equipment & Gear.WEAPONS) != (gear.worn & Gear.WEAPONS):
		player.attack.cancel()
	player.refresh_gear()
	if returning_loan:
		var human = player.model.human
		human.sheathed = _owned_sheathed and human.weapon_id != 0
		human.stow = 1.0 if human.sheathed else 0.0
	_update_view()


func _show_wear() -> void:
	if not screen.visible:
		return
	if tailor.visible:
		tailor.refresh()
		return
	if preview.model and preview.visible:
		var human = preview.model.human
		human.refinish(gear.tailoring(human.equipment))
	board.refresh_wear()
	screen.refresh(board)


func _update_view() -> void:
	# Opening a read-only page must not re-fit the live character mid-attack.
	if preview.model and screen.visible and preview.visible:
		var cloth := gear.tailoring(gear.worn)
		if preview.model.human.equipment != gear.worn or preview.model.human.tailoring != cloth:
			preview.model.human.wear(gear.worn, cloth)
		# The portrait shares the actual blade's stain, including off-hand daggers.
		for item in ["Sword", "Greatsword", "Dagger", "SecondDagger", "Axe", "Greataxe"]:
			if gear.wearing(item):
				var mesh: MeshInstance3D = player.model.human.weapons[item].get_child(0)
				preview.model.human.weapons[item].get_child(0).material_overlay = mesh.material_overlay
		preview.model.human.sheathed = player.model.human.sheathed
		preview.model.human.stow = 1.0 if player.model.human.sheathed else 0.0
		preview.model.animate_motion(0.0, 0.0, false, false)
		Wounds.preview(player.model.human.skeleton, preview.model.human.skeleton)
	board.refresh()
	if stock:
		stock.refresh()
	screen.refresh(board)
	$Screen/Kit/Ground.display(gear, player.position, player.orbit.rotation.y)
	refresh_drops()


# The travel kit retains exact positions. Only instantiate bundles in
# sections with ground under them, including after a return journey.
func refresh_drops() -> void:
	for item in Gear.ITEMS:
		if gear.ground.has(item) and (not drop_visible.is_valid() or drop_visible.call(gear.ground[item])):
			var bundle := bundles.get_node_or_null(item) as Bundle
			if not bundle:
				bundle = Bundle.new(item)
				bundles.add_child(bundle)
			bundle.position = gear.ground[item]
		elif bundles.has_node(item):
			bundles.get_node(item).free()


func _preview_outfit(mask: int) -> void:
	preview.model.human.wear(mask, gear.tailoring(mask))
	screen.refresh(board)


func _hide_helmet(hidden: bool) -> void:
	if not gear.set_helmet_hidden(hidden):
		board.helmet.set_pressed_no_signal(gear.hide_helmet)
		$Screen/Kit/Hint.text = "Could not save helmet visibility."
		return
	$Screen/Kit/Hint.text = DEFAULT_HINT
	_refresh()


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


func _open_tailor(item := "") -> void:
	if not screen.visible or screen.page != Nav.Page.INVENTORY or get_viewport().gui_is_dragging() or (stock and stock.visible):
		return
	board.finish_trial()
	board.details.hide()
	_facing = preview.model.rotation.y
	tailor.display(board, item)
	if tailor.visible:
		$Screen/Kit.hide()
		tailor.get_node("Original").grab_focus()


func _fit_preview(mask: int, cloth: int, turn: bool) -> void:
	preview.model.human.wear(mask, cloth)
	if turn:
		preview.model.rotation.y = PI - 0.32 if tailor.item == "Cape" else 0.25
	screen.refresh(board)


func _leave_tailor(applied: bool) -> void:
	tailor.hide()
	$Screen/Kit.show()
	preview.model.rotation.y = _facing
	if applied:
		player.refresh_gear()
	_update_view()
	$Screen/Kit/Tailor.grab_focus()


func _cancel() -> void:
	if tailor.visible:
		_leave_tailor(false)
	elif not screen.return_to_sheet():
		close()


func _input(event: InputEvent) -> void:
	if menu.visible or (player.health <= 0 and not screen.visible):
		return
	if screen.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	var page := Nav.KEYS.find(key)
	if screen.visible and screen.page == Nav.Page.INVENTORY and key == KEY_T:
		get_viewport().set_input_as_handled()
		if tailor.visible:
			_leave_tailor(false)
		else:
			_open_tailor(board.inspected_item())
	elif page >= 0:
		get_viewport().set_input_as_handled()
		if screen.visible and screen.page == page:
			_cancel()
		else:
			open(page)
	elif screen.visible and screen.page == Nav.Page.SKILLS and key in Skills.KEYS:
		get_viewport().set_input_as_handled()
		screen.skills.assign_selected(Skills.KEYS.find(key))
	elif screen.visible and screen.page == Nav.Page.SPELL_BOOK and key in [KEY_1, KEY_2]:
		get_viewport().set_input_as_handled()
		screen.spell_book.request_spell(&"stasis" if key == KEY_2 else &"dimension_door")
	elif key == KEY_F and not screen.visible and not player.spell_ready and not player.climb.active:
		get_viewport().set_input_as_handled()
		var item := gear.nearest(player.position)
		if not item.is_empty():
			if gear.pickup(item, player.position):
				_refresh()
				_notice = "Picked up " + Gear.item_name(item).to_lower()
			else:
				_notice = "Check bag space or save access"
			_notice_until = Time.get_ticks_msec() + 1200
		elif _near_chest():
			_open_chest()


func _process(_delta: float) -> void:
	if online and screen.visible and (player.health <= 0 or (stock and stock.visible and not _near_chest())):
		close()
	if screen.visible or menu.visible or player.health <= 0 or not player.hud.visible or player.spell_ready or player.climb.active:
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
	var hint := TRIAL_HINT if _owned_kit else ""
	$Prompt.display(player, item, _notice if Time.get_ticks_msec() < _notice_until else hint, _near_chest())


func _prepare_spell(spell: StringName) -> void:
	if not screen.visible or screen.page != Nav.Page.SPELL_BOOK:
		return
	# Release the menu click before arming. Only the next click can channel.
	await close()
	player.ready_spell_from_book(spell)


func _inspect_equipment(item: String, slot: String) -> void:
	open(Nav.Page.INVENTORY)
	if not item.is_empty():
		board.get_node(item).grab_focus()
	elif slot:
		$Screen/Kit/Hint.text = board.highlight_slot(slot)


func _leave_page() -> void:
	if stock and stock.visible:
		stock.hide()
		if is_instance_valid(debug_chest):
			debug_chest.set_open(false)
		preview.show()
		$Screen/Kit/Armor.show()
		$Screen/Kit/Tailor.disabled = false
		$Screen/Kit/Relics.disabled = false
	if tailor.visible:
		_leave_tailor(false)
	board.finish_trial()
	screen.subclasses.dismiss()
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	board.details.hide()


func open(page := Nav.Page.INVENTORY) -> void:
	if screen.visible:
		if page == screen.page:
			screen.return_to_sheet()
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
	# Back or Retry may replace the encounter while that click clears.
	var tree := get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if is_inside_tree() and not screen.visible and not menu.visible:
		player.set_controls_enabled(true)
