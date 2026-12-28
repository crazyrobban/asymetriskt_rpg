extends "res://tools/combat_lab/braced_slash.gd"
## Lab-only guard and compact right-handed cut. Keep the hands spread
## through the brake so the long axe can come back under control.
const Timing := preload("res://player/attack_timing.gd")
const TIMES := [75, 155, 110, 150, 100, 310]
const IDLE_TICKS := 156
# Two 3.6 s breaths at 60 Hz, in phase with the shared character rig.
const LOW_GUARD_TICKS := 432
# Metres added at the grip midpoint, measured from the end of the light.
# Carry its outgoing velocity into a low draw, then drive the hands out
# before the shaft squares up for the existing rising cut.
const DRAW := [
	[-1, Vector3(-0.013, -0.010, -0.008)], [0, Vector3.ZERO],
	[3, Vector3(0.016, 0.002, 0.039)], [8, Vector3(-0.024, -0.061, 0.129)],
	[14, Vector3(-0.067, -0.098, 0.229)], [20, Vector3(-0.088, -0.049, 0.318)],
	[25, Vector3(-0.074, -0.022, 0.381)], [30, Vector3(-0.052, -0.021, 0.385)],
	[39, Vector3(-0.035, -0.011, 0.147)], [48, Vector3.ZERO], [50, Vector3.ZERO],
]
const MISS_GATHER := 21
const SPACING := 0.64
const LOWER := 0.455
# Load the rear leg before the chest completes its turn. The head keeps
# drifting behind the right shoulder as the pelvis starts to unwind.
const HIP := [[0, -13], [7, -29], [17, -47], [27, -15], [36, 14],
		[46, 26], [53, 27], [65, 15], [80, -8], [91, -13]]
const CHEST := [
	[0, Vector3(-8, -20, -3)], [8, Vector3(-6, -39, -7)],
	[20, Vector3(1, -73, -10)], [26, Vector3(0, -67, -6)],
	[33, Vector3(-8, -31, 3)], [40, Vector3(-20, 20, 6)],
	[48, Vector3(-30, 50, -5)], [54, Vector3(-30, 52, -9)],
	[62, Vector3(-25, 39, -7)], [74, Vector3(-13, 6, 0)],
	[86, Vector3(-8, -17, -2)], [91, Vector3(-8, -20, -3)],
]
# Hip displacement and grip midpoint relative to the torso.
const SHIFT := [
	[0, Vector3(0, -0.02, -0.015)], [12, Vector3(0.086, -0.095, 0.065)],
	[20, Vector3(0.107, -0.141, 0.109)], [31, Vector3(-0.006, -0.051, -0.116)],
	[41, Vector3(-0.074, -0.091, -0.255)], [49, Vector3(-0.108, -0.138, -0.282)],
	[57, Vector3(-0.101, -0.139, -0.245)], [72, Vector3(-0.053, -0.074, -0.09)],
	[88, Vector3(-0.002, -0.021, -0.015)], [91, Vector3(0, -0.02, -0.015)],
]
# Fold the upper arm in, carry the hands around the right shoulder, then
# draw the butt across the belt as the upper hand swings the head through.
const PALMS := [
	[0, Vector3(0.035, 0.286, -0.384)], [9, Vector3(0.151, 0.275, -0.286)],
	[21, Vector3(0.278, 0.394, -0.072)], [27, Vector3(0.352, 0.444, -0.097)],
	[33, Vector3(0.395, 0.464, -0.287)], [37, Vector3(0.199, 0.472, -0.432)],
	[41, Vector3(-0.007, 0.361, -0.488)], [46, Vector3(-0.246, 0.203, -0.44)],
	[53, Vector3(-0.344, 0.167, -0.362)], [61, Vector3(-0.31, 0.164, -0.321)],
	[72, Vector3(-0.15, 0.2, -0.325)], [83, Vector3(0.009, 0.276, -0.381)],
	[91, Vector3(0.035, 0.286, -0.384)],
]
const ELEVATION := [
	[0, 72], [9, 89], [22, 135], [26, 145], [31, 115], [36, 70],
	[41, 29], [46, -4], [51, -19], [56, -23], [64, -13], [74, 30], [84, 66], [91, 72],
]
const BANK := [[0, 56], [12, 58], [24, 57], [35, 53], [45, 50], [57, 55], [70, 61], [83, 60], [91, 56]]

# Compact power cut. Lead with the pelvis, then the shoulders. The shaft
# continues to load on the right while the belt starts to turn left.
const WEIGHTED_TIMES := [75, 205, 110, 150, 100, 310]
const CUT_HIP := [
	[0, -13], [7, -32], [17, -55], [22, -46], [28, -17], [35, 18],
	[42, 34], [48, 32], [53, 27], [65, 15], [80, -8], [91, -13],
]
const CUT_CHEST := [
	[0, Vector3(-8, -20, -3)], [8, Vector3(-8, -43, -7)],
	[21, Vector3(0, -83, -11)], [26, Vector3(1, -77, -9)],
	[32, Vector3(-5, -42, -3)], [38, Vector3(-14, 8, 6)],
	[43, Vector3(-24, 42, 3)], [49, Vector3(-30, 57, -6)],
	[54, Vector3(-30, 52, -9)], [62, Vector3(-25, 39, -7)],
	[74, Vector3(-13, 6, 0)], [86, Vector3(-8, -17, -2)], [91, Vector3(-8, -20, -3)],
]
const CUT_SHIFT := [
	[0, Vector3(0, -0.02, -0.015)], [12, Vector3(0.094, -0.111, 0.080)],
	[20, Vector3(0.125, -0.164, 0.135)], [26, Vector3(0.082, -0.123, 0.064)],
	[33, Vector3(-0.027, -0.057, -0.153)], [42, Vector3(-0.10, -0.119, -0.290)],
	[49, Vector3(-0.118, -0.151, -0.292)], [57, Vector3(-0.101, -0.139, -0.245)],
	[72, Vector3(-0.053, -0.074, -0.09)], [88, Vector3(-0.002, -0.021, -0.015)],
	[91, Vector3(0, -0.02, -0.015)],
]
# Keep the hands off the right shoulder, then pull the butt left across
# the belt. Meet the original low finish for the rising backhand.
const CUT_PALMS := [
	[0, Vector3(0.035, 0.286, -0.384)], [9, Vector3(0.176, 0.269, -0.257)],
	[21, Vector3(0.305, 0.363, -0.018)], [27, Vector3(0.371, 0.391, -0.038)],
	[32, Vector3(0.420, 0.422, -0.196)], [36, Vector3(0.254, 0.421, -0.362)],
	[41, Vector3(-0.062, 0.347, -0.465)], [46, Vector3(-0.283, 0.206, -0.429)],
	[53, Vector3(-0.344, 0.167, -0.362)], [61, Vector3(-0.31, 0.164, -0.321)],
	[72, Vector3(-0.15, 0.2, -0.325)], [83, Vector3(0.009, 0.276, -0.381)],
	[91, Vector3(0.035, 0.286, -0.384)],
]
const CUT_ELEVATION := [
	[0, 72], [9, 94], [22, 143], [26, 154], [30, 139], [35, 88],
	[41, 30], [46, -4], [51, -19], [56, -23], [64, -13], [74, 30], [84, 66], [91, 72],
]
const CUT_BANK := [
	[0, 56], [12, 65], [24, 66], [34, 65], [42, 61], [49, 54],
	[57, 55], [70, 61], [83, 60], [91, 56],
]

# Unwind the hips earlier under the weighted cut's shoulder turn. Keep the
# hands travelling back past the end of windup while the feet stay planted.
const EXPLOSIVE_TIMES := [75, 245, 95, 125, 100, 310]
const DRIVE_HIP := [
	[0, -13], [7, -34], [15, -55], [20, -46], [24, -30], [28, -12],
	[35, 20], [42, 34], [48, 32], [53, 27], [65, 15], [80, -8], [91, -13],
]
const DRIVE_PALMS := [
	[0, Vector3(0.035, 0.286, -0.384)], [9, Vector3(0.176, 0.269, -0.257)],
	[21, Vector3(0.305, 0.363, 0.012)], [27, Vector3(0.387, 0.391, 0.003)],
	[32, Vector3(0.437, 0.422, -0.172)], [36, Vector3(0.269, 0.421, -0.342)],
	[41, Vector3(-0.062, 0.347, -0.465)], [46, Vector3(-0.283, 0.206, -0.429)],
	[53, Vector3(-0.344, 0.167, -0.362)], [61, Vector3(-0.31, 0.164, -0.321)],
	[72, Vector3(-0.15, 0.2, -0.325)], [83, Vector3(0.009, 0.276, -0.381)],
	[91, Vector3(0.035, 0.286, -0.384)],
]
const DRIVE_ELEVATION := [
	[0, 72], [9, 94], [21, 143], [26, 158], [30, 141], [35, 94], [38, 63],
	[41, 30.5], [46, -4], [51, -19], [56, -23], [64, -13], [74, 30], [84, 66], [91, 72],
]

enum Cut { ORIGINAL, WEIGHTED, EXPLOSIVE }
const CUT_TIMES := [TIMES, WEIGHTED_TIMES, EXPLOSIVE_TIMES]
const HIP_TRACKS := [HIP, CUT_HIP, DRIVE_HIP]
const HAND_TRACKS := [PALMS, CUT_PALMS, DRIVE_PALMS]
const SHAFT_TRACKS := [ELEVATION, CUT_ELEVATION, DRIVE_ELEVATION]

var style := Cut.ORIGINAL
var weighted: bool:
	get: return style != Cut.ORIGINAL
var low_guard := false
var idle_ticks: int:
	get: return LOW_GUARD_TICKS if low_guard else IDLE_TICKS
var contact_pose := -1.0
var resistance := 0.0
var heavy_tick := 0
var frame := 0
var refined := false
var hit_tick := 0
var light_timing: Timing


func chain_heavy(tick: int, contact: int, timing: Timing) -> void:
	hit_tick = contact
	light_timing = timing
	if contact < 0:
		heavy_tick = tick + MISS_GATHER
		return
	# A glancing hit carries farther across the body and needs more time
	# to redirect. The heavy keeps its full preparation and windup.
	heavy_tick = tick + roundi(lerpf(24.0, 12.0, resistance))


func source_pose() -> float:
	if hit_tick < 0:
		return Timing.Blade.FOLLOW
	var progress := minf(1.0, frame * 1000.0 / (60.0 * light_timing.total_ms))
	return minf(maxf(0.54, contact_pose), light_timing.pose_at(progress))


func link_heavy(model, pose: float, pull: float) -> Vector3:
	var returning := pose > 0.72
	var weight := smoothstep(hit_tick + 3, heavy_tick + 8, frame)
	var missed := hit_tick < 0 and not returning
	var t := clampf(1.0 + float(frame - heavy_tick - 8) / (MISS_GATHER + 8), 0.0, 1.0)
	if missed:
		weight = smoothstep(0.0, 1.0, t)
	if returning:
		weight = 1.0 - smoothstep(0.72, 0.915, pose)
	if weight >= 1.0:
		return apply(model, pose, pull, true)
	var source := 0.0
	if not returning:
		# Keep the actual compression under the blend. The light never
		# plays its return to guard on the way into the heavy.
		source = source_pose()
		if missed:
			# Ease out the last few degrees of the cut as the knees settle.
			source += 0.022 * (1.0 - exp(-10.0 * t))
	var light_step := cut(model, source, 0)
	return _blend_heavy(model, pose, pull, light_step, weight, missed, t)


# Keep breathing and shifting until the hips take the load. Finish
# the hand slide before the slow pull, then use the exact end-grip cut.
func from_guard(model, pose: float, pull: float, idle_tick: int, recover_from := 0.72) -> Vector3:
	const JOIN := 0.165
	if pose >= JOIN and pose <= recover_from:
		return apply(model, pose, pull, true)
	var guard := cut(model, 0.0, idle_tick)
	if pose > recover_from:
		var finish := 1.0 - smoothstep(recover_from, 0.915, pose)
		return _blend_heavy(model, pose, pull, guard, finish)
	var t := pose / JOIN
	return _blend_heavy(model, pose, pull, guard, smoothstep(0, 0.88, t), false, t, true)


func _blend_heavy(model, pose: float, pull: float, light_step: Vector3, weight: float,
		missed := false, t := 0.0, opening := false) -> Vector3:
	var returning := pose > 0.72
	if weight <= 0.0:
		return light_step
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var pelvis := hips.quaternion
	var chest: Quaternion = pelvis * model.torso.quaternion
	var head: Quaternion = model.head.quaternion
	var shift: Vector3 = human.position
	var grip: Transform3D = human.main_target
	var roll: Vector2 = human.fixed_grip_roll
	var step := apply(model, pose, pull, true)
	var draw: Quaternion = hips.quaternion * model.torso.quaternion
	var lead := weight + 0.44 * weight * (1.0 - weight) if not returning else weight
	var hands := weight
	var shaft := weight
	var slide := weight
	if opening:
		lead = smoothstep(0, 0.71, t)
		hands = smoothstep(0.02, 0.92, t)
		# The guard already has a turned pelvis. Keep winding from
		# that angle instead of unwinding towards the old first key.
		shaft = 1.0 - pow(1.0 - smoothstep(0.025, 1.0, t), 1.60)
		slide = smoothstep(0.11, 0.95, t)
	if missed:
		# Turn the pelvis first. Draw the haft inward while the weight of the
		# head keeps it low on the left. Keep leverage until the head follows.
		lead = smoothstep(0.0, 0.84, t)
		hands = smoothstep(0.0, 0.93, t)
		shaft = smoothstep(0.12, 1.0, t)
		slide = smoothstep(0.25, 0.96, t)
	hips.quaternion = pelvis.slerp(hips.quaternion, lead)
	if opening:
		var load := sin(PI * pow(t, 0.72)) ** 2
		hips.quaternion *= Quaternion(Vector3.UP, -0.215 * load)
		light_step.x += 0.052 * smoothstep(0.0, 0.39, t)
	var curve := sin(PI * t) ** 2 if missed else 0.0
	if missed:
		hips.quaternion *= Quaternion(Vector3.UP, -0.10 * curve)
	model.torso.quaternion = hips.quaternion.inverse() * chest.slerp(draw, weight)
	model.head.quaternion = head.slerp(model.head.quaternion, weight)
	human.position = shift.lerp(human.position, lead)
	# Blend the shaft before solving both hands. The lower hand seats
	# near the butt while the upper hand comes down to the wide heavy grip.
	var target := grip.interpolate_with(human.main_target, shaft)
	if opening or missed:
		target.origin = grip.origin.lerp(human.main_target.origin, hands)
	if missed:
		target.origin += Vector3(0.025, 0.005, 0.125) * curve / human.scale
		target.basis = Basis(Vector3.RIGHT, -0.21 * curve * t) * target.basis
		light_step.x += 0.028 * sin(PI * minf(t * 1.6, 1.0)) ** 2
	human.main_target = target
	human.fixed_grip_roll = roll.lerp(human.fixed_grip_roll, shaft)
	human.spacing = lerpf(SPACING, WIDE_GRIP, slide)
	human.grip_slide = lerpf(LOWER, END_GRIP_OFFSET, slide) - human.spacing
	return light_step.lerp(step, lead)


# The hips reverse while the axe is still travelling back. Move the
# shared handle target so both wrists stay braced around the same shaft.
func draw_backhand(model, frame: int, steep: bool) -> void:
	if frame >= 48:
		return
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var pelvis := smoothstep(0, 17, frame) * (1.0 - smoothstep(17, 40, frame))
	var chest := smoothstep(1, 21, frame) * (1.0 - smoothstep(21, 44, frame))
	var axe := smoothstep(2, 23, frame) * (1.0 - smoothstep(23, 48, frame))
	var twist: Basis = Basis(Vector3.UP, 0.18 * chest) * hips.basis * model.torso.basis
	hips.rotation.y += 0.15 * pelvis
	model.torso.basis = hips.basis.inverse() * twist
	var shift := Vector3(0.075, 0, 0.34 if steep else 0.18) * chest
	human.position += shift
	var draw: Vector3 = _sample(DRAW, frame * 0.01)
	human.main_target.origin += (draw - shift) / human.scale
	# Pivot near the head to lift the butt clear of the hip while
	# keeping both palms on one rigid handle.
	# A steeper backhand folds in beside the leg instead of circling wide.
	var sweep := 0.34 if steep else 0.58
	if steep:
		human.main_target.origin.z += 0.155 * axe / human.scale.z
	var grip: Basis = Basis(Vector3.UP, sweep * axe) * human.main_target.basis
	var tilt := Basis(grip.y.cross(Vector3.DOWN).normalized(), (0.11 if steep else 0.17) * axe)
	human.main_target.basis = tilt * grip
	human.main_target.origin += (grip.y - human.main_target.basis.y) * 1.24 / human.scale


# Ticks relative to the underhand start. Sink during the rear step,
# then raise the hips ahead of the hands. Meet the original high finish.
func steep_backhand(model, step: Vector3, tick: int) -> Vector3:
	if tick <= 5 or tick >= 50:
		return step
	var human = model.human
	var compression := smoothstep(5, 11, tick) * (1.0 - smoothstep(11, 18, tick))
	var drive := smoothstep(11, 23, tick) * (1.0 - smoothstep(23, 38, tick))
	var lift := 0.11 * drive - 0.035 * compression
	step.x -= lift
	var straighten := smoothstep(13, 30, tick) * (1.0 - smoothstep(30, 43, tick))
	model.torso.basis *= Basis(Vector3.RIGHT, 0.16 * straighten)

	# Raise the butt while the head trails. Rotate the edge and the
	# two hand targets together into the steeper cutting plane.
	var lag := smoothstep(12, 22, tick) * (1.0 - smoothstep(23, 34, tick))
	var rising := smoothstep(16, 29, tick) * (1.0 - smoothstep(29, 39, tick))
	var plane := smoothstep(15, 33, tick) * (1.0 - smoothstep(41, 50, tick))
	var grip: Basis = human.main_target.basis
	var tilt := Basis(Vector3.BACK, deg_to_rad(15.0) * plane)
	var trail := Basis(grip.y.cross(Vector3.DOWN).normalized(), 0.11 * lag)
	var next := tilt * trail * grip
	var lever: float = END_GRIP_OFFSET - human.spacing * 0.5 + 0.91
	var offset := (grip.y - next.y) * lever
	offset.z += 0.10 * smoothstep(22, 33, tick) * (1.0 - smoothstep(34, 39, tick))
	offset.y += 0.16 * rising - lift * human.scale.y
	# Move the head toward the centreline on both sides of contact.
	# The pivot height is in rig space, measured in metres.
	var height: float = human.main_target.origin.y * human.scale.y + grip.y.y * lever
	offset.x += (1.53 - height) * 0.31 * plane
	human.main_target.basis = next
	human.main_target.origin += offset / human.scale
	return step


# Crossfade the body and shaft targets before solving the arms. The lower
# palm travels to the butt while the existing underhand loads the rear leg.
func blend_rise(model, step: Vector3, source: float, weight: float) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var pelvis := hips.quaternion
	var chest: Quaternion = pelvis * model.torso.quaternion
	var head: Quaternion = model.head.quaternion
	var shift: Vector3 = human.position
	var grip: Transform3D = human.main_target
	var roll: Vector2 = human.fixed_grip_roll
	var spacing: float = human.spacing
	var lower: float = spacing + human.grip_slide
	hips.quaternion = Quaternion.IDENTITY
	var start := cut(model, source, 0)
	var lead := weight + 0.4 * weight * (1.0 - weight) if source > 0.0 else weight
	var body: Quaternion = hips.quaternion * model.torso.quaternion
	hips.quaternion = hips.quaternion.slerp(pelvis, lead)
	model.torso.quaternion = hips.quaternion.inverse() * body.slerp(chest, weight)
	model.head.quaternion = model.head.quaternion.slerp(head, weight)
	human.position = human.position.lerp(shift, lead)
	human.main_target = human.main_target.interpolate_with(grip, weight)
	human.fixed_grip_roll = human.fixed_grip_roll.lerp(roll, weight)
	human.spacing = lerpf(SPACING, spacing, weight)
	human.grip_slide = lerpf(LOWER, lower, weight) - human.spacing
	return start.lerp(step, lead)


# At zero resistance the original cut still carries through.
# Sample the shaft and body independently, then return directly to guard
# so the arrested edge never has to catch up with the missed swing.
func _motion(keys: Array, pose: float, body := false):
	if contact_pose < 0.0 or pose < contact_pose or resistance <= 0.0:
		return _sample(keys, pose)
	var travel := maxf(0.0, pose - contact_pose)
	# Pose units along the cut. Allow the torso to turn about ten times
	# farther along the curve than the haft at full resistance.
	var limit := 0.044 if body else 0.0035
	var decay := 0.044 if body else 0.014
	var stopped := contact_pose + limit * (1.0 - exp(-travel / decay))
	# Let a yielding target take a little more of the crossing arc, then
	# ease back into recoil. A fully resistant target still checks the edge.
	if weighted and not body:
		var give := (1.0 - resistance) * 0.024
		stopped += give * (1.0 - exp(-travel / 0.019)) * (1.0 - 0.55 * smoothstep(0.04, 0.115, travel))
	var recover := smoothstep(maxf(0.50, contact_pose + 0.045), 0.91, pose)
	var braked = lerp(_sample(keys, stopped), _sample(keys, 0.0), recover)
	var carry := pow(1.0 - resistance, 2.5)
	return lerp(braked, _sample(keys, pose), carry)


func cut(model, pose: float, idle_tick: int) -> Vector3:
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var hips: Node3D = human.get_node("Hips")
	# Preserve the current breathing pose on input and ease it out as
	# the weight shifts. The feet stay planted throughout.
	var phase := TAU * idle_tick / idle_ticks
	var idle := 1.0 - smoothstep(0.0, 0.17, pose)
	var breath := sin(phase) * idle
	var sway := (sin(phase) + 0.25 * sin(2.0 * phase)) * idle
	# Keep the existing attack keys. The guard fades out during preparation
	# and settles back in as the weapon returns from the cut.
	var guard := idle + smoothstep(0.71, 0.91, pose) if low_guard else 0.0
	var carry := Vector3.ZERO
	var hands := Vector3.ZERO
	var roll := 0.0
	var elevation := 0.0
	var follow := sway
	if low_guard:
		# Transfer pressure between the feet over two breaths. Start at the
		# neutral pose so recovery and the beginning of the loop match.
		var settle := (1.0 - cos(phase)) * 0.5 * idle
		sway = sin(phase) * idle
		breath = (0.72 * sin(2.0 * phase) + 0.14 * sin(4.0 * phase)) * idle
		follow = (sin(phase - 0.18) + sin(0.18)) * idle
		carry = Vector3(-0.016 * guard, -0.042 * guard, -0.024 * guard - 0.025 * settle)
		hands = Vector3(0.004, -0.084, 0.066) * guard
		hands += Vector3(-0.009 * sway + 0.003 * follow, 0.005 * settle, 0.012 * settle)
		roll = 14.0 * guard + 0.75 * settle
		elevation = 8.0 * guard - 0.85 * settle
	var offset: Vector3 = _motion(CUT_SHIFT if weighted else SHIFT, pose, true)
	offset += Vector3(0.019 * sway, 0.011 * breath, -0.009 * sway)
	var angles: Vector3 = _motion(CUT_CHEST if weighted else CHEST, pose, true)
	angles += Vector3(1.7 * breath, -2.0 * sway, 0.7 * breath)
	angles += Vector3(-3.0, -5.0, 1.0) * guard
	var chest := Basis.from_euler(angles * (PI / 180.0))
	hips.rotation.y = deg_to_rad(_motion(HIP_TRACKS[style], pose, true) - 1.5 * sway - 3.0 * guard)
	model.torso.basis = hips.basis.inverse() * chest
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), 0.83)
	human.position = Vector3(offset.x + carry.x, 0, offset.z + carry.z) * human.scale

	var angle := deg_to_rad(_motion(SHAFT_TRACKS[style], pose) + 1.25 * follow + elevation)
	var bank := deg_to_rad(_motion(CUT_BANK if weighted else BANK, pose) + 0.9 * breath + roll)
	var normal := Vector3.RIGHT.rotated(Vector3.FORWARD, bank)
	var shaft := Vector3.FORWARD * cos(angle) + Vector3.UP.rotated(Vector3.FORWARD, bank) * sin(angle)
	var grip := Basis(shaft.cross(normal), shaft, normal)
	var palms: Vector3 = _motion(HAND_TRACKS[style], pose) + Vector3(0.009 * sway, 0.009 * breath, -0.006 * breath)
	if contact_pose >= 0.0 and pose >= contact_pose and resistance > 0.0:
		# Counter the pelvis travel in the hand targets. The same two-hand
		# IK solver now folds the elbows while the torso continues forward.
		palms += _motion(CUT_SHIFT if weighted else SHIFT, pose) - offset
	human.main_target = Transform3D(grip, centre + (palms + hands) / human.scale)
	human.spacing = SPACING
	if refined and style == Cut.EXPLOSIVE:
		# Rotate around the lower palm. The upper hand draws the head back,
		# then slides in as the hips unwind, without bringing the fists together.
		var load := smoothstep(0, 0.16, pose)
		var brake := smoothstep(0.52, 0.71, pose)
		var close := smoothstep(0.235, 0.43, pose)
		var spread := load * (0.084 - 0.058 * close) * (1.0 - brake)
		var arc := load * (1.0 - smoothstep(0.24, 0.39, pose))
		human.spacing += spread
		human.main_target.origin += (shaft * (0.5 * spread) + Vector3(0.035, 0, 0.055) * arc) / human.scale
	human.grip_slide = LOWER - human.spacing
	human.fixed_grip_roll = Vector2(7, 12) * (PI / 180.0)
	return Vector3(-offset.y - carry.y, 0, 0)
