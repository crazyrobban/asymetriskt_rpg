extends Node3D
## Adapter between the Blender rig, the appearance schema and the motion controller.

const Appearance := preload("res://characters/appearance.gd")

@onready var skeleton: Skeleton3D = $Rig/Skeleton3D
var _materials: Dictionary[String, StandardMaterial3D] = {}
var _drivers: Dictionary[int, Node3D] = {}
var _feet: Array[int] = []


func _ready() -> void:
	for side in ["LeftFoot", "RightFoot"]:
		_feet.append(skeleton.find_bone(side))
	for part in skeleton.get_children():
		if not part is MeshInstance3D:
			continue
		for surface in part.mesh.get_surface_count():
			var source: Material = part.mesh.surface_get_material(surface)
			var key := source.resource_name
			if not _materials.has(key):
				_materials[key] = source.duplicate()
			part.set_surface_override_material(surface, _materials[key])


func apply(base_class: String, look: Dictionary) -> void:
	var female: bool = look.gender == "Female"
	var skin := Color(Appearance.PALETTES.skin[look.skin])
	var cloth := Color(Appearance.COLORS[base_class])
	var width: float = Appearance.BUILDS[base_class].width
	scale = Vector3(width, look.height / 180.0, (width + 1.0) / 2.0)
	_materials.Skin.albedo_color = skin
	_materials.Cloth.albedo_color = cloth
	_materials.Bra.albedo_color = cloth if female else skin
	_materials.Binding.albedo_color = _materials.Trim.albedo_color if female else skin
	_materials.Iris.albedo_color = Color(Appearance.PALETTES.eyes[look.eyes])
	_materials.Hair.albedo_color = Color(Appearance.PALETTES.hair_color[look.hair_color])
	_materials.Lip.albedo_color = skin.lerp(Color("872b30"), 0.43)
	for part in skeleton.get_children():
		if not part is MeshInstance3D:
			continue
		part.visible = part.name in [&"Body", &"Face"] or part.name == look.hair or part.name == look.beard
		for i in part.get_blend_shape_count():
			var key := String(part.mesh.get_blend_shape_name(i)).to_lower()
			var amount := float(female) if key == "female" else float(look.get(key, 0)) / 100.0
			part.set_blend_shape_value(i, amount)


func joint(bone: String) -> Node3D:
	# Transform controls let the player skeleton share motion with the rigid raider.
	var control := Node3D.new()
	control.name = bone
	add_child(control)
	_drivers[skeleton.find_bone(bone)] = control
	return control


func apply_pose() -> void:
	for index in _drivers:
		skeleton.set_bone_pose_rotation(index, _drivers[index].quaternion)


func plant_feet(weight: float) -> float:
	# Level the soles while crouching or bracing. Derive the drop from the lowest ankle at this height.
	var lowest := INF
	for index in _feet:
		var shin := skeleton.get_bone_global_pose(skeleton.get_bone_parent(index))
		var level := shin.basis.get_rotation_quaternion().inverse()
		skeleton.set_bone_pose_rotation(index, Quaternion.IDENTITY.slerp(level, weight))
		var ankle := skeleton.get_bone_global_pose(index).origin.y
		var rest := skeleton.get_bone_global_rest(index).origin.y
		lowest = minf(lowest, ankle - rest)
	return -lowest * scale.y
