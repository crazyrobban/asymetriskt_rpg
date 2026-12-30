extends "res://enemies/melee_enemy.gd"

const ClassModel := preload("res://player/class_model.gd")

const TraumaImpact := preload("res://enemies/trauma_impact.tscn")
const ARMOR := [
	preload("res://assets/audio/combat/hit_armor.ogg"),
	preload("res://assets/audio/combat/hit_armor_2.ogg"),
]
const FLESH := preload("res://assets/audio/combat/hit_flesh.ogg")
const HEAD := Vector3(0, 0.755, -0.025)
var cuirass: Node3D = preload("res://assets/weapons/cuirass.glb").instantiate()
var helmet_on := true
var helmet: Node3D = preload("res://assets/weapons/helm.glb").instantiate()
var _next_armor := 0
@onready var hit_sound: AudioStreamPlayer3D = $HitSound
var _recoil := 0.0
var model := ClassModel.new("Rogue", {}, true)


func _ready() -> void:
	preload("res://game_data/game_rules.gd").apply_npc(self, "raider")
	add_child(model)
	model.torso.add_child(cuirass)
	model.torso.add_child(helmet)
	helmet.position = HEAD
	$Mace.reparent(model.right_forearm, false)


func _process(_delta: float) -> void:
	$Trauma.visible = trauma_active
	if trauma_active:
		$Trauma.position.y = 2.98 if state == State.PRONE else 2.55
		$Trauma.text = "TRAUMA — %ds" % maxi(1, ceili(trauma_remaining))


func head_center() -> Vector3:
	return model.torso.to_global(HEAD)


func restore_practice(frame: Dictionary) -> void:
	health = frame.health
	helmet_on = frame.helmet
	if is_instance_valid(helmet) and helmet.get_parent() == model.torso:
		helmet.visible = helmet_on
	severed = frame.severed
	jugular_cut = frame.jugular
	visible = health > 0
	set_physics_process(visible)
	$Collision.set_deferred("disabled", not visible)
	state = frame.state
	elapsed = frame.elapsed
	window_id = frame.window
	consumed = frame.consumed
	trauma_units = frame.trauma
	trauma_active = frame.active
	trauma_remaining = frame.remaining
	if frame.bleed > 0:
		_start_bleed(frame.bleed, frame.partial)
	else:
		_stop_bleed()
	if state == State.PRONE:
		if not is_instance_valid(indicator) or indicator.is_queued_for_deletion():
			indicator = Reaction.new()
			add_child(indicator)
		indicator.visible = not consumed
		indicator.set_process(not consumed)
		_fall(smoothstep(0.0, 0.23, elapsed))
	else:
		if is_instance_valid(indicator) and not indicator.is_queued_for_deletion():
			indicator.queue_free()
		_fall(1.0 - smoothstep(0.0, RISE, elapsed) if state == State.RISING else 0.0)


func touches_head(start: Vector3, end: Vector3) -> bool:
	var centre := head_center()
	var nearest := Geometry3D.get_closest_point_to_segment(centre, start, end)
	# The main capsule extends beyond the visible face. Limit its upper
	# cap to the head region in torso space, even when rotated onto the floor.
	var local := model.torso.to_local(nearest)
	return local.y >= 0.56 and nearest.distance_to(centre) <= 0.36


func _play_contact(head: bool, move: int) -> void:
	# The host confirms contact before apply_hit runs on each peer. Sample the
	# helmet before a blow removes it. Trauma supplies its own exposed-head cue.
	if head and not helmet_on:
		if Blade.is_trauma(move):
			return
		hit_sound.stream = FLESH
		hit_sound.volume_db = 0.0
	else:
		hit_sound.stream = ARMOR[_next_armor]
		# The first recording is about 6 dB louder than the second.
		hit_sound.volume_db = -6.0 if _next_armor == 0 else 0.0
		_next_armor = (_next_armor + 1) % ARMOR.size()
	hit_sound.global_position = head_center() if head else model.torso.to_global(Vector3.UP * 0.34)
	hit_sound.play()


func _damage_hit(move: int, token: int, hit_velocity: Vector3, weapon: int, head: bool) -> void:
	if health <= 0:
		return
	if Blade.is_trauma(move) and weapon != Gear.ITEMS.Dagger:
		return
	if move != Blade.Move.SWEEP:
		_play_contact(head, move)
	if move != Blade.Move.SWEEP and move != Melee.PUNCH:
		if weapon == Gear.ITEMS.Dagger:
			if helmet_on or not head:
				Reaction.flash(self, "ARMORED")
			elif Blade.is_trauma(move):
				# This hit has been confirmed locally or by the host. A lethal hit
				# can hide the raider immediately, so let the effect finish separately.
				var impact := TraumaImpact.instantiate()
				impact.position = get_parent().to_local(head_center())
				get_parent().add_child(impact)
				start_trauma()
				take_damage(Blade.TRAUMA_DAMAGE, hit_velocity, 0.6)
			else:
				Reaction.flash(self, "HEAD HIT!")
				take_damage(Blade.base_damage(weapon), hit_velocity, 0.6)
			return
		if weapon == Gear.ITEMS.Mace and helmet_on and move == Blade.Move.OVERHEAD \
				and token > 0 and token == window_id and not consumed:
			consumed = true
			if state == State.PRONE:
				indicator.set_process(false)
				indicator.hide()
			_knock_off_helmet()
			take_damage(Blade.HELM_DAMAGE, hit_velocity, 2.5)
			return
	super._damage_hit(move, token, hit_velocity, weapon, head)


func _knock_off_helmet() -> void:
	helmet_on = false
	Reaction.flash(self, "HELMET OFF!")
	# Only the helmet state matters for combat. Debris is cosmetic on each peer.
	var shell := RigidBody3D.new()
	shell.name = "FallenHelmet"
	shell.collision_layer = 0
	shell.collision_mask = 1
	var shape := CollisionShape3D.new()
	var hull := CylinderShape3D.new()
	hull.radius = 0.22
	hull.height = 0.4
	shape.shape = hull
	shell.add_child(shape)
	get_parent().add_child(shell)
	shell.global_transform = helmet.global_transform
	helmet.reparent(shell)
	shell.add_collision_exception_with(self)
	shell.linear_velocity = -global_basis.x * 3.4 + Vector3.UP * 3.2
	shell.angular_velocity = Vector3(5, 3, 7)
	get_tree().create_timer(5.0).timeout.connect(shell.queue_free)


func _react_to_hit() -> void:
	_recoil = 1.0


func _animate(delta: float) -> void:
	model.animate_motion(velocity.length(), delta, false, false)
	_animate_attack()
	model.torso.rotation.x += 0.34 * _recoil * (1.0 - smoothstep(0.55, 1.0, _recoil))
	_recoil = move_toward(_recoil, 0.0, delta * 4.5)


func _animate_attack() -> void:
	var lift := 0.0
	var hit := 0.0
	if state == State.SWING:
		hit = smoothstep(windup - 0.19, windup, elapsed)
		lift = smoothstep(0.0, 0.48, elapsed) * (1.0 - hit)
	elif state == State.RECOVER:
		hit = 1.0 - smoothstep(0.12, 0.6, elapsed)
	model.right_arm.rotation.x += 2.25 * lift + 0.62 * hit
	model.right_forearm.rotation.x += 0.48 * lift + 0.18 * hit
	model.torso.rotation.x += 0.12 * lift - 0.26 * hit
	model.torso.rotation.y += -0.5 * lift + 0.36 * hit
	model.left_arm.rotation.x += 0.75 * lift - 0.4 * hit
