extends RefCounted
## A soak has a depth of its own. Sun after rain must not dry the boots
## immediately, nor should a dip reset the shoulders' rain film.

const DRY_SECONDS := 12.0
var wetness := 0.0
var waterline := 0.0
var film := Vector2.ZERO
var drips: Array[CPUParticles3D] = []


func advance(human: Node3D, depth: float, delta: float) -> bool:
	if depth > 0.0:
		wetness = 1.0
		# Let a little water wick up the fabric. The cut is in rig space.
		waterline = maxf(waterline, minf(1.0, (depth + 0.095) / human.scale.y))
	else:
		wetness = move_toward(wetness, 0.0, delta / DRY_SECONDS)
		if wetness == 0.0:
			waterline = 0.0
	_drip(human, depth)
	var next := Vector2(wetness, waterline).snapped(Vector2(0.02, 0.01))
	if next == film:
		return false
	film = next
	return true


func _drip(human: Node3D, depth: float) -> void:
	if depth > 0.0 or wetness <= 0.0:
		for stream in drips:
			stream.emitting = false
		return
	if drips.is_empty():
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.68, 0.87, 0.98, 0.72)
		var bead := SphereMesh.new()
		bead.radius = 0.005
		bead.height = 0.029
		bead.radial_segments = 5
		bead.rings = 2
		bead.material = material
		for side in ["Left", "Right"]:
			var stream := CPUParticles3D.new()
			stream.name = side + "Drips"
			stream.emitting = false
			stream.top_level = true
			stream.local_coords = false
			stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stream.mesh = bead
			stream.amount = 5
			stream.lifetime = 0.32
			stream.randomness = 0.61
			stream.direction = Vector3.DOWN
			stream.gravity = Vector3.DOWN * 9.81
			stream.spread = 32
			stream.initial_velocity_min = 0.15
			stream.initial_velocity_max = 0.43
			stream.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
			stream.emission_sphere_radius = 0.104
			human.add_child(stream)
			drips.append(stream)
	var rig: Skeleton3D = human.skeleton
	for i in drips.size():
		var stream := drips[i]
		var ankle := rig.get_bone_global_pose(human._feet[i]).origin
		var knee := rig.get_bone_global_pose(rig.get_bone_parent(human._feet[i])).origin
		stream.global_position = rig.to_global(ankle.lerp(knee, clampf(waterline * 0.94, 0.12, 0.88)))
		stream.scale_amount_min = wetness * 0.36
		stream.scale_amount_max = wetness
		stream.emitting = true
