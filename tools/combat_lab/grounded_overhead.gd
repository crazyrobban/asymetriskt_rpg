extends RefCounted
## Vertical finisher entered at the moving crest of a successful rising cut.
## Keys use 60 Hz ticks. Positive pelvis Y compresses the knees.
const Slash := preload("res://tools/combat_lab/braced_slash.gd")
const Feet := preload("res://player/footwork.gd")
const TIMES := [130, 210, 170, 190, 245, 805]
const PHASES := ["Carry", "Windup", "Step", "Strike", "Follow-through", "Recovery"]
const PUSH := 18
const PLANT := 32
const ADVANCE := 0.36
const PELVIS := [
	[-1, Vector3(-0.099, 0.055, -0.232)], [0, Vector3(-0.097, 0.063, -0.24)],
	[4, Vector3(-0.063, 0.094, -0.226)], [11, Vector3(0.048, 0.049, -0.088)],
	[18, Vector3(0.103, 0.012, -0.005)], [23, Vector3(0.089, 0.028, -0.009)],
	[28, Vector3(0.035, 0.078, -0.048)], [32, Vector3(-0.042, 0.118, -0.076)],
	[37, Vector3(-0.13, 0.192, -0.124)], [44, Vector3(-0.172, 0.263, -0.175)],
	[50, Vector3(-0.159, 0.242, -0.16)], [62, Vector3(-0.124, 0.179, -0.139)],
	[75, Vector3(-0.067, 0.113, -0.108)], [91, Vector3(-0.022, 0.082, -0.057)]
]
const TURN := [[0, -46], [6, -48], [16, -33], [24, -12], [33, 14], [44, 30], [53, 26], [72, 9], [91, -6]]
const CHEST := [
	[-1, Vector3(5, 12, 26)], [0, Vector3(6.7, 10.5, 25)], [6, Vector3(19, -2, 19)],
	[16, Vector3(34, -22, 9)], [20, Vector3(36, -21, 6)], [25, Vector3(26, -11, 3)],
	[30, Vector3(1, 3, 0)], [34, Vector3(-28, 11, -2)], [39, Vector3(-52, 18, -6)],
	[45, Vector3(-66, 23, -8)], [52, Vector3(-59, 20, -7)], [66, Vector3(-36, 10, -5)],
	[82, Vector3(-16, -11, -3)]
]
# The rib cage is already coming down as the axe passes behind the head.
const ANGLE := [
	[-1, 97.4], [0, 100], [5, 112], [13, 138], [21, 164], [25, 171],
	[28, 165], [31, 136], [34, 86], [37, 34], [40, 0], [45, -17.5],
	[49, -17.6], [56, -16], [68, -5], [80, 14], [91, 24]
]
const HANDLE := [
	[-1, Vector3(0.092, 0.654, -0.011)], [0, Vector3(0.108, 0.652, 0.015)],
	[5, Vector3(0.175, 0.705, 0.127)], [12, Vector3(0.206, 0.84, 0.265)],
	[20, Vector3(0.125, 0.93, 0.335)], [25, Vector3(0.056, 0.966, 0.261)],
	[29, Vector3(0.037, 0.96, 0.065)], [32, Vector3(0.034, 0.907, -0.161)],
	[35, Vector3(0.052, 0.658, -0.447)], [38, Vector3(0.092, 0.328, -0.664)],
	[42, Vector3(0.122, 0.147, -0.753)], [48, Vector3(0.14, 0.104, -0.778)],
	[55, Vector3(0.136, 0.112, -0.695)], [68, Vector3(0.085, 0.173, -0.51)],
	[81, Vector3(0.121, 0.209, -0.398)], [94, Vector3(0.175, 0.246, -0.331)]
]

# Track the butt hand through the chop. Keeping the hand arc independent
# of the haft rotation lets the blade trail the shoulders without folding
# both elbows into the face as the shaft passes vertical.
const BUTT_HAND := [
	[12, Vector3(0.13, 0.74, 0.06)], [17, Vector3(0.04, 0.90, 0.22)],
	[21, Vector3(-0.02, 0.96, 0.24)], [25, Vector3(-0.025, 0.99, 0.13)],
	[29, Vector3(-0.052, 0.96, -0.16)], [32, Vector3(-0.06, 0.80, -0.516)],
	[34, Vector3(-0.063, 0.59, -0.72)], [36, Vector3(-0.074, 0.30, -0.829)],
	[38, Vector3(-0.086, 0.035, -0.814)], [40, Vector3(-0.084, -0.07, -0.803)],
	[45, Vector3(-0.09, -0.11, -0.838)], [49, Vector3(-0.078, -0.10, -0.81)],
	[57, Vector3(0.01, -0.008, -0.66)], [65, Vector3(0.075, 0.107, -0.48)],
	[77, Vector3(0.11, 0.21, -0.25)]
]
const CHOP := [
	[12, 135], [20, 167], [25, 177], [28, 170], [31, 142],
	[34, 88], [37, 32], [40, 5], [45, -3.4], [49, -3.5], [57, -8], [68, -5], [80, 14]
]

var extended := true
var pull_back := true
var distance: float
var tick := 0.0
var carry_rise := false
var _entry_grip: Basis
var _from_guard: bool
var travelled := 0.0
var _entry: Vector3
var _chest: Basis
var _turn: float
var _handle: Vector3
var _roll: Vector2
var _old_stance: bool
var _close: float
var _inside: float


func _init(model, gap: float, stepped: bool, from_guard := false) -> void:
	_from_guard = from_guard
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var grip: Transform3D = human.main_target
	_entry_grip = grip.basis
	_entry = human.position
	_entry.y = -model.position.y / human.scale.y - Feet.stance_for(human.equipment).z
	_chest = hips.basis * model.torso.basis
	_turn = hips.rotation.y
	_handle = (grip.origin - centre) * human.scale - grip.basis.y * (human.spacing * 0.5 - Slash.HANDLE_ANCHOR)
	_roll = human.fixed_grip_roll
	_old_stance = not stepped
	distance = clampf(gap - 0.86, 0.0, ADVANCE)
	_inside = 1.0 - pow(clampf((gap - 1.10) / 0.90, 0.0, 1.0), 1.8)
	_close = 1.0 - smoothstep(1.10, 1.71, gap)


func advance(frame: float) -> float:
	tick = frame
	travelled = distance * smoothstep(PUSH, 38, tick)
	return travelled


func pose(model, guard: Vector3) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var t := tick * 0.01
	# From guard, bring the haft up the right side before joining the
	# same backswing. A chained strike already starts at the crest.
	var entry := 0.0 if _from_guard else 1.0 - smoothstep(0, 14, tick)
	var settle := smoothstep(65, 103, tick) if pull_back else smoothstep(68, 99, tick)
	if _from_guard:
		settle += 1.0 - smoothstep(0, 18, tick)
	var body: Vector3 = Slash._sample(PELVIS, t)
	var compact := _close * smoothstep(26, 35, tick) * (1.0 - smoothstep(37, 45, tick))
	# A short-range finisher needs a steeper entry. Keep weight over
	# the planted leg and let the blade trail the hands a little longer.
	var inside := _inside * smoothstep(21, 35, tick) * (1.0 - smoothstep(39, 55, tick)) if extended else 0.0
	body.z += 0.143 * compact + 0.105 * inside
	body.x += 0.16 * inside
	body.y += 0.089 * compact
	# Sit onto the rear heel before drawing in the hands. The hips
	# return to centre as the rear leg unloads for the step into guard.
	var rock := smoothstep(46, 61, tick) * (1.0 - smoothstep(64, 90, tick)) if pull_back else 0.0
	body.z += 0.167 * rock
	body.y += 0.028 * rock
	body += (_entry - PELVIS[1][1]) * entry
	human.position = Vector3(body.x, 0, body.z).lerp(human.position, settle)
	var turn := deg_to_rad(Slash._sample(TURN, t)) + (_turn - deg_to_rad(-46)) * entry
	var chest := Basis.from_euler(Slash._sample(CHEST, t) * (PI / 180.0))
	var arc := smoothstep(10, 18, tick) * (1.0 - smoothstep(57, 78, tick)) if extended else 0.0
	chest = Basis(Vector3.RIGHT, -0.19 * arc * (1.0 - smoothstep(23, 31, tick))) * chest
	var delta := _chest * Basis.from_euler(CHEST[1][1] * (PI / 180.0)).inverse()
	chest = Basis.IDENTITY.slerp(delta, entry) * chest
	chest = chest.slerp(hips.basis * model.torso.basis, settle)
	hips.rotation.y = lerpf(turn, hips.rotation.y, settle)
	model.torso.basis = hips.basis.inverse() * chest
	var look := 0.84 - 0.33 * smoothstep(31, 46, tick) * (1.0 - smoothstep(49, 74, tick))
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), look)

	var angle := deg_to_rad(Slash._sample(ANGLE, t))
	angle = lerpf(angle, deg_to_rad(Slash._sample(CHOP, t)), arc)
	var trail := inside * (1.0 - smoothstep(36, 44, tick))
	angle += deg_to_rad(26) * trail
	var bank := deg_to_rad(36.9) * (1.0 - smoothstep(1, 29, tick))
	var normal := Vector3.RIGHT.rotated(Vector3.FORWARD, bank)
	var shaft := Vector3.FORWARD * cos(angle) + Vector3.UP.rotated(Vector3.FORWARD, bank) * sin(angle)
	var grip := Basis(shaft.cross(normal), shaft, normal)
	if carry_rise and not _from_guard:
		# Match the actual shaft at the handoff. Keep lifting it as the
		# hips settle, then bank into the vertical plane before the step.
		var crest := 1.0 - smoothstep(0, 13, tick)
		var start := Basis(Vector3.FORWARD, deg_to_rad(36.9)) * Basis(Vector3.RIGHT, deg_to_rad(100))
		var initial := Basis(start * Vector3.DOWN, start * Vector3.FORWARD, start * Vector3.RIGHT)
		grip = Basis.IDENTITY.slerp(_entry_grip * initial.inverse(), crest) * grip
		shaft = grip.y
	var spacing := lerpf(0.46, 0.15, smoothstep(0, 21, tick))
	spacing = lerpf(spacing, human.spacing, smoothstep(54, 95, tick))
	var handle: Vector3 = Slash._sample(HANDLE, t) + (_handle - HANDLE[1][1]) * entry
	handle = handle.lerp(Slash._sample(BUTT_HAND, t) + shaft * Slash.HANDLE_ANCHOR, arc)
	if carry_rise and not _from_guard:
		var carry := smoothstep(0, 7, tick) * (1.0 - smoothstep(7, 17, tick))
		handle += Vector3(-0.018, 0.047, 0.048) * carry
	handle += Vector3(-0.098, 0.0, -0.012) * trail
	# Keep both hands on the low haft until the load is close to the waist.
	var draw := smoothstep(51, 65, tick) * (1.0 - smoothstep(69, 89, tick)) if pull_back else 0.0
	handle += Vector3(0, -0.02, 0.078) * draw
	var palms: Vector3 = (handle + shaft * (spacing * 0.5 - Slash.HANDLE_ANCHOR)) / human.scale
	human.main_target = Transform3D(grip, centre + palms).interpolate_with(human.main_target, settle)
	var roll := _roll.lerp(Vector2(-84, 51) * (PI / 180.0), smoothstep(1, 25, tick))
	roll.x += deg_to_rad(13.0) * trail
	human.fixed_grip_roll = roll.lerp(human.fixed_grip_roll, smoothstep(62, 92, tick))
	var shorten := 0.135 * _close * smoothstep(2, 22, tick) * (1.0 - smoothstep(44, 72, tick))
	if extended:
		shorten += 0.30 * _inside * smoothstep(2, 22, tick) * (1.0 - smoothstep(40, 67, tick))
	human.grip_slide = lerpf(Slash.END_GRIP_OFFSET - spacing - shorten, human.grip_slide, settle)
	human.spacing = lerpf(spacing, human.spacing, settle) if _from_guard else spacing
	# Lift the lead foot with the falling chest. Subtract the root's
	# remaining travel so the sole stays fixed through impact.
	var front := smoothstep(PUSH, PLANT, tick)
	var start := -0.116 if _old_stance else 0.0
	var lift := 0.077 * sin(PI * front)
	var lead: float = (travelled - distance * front) / human.scale.z + start * (1.0 - front)
	return Vector3(lerpf(body.y, guard.x, settle), lift, lead)


func rear_foot(human) -> void:
	var landed := 80 if pull_back else 65
	if tick >= landed:
		return
	var rig: Skeleton3D = human.skeleton
	var foot := rig.find_bone("RightFoot")
	var toes := rig.find_bone("RightToes")
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var stance := Feet.stance_for(human.equipment)
	var follow := smoothstep(62 if pull_back else 46, landed, tick)
	var plant := rig.get_bone_global_rest(foot).origin + Vector3(stance.x, 0, stance.y)
	# Gather the rear leg under the hips while the axe travels back.
	# Hold the ball of the foot there until the front knee takes the load.
	var gather := minf(0.19, distance * 0.55) * smoothstep(1, 16, tick) if not _old_stance else 0.0
	plant.z += (travelled - lerpf(gather, distance, follow)) / human.scale.z

	plant -= human.position / human.scale
	plant.y = rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin.y - 0.077 * sin(PI * smoothstep(PUSH, PLANT, tick))
	if not _old_stance:
		plant.y += 0.048 * sin(PI * smoothstep(1, 16, tick))
	var yaw := Feet.toe_angle(stance, 1, 0)
	if _old_stance:
		plant += Vector3(-0.06, 0, -0.435) * (1.0 - follow)
		yaw += 0.48 * (1.0 - follow)
	var pitch := 0.53 * smoothstep(19, 38, tick) * (1.0 - smoothstep(46, 56 if pull_back else 63, tick))
	var flat := Basis(Vector3.UP, yaw)
	var tilt := flat * Basis(Vector3.RIGHT, -pitch)
	var ball := rig.get_bone_rest(toes).origin
	plant += flat * ball - tilt * ball + Vector3.UP * 0.065 * sin(PI * follow)
	var leg := Feet.solve(plant - rig.get_bone_global_pose(thigh).origin, yaw,
			rig.get_bone_rest(shin).origin.length(), rig.get_bone_rest(foot).origin.length())
	var pelvis := rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis
	rig.set_bone_pose_rotation(thigh, pelvis.get_rotation_quaternion().inverse() * leg[0])
	rig.set_bone_pose_rotation(shin, leg[1])
	rig.set_bone_pose_rotation(foot, (leg[0] * leg[1]).inverse() * tilt.get_rotation_quaternion())
	rig.set_bone_pose_rotation(toes, Quaternion(Vector3.RIGHT, pitch))
