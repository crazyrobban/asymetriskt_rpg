extends "res://player/player.gd"
## The ordinary Player scene drives locomotion, shoulder clearance and targeting.
## The lab owns attack input, mounted weapon poses and the simulation clock.
var stage
var entered := false
var last_frame := -1
var base_speeds: Vector3
var eye: Camera3D


class NoAttack extends Melee:
	func begin(_human, _direction: int) -> void:
		pass


class ArenaLock extends "res://player/target_lock.gd":
	var candidate: CharacterBody3D

	func _available(enemy: CharacterBody3D, radius: float) -> bool:
		var group = player.stage.encounter
		if group: return group.is_ancestor_of(enemy) and super._available(enemy, radius)
		return enemy == candidate and super._available(enemy, radius)


func _ready() -> void:
	character = {"base_class": "Warrior"}
	skill_slots = SkillSlots.new(character)
	model = stage.model
	attack = NoAttack.new("Warrior", self)
	_dodge_kind = Dodge.Kind.HOP
	add_child(footsteps)
	add_child(brandish)
	add_child(firebolts)
	base_speeds = Vector3(walk_speed, slow_walk_speed, sprint_speed)
	eye = shoulder.get_node("Camera3D")
	shoulder.add_excluded_object(get_rid())
	hud.hide()
	hud.process_mode = PROCESS_MODE_DISABLED
	set_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	set_physics_process(false)
	collision_layer = 0
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 8.6
	shape.shape.height = 0.2
	shape.position.y = -0.1
	ground.add_child(shape)
	ground.collision_layer = 8
	stage.add_child(ground)
	collision_mask = 8


func reset_view() -> void:
	target_lock.clear()
	dodge.clear_taps()
	velocity = Vector3.ZERO
	orbit.rotation.y = stage.actor.rotation.y
	shoulder.rotation = Vector3(-0.2, 0, 0)
	slow_walk_enabled = false
	_sneak_enabled = stage.study != null and stage.study.setup.sneak
	sneaking = _sneak_enabled
	position = stage.actor.position


func select_view(active: bool) -> void:
	entered = active
	if not active:
		target_lock.clear()
		dodge.clear_taps()
		stage.camera.current = true
		return
	reset_view()
	eye.current = true


func follow_actor() -> void:
	position = stage.actor.position
	target_lock.candidate = stage.target
	if stage.study: target_lock.candidate = null if stage.study.dead else stage.study.enemy
	target_lock.validate()
	if stage.action != stage.Action.IDLE:
		velocity = Vector3.ZERO
		target_lock.stop()
		target_lock.track(stage.STEP)


func _face_movement(direction: Vector3, drawn: bool, striking: bool, delta: float) -> void:
	model.rotation.y = stage.actor.rotation.y
	super._face_movement(direction, drawn, striking, delta)
	stage.actor.rotation.y = model.rotation.y
	model.rotation.y = 0


func travel() -> void:
	position = stage.actor.position
	var rate: float = stage.trial.movement(0)
	walk_speed = base_speeds.x * rate
	slow_walk_speed = base_speeds.y * rate
	sprint_speed = base_speeds.z * rate
	sneak_speed = 1.65 * rate
	if stage.study: _sneak_enabled = stage.study.setup.sneak
	# A fast simulation can run twice in one input frame. Consume toggles once.
	var frame := Engine.get_physics_frames()
	var walk := slow_walk_enabled
	var sneak := _sneak_enabled
	super._physics_process(stage.STEP)
	if frame == last_frame:
		slow_walk_enabled = walk
		_sneak_enabled = sneak
	last_frame = frame
	if stage.study: stage.study.setup.sneak = _sneak_enabled
	position = Vector3(position.x, 0, position.z).limit_length(stage.LIMIT)
	if stage.encounter:
		for npc in stage.encounter.members:
			if not npc.dead: _separate(npc.enemy.position)
	else:
		_separate(stage.target.position)
	stage.actor.position = position.limit_length(stage.LIMIT)
	if velocity.length_squared() < 0.01 and not sneaking: stage._pose(0.0)


func _separate(point: Vector3) -> void:
	var away: Vector3 = position - point
	away.y = 0
	if away.length() < 0.86:
		position += (away.normalized() if not away.is_zero_approx() else Vector3.BACK) * (0.86 - away.length())


func tap_direction(side: int) -> void:
	dodge.tap(side)
	if dodge._request:
		dodge.clear_taps()
		stage.request(stage.Action.DODGE, Vector2(side, 0))
