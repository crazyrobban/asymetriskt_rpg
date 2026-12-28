extends RefCounted
## Lab-only shove from either guard. The shaft between the palms pushes
## the opponent. The axe head and the butt do not score a cutting hit.
const Light := preload("res://tools/combat_lab/light_attack.gd")
const TOTAL := 48
const DRIVE := 11
const EXTEND := 21
const RESET := 28
const TAKEOFF := 24
const LAND := 37
const CENTRE := Light.SPACING * 0.5 - Light.LOWER
const SPAN := Light.SPACING * 0.5 - 0.06
const RADIUS := 0.03

var power := false
var frame := -1
var contact := -1
var resistance := 0.0
var depth := 0.0
var compression := 0.0


func start(powered: bool) -> void:
	power = powered
	frame = 0
	contact = -1
	resistance = 0.0
	compression = 0.0


func phase() -> String:
	if frame < DRIVE:
		return "Brace"
	if frame <= EXTEND:
		return "Shaft bash"
	if hopping():
		if frame < TAKEOFF:
			return "Push off"
		return "Hop back" if frame < LAND else "Land"
	if frame < RESET:
		return "Absorb"
	return "Recover"


func hopping() -> bool:
	return power and contact >= 0


func retreat() -> Vector3:
	# The entire rig travels together. The foot solver takes care of the
	# lead foot catching up and the knees absorbing the landing.
	var t := clampf(float(frame - TAKEOFF) / (LAND - TAKEOFF), 0.0, 1.0)
	var distance := lerpf(0.30, 0.46, resistance)
	return Vector3(0, 0.26 * t * (1.0 - t), distance * t)


func pose(model, step: Vector3) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var plant := smoothstep(5, 16, frame)
	var reset := smoothstep(TAKEOFF, LAND, frame) if hopping() else smoothstep(30, 43, frame)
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
		press = smoothstep(12, 20, frame) * (1.0 - smoothstep(22, 36 if hopping() else 41, frame))
		step.x += 0.047 * crouch + 0.025 * thrust
		human.position.z += (0.054 * crouch - 0.055 * thrust) * human.scale.z
		lean += 6.0 * crouch - 8.0 * thrust
		if hopping():
			var land := smoothstep(LAND - 2, LAND + 3, frame) * (1.0 - smoothstep(LAND + 3, TOTAL, frame))
			var lift := smoothstep(21, 26, frame) * (1.0 - smoothstep(26, LAND, frame))
			step.x += 0.072 * land - 0.045 * lift
			# Shift the centre of mass back over the feet before takeoff.
			human.position.z += (0.20 * drive * smoothstep(19, 30, frame) + 0.04 * land) * human.scale.z
			lean += 12.0 * sin(PI * reset) - 7.0 * land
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
	return step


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
