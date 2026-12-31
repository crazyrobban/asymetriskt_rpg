extends "res://enemies/melee_enemy.gd"
## Shared life cycle for the imp rig. Each weapon owns its own fight decisions.

const Ragdoll := preload("res://enemies/imp_ragdoll.gd")
const Recoil := preload("res://enemies/imp_recoil.gd")
const Pose := preload("res://enemies/imp_pose.gd")
const Reclaim := preload("res://enemies/warband/reclaim.gd")
const FINISH := preload("res://enemies/imp_finish.tres")
const FLESH := preload("res://assets/audio/combat/hit_flesh.ogg")
const CLANG := preload("res://assets/audio/combat/hit_armor_2.ogg")
# Two 0.70 m steps in 12 frames at 30 fps.
const STRIDE_SPEED := 3.5
const RETREAT_DISTANCE := 1.35
const IMPACT_OFFSET := Vector3(0, 0.84, -0.305)

@export var stature := 1.0

var weapon_type := Ragdoll.Weapon.HATCHET
var strike_clip := &"Attack"
var remains: Ragdoll
var reclaim: Reclaim
var mend_delay := 0.0
var healer: Node
var _prone: Pose
var _hit_clip: AudioStream = FLESH

@onready var hit_sound: AudioStreamPlayer3D = $HitFlesh
@onready var animation: AnimationPlayer = $Model/AnimationPlayer
@onready var rig: Skeleton3D = $Model/ImpRig/Skeleton3D
@onready var recoil := Recoil.new(rig, animation.get_animation(&"Hit"),
		weapon_type in [Ragdoll.Weapon.CROSSBOW, Ragdoll.Weapon.GREAT_AXE])


func _enter_tree() -> void:
	# Scale the art and a scene-local capsule, never a physics body. Set
	# dimensions before the controller caches them for sweeps and bleeding.
	$Model.scale = Vector3.ONE * stature
	$Collision.shape.height = 1.25 * stature
	$Collision.shape.radius = 0.25 * stature
	$Collision.position.y = 0.625 * stature
	$HitFlesh.position.y = 0.8 * stature
	$Impact.position = IMPACT_OFFSET * stature


func _ready() -> void:
	for part in rig.get_children():
		if part is MeshInstance3D:
			part.material_override = FINISH
			part.lod_bias = 0.13
	rig.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	rig.add_child(recoil)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	animation.play(&"Idle")
	if reclaim:
		health = roundi(max_health * 0.5)
		state = State.RECLAIM
		reclaim.begin(self)


func combat_hint() -> String:
	return "Reclaiming weapon" if reclaim else ""


func _physics_process(delta: float) -> void:
	if in_stasis:
		super(delta)
		return
	if reclaim:
		if reclaim.advance(self, delta):
			reclaim = null
			mend_delay = 6.0
			state = State.IDLE
			elapsed = 0.0
			animation.play(&"Idle")
		return
	mend_delay = maxf(mend_delay - delta, 0.0)
	super(delta)


func _play_hit() -> void:
	hit_sound.stream = _hit_clip
	hit_sound.pitch_scale = 1.0
	hit_sound.play()


func _react_to_hit() -> void:
	_play_hit()
	if not reclaim and state not in [State.PRONE, State.RISING]:
		recoil.play()


func _fall(amount: float) -> void:
	super(amount)
	if not _prone:
		recoil.active = false
		_prone = Pose.new(rig, animation, weapon_type)
	_prone.blend(rig, amount, state == State.RISING)
	if amount <= 0.0:
		_prone = null
		animation.play(&"Idle")


func _die(impulse: Vector3) -> void:
	remove_from_group("enemies")
	remove_from_group("imps")
	animation.pause()
	recoil.active = false
	recoil.queue_free()
	remains = Ragdoll.new()
	remains.name = "FallenImp"
	remains.actor_scene = scene_file_path
	get_tree().current_scene.add_child(remains)
	$Model.reparent(remains)
	hit_sound.reparent(remains)
	_play_hit()
	remains.start(rig, impulse, velocity, weapon_type, not reclaim or reclaim.holding)
	queue_free()


# Called before entering the tree. Reuse the actual fallen skin, weapon and
# armor. Only the controller and its signals are fresh. XP pays once per spawn.
func restore(fallen: Ragdoll) -> void:
	xp_reward = 0
	reclaim = Reclaim.new(fallen, $Model/ImpRig/Skeleton3D/Cinder.mesh)
	$Model.free()
	var model: Node3D = fallen.get_node("Model")
	fallen.remove_child(model)
	add_child(model)
	model.transform = Transform3D.IDENTITY
	fallen.remove_from_group("fallen_imps")
	fallen.queue_free()


func _animate(_delta: float) -> void:
	if state in [State.GUARD, State.BACKSTEP, State.PRONE, State.RISING]:
		return
	if state in [State.SWING, State.CAST]:
		if animation.current_animation != strike_clip:
			animation.play(strike_clip, 0.08)
	elif state == State.RECOVER and animation.current_animation == strike_clip:
		return
	elif state == State.CHASE and velocity.length_squared() > 0.01:
		var rate := velocity.length() / (STRIDE_SPEED * stature)
		if global_basis.z.dot(velocity) > 0.1:
			rate = -rate
		if animation.current_animation != &"Walk":
			animation.play(&"Walk", 0.1, rate)
			animation.seek(fmod(get_index() * 0.15, animation.current_animation_length))
		elif not is_equal_approx(animation.get_playing_speed(), rate):
			animation.play(&"Walk", 0.0, rate)
	elif animation.current_animation != &"Idle":
		animation.play(&"Idle", 0.12)


func weapon_frame() -> Transform3D:
	return rig.global_transform * rig.get_bone_global_pose(rig.find_bone(&"Hatchet"))


func _clear_line(start: Vector3, end: Vector3, exclude: CollisionObject3D = null) -> bool:
	var query := PhysicsRayQueryParameters3D.create(start, end, collision_mask, [get_rid()])
	if exclude:
		query.exclude = [get_rid(), exclude.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _can_retreat(away: Vector3) -> bool:
	# Sweep the actual body and check the floor under the path and rear foot.
	if test_move(global_transform, away * RETREAT_DISTANCE):
		return false
	var space := get_world_3d().direct_space_state
	for distance in [RETREAT_DISTANCE * 0.5, RETREAT_DISTANCE + _radius]:
		var foot: Vector3 = global_position + away * distance
		var floor_ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.2,
				foot + Vector3.DOWN * 0.2, collision_mask, [get_rid()])
		var surface := space.intersect_ray(floor_ray)
		if surface.is_empty() or surface.normal.y < 0.75:
			return false
	return true
