extends "res://enemies/melee_enemy.gd"

const Ragdoll := preload("res://enemies/imp_ragdoll.gd")
const Recoil := preload("res://enemies/imp_recoil.gd")
# One 19-frame cycle at 30 fps covers two steps of 0.396 m.
const WALK_SPEED := 1.25
var remains: Ragdoll

@onready var hit_sound: AudioStreamPlayer3D = $Model/HitFlesh
@onready var animation: AnimationPlayer = $Model/AnimationPlayer
@onready var rig: Skeleton3D = $Model/ImpRig/Skeleton3D
@onready var recoil := Recoil.new(rig, animation.get_animation(&"Hit"))


func _ready() -> void:
	rig.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	rig.add_child(recoil)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	animation.play(&"Idle")


func _react_to_hit() -> void:
	hit_sound.play()
	recoil.play()


func _die(impulse: Vector3) -> void:
	remove_from_group("enemies")
	animation.pause()
	recoil.active = false
	remains = Ragdoll.new()
	remains.name = "FallenImp"
	get_tree().current_scene.add_child(remains)
	$Model.reparent(remains)
	# Play on the reparented model so removing the enemy cannot cut off the impact.
	hit_sound.play()
	remains.start(rig, impulse, velocity)
	queue_free()


func _animate(_delta: float) -> void:
	# Continue the same chop through impact and the start of recovery.
	if state == State.SWING:
		if animation.current_animation != &"Attack":
			animation.play(&"Attack", 0.08)
	elif state == State.RECOVER and animation.current_animation == &"Attack":
		return
	elif state == State.CHASE and velocity.length_squared() > 0.01:
		if animation.current_animation != &"Walk":
			animation.play(&"Walk", 0.1, chase_speed / WALK_SPEED)
	elif animation.current_animation != &"Idle":
		animation.play(&"Idle", 0.12)
