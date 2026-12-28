extends "res://player/greataxe_overhead.gd"
## Lab-only hip drive and footwork for the offset Blender clip.
const Footwork := preload("res://player/footwork.gd")
# At this pose the axe is gathered low on the left, before the solo recovery.
const LOW_LEFT := 0.58
const LOW_POSE := 0.17
# Pose clock, palm midpoint, haft (yaw, elevation, bank), chest offset.
# Both hands stay fixed on the shaft while the chest drives the cut.
const BRACED_CUT := [
	[0.30627, Vector3(0.344, 1.738, -0.104), Vector3(-0.01, 2.31, 0.29), Vector3.ZERO],
	[0.31531, Vector3(0.354, 1.716, -0.145), Vector3(-0.09, 2.116, 0.33), Vector3.ZERO],
	[0.32490, Vector3(0.36, 1.732, -0.197), Vector3(-0.18, 1.914, 0.355), Vector3.ZERO],
	[0.3352, Vector3(0.3409, 1.7303, -0.2685), Vector3(-0.2762, 1.7207, 0.3676), Vector3(0.0004, -0.0072, -0.0019)],
	[0.34624, Vector3(0.2966, 1.6927, -0.347), Vector3(-0.2799, 1.5137, 0.3749), Vector3(0.0975, 0.008, -0.0013)],
	[0.35793, Vector3(0.2391, 1.6525, -0.4281), Vector3(-0.2875, 1.3065, 0.3637), Vector3(0.1869, 0.0176, -0.0031)],
	[0.37014, Vector3(0.1617, 1.6043, -0.512), Vector3(-0.2974, 1.0786, 0.3306), Vector3(0.2364, 0.0235, -0.0081)],
	[0.3828, Vector3(0.0597, 1.5471, -0.5855), Vector3(-0.3088, 0.8088, 0.2766), Vector3(0.219, 0.0245, -0.0207)],
	[0.39577, Vector3(-0.0645, 1.4919, -0.6365), Vector3(-0.3257, 0.521, 0.2035), Vector3(0.1506, 0.0148, -0.0402)],
	[0.40898, Vector3(-0.2038, 1.4502, -0.649), Vector3(-0.3573, 0.2359, 0.1228), Vector3(0.0623, -0.01, -0.0596)],
	[0.42232, Vector3(-0.3475, 1.4179, -0.6157), Vector3(-0.3431, -0.0436, 0.0492), Vector3(-0.026, -0.0337, -0.0781)],
	[0.43569, Vector3(-0.4812, 1.3937, -0.5364), Vector3(-0.2603, -0.2795, 0.0155), Vector3(-0.0904, -0.0377, -0.0902)],
	[0.449, Vector3(-0.5808, 1.3816, -0.434), Vector3(-0.1649, -0.4594, 0.0054), Vector3(-0.1084, -0.0225, -0.0881)],
	[0.46211, Vector3(-0.6404, 1.3828, -0.3346), Vector3(-0.0823, -0.572, 0.0044), Vector3(-0.0935, 0.0026, -0.076)],
	[0.475, Vector3(-0.669, 1.3916, -0.2572), Vector3(-0.0241, -0.6201, 0.0007), Vector3(-0.0686, 0.0218, -0.0619)],
	[0.48749, Vector3(-0.6826, 1.3985, -0.2118), Vector3(0.0044, -0.6296, -0.011), Vector3(-0.0436, 0.028, -0.0525)],
	[0.49987, Vector3(-0.6894, 1.4008, -0.2004), Vector3(0.0077, -0.628, -0.0129), Vector3(-0.0329, 0.0266, -0.0505)],
	[0.5122, Vector3(-0.6933, 1.4015, -0.1965), Vector3(0.0086, -0.6267, -0.0135), Vector3(-0.028, 0.0247, -0.0504)],
]

enum Style { COMPACT, EXTENDED, ROTATIONAL, BODY, AXE, SLASH, END_GRIP, COMBO, TRIPLE, LEAP, DRIVE, LIGHT, GUARD_HEAVY }
const Light := preload("res://tools/combat_lab/light_attack.gd")
var light := Light.new()
var bash := preload("res://tools/combat_lab/shaft_bash.gd").new()
var grip_change := preload("res://tools/combat_lab/grip_change.gd").new()
var idle_tick := 0
const Underhand := preload("res://tools/combat_lab/underhand.gd")
const Bound := preload("res://tools/combat_lab/bound.gd")
var _slash := Bound.new()
var finish_frame := 0
var _finish_drop := 0.0
var rising := false
var missed_heavy := false
var recovery := 0.0
var confirmed := false
var light_rise := false
var deep_draw := false
var steep_cut := false
var rise_frame := 0
# World-space travel can shrink to zero at point blank range.
var rise_style := Underhand.Stride.PREVIOUS
var two_step: bool:
	get: return rise_style != Underhand.Stride.PREVIOUS
var long_step: bool:
	get: return rise_style in [Underhand.Stride.GROUNDED, Underhand.Stride.WEIGHTED]
var weight_delay := 0.0
var stride_length := 0.0
var stride_progress := 0.0
var travelled: float:
	get: return stride_length * stride_progress
var front_lift := 0.0
var draw_source := Light.Timing.Blade.FOLLOW
const LIGHT_LOAD := 16
var drive: bool:
	get: return style == Style.DRIVE or light_rise
var _study := preload("res://tools/combat_lab/body_study.gd").new()
var style := Style.EXTENDED
var leap: bool:
	get: return style == Style.LEAP or drive
var triple: bool:
	get: return style == Style.TRIPLE or leap
var finish_times: Array:
	get: return Bound.Leap.FINISH_TIMES if leap else Bound.FINISH_TIMES
var start_ms := 0.0
var duration_ms := 0
var pull := 0.0
var holding := false


func configure(timing, extra_ms: int) -> void:
	idle_tick = 0
	grip_change.reset()
	bash.frame = -1
	light.contact_pose = -1.0
	light.heavy_tick = 0
	rising = false
	rise_style = Underhand.Stride.PREVIOUS
	weight_delay = 0.0
	stride_length = 0.0
	stride_progress = 0.0
	front_lift = 0.0
	missed_heavy = false
	recovery = 0.0
	confirmed = false
	light_rise = false
	rise_frame = 0
	finish_frame = 0
	prepare_pull(timing, extra_ms)


func prepare_pull(timing, extra_ms: int) -> void:
	duration_ms = extra_ms
	pull = 0.0
	holding = false
	if not duration_ms:
		return
	start_ms = time_at(timing, LOW_POSE)
	# The hips lead the low point, so frame zero must start before the pull.
	pull = -start_ms / duration_ms


static func time_at(timing, pose: float) -> float:
	# Invert the timing curve when the user edits a phase slider.
	var low := 0.0
	var high := 1.0
	for i in 20:
		var mid := (low + high) * 0.5
		if timing.pose_at(mid) < pose:
			low = mid
		else:
			high = mid
	return high * timing.total_ms


func swing_time_ms(elapsed: float) -> float:
	var t := elapsed - start_ms
	holding = t >= 0.0 and t < duration_ms
	pull = t / duration_ms
	return mapped_ms(elapsed)


func mapped_ms(elapsed: float) -> float:
	var t := elapsed - start_ms
	# Keep the blade creeping through the low key. Integrate a short
	# linear speed ramp on either side, retaining the original strike time.
	var creep := minf(8.0, duration_ms * 0.06)
	var span := duration_ms + creep
	var ramp := minf(49.0, span * 0.34)
	var x := t + creep * 0.5
	var slowed := _ramp(x, ramp) - _ramp(x - span, ramp)
	return elapsed - slowed * duration_ms / span


func _ramp(x: float, width: float) -> float:
	if x <= -width:
		return 0.0
	if x >= width:
		return x
	return (x + width) ** 2 / (4.0 * width)


func apply(model, pose: float) -> Vector3:
	if style == Style.GUARD_HEAVY:
		if recovery > 0.0:
			return _slash.recover(model, light, idle_tick, recovery, missed_heavy)
		if rising:
			if pose < 0.79:
				return _slash.rise(model, pose, missed_heavy, rise_style)
			return light.from_guard(model, pose, 0.0, idle_tick, 0.79)
		return light.from_guard(model, pose, pull, idle_tick)
	if style == Style.LIGHT and not light_rise:
		if light.heavy_tick:
			return light.link_heavy(model, pose, pull)
		var guard := light.cut(model, pose, idle_tick)
		if bash.frame >= 0:
			guard = bash.pose(model, guard)
		return grip_change.pose(model, guard) if pose == 0.0 else guard
	if finish_frame:
		var step := _slash.finish(model, finish_frame, leap, drive)
		if light_rise and finish_frame > 91:
			step = light.blend_rise(model, step, 0.0, 1.0 - smoothstep(91, 112, finish_frame))
		# Both feet leave the floor. Keep the pelvis independent of which
		# ankle the standing pose solver would otherwise level.
		_finish_drop = step.x
		return step
	if light_rise:
		return _rise_from_light(model, pose if rising else 0.0)
	if triple:
		return _slash.link(model, pose, pull, rising, leap, confirmed)
	if rising:
		return _slash.rise(model, pose)
	if style in [Style.SLASH, Style.END_GRIP, Style.COMBO]:
		return _slash.apply(model, pose, pull, style != Style.SLASH)
	if style in [Style.BODY, Style.AXE]:
		return _study.apply(model, pose, pull, style == Style.AXE)
	var step := super.apply(model, pose)
	if duration_ms and pose < 0.35:
		step = _backswing(model, pose, step)
	# Start opening the pelvis before the axe crests. Preserve the authored
	# chest orientation as the hips turn underneath it.
	var drive := smoothstep(0.30, 0.48, pose) * (1.0 - smoothstep(LOW_LEFT, 0.77, pose))
	if drive > 0.0:
		var hips: Node3D = model.human.get_node("Hips")
		var chest_pose: Basis = hips.basis * model.torso.basis
		hips.rotation.y += 0.39 * drive
		model.torso.basis = hips.basis.inverse() * chest_pose
	# Recover leverage while still low. The upper hand slides up the haft
	# without swapping hands or needing to come back to guard first.
	var gather := smoothstep(0.48, LOW_LEFT, pose) * (1.0 - smoothstep(0.62, 0.76, pose))
	model.human.spacing += 0.085 * gather
	model.human.grip_slide -= 0.085 * gather
	if style != Style.EXTENDED and pose > 0.335:
		_compact_cut(model, pose)
	if style == Style.ROTATIONAL:
		step = _power_step(model, pose, step)
		if pose > 0.274:
			_diagonal_cut(model, pose)
	return step


func _power_step(model, pose: float, step: Vector3) -> Vector3:
	# Load the rear leg, draw the front knee back, then stamp just before contact.
	var human = model.human
	var load_back := smoothstep(0.06, 0.18, pose) * (1.0 - smoothstep(0.25, 0.382, pose))
	human.position += Vector3(0.086, 0, 0.083) * human.scale * load_back
	var rise := smoothstep(0.12, 0.226, pose)
	var plant := smoothstep(0.305, 0.37, pose)
	if pose < 0.37:
		step.y = 0.126 * rise * (1.0 - plant) * (0.85 + 0.15 * smoothstep(0.22, 0.30, pose))
		var stride := smoothstep(0.245, 0.37, pose)
		var travel := lerpf(0.056 * rise, -0.14, stride)
		step.z = lerpf(travel, step.z, smoothstep(0.34, 0.37, pose))
	# Sink into the planted leg as the shoulders come through.
	step.x -= 0.049 * smoothstep(0.20, 0.31, pose) * (1.0 - smoothstep(0.33, 0.396, pose))
	return step


func _compact_cut(model, pose: float) -> void:
	# Diverge at the crest, then rejoin the shared return to guard.
	var widen := smoothstep(0.335, 0.396, pose) * (1.0 - smoothstep(0.535, 0.705, pose))
	var drive := smoothstep(0.355, 0.47, pose) * (1.0 - smoothstep(LOW_LEFT, 0.73, pose))
	var human = model.human
	human.spacing = lerpf(human.spacing, 0.425, widen)
	human.grip_slide = lerpf(human.grip_slide, -0.07, widen)
	# Pass the butt beside the ribs as the blade crosses to the left.
	var cross_body := smoothstep(0.375, 0.445, pose) * (1.0 - smoothstep(0.61, 0.725, pose))
	var grip: Transform3D = human.main_target
	grip.origin += Vector3(0.048, -0.014, 0.138) * drive
	# Keep room for the lower hand as the torso folds over the front leg.
	grip.origin += Vector3(0.018, 0.0, -0.015) * smoothstep(0.48, LOW_LEFT, pose) * drive
	grip.basis = Basis(Vector3.UP, 0.083 * cross_body) * grip.basis
	human.main_target = grip
	model.torso.rotation += Vector3(-0.075, 0.038, -0.025) * drive
	model.head.rotation -= Vector3(-0.05, 0.026, 0.0) * drive


func _diagonal_cut(model, pose: float) -> void:
	# Open the hips at the crest and carry the shoulder through the same cut.
	var pivot := smoothstep(0.315, 0.425, pose) * (1.0 - smoothstep(LOW_LEFT, 0.76, pose))
	var turn := smoothstep(0.36, 0.448, pose) * (1.0 - smoothstep(LOW_LEFT, 0.75, pose))
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	# Let the planted hip lead the shoulders through the exit.
	var follow := smoothstep(0.39, 0.495, pose) * (1.0 - smoothstep(LOW_LEFT, 0.72, pose))
	hips.rotation.y += 0.32 * pivot
	model.torso.rotation.y += 0.13 * follow
	model.head.rotation.y -= 0.10 * pivot + 0.49 * follow
	model.torso.rotation += Vector3(0.65, 0.095, 0.10) * turn
	model.head.rotation -= Vector3(0.47, 0.22, 0.065) * turn

	# Keep the original lift until the axe crests beside the head.
	var bank := smoothstep(0.274, 0.351, pose) * (1.0 - smoothstep(0.38, 0.48, pose))
	var grip: Transform3D = human.main_target
	grip.basis = Basis(Vector3.FORWARD, 0.43 * bank) * grip.basis
	human.main_target = grip
	if pose < 0.298 or pose >= 0.907:
		return

	# Blend the lift into the braced pose before the crest. Keep the elbow
	# bend through contact, easing the arms only as the weight settles.
	var blend := smoothstep(0.298, 0.317, pose) * (1.0 - smoothstep(0.762, 0.907, pose))
	var i := 0
	while i < BRACED_CUT.size() - 2 and pose > BRACED_CUT[i + 1][0]:
		i += 1
	var t := clampf(inverse_lerp(BRACED_CUT[i][0], BRACED_CUT[i + 1][0], pose), 0.0, 1.0)
	var release := smoothstep(LOW_LEFT, 0.693, pose)
	var hands := _cut_key(i, t, 1).lerp(Vector3(-0.446, 1.507, -0.29), release)
	var angles := _cut_key(i, t, 2).lerp(Vector3(-0.312, -0.924, 0.30), release)
	var chest := _cut_key(i, t, 3) * blend * (1.0 - release)
	model.torso.rotation += chest
	model.head.rotation -= chest * 0.8
	var plane := Basis(Vector3.UP, angles.x) * Basis(Vector3.FORWARD, angles.z)
	var shaft := -plane.z * cos(angles.y) + plane.y * sin(angles.y)
	var edge := -plane.z * sin(angles.y) - plane.y * cos(angles.y)
	# The axe has a fixed length. Shorter characters raise their grip and
	# choke up on the haft slightly to clear the floor at full extension.
	var low := smoothstep(0.422, 0.477, pose)
	hands.y += maxf(0.0, 1.0 / human.scale.y - 0.947) * 1.49 * low
	var slash := Transform3D(Basis(edge, shaft, edge.cross(shaft)), hands)

	# Lift clear on the left before returning to guard.
	var recover := smoothstep(LOW_LEFT, 0.808, pose)
	var clear := smoothstep(LOW_LEFT, 0.659, pose) * (1.0 - smoothstep(0.668, 0.793, pose))
	var upright := Transform3D(Basis(Vector3.RIGHT, 2.14) * slash.basis,
			Vector3(-0.07, 1.20, -0.56))
	slash = slash.interpolate_with(upright, recover)
	slash.origin.z -= 0.252 * clear
	# Bring the head up outside the target before turning back into guard.
	var lift := smoothstep(LOW_LEFT, 0.69, pose) * (1.0 - smoothstep(0.73, 0.806, pose))
	slash.origin.x -= 0.022 * lift
	slash.basis = Basis(Vector3.UP, 0.258 * lift - 0.18 * clear) * slash.basis
	human.main_target = grip.interpolate_with(slash, blend)
	var spacing := lerpf(0.353, 0.405, release) - 0.054 * recover - 0.078 * lift
	human.spacing = lerpf(human.spacing, spacing, blend)
	var slide := lerpf(-0.022, -0.058, release) + 0.06 * recover + 0.095 * clear + 0.102 * lift
	slide -= maxf(0.0, 1.0 - human.scale.y) * 0.81 * low * (1.0 - recover)
	human.grip_slide = lerpf(human.grip_slide, slide, blend)


func _cut_key(i: int, t: float, channel: int) -> Vector3:
	var start: Vector3 = BRACED_CUT[i][channel]
	return start.cubic_interpolate(BRACED_CUT[i + 1][channel], BRACED_CUT[maxi(0, i - 1)][channel],
			BRACED_CUT[mini(BRACED_CUT.size() - 1, i + 2)][channel], t)


func _backswing(model, pose: float, step: Vector3) -> Vector3:
	var strength := smoothstep(0.0, 150.0, duration_ms)
	var drive := smoothstep(-0.10, 0.94, pull) * strength
	var turn := smoothstep(0.16, 1.02, pull) * strength
	var lift := smoothstep(0.23, 1.04, pull) * strength
	var human = model.human
	# Wind the pelvis back, then push off the rear leg before the chest opens.
	var hips: Node3D = human.get_node("Hips")
	var yaw := -0.36 * strength * smoothstep(0.04, LOW_POSE, pose) + 0.56 * drive
	hips.rotation.y = yaw * (1.0 - smoothstep(0.21, 0.35, pose))
	var shift := Vector3(-0.045, 0.092, -0.108) * drive * (1.0 - smoothstep(0.175, 0.31, pose))
	human.position += Vector3(shift.x, 0.0, shift.z) * human.scale
	step.x -= shift.y
	var chest_lead := turn * (1.0 - smoothstep(0.19, 0.34, pose))
	# Continue unwinding through the last few degrees of the authored windup.
	var opening := lerpf(0.34, 0.45, smoothstep(0.16, 0.225, pose))
	model.torso.rotation += Vector3(0.25, opening, 0.065) * chest_lead
	model.head.rotation -= Vector3(0.18, opening * 0.72, 0.0) * chest_lead
	model.torso.basis = hips.basis.inverse() * model.torso.basis
	# Lever the haft around the heavy end while the hands come up.
	var lever := lift * (1.0 - smoothstep(0.175, 0.27, pose))
	var grip: Transform3D = human.main_target
	grip.origin -= shift
	grip.origin += Vector3(-0.14, 0.186, 0.122) * lever
	# Roll the haft through the wrists as the load transfers between hands.
	var roll := 0.74 * lift + 0.26 * smoothstep(0.33, 0.57, lift)
	var angle := Vector3(0.064, 0.012, 0.0).lerp(Vector3(0.102, 0.069, 0.0), roll)
	grip.basis = Basis.from_euler(angle * lever) * grip.basis
	human.main_target = grip
	return step


func _rise_from_light(model, pose: float, from_idle := false) -> Vector3:
	var step := _slash.link(model, pose, 0.0, true, true, confirmed)
	if pose < 0.22:
		# The light already has a wide grip. Slide straight to the underhand's
		# loaded spacing instead of closing and reopening the hands.
		var human = model.human
		var loaded := Underhand.CUT_GRIP + 0.14
		var slide: float = (loaded - human.spacing) * 0.5
		human.main_target.origin += human.main_target.basis.y * slide / human.scale
		human.spacing = loaded
		human.grip_slide = Underhand.END_GRIP_OFFSET - loaded
	if rise_frame < 8:
		# Match the low position while the rear foot starts forward.
		var t := inverse_lerp(-LIGHT_LOAD, 8, rise_frame)
		var source := 0.0 if from_idle else draw_source
		step = light.blend_rise(model, step, source, smoothstep(0.0, 1.0, t))
	elif not confirmed and pose > 0.75:
		step = light.blend_rise(model, step, 0.0, 1.0 - smoothstep(0.75, 0.915, pose))
	if deep_draw:
		light.draw_backhand(model, rise_frame + LIGHT_LOAD, steep_cut)
		if steep_cut:
			step = light.steep_backhand(model, step, rise_frame)
	return step


func roll_rear_foot(model, pose: float) -> void:
	if style == Style.LIGHT and not light.heavy_tick and not light_rise:
		return
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	# The stance solver planted both soles. Pivot the rear ankle around the
	# ball of the foot without moving the toes or stretching the shin.
	var push := light.explosive_heavy and not rising and not finish_frame and recovery == 0.0
	var roll := smoothstep(0.292 if push else 0.335, 0.435 if push else 0.47, pose) * (1.0 - smoothstep(LOW_LEFT, 0.72, pose))
	var stride := Vector3.ZERO
	var swivel := 0.0
	var stepping := rising or light_rise or (triple and pose > Underhand.JOIN + Bound.STRIDE_START)
	if finish_frame:
		var landing := Bound.Leap.LAND if leap else Bound.LAND
		var recovery := finish_frame - (landing - Bound.LAND)
		if recovery >= Bound.GUARD_FRAME:
			return
		var stance := Footwork.stance_for(human.equipment)
		model.position.y = -(stance.z + _finish_drop) * human.scale.y
		if drive:
			# Relax the ankle as the knee comes up, then lift the toe for
			# touchdown. The planted foot stays level throughout the strike.
			var ankle_time := smoothstep(8, landing, finish_frame)
			var toe_pitch := sin(TAU * ankle_time) * -0.16
			var lead_foot := rig.find_bone("LeftFoot")
			var level := rig.get_bone_pose_rotation(lead_foot)
			rig.set_bone_pose_rotation(lead_foot, level * Quaternion(Vector3.RIGHT, toe_pitch))
		var delay := 3 if drive else 0
		var land := smoothstep(Bound.TAKEOFF, landing + 3 + delay, finish_frame)
		var reset := smoothstep(63, 78, recovery)
		var lift := (0.082 if leap else 0.045) * sin(PI * land) + 0.09 * sin(PI * reset)
		stride = Vector3(-0.06, 0, -0.435 + 0.105 * land) * (1.0 - reset)
		stride.y = lift
		swivel = 0.48 * (1.0 - reset)
		if two_step:
			# Begin takeoff from the new planted stance. Join the original
			# landing keys while both feet are in the air.
			var airborne := smoothstep(Bound.TAKEOFF, landing - 4, finish_frame)
			stride.z *= airborne
			stride.x *= airborne
			swivel *= airborne
		roll = smoothstep(8, 16, finish_frame) * (1.0 - smoothstep(28, 37 + delay, recovery))
	elif recovery > 0.0:
		roll = 1.0 - smoothstep(0.06, 0.48, recovery)
	elif two_step and rising:
		var rear := smoothstep(0.006, Underhand.SECOND_STEP, pose)
		# Subtract root motion so this foot remains fixed after it lands.
		stride.z = (travelled - stride_length * rear) / human.scale.z
		stride.y = (0.065 if long_step else 0.095) * sin(PI * rear) * smoothstep(0, 0.20, stride_length)
		roll = 1.0 - rear
		if long_step:
			# Push through the ball of the foot without lifting the toes.
			roll += 0.92 * smoothstep(0.285, 0.41, pose) * (1.0 - smoothstep(0.43, 0.57, pose))
			if rise_style == Underhand.Stride.WEIGHTED:
				roll += 0.44 * smoothstep(0.30, 0.415, pose) * (1.0 - smoothstep(0.465, 0.537, pose))
	elif stepping:
		var advance := smoothstep(0.01, Underhand.REAR_PLANT, pose)
		if light_rise:
			if not rising:
				pose = rise_frame * 0.008
			advance = smoothstep(Bound.STRIDE_START, Bound.STRIDE_PLANT, pose)
		elif triple:
			advance = smoothstep(Bound.STRIDE_START, Bound.STRIDE_PLANT, Bound.stride_phase(pose, rising))
		if pose >= 0.715:
			return
		var reset := smoothstep(0.60, 0.715, pose)
		var planted := advance - reset
		var lift := sin(PI * advance) + sin(PI * reset)
		stride = Vector3(-0.06 * planted, 0.105 * lift, -0.435 * planted)
		swivel = 0.48 * planted
		roll = 1.0 - advance
		if light_rise:
			roll *= smoothstep(-LIGHT_LOAD, -4, rise_frame)
	if roll <= 0.0 and stride == Vector3.ZERO and front_lift <= 0.0:
		return
	var toes := rig.find_bone("RightToes")
	var foot := rig.get_bone_parent(toes)
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var hips := rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis
	var ankle := rig.get_bone_global_pose(foot)
	var ball := rig.get_bone_rest(toes).origin
	var pitch := (0.31 if style in [Style.COMPACT, Style.EXTENDED] else 0.39) * roll
	if push:
		pitch += 0.19 * smoothstep(0.422, 0.492, pose) * (1.0 - smoothstep(0.515, 0.55, pose))
	var yaw := ankle.basis.get_euler().y + swivel
	var sole := Basis(Vector3.UP, yaw) if stepping else ankle.basis
	var raised := sole * Basis(Vector3.RIGHT, -pitch)
	var plant := ankle.origin
	# Once the lead foot lands, use its ground height to keep the pivot
	# on the ball of the rear foot as the hip drives past the ankle.
	if stepping or (push and pose >= 0.375):
		var rest := rig.get_bone_global_rest(foot).origin
		var stance := Footwork.stance_for(human.equipment)
		plant = rest + Vector3(stance.x, 0, stance.y) - human.position / human.scale
		if finish_frame:
			plant.y = rest.y + stance.z + _finish_drop
		else:
			plant.y = rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin.y - front_lift
	var target := plant + stride + sole * ball - raised * ball - rig.get_bone_global_pose(thigh).origin
	var leg := Footwork.solve(target, yaw, rig.get_bone_rest(shin).origin.length(),
			rig.get_bone_rest(foot).origin.length())
	rig.set_bone_pose_rotation(thigh, hips.get_rotation_quaternion().inverse() * leg[0])
	rig.set_bone_pose_rotation(shin, leg[1])
	rig.set_bone_pose_rotation(foot, (leg[0] * leg[1]).inverse() * raised.get_rotation_quaternion())
	rig.set_bone_pose_rotation(toes, Quaternion(Vector3.RIGHT, pitch))
