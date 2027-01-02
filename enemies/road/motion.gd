extends SkeletonModifier3D
## Sample the imported actions on the combat clock. A short flinch can
## affect the head without moving planted feet or interrupting a swing.

const Surface := preload("res://enemies/road/skin.tres")
const Trail := preload("res://enemies/warband/ribbon.gd")
const FPS := 30.0
const IDLE := &"Idle"
const RUN := &"Run"
const WALK := &"Walk"
const ATTACK := &"Attack"
const ALTERNATE := &"Alternate"
const POUNCE := &"Pounce"
const SLEEP := &"Sleep"
const HIT := &"Hit"
const FALL := &"Fall"

var rig: Skeleton3D
var player: AnimationPlayer
var finish: ShaderMaterial
var swing := ATTACK
var swing_length: float:
	get: return player.get_animation(swing).length
var fall_length: float
var blade_tip: Vector3
var _head: int
var _hand: int
var _hand_axes: Basis
var _trail: Trail
var _time := 0.0
var _reaction: Animation
var _channels: Dictionary[int, int] = {}
var _reference: Dictionary[int, Quaternion] = {}
var _contact := 0.0
var _hurt := 0.0
var look_side := 0.0
var _turn := 0.0
var _blink_in := 2.0


func _init(model: Node3D, tip: Vector3) -> void:
	active = false
	rig = model.get_node("Rig/Skeleton3D")
	player = model.get_node("AnimationPlayer")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	fall_length = player.get_animation(FALL).length
	finish = Surface.duplicate()
	var skin: MeshInstance3D = rig.get_node("Skin")
	skin.material_override = finish
	# Keep the eyes, fingers and bowstring legible at combat distances.
	skin.lod_bias = 0.48
	skin.extra_cull_margin = 1.15
	_head = rig.find_bone(&"Head")
	blade_tip = tip
	if not tip.is_zero_approx():
		_hand = rig.find_bone(&"Hand.R")
		_hand_axes = rig.get_bone_global_rest(_hand).basis.inverse()
	# Hit starts in the neutral guard. Cache just the animated rotation
	# channels so the reaction can be layered over a moving skeleton.
	_reaction = player.get_animation(HIT)
	for track in _reaction.get_track_count():
		if _reaction.track_get_type(track) != Animation.TYPE_ROTATION_3D or _reaction.track_get_key_count(track) < 2:
			continue
		var bone := rig.find_bone(_reaction.track_get_path(track).get_subname(0))
		_channels[bone] = track
		_reference[bone] = _reaction.rotation_track_interpolate(track, 0.0).inverse()
	player.play(IDLE)
	player.advance(0.0)


func idle(delta: float) -> void:
	_end_trail()
	_loop(IDLE, delta, 1.0)


func sleep(delta: float) -> void:
	_loop(SLEEP, delta, 1.0)
	finish.set_shader_parameter(&"blink", 1.0)


func walk(delta: float, pace: float) -> void:
	_end_trail()
	_loop(WALK, delta, pace)


func move(delta: float, pace: float) -> void:
	_end_trail()
	_loop(RUN, delta, pace)


func _loop(clip: StringName, delta: float, pace: float) -> void:
	if player.current_animation != clip:
		player.play(clip, 0.11, 1.0, pace < 0.0)
	player.advance(delta * pace)


func attack(seconds: float, contact: float) -> void:
	_contact = contact
	if player.current_animation != swing:
		player.play(swing, 0.065)
		player.advance(0.0)
	elif seconds == 0.0 and player.current_animation_position > 0.0:
		# A target handoff may interrupt recovery with the same attack.
		player.seek(0.0, true)
	var dt := seconds - player.current_animation_position
	if dt > 0.000001:
		player.advance(dt)
	if blade_tip.is_zero_approx():
		return
	if seconds < contact - 0.105 or seconds > contact + 0.105:
		_end_trail()
		return
	if not _trail:
		_trail = Trail.new(Color(1.0, 0.75, 0.39, 0.34))
		add_child(_trail)
	var hand := _grip()
	_trail.trace(hand * (blade_tip * 0.31), hand * blade_tip)


func _grip() -> Transform3D:
	var hand := rig.get_bone_global_pose(_hand)
	hand.basis *= _hand_axes
	return rig.global_transform * hand


func contact_line(muzzle: float) -> PackedVector3Array:
	# The hand and trail share one blade axis. On a beast the Head bone
	# points along the muzzle, with local +Y terminating at the teeth.
	if blade_tip.is_zero_approx():
		var head := rig.global_transform * rig.get_bone_global_pose(_head)
		return PackedVector3Array([head.origin, head * (Vector3.UP * muzzle)])
	var hand := _grip()
	return PackedVector3Array([hand.origin, hand * blade_tip])


func _end_trail() -> void:
	if _trail:
		_trail.fade()
		_trail = null


func fall(seconds: float) -> void:
	settle()
	_end_trail()
	if player.assigned_animation != FALL:
		player.play(FALL, 0.065)
		player.advance(0.0)
	var at := minf(seconds, fall_length)
	# Reuse the same contact poses in reverse during a sweep recovery.
	if at < player.current_animation_position:
		player.seek(at, true)
	else:
		player.advance(at - player.current_animation_position)


func settle() -> void:
	_hurt = 0.0
	active = false


func flinch(side: float) -> void:
	_turn = clampf(side, -1.0, 1.0)
	_hurt = _reaction.length
	active = true


func expression(delta: float, fallen := false) -> void:
	_time += delta
	_blink_in -= delta
	if _blink_in < -0.07:
		_blink_in = 3.2 + sin(_time * 2.7)
	var lid := 1.0 - smoothstep(0.005, 0.069, absf(_blink_in))
	_hurt = 0.0 if fallen else maxf(0.0, _hurt - delta)
	active = _hurt > 0.0 or not is_zero_approx(look_side)
	var flash := 0.25 - (_reaction.length - _hurt)
	finish.set_shader_parameter(&"blink", 1.0 if fallen else maxf(lid, smoothstep(0.14, 0.23, flash)))
	finish.set_shader_parameter(&"recoil", smoothstep(0.0, 0.25, flash))
	var turn := sin(_time * 2.3) * 0.07 if player.current_animation == IDLE else 0.0
	finish.set_shader_parameter(&"glance", Vector2(turn, 0.025 * sin(_time * 3.8)))


func _process_modification_with_delta(_delta: float) -> void:
	# Let a committed bite, blade or arrow still pass through the exact
	# contact pose. The feet stay on the underlying locomotion clock.
	if not is_zero_approx(look_side):
		var neck := rig.find_bone(&"Neck")
		var pose := rig.get_bone_global_pose(neck)
		pose.basis = Basis(Vector3.UP, look_side * 0.54) * pose.basis
		rig.set_bone_global_pose(neck, pose)
		pose = rig.get_bone_global_pose(_head)
		pose.basis = Basis(Vector3.UP, look_side * 0.46) * pose.basis
		rig.set_bone_global_pose(_head, pose)
	if _hurt <= 0.0:
		return
	var weight := 1.0
	if player.current_animation == swing:
		weight = smoothstep(0.05, 0.21, absf(_contact - player.current_animation_position))
	var time := _reaction.length - _hurt
	for bone: int in _channels:
		var rotation := _reaction.rotation_track_interpolate(_channels[bone], time)
		var offset := _reference[bone] * rotation
		var base := rig.get_bone_pose_rotation(bone)
		rig.set_bone_pose_rotation(bone, base * Quaternion.IDENTITY.slerp(offset, weight))
	var amount := weight * smoothstep(0.0, 0.07, time) * (1.0 - smoothstep(0.07, 0.32, time))
	var head := rig.get_bone_global_pose(_head)
	head.basis = Basis(Vector3.UP, -0.24 * _turn * amount) * head.basis
	rig.set_bone_global_pose(_head, head)
