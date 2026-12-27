extends RefCounted

const Dodge := preload("res://player/dodge.gd")


static func apply(model, dodge: Dodge, floor_normal: Vector3) -> float:
	var t := dodge.phase
	var side := signi(dodge.move)
	var weight := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.72, 1.0, t))
	var lead: Node3D = model.right_thigh if side > 0 else model.left_thigh
	var trail: Node3D = model.left_thigh if side > 0 else model.right_thigh
	var front_knee: Node3D = model.right_shin if side > 0 else model.left_shin
	var back_knee: Node3D = model.left_shin if side > 0 else model.right_shin
	model.torso.rotation.z = -side * weight * 0.22
	model.torso.rotation.y = side * weight * 0.28
	model.left_arm.rotation.z -= weight * 0.5
	model.right_arm.rotation.z += weight * 0.5
	model.left_forearm.rotation.x += weight * 0.86
	model.right_forearm.rotation.x += weight * 0.72
	match absi(dodge.move):
		Dodge.Kind.HOP:
			# Load the outside leg, hop, then absorb the landing.
			var lift := sin(PI * clampf((t - 0.1) / 0.74, 0.0, 1.0))
			var dip := sin(PI * smoothstep(0.70, 1.0, t))
			model.position.y += 0.21 * lift - 0.09 * dip
			lead.rotation.z += side * 0.42 * weight
			lead.rotation.x += 0.68 * lift + 0.4 * dip
			front_knee.rotation.x -= 0.96 * lift + 0.83 * dip
			trail.rotation.x += 0.35 * lift + 0.4 * dip
			back_knee.rotation.x -= 0.86 * lift + 0.83 * dip
			model.torso.rotation.x -= 0.28 * weight
		Dodge.Kind.ROLL:
			# Tuck before rotating the whole rig about the hips. Camera and capsule stay upright.
			var turn := smoothstep(0.09, 0.89, t)
			var angle := -side * TAU * turn
			var hip: float = model.rig.scale.y * 0.92
			model.rig.rotation.z = angle
			model.rig.position.x = hip * sin(angle)
			var tuck := weight * (0.53 + 0.08 * absf(sin(angle)))
			model.position.y = hip * (1.0 - cos(angle) - tuck)
			model.torso.rotation = model.torso.rotation.lerp(Vector3(-1.32, 0, 0), weight)
			if model.human.cloak or model.human.weapon.visible:
				# Roll on the outside of the pack instead of through it.
				# Only the visual rig moves. The camera and collider stay upright.
				var back: float = model.human.rack.roll_clearance(model.human.stow)
				model.position.y += back * weight * smoothstep(-0.55, 0.50, -cos(angle))
				var up: Vector3 = model.global_basis.inverse() * floor_normal
				var bank := Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, up.normalized()), weight)
				var lift: Vector3 = Vector3.UP * model.position.y
				model.rig.position = bank * (model.rig.position + lift) - lift
				model.rig.quaternion = bank * Quaternion(Vector3.BACK, angle)
			for leg in [lead, trail]:
				leg.rotation = leg.rotation.lerp(Vector3(1.94, 0, 0), weight)
			for knee in [front_knee, back_knee]:
				knee.rotation.x = lerpf(knee.rotation.x, -2.44, weight)
			model.left_arm.rotation = model.left_arm.rotation.lerp(Vector3(1.7, 0, -0.17), weight)
			model.right_arm.rotation = model.right_arm.rotation.lerp(Vector3(1.7, 0, 0.17), weight)
			model.left_forearm.rotation.x = lerpf(model.left_forearm.rotation.x, 1.84, weight)
			model.right_forearm.rotation.x = lerpf(model.right_forearm.rotation.x, 1.84, weight)
		Dodge.Kind.STEP, Dodge.Kind.BLINK:
			# Reach with the leading foot, then pull the trailing foot in.
			lead.rotation.z += side * 0.58 * sin(PI * smoothstep(0.0, 0.76, t))
			trail.rotation.z -= side * 0.55 * sin(PI * smoothstep(0.2, 1.0, t))
			lead.rotation.x += 0.43 * weight
			front_knee.rotation.x -= 0.81 * weight
			trail.rotation.x += 0.23 * weight
			back_knee.rotation.x -= 0.51 * weight
			model.position.y -= 0.12 * weight
			model.torso.rotation.x -= 0.2 * weight
			if absi(dodge.move) == Dodge.Kind.BLINK:
				model.rig.visible = t < 0.30 or t > 0.55
	return weight if absi(dodge.move) == Dodge.Kind.ROLL else 0.0


static func flash(model: Node3D) -> void:
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.top_level = true
	sparks.local_coords = true
	sparks.one_shot = true
	sparks.amount = 92
	sparks.lifetime = 0.42
	sparks.explosiveness = 0.96
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.47
	sparks.direction = Vector3.UP
	sparks.spread = 44
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 4.0
	sparks.gravity = Vector3(0, -4, 0)
	sparks.scale_amount_min = 0.38
	var shard := SphereMesh.new()
	shard.radial_segments = 5
	shard.rings = 1
	shard.radius = 0.024
	shard.height = 0.13
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.vertex_color_use_as_albedo = true
	shard.material = glow
	sparks.mesh = shard
	var colors := Gradient.new()
	colors.colors = PackedColorArray([Color("faf3ff"), Color("bc70ff"), Color("601ad000")])
	colors.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	sparks.color_ramp = colors
	sparks.finished.connect(sparks.queue_free)
	model.add_child(sparks)
	sparks.global_position = model.global_position + Vector3.UP * 0.64
	sparks.emitting = true
