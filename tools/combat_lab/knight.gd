extends Node3D
## Visual sparring partner. The target still owns collision, damage and pushback.
const Study := preload("res://tools/combat_lab/parry_lab.gd")
const Move := Study.Blade.Move
const G := Study.G
const WEAPONS := ["Great axe", "Greatsword"]
const ATTACKS := [["Heavy diagonal", "Overhead", "Light cut"], ["Horizontal cut", "Overhead"]]
const OVERHEAD := 1
const CONTACT := 78
const TOTAL := Study.TOTAL + CONTACT - Study.ARRIVAL
var model := Study.Model.new("Warrior")
var swing := Study.Loaded.new(preload("res://tools/combat_lab/offset.glb"))
var weapon := -1
var attack := 0
var threat := 0
var deflected := -1
var _move := Move.OVERHEAD
var _caught: Transform3D
var _chest: Quaternion
var _head: Quaternion
var _lead := 0.0
var _stride := 0.0
var _hips: Quaternion
var _shift: Vector3
var _grip: Vector2
var _drop: float
var _offset := 0.0


# Stock separation and pose offsets measured against the clear shaft between
# the fists at the middle of the parry window. Custom distances stay editable.
const AXE_MARKS := [
	[Vector2(2.2, 0.1), Vector2(2.4, 0.8)],
	[Vector2(2.3, -5.8)],
	[Vector2(2.15, -4.0), Vector2(2.3, -3.6)],
]
const SWORD_MARKS := [Vector2(2.2, 0), Vector2(2.2, 2.2)]


static func mark(settings: Dictionary) -> Vector2:
	var index := int(settings.knight_attack)
	if settings.knight_weapon:
		return SWORD_MARKS[index]
	return AXE_MARKS[index][0 if index == OVERHEAD else guard_side(settings)]


# The calibrated intercept depends on the defender's grip. Keep the
# knight's actual approach and its input cue on the selected world side.
static func guard_side(settings: Dictionary) -> int:
	return int(settings.knight_side) ^ int(settings.grip)


func _ready() -> void:
	model.overhead = swing
	add_child(model)


func configure(settings: Dictionary, dimensions: Vector3) -> void:
	if weapon != settings.knight_weapon:
		weapon = int(settings.knight_weapon)
		var item: int = G.Greatsword if weapon else G.Greataxe
		model.human.wear(item | G.IronChain | G.ChainHelm | G.ChainPants | G.ChainBoots | G.ChainGloves)
		model.human.fixed_grip_roll = Vector2.ZERO
	attack = int(settings.knight_attack)
	_offset = mark(settings).y
	threat = 2 if attack == OVERHEAD else int(settings.knight_side)
	# Mirror the whole rig, including both hands. Keep the collider unscaled.
	basis = Basis.from_scale(dimensions * Vector3(-1 if threat == 1 else 1, 1, 1))
	_move = Move.LEFT if weapon and attack != OVERHEAD else Move.OVERHEAD
	swing.configure(null, 0)
	swing.style = [Study.Loaded.Style.END_GRIP, Study.Loaded.Style.EXTENDED, Study.Loaded.Style.LIGHT][attack]
	swing.light.low_guard = true
	swing.light.style = Study.Loaded.Light.Cut.EXPLOSIVE
	model._breath_phase = 0.0
	pose(0)
	_lead = _lead_foot()


func _lead_foot() -> float:
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	return rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin.z + human.position.z / human.scale.z


func aim_guard(guard, defender: Transform3D, adapt_weapon_side: bool) -> void:
	var weapon_side := (threat == 1) != (defender.basis.determinant() < 0.0)
	if threat == 2 or (weapon_side and not adapt_weapon_side):
		return
	var edge := Vector3(0, 1.10, 0) if weapon else Vector3(0.317, 0.91, 0)
	var points: Array[Vector3] = []
	for i in range(CONTACT - 1, CONTACT + 2):
		pose(i)
		points.append(defender.affine_inverse() * (model.human.weapon.global_transform * edge))
	if weapon_side:
		guard.aim_right(points[0], points[1], points[2])
	else:
		guard.aim(points[0], points[1], points[2])
	model._breath_phase = 0.0
	pose(0)


func pose(tick: int) -> void:
	if tick == 0:
		deflected = -1
	if deflected >= 0:
		deflected += 1
		_recover()
		return
	var path := Study.SWORD_PATH if weapon else Study.AXE_PATH
	# Align guard height / lateral crossing on each mounted weapon to the cue.
	var time := (tick - CONTACT + Study.ARRIVAL + _offset) * 0.01
	var progress := maxf(0, Study.Slash._sample(path, time))
	model.animate_motion(0, Study.STEP if tick else 0.0, false, false, progress, false, _move)


func catch_blow() -> void:
	deflected = 0
	var human = model.human
	_caught = human.main_target
	_chest = model.torso.quaternion
	_head = model.head.quaternion
	_stride = _lead_foot() - _lead
	_hips = human.get_node("Hips").quaternion
	_shift = human.position
	_grip = Vector2(human.spacing, human.grip_slide)
	_drop = -model.position.y / human.scale.y


func _recover() -> void:
	# Continue from the intercepted grip, then gather back into the ready stance.
	model.animate_motion(0, Study.STEP, false, false, 0.0, false, _move)
	var settle := smoothstep(13, 39, deflected)
	if settle >= 1.0:
		return
	var human = model.human
	var beat := smoothstep(0, 10, deflected)
	var caught := _caught
	caught.basis = Basis.from_euler(Vector3(0.13, -0.53, 0.04) * beat) * caught.basis
	caught.origin += Vector3(0.11, 0.05, 0.06) * beat
	human.main_target = caught.interpolate_with(human.main_target, settle)
	human.spacing = lerpf(_grip.x, human.spacing, settle)
	human.grip_slide = lerpf(_grip.y, human.grip_slide, settle)
	var turn := Quaternion.from_euler(Vector3(0.18, -0.32, 0.0) * beat)
	model.head.quaternion = _head.slerp(model.head.quaternion, settle)
	model.torso.quaternion = (turn * _chest).slerp(model.torso.quaternion, settle)
	human.get_node("Hips").quaternion = _hips.slerp(human.get_node("Hips").quaternion, settle)
	human.position = _shift.lerp(human.position, settle)
	var drop := lerpf(_drop + 0.06 * beat, -model.position.y / human.scale.y, settle)
	human.apply_pose()
	var stance := Study.Guard.Footwork.stance_for(human.equipment)
	var gather := smoothstep(9, 25, deflected)
	var step := Vector3(drop - stance.z, absf(_stride) * 0.42 * sin(PI * gather), _stride * (1.0 - gather))
	model.position.y = human.plant_feet(1.0, 1.0, 0.0, step)
	human.shape_knees()
	human.fit_weapon()
