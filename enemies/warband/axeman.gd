extends "res://enemies/imp_actor.gd"
## A heavy two-handed chop with a committed direction and a long recovery.

const Ribbon := preload("res://enemies/warband/ribbon.gd")
const SWING := preload("res://assets/audio/combat/attack_woosh_in_air_08.ogg")
const PLATES := ["Helm", "MantleR", "MantleL"]
const GUARDS := ["GreaveR", "GreaveL", "VambraceR", "VambraceL"]
const MOUNTS := {
	"Helm": "Head", "MantleR": "Arm.R", "MantleL": "Arm.L",
	"GreaveR": "Shin.R", "GreaveL": "Shin.L", "VambraceR": "Elbow.R", "VambraceL": "Elbow.L",
}

var _trail: Ribbon


func _init() -> void:
	weapon_type = Ragdoll.Weapon.GREAT_AXE


func _ready() -> void:
	super()
	if not reclaim:
		# One signature plate and one or two smaller pieces. These are
		# cosmetic, so the same strike always does the same damage.
		var guards := GUARDS.duplicate()
		guards.shuffle()
		var kit := guards.slice(0, randi_range(1, 2))
		kit.append(PLATES.pick_random())
		for piece in PLATES + GUARDS:
			rig.get_node(piece).visible = piece in kit


func combat_hint() -> String:
	if state == State.SWING:
		return "Heavy chop"
	return super()


func _hits_plate(point: Vector3) -> bool:
	# Each plate is rigidly skinned to one joint. Check the struck point in its
	# bind pose without adding physics objects for every piece of equipment.
	var local := rig.to_local(point)
	for piece in MOUNTS:
		var plate := rig.get_node(piece) as MeshInstance3D
		if not plate.visible:
			continue
		var bone := rig.find_bone(MOUNTS[piece])
		var joint := rig.get_bone_global_pose(bone).affine_inverse() * local
		if plate.get_aabb().grow(0.025).has_point(rig.get_bone_global_rest(bone) * joint):
			return true
	return false


func apply_hit(move: int, token: int, hit_velocity: Vector3, weapon := Gear.ITEMS.Sword,
		head := false, point := Vector3.INF, axis := Vector3.ZERO, blade: Node3D = null, part := "",
		grade := Gear.Tailoring.NORMAL) -> void:
	if health <= 0:
		return
	if point.is_finite():
		$Impact.global_position = point
	elif state != State.PRONE:
		$Impact.position = IMPACT_OFFSET * stature
	if move == Blade.Move.SWEEP or not point.is_finite() or not _hits_plate(point):
		super(move, token, hit_velocity, weapon, head, point, axis, blade, part, grade)
		return
	# Keep damage consistent across random kits. Ring the plate and throw
	# sparks at the contact without cutting through the covered limb.
	_hit_clip = CLANG
	_damage_hit(move, token, hit_velocity, weapon, head, grade)
	_hit_clip = FLESH


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	# The blades accelerate on frame 26. Damage lands on frame 33.
	if state == State.SWING and elapsed >= windup - 0.24 and not _trail:
		$Action.stream = SWING
		$Action.pitch_scale = 0.78
		$Action.play()
		_trail = Ribbon.new(Color(1.0, 0.48, 0.14, 0.65))
		add_child(_trail)
	super(delta, offset, distance)


func _animate(delta: float) -> void:
	super(delta)
	if not _trail:
		return
	if state == State.SWING or (state == State.RECOVER and elapsed < 0.21):
		var frame := weapon_frame()
		_trail.trace(frame * Vector3(0, 0.49, -0.07), frame * Vector3(0, 0.92, -0.16))
	else:
		_trail.fade()
		_trail = null
