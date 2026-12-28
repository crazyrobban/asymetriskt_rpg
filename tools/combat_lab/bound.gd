extends "res://tools/combat_lab/underhand.gd"
## Triple only. Overlap the footwork with the outgoing cuts before taking
## over the weapon at the crest. Keys use 60 Hz ticks from that moving pose.
const Leap := preload("res://tools/combat_lab/leap.gd")
const RISE_TICKS := 50
const FINISH_TIMES := [100, 150, 215, 215, 230, 840]
const FINISH_PHASES := ["Gather", "Push off", "Bound", "Overhead", "Follow-through", "Recovery"]
const GUARD_FRAME := 94
const TAKEOFF := 15
const LAND := 33
const DISTANCE := 0.39
const CLOSE_GRIP := 0.14
const STRIDE_START := -0.10
const STRIDE_PLANT := 0.175

# Bend under the moving head, then drive the hips ahead of the chest.
# The -1 keys preserve the incoming velocity from the underhand.
# Local pelvis displacement, with positive Y denoting knee compression.
const PELVIS := [
	[-1, Vector3(-0.022, 0.087, -0.42)], [0, Vector3(-0.015, 0.101, -0.42)], [4, Vector3(0.013, 0.154, -0.407)],
	[7, Vector3(0.033, 0.174, -0.383)], [11, Vector3(0.037, 0.096, -0.385)],
	[15, Vector3(0.01, -0.043, -0.425)], [19, Vector3(-0.006, -0.051, -0.41)],
	[24, Vector3(-0.025, -0.052, -0.389)],
	[30, Vector3(-0.044, -0.047, -0.363)], [33, Vector3(-0.055, -0.017, -0.36)], [39, Vector3(-0.087, 0.15, -0.417)],
	[45, Vector3(-0.096, 0.215, -0.445)], [54, Vector3(-0.091, 0.176, -0.434)],
	[64, Vector3(-0.072, 0.119, -0.368)], [77, Vector3(-0.082, 0.061, -0.218)],
	[89, Vector3(-0.005, 0.008, -0.039)], [94, Vector3.ZERO],
]
const HIP_TURN := [[0, -38], [7, -42], [16, -26], [31, 7], [42, 26], [54, 25], [76, 8], [94, 0]]
const CHEST := [
	[-1, Vector3(14, 12.5, 24)], [0, Vector3(16.3, 10.7, 23)], [5, Vector3(28, 1, 21)], [13, Vector3(36, -16, 12)],
	[20, Vector3(40, -21, 6)], [26, Vector3(31, -13, 3)], [32, Vector3(6, 0, 0)],
	[38, Vector3(-28, 12, -3)], [45, Vector3(-50, 20, -7)],
	[54, Vector3(-47, 19, -6)], [66, Vector3(-31, 9, -4)], [84, Vector3(-12, -18, -6)],
]
# Close the diagonal into a vertical cutting plane while the haft is behind
# the shoulder. Keep it there from the crest through the bottom of the cut.
const ELEVATION := [
	[-1, 96.9], [0, 99.6], [4, 108], [11, 119], [18, 132], [24, 137], [28, 129],
	[32, 99], [35, 61], [38, 21], [41, -6], [45, -16], [49, -15.5],
	[56, -13], [66, -4], [78, 20], [92, 23],
]
const HANDLE := [
	[-1, Vector3(0.089, 0.655, -0.017)], [0, Vector3(0.105, 0.653, 0.011)], [4, Vector3(0.146, 0.647, 0.09)],
	[12, Vector3(0.217, 0.646, 0.147)], [20, Vector3(0.228, 0.694, 0.135)],
	[26, Vector3(0.215, 0.748, 0.044)], [31, Vector3(0.15, 0.761, -0.198)],
	[35, Vector3(0.051, 0.622, -0.507)], [39, Vector3(0.061, 0.293, -0.745)],
	[45, Vector3(0.081, 0.072, -0.77)], [51, Vector3(0.073, 0.057, -0.738)],
	[62, Vector3(0.051, 0.137, -0.564)], [74, Vector3(0.102, 0.205, -0.436)],
	[89, Vector3(0.195, 0.229, -0.34)],
]


# Use a single stride curve across the two pose clocks. Before the low
# join, negative values refer to the end of the opening diagonal.
static func stride_phase(pose: float, rising: bool) -> float:
	return pose if rising else minf(pose - JOIN, 0.0)


func link(model, pose: float, pull: float, rising: bool, leap: bool, confirmed: bool) -> Vector3:
	var step := rise(model, pose) if rising else apply(model, pose, pull, true)
	var phase := stride_phase(pose, rising)
	# Bring the crouch forward with the step. The elbows absorb the change
	# in height so the blade still follows the original diagonal.
	var earlier := smoothstep(STRIDE_START, STRIDE_PLANT, phase)
	var original := smoothstep(0, REAR_PLANT, phase)
	var drop := 0.082 * (earlier - original)
	step.x += drop
	model.human.main_target.origin.y += drop
	# Start loading for the jump before the underhand has peaked.
	if rising:
		# Only load the jump after the rising edge lands. On a miss release
		# the forward gather into the original grounded recovery.
		if confirmed:
			step.x += 0.14 * smoothstep(0.45, 0.59, phase)
		if leap:
			# Gather the hips over the feet while keeping the rising blade
			# on its arc. Leave room for the lower elbow to clear the face.
			var brace := 1.0 if confirmed else 1.0 - smoothstep(0.45, 0.61, phase)
			var gather := Leap.GATHER * smoothstep(0.22, 0.37, phase) * brace
			model.human.fixed_grip_roll.x -= deg_to_rad(24) * smoothstep(0.25, 0.37, phase) * brace
			model.human.position.z += gather
			model.human.main_target.origin.z -= gather / model.human.scale.z
	return step


static func bound(frame: int, leap: bool) -> Vector3:
	var landing := Leap.LAND if leap else LAND
	var distance := Leap.DISTANCE if leap else DISTANCE
	var t := clampf(inverse_lerp(TAKEOFF, landing, frame), 0.0, 1.0)
	var seconds := (landing - TAKEOFF) / 60.0
	return Vector3(0, 4.905 * seconds * seconds * t * (1.0 - t), -distance * t)


func finish(model, frame: int, leap: bool, drive: bool) -> Vector3:
	# Return to the same guard as the opener, in the new position.
	var guard := apply(model, 0.0, 0.0, true)
	var landing := Leap.LAND if leap else LAND
	var recovery := frame - (landing - LAND)
	if recovery >= GUARD_FRAME:
		return guard
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var time := frame * 0.01
	var settle := smoothstep(68, GUARD_FRAME, recovery)
	var offset: Vector3 = _sample(Leap.PELVIS if leap else PELVIS, time)
	# Drive keeps the flight and both contacts with the ground on the
	# original clock. Let the hips lead the rib cage and the hands lead
	# the edge, then let each settle at its own rate.
	var upper := time
	var pelvis_time := time
	var hands_time := time
	if drive:
		upper += 0.042 * smoothstep(13, 30, frame) * (1.0 - smoothstep(45, 70, frame))
		pelvis_time += 0.051 * smoothstep(9, 26, frame) * (1.0 - smoothstep(38, 63, frame))
		hands_time = upper + 0.004 * smoothstep(24, 35, frame) * (1.0 - smoothstep(37, 46, frame))
		offset += _sample(Leap.WEIGHT, time)
	var angles: Vector3 = _sample(Leap.CHEST if leap else CHEST, upper)
	if drive:
		angles += _sample(Leap.SETTLE, time)
	var chest := Basis.from_euler(angles * (PI / 180.0))
	chest = chest.slerp(hips.basis * model.torso.basis, settle)
	hips.rotation.y = lerpf(deg_to_rad(_sample(Leap.HIP_TURN if leap else HIP_TURN, pelvis_time)), hips.rotation.y, settle)
	model.torso.basis = hips.basis.inverse() * chest
	var look := 0.84 - 0.30 * smoothstep(33, 45, recovery) * (1.0 - smoothstep(54, 78, recovery))
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), look)
	if drive:
		model.head.rotate_object_local(Vector3.RIGHT, deg_to_rad(_sample(Leap.NOD, time)))
	human.position = Vector3(offset.x, 0, offset.z) * human.scale
	var gather := Leap.GATHER * (1.0 - smoothstep(1, 18, frame)) if leap else 0.0
	human.position.z += gather

	var angle := deg_to_rad(_sample(Leap.ELEVATION if leap else ELEVATION, upper))
	var bank := SLANT * (1.0 - smoothstep(2, 31, frame))
	bank -= deg_to_rad(2.5) * (1.0 - smoothstep(-1, 3, frame))
	var normal := Vector3.RIGHT.rotated(Vector3.FORWARD, bank)
	var shaft := Vector3.FORWARD * cos(angle) + Vector3.UP.rotated(Vector3.FORWARD, bank) * sin(angle)
	var grip := Basis(shaft.cross(normal), shaft, normal)
	# Slide just the upper hand as the blade travels back. The lower palm
	# stays 8 cm from the butt, even when the grip widens in recovery.
	var spacing := lerpf(0.46, CLOSE_GRIP, smoothstep(0, 22, frame))
	spacing = lerpf(spacing, WIDE_GRIP, smoothstep(50, 77, recovery))
	var handle: Vector3 = _sample(Leap.HANDLE if leap else HANDLE, hands_time)
	if drive:
		handle += _sample(Leap.REACH, time)
	handle.z -= gather
	var palms: Vector3 = (handle + shaft * (spacing * 0.5 - HANDLE_ANCHOR)) / human.scale
	human.main_target = Transform3D(grip, centre + palms).interpolate_with(human.main_target, settle)
	# Settle the palms during the gather, then lock both wrists
	# throughout the descent. Release the grip only on the way to guard.
	var release := 1.0 - smoothstep(69, 90, recovery)
	var brace_frame := upper * 100.0 if drive else float(frame)
	var lower := 24.0 + 24.0 * smoothstep(21, 33, brace_frame) if leap else 48.0 * smoothstep(0, 14, frame)
	human.fixed_grip_roll.x -= deg_to_rad(lower) * release
	human.fixed_grip_roll.y += deg_to_rad(55) * smoothstep(0, 20, frame) * release
	human.spacing = spacing
	human.grip_slide = END_GRIP_OFFSET - spacing

	var lead := smoothstep(6, landing, frame)
	var reset := smoothstep(79, GUARD_FRAME, recovery)
	var lift := (0.21 if leap else 0.15) * sin(PI * lead) + 0.085 * sin(PI * reset)
	return Vector3(offset.y, lift, lerpf(-0.116 - 0.105 * lead, guard.z, reset))
