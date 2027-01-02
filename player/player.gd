extends CharacterBody3D

signal equipment_worn
signal attack_started(weapon_id: int, move: int, origin: Vector3, left: bool)

const Stasis := preload("res://spells/stasis.gd")
const Door := preload("res://spells/dimension_door.gd")
const MAX_HEALTH := 100
const Mana := preload("res://spells/mana.gd")
const MAX_MANA := Mana.MAXIMUM
const ORDINARY_BLOCK := 50
# Scale launch speed and gravity together to preserve the Rogue's reach.
const JUMP_RATE := 1.32
const JUMP_COST := 30.0
const SPRINT_COST := 8.0
const DRAWN_RUN_SPEED := 0.90
const DRAWN_SPRINT_COST := 1.05
const SPRINT_RECOVER := 20.0
const PUSH_TIME := 0.24
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const Brandish := preload("res://player/brandish.gd")
const Climbing := preload("res://player/climbing/traversal.gd")
const Footsteps := preload("res://player/footsteps.gd")
const Stamina := preload("res://player/stamina.gd")
const Dodge := preload("res://player/dodge.gd")
const Progression := preload("res://characters/progression.gd")
const SkillSlots := preload("res://characters/skill_slots.gd")
const Slots := preload("res://characters/slots.gd")
const ClassModel := preload("res://player/class_model.gd")

var character := Slots.active
var skill_slots := SkillSlots.new(character)
var progression := Progression.new(character)
var model: ClassModel
var attack: Melee
var footsteps := Footsteps.new()
var brandish := Brandish.new()
var stamina := Stamina.new()
var dodge := Dodge.new()
var climb := Climbing.new()
var _dodge_kind: Dodge.Kind
var seated := false
var hands_busy := false
var _return_sheathed := false
var jumping := false
var sneaking := false
var slow_walk_enabled := false
var _winded := false
var _push := Vector3.ZERO
var _push_left := 0.0
var _sneak_enabled := false
var _controls_enabled := true
var _window_focused := true
var _strike_heading := 0.0
var _takeoff_y := 0.0
var _turn_rate := 0.0
var _climb_camera := false
var _view_y := 0.0
var health := MAX_HEALTH
var enflamed := 0.0
var stasis: Stasis
var door: Door
var magic := Mana.new()
@onready var firebolts := preload("res://spells/firebolts.gd").new()
var in_door := false
var focusing: bool:
	get: return door != null and (door.channeling or stasis.channeling)
var spell_ready: bool:
	get: return door != null and (door.armed or stasis.armed)
var mana: int:
	get: return magic.current
	set(value): magic.current = clampi(value, 0, MAX_MANA)
var gear: Gear
var in_rain := false
var soaked: bool:
	get: return in_rain and gear != null and not (gear.worn & Gear.ITEMS.Cape)
var drawn_shield: String:
	get:
		if gear and model.human.drawn_id and model.human.off_id & Gear.SHIELDS:
			return Gear.ITEMS.find_key(model.human.off_id)
		return ""
var is_blocking: bool:
	get:
		if climb.active or hands_busy or spell_ready or not _controls_enabled or dodge.active or health <= 0 or attack.phase_progress() < Melee.RECOVERED:
			return false
		if not Input.is_action_pressed("block"):
			return false
		var item := drawn_shield
		return item.is_empty() or gear.durability[item] > 0

@export var walk_speed := 3.4
@export var slow_walk_speed := 1.35
@export var sneak_speed := 1.65
@export var sprint_speed := 6.5
@export var jump_speed := 5.0
@export var acceleration := 24.0
@export var sensitivity := 0.0025

@onready var hud := $HUD
@onready var target_lock := $TargetLock
@onready var orbit: Node3D = $Orbit
@onready var _orbit_height := orbit.position.y
@onready var shoulder: SpringArm3D = $Orbit/Shoulder
@onready var shield: TextureRect = $BlockShield


func show_game_hud(visible_in_game: bool) -> void:
	hud.visible = _controls_enabled and visible_in_game
	if not hud.visible:
		$PaceIndicator.hide()
		shield.hide()


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	show_game_hud(enabled)
	_update_mouse_mode()
	if not enabled:
		cancel_spell()
		dodge.clear_taps()


func set_resting(sit: bool, carry: bool) -> void:
	# Presentation only. Inventory and the saved loadout stay intact. Leave
	# long weapons and cloaks off the seat, and keep both hands free of gear.
	var busy := sit or carry
	if seated == sit and hands_busy == busy:
		return
	if busy and not hands_busy:
		_return_sheathed = model.human.sheathed
	if sit or seated:
		velocity = Vector3.ZERO
		orbit.position.y = _orbit_height
	seated = sit
	hands_busy = busy
	target_lock.clear()
	dodge.clear_taps()
	attack.cancel()
	cancel_spell()
	if busy:
		climb.reset()
		_sneak_enabled = false
		sneaking = false
		$PaceIndicator.hide()
	refresh_gear()
	if not busy:
		model.human.sheathed = _return_sheathed and model.human.weapon_id != 0
		model.human.stow = 1.0 if model.human.sheathed else 0.0
	hud.queue_redraw()


func refresh_gear() -> void:
	var worn := gear.worn
	if hands_busy:
		worn &= ~Gear.WEAPONS
	if seated:
		worn &= ~Gear.ITEMS.Cape
	model.human.wear(worn, gear.tailoring(worn))


func can_prepare_spell() -> bool:
	return door != null and not hands_busy and not climb.active and health > 0 and mana > 0 \
			and not dodge.active and attack.progress >= 1.0


func ready_spell_from_book(spell: StringName) -> void:
	if not can_prepare_spell() or not _controls_enabled or not _window_focused:
		return
	if spell == &"stasis":
		stasis.prepare()
	else:
		door.prepare(self)


func cancel_spell() -> void:
	if door:
		door.cancel()
		stasis.cancel()


func _advance_spells(delta: float) -> void:
	door.advance(self)
	stasis.advance()
	if focusing:
		magic.channel(delta, Stasis.DRAIN if stasis.channeling else Door.DRAIN)
		if mana == 0:
			cancel_spell()
	elif health > 0:
		magic.recover(delta)


func _window_focus_changed(focused: bool) -> void:
	if not focused:
		cancel_spell()
	_window_focused = focused
	_update_mouse_mode()


func _update_mouse_mode() -> void:
	var capture := _window_focused and _controls_enabled
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE


func gain_xp(amount: int) -> void:
	var previous := progression.level
	var before := progression.total_xp
	progression.grant(amount)
	if progression.total_xp > before:
		hud.show_reward(amount, progression.level > previous)


func push_back(direction: Vector3) -> void:
	_push = Vector3(direction.x, 0.0, direction.z).normalized()
	_push_left = PUSH_TIME


func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0 or dodge.evading:
		return
	# Apply armor first. An active block reduces the remaining damage, even to zero.
	var human := model.human
	var armor := Gear.armor_rating(human.equipment, human.tailoring)
	var shield_item := ""
	amount = maxi(1, amount - roundi(amount * armor / 100.0))
	if is_blocking:
		var rating := ORDINARY_BLOCK
		shield_item = drawn_shield
		if not shield_item.is_empty():
			rating = Gear.SHIELD_STATS[shield_item].rating
		amount = roundi(amount * (100 - rating) / 100.0)
	health = maxi(0, health - amount)
	# The blow that crosses a threshold still gets the old protection.
	if gear and gear.wear_from_hit(shield_item, amount > 0):
		human.refinish(gear.tailoring(human.equipment))
		equipment_worn.emit()
	_check_death()


func singe(amount: int) -> void:
	# Contact with flames bypasses the weapon guard and does not wear
	# armor once for every stalk a character brushes against.
	health = maxi(0, health - amount)
	_check_death()


func _check_death() -> void:
	if health == 0:
		climb.reset()
		target_lock.clear()
		cancel_spell()


func _process(_delta: float) -> void:
	shield.visible = hud.visible and is_blocking
	if shield.visible:
		var feet := get_viewport().get_camera_3d().unproject_position(global_position)
		var below := feet + Vector2(-shield.size.x / 2.0, 16.0) * shield.scale
		shield.position = below.clamp(Vector2.ZERO, get_viewport().get_visible_rect().size - shield.size * shield.scale)


func _ready() -> void:
	add_to_group("local_player")
	var window := get_window()
	# Loading can finish in the background. X11 grants only one pointer grab.
	# Wayland can still report no focus until the pointer enters.
	if DisplayServer.get_name() == "X11":
		_window_focused = window.has_focus()
	window.focus_exited.connect(_window_focus_changed.bind(false))
	window.focus_entered.connect(_window_focus_changed.bind(true))
	_update_mouse_mode()
	# Running the test scene directly in the editor bypasses character selection.
	var base_class: String = character.get("base_class", "Warrior")
	_dodge_kind = Dodge.kind_for(base_class, character.get("teleport_dodge", false))
	get_window().focus_exited.connect(dodge.clear_taps)
	attack = Melee.new(base_class, self)
	model = ClassModel.new(base_class, character.get("appearance", {}))
	model.climb = climb.pose
	add_child(model)
	model.human.add_to_group("blood_targets")
	add_child(footsteps)
	add_child(brandish)
	add_child(firebolts)
	if base_class == "Mage":
		door = Door.new()
		add_child(door)
		stasis = Stasis.new()
		add_child(stasis)
	shoulder.add_excluded_object(get_rid())


func _input(event: InputEvent) -> void:
	# Handle Tab before keyboard focus navigation, but leave menus in control.
	if climb.active or hands_busy or not _controls_enabled or health <= 0:
		return
	if door and (stasis.handle(event) or door.handle(event, self)):
		get_viewport().set_input_as_handled()
		return
	if door and (door.armed or stasis.channeling):
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.physical_keycode == KEY_TAB or event.keycode == KEY_TAB):
		target_lock.cycle()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		target_lock.clear()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled:
		return
	if (climb.active or hands_busy or spell_ready) and not event is InputEventMouseMotion:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if key == KEY_H and model.human.weapon_id and health > 0 and not is_blocking \
				and not dodge.active and attack.progress >= 1.0:
			model.human.sheathed = not model.human.sheathed
			get_viewport().set_input_as_handled()
	if event.is_action_pressed("move_left"):
		dodge.tap(-1)
	elif event.is_action_pressed("move_right"):
		dodge.tap(1)
	if event is InputEventMouseMotion and not target_lock.target and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.screen_relative)


func look(motion: Vector2) -> void:
	orbit.rotate_y(-motion.x * sensitivity)
	shoulder.rotation.x = clampf(shoulder.rotation.x - motion.y * sensitivity,
			deg_to_rad(-60), deg_to_rad(55 if spell_ready else 20))


func _aim_heading() -> float:
	return target_lock.heading() if target_lock.target else orbit.rotation.y


# The previous pose can still face away when attack_started fires.
func strike_direction() -> Vector3:
	if not model.human.drawn_id:
		return -model.global_basis.z
	return Vector3.FORWARD.rotated(Vector3.UP, _strike_heading)


func trauma_move() -> int:
	if climb.active or spell_ready or dodge.active or not _controls_enabled or health <= 0 or model.human.drawn_id != Gear.ITEMS.Dagger or is_blocking:
		return -1
	var forward := Vector3.FORWARD.rotated(Vector3.UP, _aim_heading())
	for enemy in target_lock.aim_targets():
		if enemy.health <= 0 or enemy.get("helmet_on") != false:
			continue
		var offset: Vector3 = enemy.global_position - global_position
		var low: bool = enemy.state == enemy.State.PRONE
		if offset.length() <= (1.8 if low else 1.3) and forward.dot(offset.normalized()) > 0.9:
			return Blade.Move.LOW_TRAUMA if low else Blade.Move.TRAUMA
	return -1


func _face_movement(direction: Vector3, drawn: bool, striking: bool, delta: float) -> void:
	if dodge.active:
		model.rotation.y = dodge.heading
	elif target_lock.target:
		model.rotation.y = _strike_heading if striking else target_lock.heading()
	elif drawn:
		var aim := _strike_heading if striking else orbit.rotation.y
		model.rotation.y = lerp_angle(model.rotation.y, aim, 1.0 - exp(-24.0 * delta))
	elif not direction.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		if attack.progress >= 1.0:
			# Limit the first tick of a walking pivot. A sharp reversal
			# should carry the shoulders around without snapping the hands.
			var angle := absf(angle_difference(model.rotation.y, heading))
			var speed_limit := minf(10.4, angle * (1.0 - exp(-16.0 * delta)) / delta)
			_turn_rate = move_toward(_turn_rate, speed_limit, 178.0 * delta)
			model.rotation.y = rotate_toward(model.rotation.y, heading, _turn_rate * delta)
			return
		model.rotation.y = lerp_angle(model.rotation.y, heading, 1.0 - exp(-16.0 * delta))
	_turn_rate = 0.0


func reset_traversal() -> void:
	# A retry or a new map can teleport the player in the middle of a pull.
	# Avoid blending from the old ledge or sounding a landing at the spawn.
	climb.reset()
	_push_left = 0.0
	footsteps.reset_climb()
	model.reset_airborne()
	jumping = false
	_takeoff_y = position.y
	_turn_rate = 0.0
	_climb_camera = false
	orbit.position.y = _orbit_height
	shoulder.rotation.y = 0.0


func _climbing_motion(delta: float) -> void:
	$PaceIndicator.hide()
	_turn_rate = 0.0
	jumping = climb.active or not is_on_floor()
	sneaking = not jumping and _sneak_enabled
	model.animate_motion(0.0, delta, jumping, sneaking)
	footsteps.sync(model, 0.0, sneaking, not jumping)
	_takeoff_y = position.y
	# Follow the visible weight transfer instead of the capsule's L-shaped path.
	if not _climb_camera:
		_view_y = orbit.global_position.y
	_climb_camera = true
	var focus := global_position.y + 1.10 * model.rig.scale.y + 0.78 * model.rig.position.y
	_view_y = lerpf(_view_y, focus, 1.0 - exp(-22.0 * delta))
	orbit.position.y = maxf(0.26, _view_y - global_position.y)


func _physics_process(delta: float) -> void:
	target_lock.validate()
	if door:
		_advance_spells(delta)
	_move_player(delta)
	# Check the balance at the time of input, before this tick's recovery.
	stamina.advance(delta, soaked)


func _move_player(delta: float) -> void:
	if seated:
		attack.advance(delta)
		return
	var axis := Vector2.ZERO
	if _controls_enabled and health > 0 and not focusing:
		axis = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var can_traverse := _controls_enabled and _window_focused and not hands_busy and health > 0 and _push_left <= 0.0
	var traversing := false
	if model.base_class == "Rogue":
		traversing = climb.advance(self, delta, axis, can_traverse)
	else:
		traversing = climb.vault(self, delta, axis, can_traverse and not spell_ready)
	if traversing:
		attack.advance(delta)
		_climbing_motion(delta)
		return
	var ready := not hands_busy and not spell_ready and _controls_enabled and is_on_floor() and health > 0 and not is_blocking and attack.progress >= 1.0 and _push_left <= 0.0
	var slide := dodge.advance(delta, ready, _dodge_kind, _aim_heading(), stamina)
	if focusing:
		_sneak_enabled = false
	elif not hands_busy and not dodge.active and _controls_enabled:
		if Input.is_action_just_pressed("toggle_walk"):
			slow_walk_enabled = not slow_walk_enabled
		if Input.is_action_just_pressed("sneak"):
			_sneak_enabled = not _sneak_enabled
	brandish.sync(model.human.equipment, model.human.sheathed)
	var drawn := model.human.drawn_id != 0
	var punch_contact := attack.advance(delta)
	var skill := skill_slots.pressed() if _controls_enabled and not hands_busy and not spell_ready else ""
	var sweep := drawn and skill == SkillSlots.SWEEP
	var trauma := trauma_move() if skill == SkillSlots.TRAUMA else -1
	var cast := door != null and model.human.drawn_id == Gear.ITEMS.FireboltStaff and not sweep
	if not hands_busy and not spell_ready and not dodge.active and _controls_enabled and (trauma >= 0 or sweep or Input.is_action_just_pressed("attack")) \
			and (not cast or mana >= firebolts.Staff.COST) \
			and attack.progress >= 1.0 and not is_blocking and health > 0:
		_strike_heading = _aim_heading()
		var move := Blade.Move.SWEEP if sweep else Blade.select_move(axis)
		if cast:
			move = Blade.Move.STAB
		elif trauma >= 0:
			move = trauma
		elif drawn and move == Blade.Move.STAB:
			var forward := strike_direction()
			for enemy in target_lock.aim_targets():
				var offset: Vector3 = enemy.global_position - global_position
				if enemy.state == enemy.State.PRONE and offset.length() <= 2.2 and forward.dot(offset.normalized()) > 0.75:
					move = Blade.Move.LOW_STAB
					break
		if attack.begin(model.human, move, stamina, cast):
			model.low_aim = target_lock.low_aim_weight(strike_direction())
			attack_started.emit(attack.weapon_id, attack.move, position, attack.use_left)

	model.striking_left = attack.use_left and attack.locks_movement() and model.human.off_weapon != null
	var weapon := model.human.off_weapon if model.striking_left else model.human.weapon
	var previous := weapon.global_transform

	var striking := attack.locks_movement()
	var direction := orbit.basis * Vector3(axis.x, 0, axis.y)
	if stamina.current >= SPRINT_RECOVER:
		_winded = false
	var sprinting := is_on_floor() and not (_winded or hands_busy or striking or dodge.active or _sneak_enabled) \
			and health > 0 and not axis.is_zero_approx() and Input.is_action_pressed("sprint") \
			and stamina.current > 0.0
	var speed := slow_walk_speed if slow_walk_enabled else walk_speed
	if _sneak_enabled:
		speed = sneak_speed
	elif sprinting:
		speed = sprint_speed
	if drawn and not _sneak_enabled and (sprinting or not slow_walk_enabled):
		speed *= DRAWN_RUN_SPEED
	# Choose the arc once, on the ground. Wall kicks and ledge grabs
	# consume traversal input separately from a normal jump.
	var launching := is_on_floor() and health > 0 and not hands_busy and not focusing and _push_left <= 0.0 \
			and not dodge.active and not striking and _controls_enabled and model.base_class == "Rogue" \
			and Input.is_action_just_pressed("jump") and stamina.spend(JUMP_COST)
	var horizontal := Vector3.ZERO
	if focusing:
		velocity = Vector3.ZERO
	if target_lock.target and (striking or dodge.active):
		target_lock.stop()
	if dodge.active:
		# A blink crosses its full distance in one swept movement, so walls still stop it.
		horizontal = slide / delta
	elif not is_on_floor():
		# Carry the result of the last collision. Never restore momentum
		# lost against a wall or steer when the camera or lock target turns.
		horizontal = Vector3(velocity.x, 0, velocity.z)
	elif launching:
		# Space and a direction on the same tick must still reach a ledge.
		if target_lock.target:
			direction = Vector3(axis.x, 0, axis.y).rotated(Vector3.UP, target_lock.heading())
			target_lock.stop()
		horizontal = direction * speed * JUMP_RATE
	elif not striking:
		# Aim for brief, involuntary steps while burning. Adding a push to
		# the previous velocity every tick would turn panic into acceleration.
		var panic := Vector3.ZERO
		if enflamed > 0.0 and not (focusing or hands_busy) and _controls_enabled and health > 0:
			panic = Vector3(sin(enflamed * 7.7), 0.0, cos(enflamed * 4.7)) * 0.79
		if target_lock.target:
			horizontal = target_lock.walk(axis, speed, delta) + panic
		else:
			var current := Vector3(velocity.x, 0, velocity.z)
			horizontal = current.move_toward(direction * speed + panic, acceleration * delta)
	var pushed := _push_left > 0.0
	if pushed:
		# Integrate one metre of decelerating motion through the same
		# swept capsule as normal movement. No impulse carries past a wall.
		var before := _push_left / PUSH_TIME
		_push_left = maxf(0.0, _push_left - delta)
		var after := _push_left / PUSH_TIME
		horizontal = _push * (before * before - after * after) / delta
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta * (JUMP_RATE * JUMP_RATE if jumping else 1.0)
	elif launching:
		_takeoff_y = position.y
		jumping = true
		velocity.y = jump_speed * JUMP_RATE
	var previous_feet := global_position
	if not focusing:
		move_and_slide()
		Door.travel(self, previous_feet)
	if pushed:
		if is_on_wall():
			_push_left = 0.0
		velocity.x = 0.0
		velocity.z = 0.0
	if dodge.active:
		velocity.x = 0.0
		velocity.z = 0.0
		if absi(dodge.move) == Dodge.Kind.BLINK and not slide.is_zero_approx():
			reset_physics_interpolation()
	if is_on_floor():
		jumping = false
	elif jumping and model.base_class == "Rogue" and not striking and not dodge.active and not is_blocking and _controls_enabled \
			and not hands_busy and health > 0 and attack.progress >= 1.0:
		climb.contact(self, horizontal)
		if climb.active:
			_climbing_motion(delta)
			return
	# Keep the toggle through jumps, but only grant stealth on the ground.
	sneaking = not dodge.active and _sneak_enabled and is_on_floor()
	$PaceIndicator.visible = hud.visible and sneaking
	$PaceIndicator.text = "Sneaking"
	# Let the Rogue rise in frame instead of locking the camera to the jump.
	var lift := maxf(position.y - _takeoff_y, 0.0) if jumping else 0.0

	# Allow the arm to frame a backward approach until the wall kick.
	if target_lock.target or (not climb.approaching and not shoulder.wall_preview):
		target_lock.track(delta)
	_face_movement(direction, drawn or focusing, striking, delta)
	if climb.pose.approach > 0.0:
		var toward := atan2(climb.normal.x, climb.normal.z)
		model.rotation.y = lerp_angle(model.rotation.y, toward, climb.pose.approach)

	if punch_contact:
		attack.punch(self, -model.global_basis.z)
	var motion := Vector3.ZERO if focusing else get_real_velocity()
	var pace := Vector2(motion.x, motion.z).length()
	# Only charge for real travel. Requiring a reserve after exhaustion
	# prevents rapid alternation between the two gaits while holding Shift.
	if sprinting and is_on_floor() and pace > 0.25:
		var rate := SPRINT_COST * (DRAWN_SPRINT_COST if drawn else 1.0)
		stamina.spend(minf(stamina.current, rate * delta))
		_winded = stamina.current <= 0.0
	var normal := get_floor_normal() if is_on_floor() else Vector3.UP
	model.animate_motion(pace, delta, jumping, sneaking,
			attack.pose_progress(drawn), is_blocking, attack.move, motion, dodge, normal)
	# The capsule contacts uphill of its centre, but after a slide the
	# actual gap can be smaller. Follow the surface under the feet.
	if normal.y < 0.999:
		var plane := footsteps.ground_plane()
		model.position.y -= clampf(plane.distance_to(global_position) / maxf(0.89, plane.normal.y), 0.0, 0.04)
	footsteps.sync(model, pace, sneaking, is_on_floor() and not dodge.active and _controls_enabled)
	if drawn:
		attack.strike_with_weapon(self, previous, weapon.global_transform, delta)
	var view := _orbit_height - lift * 0.55 - 0.18 * model.crouch
	if _climb_camera:
		orbit.position.y = move_toward(orbit.position.y, view, 2.5 * delta)
		_climb_camera = not is_equal_approx(orbit.position.y, view)
	else:
		orbit.position.y = view
