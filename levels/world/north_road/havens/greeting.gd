extends RefCounted
## A greeting belongs to an encounter. Turning in place near a villager
## shouldn't keep making them lift the same hand every couple of seconds.

const WATCH := [&"guard", &"patrol"]
const RESIDENTS := [&"guard", &"patrol", &"walk", &"porter", &"basket", &"water"]

var _elapsed := 12.0
var _ready := true
var _wait: float
var _cooldown: float
var _wave: bool


func _init(job: StringName, seed_value: int, hardship: int) -> void:
	_wait = 0.053 + 0.017*(seed_value % 13)
	_cooldown = 7.4 + (seed_value % 8)*0.67
	_wave = hardship == 0 and job in [&"walk", &"water"]


func pose(actor, delta: float, visitor: Vector3) -> float:
	var range_squared := visitor.length_squared()
	_elapsed += delta
	if range_squared > 7.6*7.6:
		_ready = true
	if _ready and _elapsed >= _cooldown and range_squared < 4.7*4.7 and visitor.z < -0.3*absf(visitor.x):
		_elapsed = -_wait
		_ready = false
	var t := _elapsed
	if t <= 0.0 or t > 1.64:
		return 0.0
	var lift := smoothstep(0.0, 0.46, t)*(1.0-smoothstep(1.05, 1.64, t))
	var bow := smoothstep(0.16, 0.49, t)*(1.0-smoothstep(0.51, 0.88, t))
	actor.head.rotation.x += 0.081*lift - 0.27*bow
	if actor.job in WATCH:
		# Right hand stays on the pike. Left gauntlet to breastplate.
		actor.left_arm.rotation = actor.left_arm.rotation.lerp(Vector3(0.552, -0.184, -0.224), lift)
		actor.left_forearm.rotation = actor.left_forearm.rotation.lerp(Vector3(1.895, -0.792, 0), lift)
		actor.left_hand.rotation = actor.left_hand.rotation.lerp(Vector3(0.09, -0.94, 0.06), lift)
		actor.torso.rotation.x -= bow*0.055
		return lift
	if _wave:
		# The water carrier only has their left hand free.
		var left: bool = actor.job == &"water"
		var side := -1 if left else 1
		var sway := sin(13.71*t)
		var upper: Node3D = actor.left_arm if left else actor.right_arm
		var elbow: Node3D = actor.left_forearm if left else actor.right_forearm
		var hand: Node3D = actor.left_hand if left else actor.right_hand
		upper.rotation = upper.rotation.lerp(Vector3(1.095, -0.022*side, 0.625*side), lift)
		elbow.rotation = elbow.rotation.lerp(Vector3(1.754, -0.092*side, side*(0.268+0.31*sway)), lift)
		hand.rotation = hand.rotation.lerp(Vector3(-0.11, 0.816*side, 0.122*side*sway), lift)
		actor.head.rotation.z += 0.153 * lift * side
	return 0.0
