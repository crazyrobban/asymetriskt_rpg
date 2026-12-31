extends "res://levels/test_level.gd"
## Short, repeatable traversal lesson. Loadout and checkpoints are scene-local.

const Court := preload("res://levels/rooftops/court.gd")
const Gear := preload("res://inventory/gear.gd")
const Motion := preload("res://player/climbing/motion.gd")
const PRACTICE := "res://levels/block_practice.tscn"

var checkpoint := false
var crossed := false
var returned := false
var _released := false
var _handles_close := false


func _enter_tree() -> void:
	# F6 has no selected slot. Keep this training Rogue out of Slots.active.
	if $Player.character.is_empty():
		$Player.character = {"name": "Wren", "base_class": "Rogue",
				"appearance": {"gender": "Female", "hair": "Ponytail", "hair_color": 2}}


func _ready() -> void:
	super()
	player.shoulder.rotation.x = -0.085
	var gear: Gear = inventory.gear
	if not gear.worn & Gear.SLOT_MASKS.Shirt:
		for piece in ["Shirt", "Pants", "Gloves", "Shoes"]:
			if not gear.worn & Gear.SLOT_MASKS[piece]:
				gear.toggle(piece)
	if not gear.worn & Gear.WEAPONS:
		gear.toggle("Dagger")
		gear.toggle("SecondDagger")
	player.refresh_gear()
	player.model.human.sheathed = player.model.human.weapon_id != 0
	player.model.human.stow = 1.0
	var tree := get_tree()
	if self == tree.current_scene and tree.auto_accept_quit:
		_handles_close = true
		tree.auto_accept_quit = false
		tree.root.close_requested.connect(_close_window, CONNECT_ONE_SHOT)


func _close_window() -> void:
	# Closing the window mid-grip also stops the ambient loop. Give the
	# mixer time to retire the playbacks, even in a paused inventory.
	var tree := get_tree()
	tree.paused = false
	tree.unload_current_scene.call_deferred()
	tree.create_timer(0.25, true, false, true).timeout.connect(tree.quit)


func _exit_tree() -> void:
	if _handles_close:
		get_tree().auto_accept_quit = true


func _physics_process(delta: float) -> void:
	super(delta)
	var motion: Motion = player.climb.pose
	if motion.move == Motion.DROP and crossed:
		_released = true
	if not motion.active and player.is_on_floor():
		if player.position.y >= Court.DECK - 0.05:
			checkpoint = true
		if player.position.y >= Court.EAST - 0.05:
			crossed = true
		elif _released:
			returned = true
		else:
			crossed = false
	$HUD.visible = player.hud.visible and not inventory.screen.visible and not escape_menu.visible
	if $HUD.visible:
		$HUD/Guide.update_step(player, checkpoint, crossed, returned)


func retry(street: bool) -> void:
	if street:
		checkpoint = false
	crossed = false
	returned = false
	_released = false
	player.attack.cancel()
	player.dodge.clear_taps()
	player.dodge.move = 0
	player.target_lock.clear()
	player.velocity = Vector3.ZERO
	player.position = Vector3.UP * (Court.DECK + 0.025) if checkpoint else spawn.origin
	player.reset_traversal()
	$HUD/Guide.reset()
	player.model.rotation.y = 0.0
	player.orbit.rotation.y = 0.0
	player.shoulder.rotation.x = -0.085
	player.reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or inventory.screen.visible or escape_menu.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_R: retry(event.shift_pressed)
			KEY_9: get_tree().change_scene_to_file(PRACTICE)
