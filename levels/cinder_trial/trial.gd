extends "res://levels/test_level.gd"
## Solo practice only. This ring is separate from the world and its spawners.

const Gear := preload("res://inventory/gear.gd")
const Chest := preload("res://loot/loot_chest.tscn")
const King := preload("res://enemies/cinder_king/king.gd")
const Fallen := preload("res://levels/cinder_trial/fallen.gd")
const Arrival := preload("res://levels/cinder_trial/arrival.gd")
const Arcade := preload("res://levels/cinder_trial/arcade.gd")
const ARM := 6.4
const RISE := 0.32

var arriving := false
var _lift := 0.0
var _rim_lift := 0.0
var _jolt := 0.0
var _age := 1.0
var _fallen: Fallen

@onready var king: King = $CinderKing
@onready var camera: Camera3D = $Player/Orbit/Shoulder/Camera3D


func _ready() -> void:
	super()
	_equip_trial_kit()
	# Leave room for his horns and charged blade at point-blank range.
	player.shoulder.spring_length = ARM
	player.shoulder.rotation.x = -0.035
	camera.fov = 70.0
	camera.v_offset = RISE
	# The boss bar carries the lock indicator. A world-space diamond
	# above the capsule would cover his eyes when he bows his head.
	player.target_lock.set_process(false)
	player.target_lock.cycle()
	var center: Vector3 = $Dais.global_position
	king.assault.floor_circle = Vector3(center.x, center.z, Arcade.LEDGE - Arcade.CURB_WIDTH * 0.5)
	king.burned_out.connect(_reveal_chest)
	king.assault.impact.connect(_impact)
	king.strike.connect(_struck)
	if DisplayServer.get_name() != "headless" and RenderingServer.is_render_loop_enabled():
		arriving = true
		var screen := Arrival.new()
		add_child(screen)
		await screen.prepare(self)
		arriving = false


func _equip_trial_kit() -> void:
	# The inventory reads the chosen character's kit, but has no save path.
	# Give an unequipped character a class-appropriate starting weapon.
	var gear: Gear = inventory.gear
	if (gear.worn & Gear.WEAPONS) == Gear.ITEMS.Torch:
		# Keep the torch lit in the off hand. Staff and greatsword need both.
		gear.toggle("Dagger" if player.model.base_class == "Rogue" else "Sword")
	elif not gear.worn & Gear.WEAPONS:
		match player.model.base_class:
			"Mage":
				gear.toggle("Staff")
			"Rogue":
				gear.toggle("Dagger")
				gear.toggle("SecondDagger")
			_:
				gear.toggle("Greatsword")
	if not gear.worn & Gear.SLOT_MASKS.Shirt:
		var set_id := "IronPlate" if player.model.base_class == "Warrior" else "IronScale"
		for piece: String in Gear.SETS[set_id]:
			if not gear.worn & Gear.SLOT_MASKS[Gear.slot(piece)]:
				gear.toggle(piece)
	player.refresh_gear()


func _physics_process(delta: float) -> void:
	super(delta)
	$Perimeter.eclipse(king.furious and king.health > 0, delta)
	_frame_duel(delta)
	if player.health > 0:
		return
	if player.hud.visible:
		player.attack.cancel()
		player.velocity = Vector3.ZERO
		player.set_controls_enabled(false)
	if not _fallen and player.is_on_floor():
		player.set_physics_process(false)
		_fallen = Fallen.new(player.model)
	if _fallen:
		_fallen.advance(delta, king.sound)


func _struck(result: String) -> void:
	if result == "Blocked" or result.begins_with("-"):
		_impact(player.global_position, 0.34 if player.is_blocking else 0.72)


func _impact(point: Vector3, strength: float) -> void:
	var distance := player.global_position.distance_to(point)
	var amount := (1.0 - smoothstep(2.0, 12.0, distance)) * strength * 0.064
	_jolt = maxf(_jolt, amount) if _age < 0.04 else amount
	_age = 0.0


func _frame_duel(delta: float) -> void:
	# Keep both the player's feet and the airborne boss below the bars.
	# Unlocking returns vertical control to the regular shoulder camera.
	var needed := 0.0
	var rim := 0.0
	if player.target_lock.target == king:
		var distance := player.global_position.distance_to(king.global_position)
		var radius := Vector2(player.position.x, player.position.z).length()
		rim = smoothstep(11.9, 16.3, radius) * 1.31
		var close := 1.0 - smoothstep(1.65, 5.4, distance)
		needed = close * 0.32
		if king.action == King.Assault.ASHFALL:
			needed += king.model.flight_height() * (0.19 + 0.15 * close)
	elif _fallen:
		# A final volley may find someone retreating without target lock.
		var away := player.global_position - king.global_position
		player.orbit.rotation.y = rotate_toward(player.orbit.rotation.y, atan2(away.x, away.z), delta * 2.4)
		player.shoulder.rotation.x = move_toward(player.shoulder.rotation.x, 0.01, delta)
		player.shoulder.rotation.y = move_toward(player.shoulder.rotation.y, 0.29, delta)
	_lift = lerpf(_lift, needed, 1.0 - exp(-6.0 * delta))
	player.shoulder.spring_length = ARM + _lift * 1.15
	# Look down over the curb at the warning beneath a cornered player.
	_rim_lift = lerpf(_rim_lift, rim, 1.0 - exp(-8.0 * delta))
	camera.rotation.x = -atan2(_rim_lift, player.shoulder.spring_length + 1.65)
	_age = minf(0.31, _age + delta)
	camera.v_offset = RISE + _lift + _rim_lift - _jolt * sin(36.0 * _age) * (1.0 - smoothstep(0.0, 0.31, _age))


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or inventory.screen.visible or get_tree().paused:
		return
	match event.physical_keycode if event.physical_keycode else event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			$Entrance.begin()
		KEY_7:
			get_tree().change_scene_to_file("res://levels/block_practice.tscn")
		KEY_R:
			get_tree().reload_current_scene()


func _reveal_chest(point: Vector3) -> void:
	# The bestiary promises a chest. Contents and looting belong to RPG-65.
	var chest := Chest.instantiate()
	chest.name = "Spoils"
	chest.collision_layer = 0
	add_child(chest)
	chest.global_position = point
	chest.rotation.y = king.rotation.y
