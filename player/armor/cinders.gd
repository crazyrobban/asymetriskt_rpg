extends CPUParticles3D
## A handful of sparks lift from worn Infernal plates. One world-space
## emitter covers the whole wearer, including mixed or partial kits.

const Gear := preload("res://inventory/gear.gd")
# Outer seams on the 180 cm bind pose. Paired sockets mirror across X.
const SOCKETS := {
	Gear.ITEMS.InfernalHelm: ["Head", Vector3(.142, 1.777, .012)],
	Gear.ITEMS.Infernal: ["Arm", Vector3(.247, 1.457, -.067)],
	Gear.ITEMS.InfernalGloves: ["Forearm", Vector3(.333, 1.014, -.044)],
	Gear.ITEMS.InfernalPants: ["Thigh", Vector3(.204, .835, -.041)],
	Gear.ITEMS.InfernalBoots: ["Shin", Vector3(.177, .312, .002)],
}
var _bones := PackedInt32Array()
var _offsets := PackedVector3Array()
var _points := PackedVector3Array()


static func worn(mask: int) -> bool:
	for piece: int in SOCKETS:
		if Gear.equipped(mask, piece):
			return true
	return false


func _init() -> void:
	name = "Cinders"
	emitting = false
	local_coords = false
	amount = 6
	fixed_fps = 30
	lifetime = .89
	lifetime_randomness = .48
	randomness = .57
	emission_shape = EMISSION_SHAPE_POINTS
	gravity = Vector3(0, .26, 0)
	direction = Vector3.UP
	spread = 32
	initial_velocity_min = .17
	initial_velocity_max = .34
	angle_max = 180
	angular_velocity_min = -170
	angular_velocity_max = 170
	scale_amount_min = .52
	scale_amount_max = 1.0
	scale_amount_curve = Curve.new()
	scale_amount_curve.add_point(Vector2(0, .57))
	scale_amount_curve.add_point(Vector2(.19, 1))
	scale_amount_curve.add_point(Vector2(.59, .79))
	scale_amount_curve.add_point(Vector2(1, 0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	color_ramp = Gradient.new()
	color_ramp.colors = PackedColorArray([Color("ffe590"), Color("ff8e31"), Color("bf3f12")])
	var coal := StandardMaterial3D.new()
	coal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coal.vertex_color_use_as_albedo = true
	coal.emission_enabled = true
	coal.emission = Color("ed5210")
	coal.emission_energy_multiplier = .75
	var fleck := BoxMesh.new()
	fleck.size = Vector3(.005, .008, .004)
	fleck.material = coal
	mesh = fleck


func fit(rig: Skeleton3D, mask: int, look: Dictionary) -> void:
	_bones.clear()
	_offsets.clear()
	var ease: float = .00027 * look.fat + .00010 * look.fit - (.021 if look.gender == "Female" else 0)
	for piece: int in SOCKETS:
		if not Gear.equipped(mask, piece):
			continue
		var joint: String = SOCKETS[piece][0]
		for s in [-1, 1]:
			var bone := rig.find_bone(joint if joint == "Head" else ("Left" if s < 0 else "Right") + joint)
			var point: Vector3 = SOCKETS[piece][1]
			if joint != "Head":
				point.x += ease if joint != "Shin" else .45 * ease
			point.x *= s
			_bones.append(bone)
			_offsets.append(rig.get_bone_global_rest(bone).affine_inverse() * point)
	_points.resize(_bones.size())
	follow(rig)
	emitting = true


func follow(rig: Skeleton3D) -> void:
	for i in _bones.size():
		_points[i] = rig.get_bone_global_pose(_bones[i]) * _offsets[i]
	emission_points = _points
