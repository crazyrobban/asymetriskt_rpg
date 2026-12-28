extends RefCounted
## Lab-only shove from either guard. The shaft between the palms pushes
## the opponent. The axe head and the butt do not score a cutting hit.
const Light := preload("res://tools/combat_lab/light_attack.gd")
const Footwork := preload("res://player/footwork.gd")
const TOTAL := 48
const DRIVE := 11
const EXTEND := 21
const RESET := 28
const TAKEOFF := 24
const LAND := 37
# The lower hop releases the lead toes last and lands the rear foot first.
const RELEASE := 26
const CATCH := 35
const SETTLE := 40
const CENTRE := Light.SPACING * 0.5 - Light.LOWER
const SPAN := Light.SPACING * 0.5 - 0.06
const RADIUS := 0.03

var power := false
var push_off := false
var frame := -1
var contact := -1
var resistance := 0.0
var depth := 0.0
var compression := 0.0


func start(powered: bool, use_legs: bool) -> void:
	power = powered
	push_off = powered and use_legs
	frame = 0
	contact = -1
	resistance = 0.0
	compression = 0.0


func duration() -> int:
	return TOTAL


func travel() -> Vector3:
	return retreat() if hopping() else Vector3.ZERO


func push_distance() -> float:
	return 0.66


func phase() -> String:
	if frame < DRIVE:
		return "Brace"
	if frame <= EXTEND:
		return "Shaft bash"
	if hopping():
		if push_off:
			if frame < RELEASE:
				return "Push off"
			if frame < CATCH:
				return "Low hop"
			return "Rear foot lands" if frame < SETTLE else "Settle"
		if frame < TAKEOFF:
			return "Push off"
		return "Hop back" if frame < LAND else "Land"
	if frame < RESET:
		return "Absorb"
	return "Recover"


func hopping() -> bool:
	return power and contact >= 0


func retreat_distance() -> float:
	return lerpf(0.30, 0.46, resistance)


func retreat() -> Vector3:
	if push_off:
		# The rear foot reaches back before the front toes release.
		var air := clampf(float(frame - RELEASE) / (CATCH - RELEASE), 0.0, 1.0)
		return Vector3(0, 0.112 * air * (1.0 - air), retreat_distance() * smoothstep(23, CATCH, frame))
	var t := clampf(float(frame - TAKEOFF) / (LAND - TAKEOFF), 0.0, 1.0)
	return Vector3(0, 0.26 * t * (1.0 - t), retreat_distance() * t)


func _push_step(human, step: Vector3, reset: float) -> Vector3:
	# Sink into the plant, then extend through the lead knee. Let the
	# hips ride over the catching foot before settling back into guard.
	var load_leg := smoothstep(maxi(contact, 16), 22, frame) * (1.0 - smoothstep(21, RELEASE, frame))
	var extend := smoothstep(21, RELEASE, frame) * (1.0 - smoothstep(RELEASE, CATCH, frame))
	var absorb := smoothstep(CATCH - 1, SETTLE - 1, frame) * (1.0 - smoothstep(SETTLE - 1, TOTAL, frame))
	step.x += 0.068 * load_leg - 0.055 * extend + 0.087 * absorb
	# Lead ankle travels independently of the rear foot. Cancel root
	# travel while planted, then tuck the front foot in after push-off.
	var tuck := sin(PI * reset) * (1.0 - smoothstep(30, SETTLE, frame))
	step.z += (retreat_distance() * reset - retreat().z + 0.125 * tuck) / human.scale.z
	human.position.z += (0.17 * smoothstep(19, 30, frame) * (1.0 - smoothstep(30, 42, frame))
			+ 0.06 * absorb) * human.scale.z
	return step


func roll_feet(human) -> void:
	if not push_off or not hopping() or frame <= 21 or frame >= SETTLE:
		return
	var rig: Skeleton3D = human.skeleton
	var roll := smoothstep(21, RELEASE, frame) * (1.0 - smoothstep(RELEASE, SETTLE, frame))
	var reach := smoothstep(21, RELEASE, frame) * (1.0 - smoothstep(RELEASE, CATCH, frame))
	_roll_foot(rig, "Left", -0.43 * roll, 0.0)
	_roll_foot(rig, "Right", -0.13 * reach, 0.016 * reach)


# Roll the heel around the ball of the foot without dragging the toes.
# Solve again from the posed hip so the pivot also works in either grip.
func _roll_foot(rig: Skeleton3D, side: String, pitch: float, lift: float, depth_offset := 0.0) -> void:
	if is_zero_approx(pitch) and is_zero_approx(lift) and is_zero_approx(depth_offset):
		return
	var foot := rig.find_bone(side + "Foot")
	var toes := rig.find_bone(side + "Toes")
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var hip := rig.get_bone_global_pose(thigh).origin
	var flat := rig.get_bone_global_pose(foot)
	var ball := rig.get_bone_rest(toes).origin
	var tilt := flat.basis * Basis(Vector3.RIGHT, pitch)
	var ankle := flat * ball - tilt * ball + Vector3(0, lift, depth_offset)
	var leg := Footwork.solve(ankle - hip, flat.basis.get_euler().y,
			rig.get_bone_rest(shin).origin.length(), rig.get_bone_rest(foot).origin.length())
	var pelvis := rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis
	rig.set_bone_pose_rotation(thigh, pelvis.get_rotation_quaternion().inverse() * leg[0])
	rig.set_bone_pose_rotation(shin, leg[1])
	rig.set_bone_pose_rotation(foot, (leg[0] * leg[1]).inverse() * tilt.get_rotation_quaternion())
	rig.set_bone_pose_rotation(toes, Quaternion(Vector3.RIGHT, -pitch))


func pose(model, step: Vector3) -> Vector3:
	var human = model.human
	var plant := smoothstep(5, 16, frame)
	var reset := smoothstep(30, 43, frame)
	if hopping():
		reset = smoothstep(RELEASE, SETTLE, frame) if push_off else smoothstep(TAKEOFF, LAND, frame)
	var crouch := smoothstep(0, 10, frame) * (1.0 - smoothstep(10, 19, frame))
	var drive := smoothstep(8, 19, frame) * (1.0 - smoothstep(23, 42, frame))
	var press := smoothstep(DRIVE, EXTEND, frame) * (1.0 - smoothstep(23, 38, frame))
	var brace := smoothstep(0, 14, frame) * (1.0 - smoothstep(RESET, TOTAL, frame))
	var recoil := 0.0
	if contact >= 0:
		recoil = resistance * smoothstep(contact, contact + 6, frame) * (1.0 - smoothstep(25, 38, frame))

	# Load the back leg, then drive the pelvis ahead of the hands. The
	# lead foot plants before full extension and steps back on recovery.
	step.x += 0.067 * crouch + 0.03 * drive
	step.y += 0.055 * sin(PI * plant) + 0.042 * sin(PI * reset)
	step.z -= (0.195 if power else 0.145) * (plant - reset)
	human.position += Vector3(-0.02 * drive, 0, 0.062 * crouch - 0.226 * drive + 0.038 * recoil) * human.scale
	# In the power version the hips unwind first. Delay the hands until
	# the lead foot is about to plant, then accelerate through contact.
	var lean := -9.0 - 10.0 * drive
	if power:
		var launch := smoothstep(9, 18, frame)
		var thrust := launch * (1.0 - smoothstep(21, 33 if hopping() else 42, frame))
		var pull := smoothstep(22, 36 if hopping() else 41, frame)
		if push_off and hopping():
			pull = smoothstep(25, 38, frame)
		press = smoothstep(12, 20, frame) * (1.0 - pull)
		step.x += 0.047 * crouch + 0.025 * thrust
		human.position.z += (0.054 * crouch - 0.055 * thrust) * human.scale.z
		lean += 6.0 * crouch - 8.0 * thrust
		if push_off and hopping():
			step = _push_step(human, step, reset)
			lean += 9.0 * sin(PI * reset) - 6.0 * sin(PI * smoothstep(CATCH - 1, TOTAL, frame))
		elif hopping():
			var land := smoothstep(LAND - 2, LAND + 3, frame) * (1.0 - smoothstep(LAND + 3, TOTAL, frame))
			var lift := smoothstep(21, 26, frame) * (1.0 - smoothstep(26, LAND, frame))
			step.x += 0.072 * land - 0.045 * lift
			# Shift the centre of mass back over the feet before takeoff.
			human.position.z += (0.20 * drive * smoothstep(19, 30, frame) + 0.04 * land) * human.scale.z
			lean += 12.0 * sin(PI * reset) - 7.0 * land
	_brace(model, drive, press, brace, lean, crouch, recoil)
	return step


func _brace(model, drive: float, press: float, brace: float, lean: float, crouch: float, recoil: float) -> void:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var chest: Quaternion = hips.quaternion * model.torso.quaternion
	hips.rotation.y = lerpf(hips.rotation.y, deg_to_rad(-5.0 + 10.0 * drive), brace)
	var square := Basis.from_euler(Vector3(lean, -9.0 + 12.0 * press, 0) * (PI / 180.0))
	chest = chest.slerp(square.get_rotation_quaternion(), brace)
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = Quaternion.IDENTITY.slerp(chest.inverse(), 0.83)

	# Bring the haft across the chest and extend both elbows together.
	# Keep the wide grip as the shaft levels across the chest.
	var palms := Vector3(0, 0.36 + 0.075 * press, -0.335 - 0.425 * press + 0.075 * recoil)
	if power:
		palms.z += 0.038 * crouch - 0.024 * press
		palms.y += 0.045 * press
	var bank := deg_to_rad(83.0 + 4.0 * press)
	var shaft := Vector3(sin(bank), cos(bank), 0.0)
	var bar := Basis(Vector3.FORWARD, shaft, Vector3(cos(bank), -sin(bank), 0))
	var target := Transform3D(bar, centre + palms / human.scale)
	human.main_target = human.main_target.interpolate_with(target, brace)
	# At very close range the elbows fold and the hips give way together.
	human.position.z += 0.45 * compression
	human.main_target.origin.z += 0.55 * compression / human.scale.z


static func midpoint(weapon: Transform3D) -> Vector3:
	return weapon * Vector3(0, CENTRE, 0)


func touches(previous: Transform3D, current: Transform3D, collision: CollisionShape3D) -> bool:
	if contact >= 0 or frame < DRIVE or frame > EXTEND:
		return false
	var capsule: CapsuleShape3D = collision.shape
	var axis := collision.global_basis.y * (0.5 * capsule.height - capsule.radius)
	var bottom := collision.global_position - axis
	var top := collision.global_position + axis
	var distance := midpoint(previous).distance_to(midpoint(current))
	distance += SPAN * previous.basis.y.angle_to(current.basis.y)
	var samples := maxi(1, ceili(distance / RADIUS))
	for i in samples:
		var shaft := previous.interpolate_with(current, float(i + 1) / samples)
		var bar := midpoint(shaft)
		var across := shaft.basis.y * SPAN
		var pair := Geometry3D.get_closest_points_between_segments(bar - across, bar + across, bottom, top)
		if pair[0].distance_to(pair[1]) <= capsule.radius + RADIUS:
			depth = -bar.z
			return true
	return false
