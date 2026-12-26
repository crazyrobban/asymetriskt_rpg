extends "res://enemies/melee_enemy.gd"

const Recoil := preload("res://enemies/imp_recoil.gd")
# One 19-frame cycle at 30 fps covers two steps of 0.396 m.
const WALK_SPEED := 1.25

@onready var animation: AnimationPlayer = $Model/AnimationPlayer
@onready var rig: Skeleton3D = $Model/ImpRig/Skeleton3D
@onready var recoil := Recoil.new(rig, animation.get_animation(&"Hit"))


func _ready() -> void:
	rig.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	rig.add_child(recoil)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	animation.play(&"Idle")
	defeated.connect(queue_free)


func take_damage(amount: int) -> void:
	super(amount)
	if amount > 0 and health > 0:
		recoil.play()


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
