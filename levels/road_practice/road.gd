extends "res://levels/test_level.gd"
## A solo field guide, a duel with the selected opponent or three encounters.
## No encounter or practice inventory state is written to the character slot.

const Gear := preload("res://inventory/gear.gd")
const Roster := preload("res://levels/road_practice/roster.gd")
const Enemy := preload("res://enemies/road/road_enemy.gd")
const Fallen := preload("res://levels/cinder_trial/fallen.gd")
const PRACTICE := "res://levels/block_practice.tscn"
const INTERVAL := 3.5

enum Mode { GUIDE, DUEL, GAUNTLET }

var mode := Mode.GUIDE
var selection := 0
var wave := 0
var won := false
var intermission := 0.0
var recovered := 0
var _close := 0.0
var _fallen: Fallen
var _sounds: Fallen.Sound

@onready var guide := $HUD/Guide
@onready var status := $HUD/Status
@onready var opponents := $Opponents


func _ready() -> void:
	# Request the compiled shader during loading. Otherwise the first
	# successful slash can stall the renderer right at contact.
	if get_node("/root/Preferences").values.gore and DisplayServer.get_name() != "headless":
		preload("res://enemies/gore/blade.gdshader").get_rid()
	super()
	var prefs := get_node("/root/Preferences")
	prefs.fit_window($HUD/EnemyHP, Vector2(1280, 0))
	prefs.fit_window(guide, Vector2(0, 360))
	escape_menu.controls_enabled.disconnect(player.set_controls_enabled)
	escape_menu.controls_enabled.connect(_controls)
	player.footsteps.planted.connect($Woodland.tracks.plant)
	guide.selected.connect(select)
	guide.fight.connect(begin)
	guide.back.connect(_back)
	_equip()
	if mode == Mode.GUIDE:
		player.hide()
		player.set_controls_enabled(false)
		player.set_physics_process(false)
		inventory.set_process_input(false)
		select(selection)
	else:
		begin(mode == Mode.GAUNTLET)


func _controls(enabled: bool) -> void:
	player.set_controls_enabled(enabled and mode != Mode.GUIDE and player.health > 0)


func select(index: int) -> void:
	selection = index
	guide.open(index)
	guide.portrait.actor.landed.connect($Woodland.scatter)


func begin(gauntlet: bool) -> void:
	mode = Mode.GAUNTLET if gauntlet else Mode.DUEL
	guide.hide()
	$Portrait.dismiss()
	$Player/Orbit/Shoulder/Camera3D.make_current()
	player.show()
	player.set_physics_process(true)
	inventory.set_process_input(true)
	# Don't let a click on the Duel button start a swing.
	player.set_controls_enabled(false)
	_start_wave()
	status.show()
	# Back or Retry can detach this level before the next rendered frame,
	# even while the engine is still catching up on physics ticks.
	var tree := get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if is_inside_tree() and not tree.paused:
		_controls(true)


func _equip() -> void:
	var gear: Gear = inventory.gear
	if not Gear.main_hand(gear.worn):
		if player.model.base_class == "Rogue":
			gear.toggle("Dagger")
			if not gear.worn & Gear.SECONDARY:
				gear.toggle("SecondDagger")
		elif player.model.base_class == "Mage" and not gear.worn & Gear.ITEMS.Torch:
			gear.toggle("Staff")
		else:
			gear.toggle("Sword")
	if not gear.worn & Gear.SLOT_MASKS.Shirt:
		for piece: String in ["Shirt", "Pants", "Gloves", "Shoes"]:
			if not gear.worn & Gear.SLOT_MASKS[piece]:
				gear.toggle(piece)
	player.refresh_gear()
	player.model.human.sheathed = false
	player.model.human.stow = 0.0


func _start_wave() -> void:
	var group: Array = Roster.WAVES[wave] if mode == Mode.GAUNTLET else [selection]
	for i in group.size():
		var enemy: Enemy = Roster.FOES[group[i]].scene.instantiate()
		enemy.collision_mask = 9
		enemy.target = player
		enemy.position = _approach(i, group.size())
		enemy.rotation.y = atan2(enemy.position.x - player.position.x, enemy.position.z - player.position.z)
		opponents.add_child(enemy)
		enemy.strike.connect(status.impact)
		enemy.defeated.connect(_finish.bind(enemy))
		enemy.landed.connect($Woodland.scatter)
	player.target_lock.cycle()


func _finish(enemy: Enemy) -> void:
	status.report(enemy.display_name + " defeated")
	# Maintain the camera offset for the fall. Lock still clears immediately
	# and the player can look around, move or select another opponent.
	if player.target_lock.target == enemy:
		player.target_lock.release_delay = enemy.motion.fall_length + 0.14


func _approach(index: int, count: int) -> Vector3:
	# Leave the player where the last fight ended. Look for an open lane
	# in front of the camera before trying either flank.
	var offset := Vector3(0, 0, -8.7)
	if count > 1:
		offset = Vector3(-2.2, 0, -7.3) if index == 0 else Vector3(2.4, 0, -9.0)
	var base := player.position
	base.y = 0.0
	for i in 24:
		var turn := float((i + 1) >> 1) * TAU / 24.0 * (-1.0 if i % 2 else 1.0)
		var point := base + offset.rotated(Vector3.UP, player.orbit.rotation.y + turn)
		if absf(point.x) > 7.4 or absf(point.z) > 10.6:
			continue
		var other := _nearest(point)
		if not other or point.distance_to(other.position) > 3.5:
			return point
	return -base * 0.5


func _nearest(point: Vector3) -> Enemy:
	var best := INF
	var nearest: Enemy
	for foe in opponents.get_children():
		if not foe is Enemy:
			continue
		var distance := point.distance_squared_to(foe.position)
		if foe.health > 0 and distance < best:
			nearest = foe
			best = distance
	return nearest


func _physics_process(delta: float) -> void:
	if mode == Mode.GUIDE:
		return
	super(delta)
	$Woodland.disturb(player.position, delta)
	_frame_opponent(delta)
	if player.health <= 0:
		_defeat(delta)
		return
	if won or _nearest(player.position) or get_tree().has_group("flying_bolts"):
		return
	if mode == Mode.DUEL or wave + 1 == Roster.WAVES.size():
		won = true
		return
	if intermission == 0.0:
		recovered = mini(Roster.RESTORE, player.MAX_HEALTH - player.health)
		player.health += recovered
	intermission += delta
	if intermission >= INTERVAL:
		intermission = 0.0
		wave += 1
		_start_wave()


func _frame_opponent(delta: float) -> void:
	# Leave a sight line past the player's sword to a low bite. Slide the
	# spring arm round the player without changing movement or aim.
	if player.target_lock.release_delay > 0.0:
		return
	var target: Enemy = player.target_lock.target
	var weight := 0.0
	if target:
		var distance := player.position.distance_to(target.position)
		weight = 1.0 - smoothstep(1.55, 5.2, distance)
	_close = lerpf(_close, weight, 1.0 - exp(-7.3 * delta))
	player.target_lock.side_angle = 0.58 * _close
	player.shoulder.spring_length = 3.5 - 0.66 * _close
	# Roll-free yaw around the vertical, even when tracking down at the rat.
	var up := Vector3.UP.rotated(Vector3.LEFT, player.shoulder.rotation.x)
	$Player/Orbit/Shoulder/Camera3D.basis = Basis(up, -0.143 * _close)


func _defeat(delta: float) -> void:
	if player.hud.visible:
		player.attack.cancel()
		player.velocity = Vector3.ZERO
		player.set_controls_enabled(false)
	if not _fallen and player.is_on_floor():
		player.set_physics_process(false)
		_fallen = Fallen.new(player.model)
		_sounds = Fallen.Sound.new()
		add_child(_sounds)
	if _fallen:
		_fallen.advance(delta, _sounds)


func _process(_delta: float) -> void:
	if mode == Mode.GUIDE:
		return
	var enemy: Enemy = player.target_lock.target
	if player.stasis and is_instance_valid(player.stasis.target):
		enemy = player.stasis.target
	if not enemy:
		enemy = _nearest(player.position)
	$HUD/EnemyHealth.display(enemy, $HUD/EnemyHP, player)


func _reload(next: Mode) -> void:
	# Rebuild the encounter, including spent durability, discarded gear,
	# dead bodies, delayed effects and any arrows still in flight.
	var level := (load(scene_file_path) as PackedScene).instantiate()
	level.selection = selection
	level.mode = next
	get_tree().change_scene_to_node(level)


func _back() -> void:
	if mode == Mode.GUIDE:
		get_tree().change_scene_to_file(PRACTICE)
	else:
		_reload(Mode.GUIDE)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if get_tree().paused or inventory.screen.visible or escape_menu.visible:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_8:
		_back()
	elif mode == Mode.GUIDE:
		guide.shortcut(key)
	elif key == KEY_R:
		_reload(mode)
