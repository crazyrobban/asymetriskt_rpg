extends "res://player/greataxe_overhead.gd"
## One rightward step for threats entering from the defender's left.
## The two hands turn together around a grip fitted to the predicted cut.
const Light := preload("res://tools/combat_lab/light_attack.gd")
const Grip := preload("res://player/grip_solver.gd")
const Footwork := preload("res://player/footwork.gd")
const CENTRE := Light.SPACING * 0.5 - Light.LOWER
const ACTIVE := 11
const END := 22
var light := Light.new()
var clock := 0
var age := -1
var recoil := -1
var angle := 0.0
var intercept := Vector3.ZERO
var _stride := Vector2.ZERO
var kick := preload("res://tools/combat_lab/front_kick.gd").new()
enum Style { KICK, SIMPLE, DOWN, SWEEP, ORIGINAL }
var style := Style.KICK
var simple: bool:
	get: return style == Style.SIMPLE or style == Style.KICK
var sweeping: bool:
	get: return style != Style.ORIGINAL
var downward: bool:
	get: return style == Style.DOWN
var arrival := 16
var _pivot := 0.0


func aim(before: Vector3, point: Vector3, after: Vector3) -> void:
	# In the defender's frontal plane, the shaft crosses the velocity
	# of the incoming edge. Commit now, with no tracking during contact.
	var velocity := after - before
	angle = clampf(atan2(-velocity.y, velocity.x), 0.0, deg_to_rad(58))
	intercept = point
	intercept.x = clampf(intercept.x, -0.29, -0.09)
	intercept.y = clampf(intercept.y, 0.98, 1.44)
	intercept.z = clampf(intercept.z, -0.57, -0.38)


func apply(model, _pose: float) -> Vector3:
	light.low_guard = true
	var step := light.cut(model, 0.0, clock)
	_stride = Vector2.ZERO
	_pivot = 0.0
	if age < 0:
		return step
	if sweeping:
		step = _counter_sweep(model, step)
		return kick.coil(model, step) if kick.frame >= 0 else step
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var release := smoothstep(25, 45, age) if recoil < 0 else smoothstep(12, 34, recoil)
	var brace := smoothstep(0, 13, age) * (1.0 - release)
	var load_leg := smoothstep(0, 7, age) * (1.0 - smoothstep(7, 17, age))
	var impact := smoothstep(0, 4, recoil) * (1.0 - smoothstep(4, 14, recoil))
	var beat := smoothstep(2, 12, recoil) * (1.0 - release)
	var step_out := smoothstep(1, 13, age)
	var step_in := smoothstep(0.08, 0.93, release)
	_stride = Vector2(0.19 * (step_out - step_in), 0.055 * (sin(PI * step_out) + sin(PI * step_in)))
	step.x += 0.055 * load_leg + 0.026 * brace + 0.036 * impact
	human.position += Vector3(0.108 * step_out * (1.0 - release), 0, 0.028 * load_leg + 0.045 * impact)
	var body: Basis = hips.basis * model.torso.basis
	hips.rotation.y = lerpf(hips.rotation.y, 0.23 + 0.18 * beat, brace)
	var turn := Basis.from_euler(Vector3(-0.15 + 0.1 * impact, 0.55 + 0.25 * beat, -0.08))
	body = body.slerp(turn, brace)
	model.torso.basis = hips.basis.inverse() * body
	model.head.quaternion = Quaternion.IDENTITY.slerp(body.get_rotation_quaternion().inverse(), 0.84)

	var sweep := smoothstep(8, 19, age)
	var mid := intercept + Vector3(0.108, -0.05, 0.09) * (0.65 - sweep)
	mid += Vector3(0.06, -0.04, 0.085) * impact + Vector3(-0.095, 0.13, -0.06) * beat
	var tilt := angle + 0.08 * impact - 0.18 * beat
	return _fit(human, step, mid, tilt, brace)


# Time the right plant, hip turn, shoulders and shaft in that order.
# Commit to the predicted crossing on input. A miss completes the same
# sweep without the extra load from the opposing blade.
func _counter_sweep(model, step: Vector3) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var t := age - arrival
	var flat := 1.0 - smoothstep(0.15, 0.85, angle)
	var release := smoothstep(20, 57, t) if recoil >= 0 else smoothstep(13, 44, t)
	if simple and recoil >= 0:
		release = smoothstep(10, 42, t)
	var plant := smoothstep(0, arrival - 4, age)
	var gather := smoothstep(0.18, 0.95, release)
	var load_leg := plant * (1.0 - smoothstep(-4, 5, t))
	var drive := smoothstep(-8 - 2 * flat, 6, t)
	var turn := smoothstep(-6 - 3 * flat, 10, t)
	var follow := 0.78 * smoothstep(0, 13, t) + 0.22 * smoothstep(5, 23, t)
	if simple and t > 0:
		# Keep the initial interception. Brake the turn once the cut is clear.
		turn -= 0.25 * smoothstep(0, 10, t)
		follow *= 0.45
	var brace := smoothstep(0, arrival - 1, age) * (1.0 - release)
	var impact := smoothstep(0, 2, recoil) * (1.0 - smoothstep(2, 8, recoil))
	var sink := smoothstep(0, 15, t) if downward else 0.0
	var support := plant * (1.0 - release)
	_stride = Vector2((0.245 + 0.020 * flat) * (plant - gather),
			0.07 * (sin(PI * plant) + sin(PI * gather)))
	_pivot = smoothstep(-4, 6, t) * (1.0 - smoothstep(0.0, 0.5, release))

	# Sink over the right knee. Push back across the stance as the rear
	# heel turns, leaving the left foot planted through the exchange.
	step.x += (0.105 + 0.025 * flat) * load_leg + (0.044 + 0.026 * flat) * support
	step.x += 0.018 * impact + (0.035 * follow + 0.05 * sink) * support
	human.position += Vector3((0.225 - 0.144 * drive) * support,
			0, 0.045 * load_leg - 0.042 * drive * support)
	var body: Basis = hips.basis * model.torso.basis
	hips.rotation.y = lerpf(hips.rotation.y, -0.37 + 1.22 * drive - (0.18 * smoothstep(0, 7, t) if simple else 0.0), support)
	var chest := Basis.from_euler(Vector3(-0.22 + 0.12 * turn - 0.16 * flat * follow - (0.46 - 0.15 * flat) * sink,
			-0.24 + 1.42 * turn + 0.17 * follow, -0.12 * load_leg + 0.10 * follow - 0.17 * sink))
	body = body.slerp(chest, brace)
	model.torso.basis = hips.basis.inverse() * body
	model.head.quaternion = Quaternion.IDENTITY.slerp(body.get_rotation_quaternion().inverse(), 0.84)

	# Sweep through the intercept. Lift against the diagonal and carry
	# the horizontal cut farther left and lower, ready for a backhand.
	var wind := 1.0 - smoothstep(-9, 0, t)
	var sweep := smoothstep(-4, 11, t) - smoothstep(-4, 11, 0)
	var mid := intercept + Vector3(0.19, -0.105, 0.055) * wind
	mid += flat * Vector3(0.045, 0.065, 0.012)
	if simple and t > 0:
		mid += Vector3(-0.29, 0.08 - 0.11 * flat, 0.015) * sweep
	else:
		mid += Vector3(-0.40, 0.18 - 0.20 * flat, 0.055) * sweep
	mid += Vector3(0, -0.012, 0.026) * impact
	var tilt := angle + 0.22 * wind - (0.24 + 0.26 * flat) * follow
	if downward and t > 0:
		# Carry the cut clear of the lead knee, then sink into the left
		# hip. The higher intercept has farther to fall.
		var lower := 0.8 * smoothstep(0, 15, t) + 0.2 * smoothstep(5, 21, t)
		mid += Vector3(-0.12 + 0.05 * flat, -0.91 + 0.58 * flat, -0.13) * lower
	return _fit(human, step, mid, tilt, brace)


func _fit(human, step: Vector3, mid: Vector3, tilt: float, brace: float) -> Vector3:
	var reach := smoothstep(0, 10, age - arrival) if sweeping else 0.0
	var shaft_axis := Vector3(sin(tilt), cos(tilt), -0.10 - 0.22 * reach)
	# The combat foot solver lowers the rig by this stance depth.
	var drop: float = Footwork.stance_for(human.equipment).z + step.x
	var local: Vector3 = (mid - human.position) / human.scale + Vector3.UP * drop
	var edge := shaft_axis.cross(Vector3.FORWARD)
	if sweeping:
		var bank := 0.29 * (1.0 - smoothstep(0.15, 0.85, angle))
		edge = edge.rotated(shaft_axis.normalized(), bank)
	var grip := Grip.frame(local, shaft_axis, edge)
	if downward:
		# Turn the rigid shaft around the hand midpoint. The right hand
		# presses forward and down while the butt draws back to the hip.
		var phase := clampf((age - arrival) / 21.0, 0.0, 1.0)
		var roll := lerpf(phase, smoothstep(0, 1, phase), 0.5)
		var low := Vector3(-0.58, -0.24, -0.78).normalized()
		var arc := Quaternion(grip.basis.y, low)
		grip.basis = Basis(Quaternion.IDENTITY.slerp(arc, roll)) * grip.basis
	human.main_target = human.main_target.interpolate_with(grip, brace)
	return step


func plant_right(rig: Skeleton3D) -> void:
	plant_side(rig, "Right", 1.0)


func plant_side(rig: Skeleton3D, side: String, sign_x: float) -> void:
	if _stride.is_zero_approx():
		return
	var foot := rig.find_bone(side + "Foot")
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var hip := rig.get_bone_global_pose(thigh).origin
	var flat := rig.get_bone_global_pose(foot)
	var ankle := flat.origin + Vector3(_stride.x, _stride.y, 0)
	var foot_basis := flat.basis
	if _pivot > 0.0:
		var toes := rig.find_bone(side + "Toes")
		var ball := rig.get_bone_rest(toes).origin
		foot_basis = Basis(Vector3.UP, sign_x * 0.38 * _pivot) * flat.basis * Basis(Vector3.RIGHT, -0.30 * _pivot)
		ankle += flat.basis * ball - foot_basis * ball
		rig.set_bone_pose_rotation(toes, Quaternion(Vector3.RIGHT, 0.30 * _pivot))
	var leg := Footwork.solve(ankle - hip, foot_basis.get_euler().y,
			rig.get_bone_rest(shin).origin.length(), rig.get_bone_rest(foot).origin.length())
	var pelvis := rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis
	rig.set_bone_pose_rotation(thigh, pelvis.get_rotation_quaternion().inverse() * leg[0])
	rig.set_bone_pose_rotation(shin, leg[1])
	rig.set_bone_pose_rotation(foot, (leg[0] * leg[1]).inverse() * foot_basis.get_rotation_quaternion())
