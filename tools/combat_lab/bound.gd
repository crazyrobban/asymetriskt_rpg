extends "res://tools/combat_lab/underhand.gd"
## Third swing only. The first 50 ticks of the rising attack are shared with
## the two-hit combo. Key times below are 60 Hz ticks from that moving pose.
const RISE_TICKS := 50
const FINISH_TIMES := [150, 135, 180, 215, 230, 840]
const FINISH_PHASES := ["Gather", "Push off", "Bound", "Overhead", "Follow-through", "Recovery"]
const GUARD_FRAME := 94
const TAKEOFF := 17
const LAND := 33
const DISTANCE := 0.33

# Bend under the moving head, then drive the hips ahead of the chest.
# The -1 keys preserve the incoming velocity from the underhand.
# Local pelvis displacement, with positive Y denoting knee compression.
const PELVIS := [
	[-1, Vector3(-0.022, 0.001, -0.42)], [0, Vector3(-0.015, 0.005, -0.42)], [4, Vector3(0.013, 0.044, -0.394)],
	[10, Vector3(0.031, 0.142, -0.342)], [13, Vector3(0.023, 0.108, -0.337)],
	[17, Vector3(0.005, -0.035, -0.363)], [24, Vector3(-0.021, -0.044, -0.365)],
	[33, Vector3(-0.055, -0.013, -0.34)], [39, Vector3(-0.087, 0.129, -0.408)],
	[45, Vector3(-0.096, 0.189, -0.443)], [54, Vector3(-0.091, 0.166, -0.434)],
	[64, Vector3(-0.072, 0.119, -0.368)], [77, Vector3(-0.082, 0.061, -0.218)],
	[89, Vector3(-0.005, 0.008, -0.039)], [94, Vector3.ZERO],
]
const HIP_TURN := [[0, -38], [11, -42], [18, -28], [31, 7], [42, 26], [54, 25], [76, 8], [94, 0]]
const CHEST := [
	[-1, Vector3(14, 12.5, 24)], [0, Vector3(16.3, 10.7, 23)], [5, Vector3(25, 1, 21)], [13, Vector3(29, -16, 12)],
	[20, Vector3(33, -21, 6)], [26, Vector3(26, -13, 3)], [32, Vector3(5, 0, 0)],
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
	[45, Vector3(0.081, 0.049, -0.77)], [51, Vector3(0.073, 0.057, -0.738)],
	[62, Vector3(0.051, 0.137, -0.564)], [74, Vector3(0.102, 0.205, -0.436)],
	[89, Vector3(0.195, 0.229, -0.34)],
]


static func flight(frame: int) -> float:
	return clampf(inverse_lerp(TAKEOFF, LAND, frame), 0.0, 1.0)


static func bound(frame: int) -> Vector3:
	var t := flight(frame)
	var seconds := (LAND - TAKEOFF) / 60.0
	return Vector3(0, 4.905 * seconds * seconds * t * (1.0 - t), -DISTANCE * t)


func finish(model, frame: int) -> Vector3:
	# Return to the same guard as the opener, in the new position.
	var guard := apply(model, 0.0, 0.0, true)
	if frame >= GUARD_FRAME:
		return guard
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var time := frame * 0.01
	var settle := smoothstep(68, GUARD_FRAME, frame)
	var offset: Vector3 = _sample(PELVIS, time)
	var chest := Basis.from_euler(_sample(CHEST, time) * (PI / 180.0))
	chest = chest.slerp(hips.basis * model.torso.basis, settle)
	hips.rotation.y = lerpf(deg_to_rad(_sample(HIP_TURN, time)), hips.rotation.y, settle)
	model.torso.basis = hips.basis.inverse() * chest
	var look := 0.84 - 0.30 * smoothstep(33, 45, frame) * (1.0 - smoothstep(54, 78, frame))
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion().inverse(), look)
	human.position = Vector3(offset.x, 0, offset.z) * human.scale

	var angle := deg_to_rad(_sample(ELEVATION, time))
	var bank := SLANT * (1.0 - smoothstep(2, 31, frame))
	bank -= deg_to_rad(2.5) * (1.0 - smoothstep(-1, 3, frame))
	var normal := Vector3.RIGHT.rotated(Vector3.FORWARD, bank)
	var shaft := Vector3.FORWARD * cos(angle) + Vector3.UP.rotated(Vector3.FORWARD, bank) * sin(angle)
	var grip := Basis(shaft.cross(normal), shaft, normal)
	var spacing := 0.46 - 0.10 * smoothstep(25, 40, frame) + 0.14 * smoothstep(49, 72, frame)
	var palms: Vector3 = (_sample(HANDLE, time) + shaft * (spacing * 0.5 - HANDLE_ANCHOR)) / human.scale
	human.main_target = Transform3D(grip, centre + palms).interpolate_with(human.main_target, settle)
	# Settle the palms during the gather, then lock both wrists
	# throughout the descent. Release the grip only on the way to guard.
	var brace := smoothstep(0, 14, frame) * (1.0 - smoothstep(69, 90, frame))
	human.fixed_grip_roll += Vector2(-48, 30) * (PI / 180.0) * brace
	human.spacing = spacing
	human.grip_slide = END_GRIP_OFFSET - spacing

	var lead := smoothstep(14, 32, frame)
	var reset := smoothstep(79, GUARD_FRAME, frame)
	var lift := 0.115 * sin(PI * lead) + 0.085 * sin(PI * reset)
	return Vector3(offset.y, lift, lerpf(-0.116 - 0.105 * lead, guard.z, reset))
