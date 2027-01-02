extends RefCounted
## Shared by the regulars, the local visitor and the other visitors' avatars.
## Coordinates below are in metres relative to the chair or the actor.

const Model := preload("res://player/class_model.gd")
const Grip := preload("res://player/grip_solver.gd")
const HANDLE := Vector3(0.144, 0.107, 0.0)
const SIP_TIME := 2.4


static func sit(actor: Model, delta: float, phase: float, look := 0.0, lean := 0.0,
		gesture := 0.0, sip := 0.0, entry := 0.0, seat_height := 0.486) -> void:
	var human := actor.human
	var scale_y := human.scale.y
	# Keep the hips on the cushion and solve each knee height from the
	# remaining drop to the floor. A tall patron stretches one foot forward.
	var hips := seat_height + 0.092 * scale_y
	# Ease onto the cushion without lifting the feet or sliding through the table.
	hips = lerpf(hips, 0.914 * scale_y, 0.67 * entry)
	lean += 0.97 * entry
	actor.position.y = hips - 0.914 * scale_y
	actor.gait = 0.0
	actor.crouch = 0.0
	human.get_node("Hips").rotation = Vector3.ZERO
	human.main_target = Transform3D.IDENTITY
	human.left_target = Transform3D.IDENTITY
	human.spacing = 0.0
	var spread := 0.16 if actor.appearance.gender == "Female" else 0.25
	for side: int in [-1, 1]:
		var thigh := actor.left_thigh if side < 0 else actor.right_thigh
		var shin := actor.left_shin if side < 0 else actor.right_shin
		var leg := "Left" if side < 0 else "Right"
		var stretch := 0.17 * side + 0.045
		var drop := hips / scale_y - 0.092 - 0.425 * cos(stretch)
		var angle := acos(clampf(drop / 0.397, -1.0, 1.0))
		thigh.rotation = Vector3(angle, -side * spread, 0.0)
		shin.rotation = Vector3(stretch - angle, 0.0, 0.0)
		human.get_node(leg + "Foot").rotation = Vector3(-stretch, 0.0, 0.0)
		human.get_node(leg + "Toes").rotation = Vector3.ZERO
	var wave := sin(phase)
	actor.torso.rotation = Vector3(-0.078 - 0.16 * lean + 0.018 * wave, 0.22 * look, -0.02 * wave)
	actor.head.rotation = Vector3(-0.05 - 0.18 * lean + 0.04 * wave + 0.36 * sip,
			0.78 * look, 0.036 * sin(phase * 0.5))
	actor.left_arm.rotation = Vector3(0.25 + gesture * 0.13, -0.34, -0.05)
	actor.left_forearm.rotation = Vector3(0.82 + gesture * 1.07, -0.14 - 0.24 * gesture, 0.06)
	actor.left_hand.rotation = Vector3(0.04, -0.53 - 1.24 * gesture, -0.04)
	actor.right_arm.rotation = Vector3(0.21, 0.26, 0.06)
	actor.right_forearm.rotation = Vector3(0.93, 0.22, -0.08)
	actor.right_hand.rotation = Vector3(0.09, 0.97, 0.04)
	human.pose_details(1.0, 0.0)
	human.blink(delta)
	human.apply_pose(0.006 * wave)
	human.shape_knees()
	human.hair_motion.advance(delta, 0.0)


static func sip_weight(t: float) -> float:
	return smoothstep(0.04, 0.88, t) * (1.0 - smoothstep(1.53, 2.01, t))


static func hold(actor: Model, mug: Node3D, sitting: bool, t: float, on_table := false, entry := 0.0) -> void:
	# IK uses unscaled bones while the vessel and handle stay the same size
	# for a short Mage and a tall Warrior. Rotate about the rim at the mouth.
	var human := actor.human
	var rig := human.skeleton
	var skull := rig.get_bone_global_pose(rig.find_bone("Head"))
	var scale := human.scale
	var up := sip_weight(t)
	var mouth := (skull * Vector3(0.0, 0.086, -0.131)) * scale
	var tilt := smoothstep(0.69, 1.49, t) * (1.0 - smoothstep(1.54, 1.96, t))
	var toss := smoothstep(1.99, SIP_TIME + 0.06, t) if not on_table else 0.0
	var turn := Basis(Vector3.FORWARD, 0.86 * toss) * Basis(Vector3.RIGHT, 0.16 * up + 1.03 * tilt)
	var rest := Vector3(0.18, 1.101, -0.396) * scale
	if sitting:
		rest = Vector3(0.16, 0.84 + entry * 0.21 - actor.position.y, -0.461 + 0.084 * entry)
	if on_table:
		rest = Vector3(0.155, 0.789 - actor.position.y, -0.534)
	var base := rest.lerp(mouth - turn * Vector3(0, 0.209, 0.084), up)
	base.y += 0.11 * sin(PI * up)
	if not on_table:
		# Draw the elbow across the chest, then sweep out and away from the table.
		var coil := smoothstep(1.58, 2.01, t) * (1.0 - toss)
		base += Vector3(-0.15, 0.06, -0.035) * coil
		base += Vector3(0.46, 0.12, 0.52) * toss
	var handle := (base + turn * HANDLE) / scale
	var axis := -turn.y if human.reverse_grip else turn.y
	Grip.fit(human, Grip.frame(handle, axis, -turn.z), false, 0.0)
	var palm := rig.get_bone_global_pose(rig.find_bone("RightHand"))
	var grip := (palm * human.grip_offset(1.0)) * scale
	if not on_table or up > 0.0:
		base = base.lerp(grip - turn * HANDLE, minf(up * 6.0, 1.0) if on_table else 1.0)
	mug.global_transform = actor.global_transform * Transform3D(turn, base)
	var hand := rig.get_node("Hands") as MeshInstance3D
	if not hand.visible:
		hand = rig.get_node("Gloves")
	hand.set_blend_shape_value(hand.find_blend_shape_by_name("Relax_Right"), 0.0)
	hand.set_blend_shape_value(hand.find_blend_shape_by_name("Clench_Right"), 0.72)
