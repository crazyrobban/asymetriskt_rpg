extends Node3D
## Adapter between the Blender rig, the appearance schema and the motion controller.

const Sword := preload("res://assets/weapons/sword.glb")
const Carrier := preload("res://player/weapon_carrier.gd")
const Cloak := preload("res://player/cloak.gd")
const Gear := preload("res://inventory/gear.gd")
const Appearance := preload("res://characters/appearance.gd")

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _drivers: Dictionary[int, Node3D] = {}
var equipment := 0
var _look: Dictionary
var cloak: Cloak
var sword: Node3D = Sword.instantiate()
var mace: Node3D = preload("res://assets/weapons/mace.glb").instantiate()
var dagger: Node3D = preload("res://assets/weapons/dagger.glb").instantiate()
var weapon: Node3D = sword
var weapon_id: int:
	get:
		return equipment & Gear.WEAPONS
var sheathed := false
var drawn_id: int:
	get: return 0 if sheathed else weapon_id
var stow := 0.0
var carrier: Carrier
var _grip: Vector3
var _feet: Array[int] = []

@onready var skeleton: Skeleton3D = $Rig/Skeleton3D
@onready var _hand := skeleton.find_bone("RightHand")
@onready var _cape: MeshInstance3D = $Rig/Skeleton3D/Cape


func _ready() -> void:
	sword.name = "Sword"
	skeleton.add_child(sword)
	mace.name = "Mace"
	skeleton.add_child(mace)
	dagger.name = "Dagger"
	skeleton.add_child(dagger)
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
		part.visible = part.name in [&"Neck", &"Face"] or part.name == look.beard
		for i in part.get_blend_shape_count():
			var key := String(part.mesh.get_blend_shape_name(i)).to_lower()
			var amount := float(female) if key == "female" else float(look.get(key, 0)) / 100.0
			part.set_blend_shape_value(i, amount)
	if cloak:
		cloak.free()
	# Palm centre between the knuckles and thumb, in RightHand coordinates.
	# Match the hand morphs in tools/avatar/build.py at 0.779 metres.
	var shift: float = 0.0264 * look.fat / 100.0 - 0.016 * float(female)
	_grip = Vector3(shift - 0.005, -0.073, -0.024)
	_look = look
	wear(equipment)


func wear(mask: int) -> void:
	var previous := weapon_id
	equipment = mask & Gear.ALL
	if not Gear.valid_weapon(weapon_id):
		equipment &= ~Gear.WEAPONS
	if previous != weapon_id:
		sheathed = false
		stow = 0.0
		if carrier:
			carrier.free()
		if weapon_id:
			carrier = Carrier.new(weapon_id)
			skeleton.add_child(carrier)
	match weapon_id:
		Gear.ITEMS.Mace: weapon = mace
		Gear.ITEMS.Dagger: weapon = dagger
		_: weapon = sword
	for item in Gear.ITEMS:
		var worn := bool(equipment & Gear.ITEMS[item])
		skeleton.get_node(item).visible = worn
		if Gear.COVERED.has(item):
			skeleton.get_node(Gear.COVERED[item]).visible = not worn
	if weapon.visible:
		carrier.fit(_look)
		_fit_weapon()
	var hat := bool(equipment & Gear.ITEMS.Hat)
	if _look.hair != "Bald":
		skeleton.get_node(_look.hair).visible = not hat
	skeleton.get_node("Tucked").visible = hat and _look.hair != "Bald"
	if _cape.visible and not cloak:
		cloak = Cloak.new(skeleton, _look)
		_cape.add_child(cloak)
	elif not _cape.visible and cloak:
		cloak.free()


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
	if weapon.visible:
		_fit_weapon()


func _fit_weapon() -> void:
	# Strip the character's non-uniform scale after placing the grip.
	var palm := skeleton.global_transform * skeleton.get_bone_global_pose(_hand)
	var hold := palm.translated_local(_grip).orthonormalized()
	hold = hold.rotated_local(Vector3.RIGHT, -PI / 2.0)
	# Turn the point toward the scabbard before transferring the grip to the belt.
	var socket := carrier.global_transform
	weapon.global_transform = Transform3D(hold.basis.slerp(socket.basis, smoothstep(0.26, 0.60, stow)),
			hold.origin.lerp(socket.origin, smoothstep(0.50, 0.64, stow)))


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
