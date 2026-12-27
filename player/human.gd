extends Node3D
## Adapter between the Blender rig, the appearance schema and the motion controller.

const Sword := preload("res://assets/weapons/sword.glb")
const Footwork := preload("res://player/footwork.gd")
const Grip := preload("res://player/grip_solver.gd")
const Carrier := preload("res://player/weapon_carrier.gd")
const Cloak := preload("res://player/cloak.gd")
const HairMotion := preload("res://player/hair_motion.gd")
const ArmorPart := preload("res://player/armor_parts.gd")
const Armor := preload("res://player/armor.gd")
const Gear := preload("res://inventory/gear.gd")
const Appearance := preload("res://characters/appearance.gd")

# The neutral aperture and tilt in tools/avatar/body.py, DEFAULTS.
const REST_LIDS := Vector2(0.46, 0.48)

var _roots := StandardMaterial3D.new()
var _complexion := ShaderMaterial.new()
var _eyes := ShaderMaterial.new()
var _hair := ShaderMaterial.new()
var _brows := ShaderMaterial.new()
var _beard := ShaderMaterial.new()
var _expressions: Dictionary[MeshInstance3D, int] = {}
var _blink_in := 2.2 + (get_instance_id() % 217) * 0.01
var _blinking := false
var _drivers: Dictionary[int, Node3D] = {}
var armor: Armor
var armor_parts: Dictionary[String, ArmorPart] = {}
var equipment := 0
var _look: Dictionary
var _muscle_tone := 0.0
var cloak: Cloak
var sword: Node3D = Sword.instantiate()
var mace: Node3D = preload("res://assets/weapons/mace.glb").instantiate()
var dagger: Node3D = preload("res://assets/weapons/dagger.glb").instantiate()
var weapons := {
	"Sword": sword, "Mace": mace, "Dagger": dagger,
	"Axe": preload("res://assets/weapons/axe.glb").instantiate(),
	"Greatsword": preload("res://assets/weapons/greatsword.glb").instantiate(),
	"Greataxe": preload("res://assets/weapons/greataxe.glb").instantiate(),
	"RoundShield": preload("res://assets/weapons/round_shield.glb").instantiate(),
	"Shield": preload("res://assets/weapons/shield.glb").instantiate(),
	"Staff": preload("res://assets/weapons/staff.glb").instantiate(),
	"SecondDagger": preload("res://assets/weapons/dagger.glb").instantiate(),
}
var main_target := Transform3D.IDENTITY
var left_target := Transform3D.IDENTITY
var spacing := 0.0
# Sliding both hands down the shaft leaves the pommel outside the ribs.
var grip_slide := 0.0
var reverse_grip: bool:
	get: return _rogue and weapon_id == Gear.ITEMS.Dagger
var _rogue := false
var off_weapon: Node3D
var off_id: int:
	get: return Gear.off_hand(equipment)
var weapon: Node3D = sword
var weapon_id: int:
	get:
		return Gear.main_hand(equipment)
var sheathed := false
var drawn_id: int:
	get: return 0 if sheathed else weapon_id
var stow := 0.0
var carrier: Carrier
var _grip: Vector3
var _feet: Array[int] = []

@onready var skeleton: Skeleton3D = $Rig/Skeleton3D
@onready var hair_motion := HairMotion.new(skeleton)
@onready var _hand := skeleton.find_bone("RightHand")
@onready var _left := skeleton.find_bone("LeftHand")
@onready var _hands: MeshInstance3D = $Rig/Skeleton3D/Hands
@onready var _gloves: MeshInstance3D = $Rig/Skeleton3D/Gloves
@onready var _face: MeshInstance3D = $Rig/Skeleton3D/Face
@onready var _lids: MeshInstance3D = $Rig/Skeleton3D/Lashes
@onready var _sclera: MeshInstance3D = $Rig/Skeleton3D/Eyes
@onready var _focus := _face.find_blend_shape_by_name("Focus")
@onready var _blink := _face.find_blend_shape_by_name("Blink")
@onready var _eye_size := _face.find_blend_shape_by_name("Eye_Size")
@onready var _seal := _face.find_blend_shape_by_name("Lid_Seal")
@onready var _lash_seal := _lids.find_blend_shape_by_name("Lid_Seal")
@onready var _body: MeshInstance3D = $Rig/Skeleton3D/Body
@onready var _shirt: MeshInstance3D = $Rig/Skeleton3D/Shirt
@onready var _legs: MeshInstance3D = $Rig/Skeleton3D/Legs
@onready var _pants: MeshInstance3D = $Rig/Skeleton3D/Pants
@onready var _cape: MeshInstance3D = $Rig/Skeleton3D/Cape


func _ready() -> void:
	_complexion.shader = preload("res://player/complexion.gdshader")
	_complexion.set_shader_parameter("micro", preload("res://player/skin/relief.png"))
	_complexion.set_shader_parameter("lines", preload("res://player/skin/lines.png"))
	_complexion.set_shader_parameter("anatomy", preload("res://player/skin/anatomy.png"))
	_complexion.set_shader_parameter("body_detail", preload("res://player/skin/body_detail.png"))
	_roots.roughness = 0.87
	_eyes.shader = preload("res://player/skin/eye.gdshader")
	_hair.shader = preload("res://player/skin/hair.gdshader")
	_hair.set_shader_parameter("layered", true)
	_beard.shader = _hair.shader
	_brows.shader = _hair.shader
	for material in [_hair, _brows, _beard]:
		material.set_shader_parameter("fibers", preload("res://player/skin/fibers.png"))
	_brows.set_shader_parameter("brow", true)
	for item in weapons:
		weapons[item].name = item
		skeleton.add_child(weapons[item])
	for side in ["LeftFoot", "RightFoot"]:
		_feet.append(skeleton.find_bone(side))
	for child in skeleton.get_children():
		var part := child as MeshInstance3D
		if not part:
			continue
		# The head and scalp supply a stable silhouette for the fine hair
		# cards. Keep shadows from longer hair, beards, fringe and hats.
		if part.name in [&"Eyes", &"Lashes", &"Brows", &"Tied", &"Crop", &"Sweep", &"Parted"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var focus := part.find_blend_shape_by_name("Focus")
		if focus >= 0:
			_expressions[part] = focus
		for surface in part.mesh.get_surface_count():
			var source: Material = part.mesh.surface_get_material(surface)
			match source.resource_name:
				"Skin", "Bra", "Cloth", "Linen":
					part.set_surface_override_material(surface, _complexion)
				"Hair":
					var beard: bool = part.name in Appearance.OPTIONS.beard
					part.set_surface_override_material(surface, _beard if beard else _hair)
				"Brows":
					part.set_surface_override_material(surface, _brows)
				"Roots":
					part.set_surface_override_material(surface, _roots)
				"Lash":
					var lashes := source.duplicate() as StandardMaterial3D
					lashes.cull_mode = BaseMaterial3D.CULL_DISABLED
					part.set_surface_override_material(surface, lashes)
				"Iris":
					part.set_surface_override_material(surface, _eyes)


func apply(base_class: String, look: Dictionary) -> void:
	_rogue = base_class == "Rogue"
	var female: bool = look.gender == "Female"
	var skin := Color(Appearance.PALETTES.skin[look.skin])
	var cloth := Color(Appearance.COLORS[base_class])
	var width: float = Appearance.BUILDS[base_class].width
	scale = Vector3(width, look.height / 180.0, (width + 1.0) / 2.0)
	_complexion.set_shader_parameter("skin", skin)
	_complexion.set_shader_parameter("flush", look.flush / 100.0)
	_complexion.set_shader_parameter("freckles", look.freckles / 100.0)
	_complexion.set_shader_parameter("scar", Appearance.OPTIONS.scar.find(look.scar))
	_complexion.set_shader_parameter("face_map", preload("res://player/skin/female.webp")
			if female else preload("res://player/skin/male.webp"))
	_complexion.set_shader_parameter("cloth", cloth)
	var definition: float = (0.18 + look.fit / 100.0) * (1.0 - 0.0087 * look.fat)
	_muscle_tone = clampf(0.27 + definition * 0.67, 0.0, 1.0)
	_complexion.set_shader_parameter("definition", definition * (0.68 if female else 1.0))
	_complexion.set_shader_parameter("female", female)
	_complexion.set_shader_parameter("lip_tint", look.lip_tint / 100.0)
	_eyes.set_shader_parameter("iris", Color(Appearance.PALETTES.eyes[look.eyes]))
	_eyes.set_shader_parameter("female", female)
	var lids := Vector2(look.eye_size, look.eye_tilt) / 100.0
	_eyes.set_shader_parameter("lid_shape", lids - REST_LIDS)
	_eyes.set_shader_parameter("closed", 0.0)
	var hair := Color(Appearance.PALETTES.hair_color[look.hair_color])
	_hair.set_shader_parameter("tint", hair)
	_hair.set_shader_parameter("female", female)
	_beard.set_shader_parameter("tint", hair)
	_complexion.set_shader_parameter("hair", hair)
	_complexion.set_shader_parameter("has_hair", look.hair != "Bald")
	_complexion.set_shader_parameter("beard", Appearance.OPTIONS.beard.find(look.beard))
	var brow := hair.darkened(0.19)
	if female:
		# Keep a defined arch even with silver or pale-blond hair.
		brow = brow.lerp(Color("422b24"), 0.37 * hair.v)
	_brows.set_shader_parameter("tint", brow)
	_roots.albedo_color = hair.darkened(0.56)
	var fit: float = look.fit / 100.0
	var fat: float = look.fat / 100.0
	# Interpolate complete physiques, including their normals. The male,
	# untrained, lean form is the mesh basis. See body.py, finish_physiques.
	var physique := {
		"female": float(female) * (1.0 - fit) * (1.0 - fat),
		"female_fit": float(female) * fit * (1.0 - fat),
		"female_fat": float(female) * fat * (1.0 - fit),
		"female_soft": float(female) * fit * fat,
		"fit": float(not female) * fit * (1.0 - fat),
		"fat": float(not female) * fat * (1.0 - fit),
		"soft": float(not female) * fit * fat,
	}
	var weights := {
		"female": float(female),
		"breast_size": float(female) * look.breast_size / 100.0,
		"soft": fit * fat,
	}
	if female:
		weights["contour_" + look.face_shape.to_lower()] = 1.0
		# The correction is zero at the neutral sculpt. Old slots keep their slider values.
		weights["cheek_pad"] = (look.cheeks - 40) / 100.0
		weights["jaw_line"] = (look.jaw - 35) / 100.0
	for part in skeleton.get_children():
		if not part is MeshInstance3D:
			continue
		part.visible = part.name in [&"Neck", &"Face", &"Eyes", &"Brows", &"Lashes"] or part.name == look.beard
		if part.name == &"Mustache":
			part.visible = look.beard != "None"
		var fitted: bool = part.find_blend_shape_by_name("Female_Soft") >= 0
		for i in part.get_blend_shape_count():
			var key := String(part.mesh.get_blend_shape_name(i)).to_lower()
			var amount: float = weights.get(key, float(look.get(key, 0)) / 100.0)
			if fitted:
				amount = physique.get(key, amount)
			part.set_blend_shape_value(i, amount)
	if cloak:
		cloak.free()
	# Palm centre between the knuckles and thumb, in RightHand coordinates.
	# Match the hand morphs in tools/avatar/anatomy.py at 0.779 metres.
	var shift: float = 0.0264 * look.fat / 100.0 - 0.016 * float(female)
	_grip = Vector3(shift - 0.005, -0.073, -0.024)
	if armor:
		armor.free()
	for part in armor_parts.values():
		part.free()
	armor_parts.clear()
	_look = look
	wear(equipment)


func wear(mask: int) -> void:
	var previous := weapon_id
	equipment = mask & Gear.ALL
	if not Gear.valid_armor(equipment):
		for bits: int in Gear.SLOT_MASKS.values():
			equipment &= ~bits
	if not Gear.valid_loadout(equipment):
		equipment &= ~Gear.WEAPONS
	if previous != weapon_id:
		sheathed = false
		stow = 0.0
		grip_slide = 0.43 if weapon_id == Gear.ITEMS.Staff else 0.0
		if carrier:
			carrier.free()
		if weapon_id:
			carrier = Carrier.new(weapon_id)
			skeleton.add_child(carrier)
	weapon = weapons[Gear.ITEMS.find_key(weapon_id)] if weapon_id else sword
	off_weapon = weapons[Gear.ITEMS.find_key(off_id)] if off_id else null
	main_target = Transform3D.IDENTITY
	left_target = Transform3D.IDENTITY
	spacing = 0.0
	var chest: int = equipment & Gear.SLOT_MASKS.Shirt
	if armor and Gear.ITEMS[armor.name] != chest:
		armor.free()
	if chest and chest != Gear.ITEMS.Shirt and not armor:
		armor = Armor.new(Gear.ITEMS.find_key(chest), _shirt, _look)
		skeleton.add_child(armor)
	_shirt.material_override = armor.lining if armor else null
	for item in Gear.ITEMS:
		if Gear.ITEMS[item] & (Gear.WEAPONS | Gear.ITEMS.Cape):
			skeleton.get_node(item).visible = bool(equipment & Gear.ITEMS[item])
	_shirt.visible = bool(chest)
	_body.visible = not _shirt.visible
	for slot in ["Hat", "Gloves", "Pants", "Shoes"]:
		_wear_part(slot)
	_complexion.set_shader_parameter("shirt", _shirt.visible)
	_complexion.set_shader_parameter("pants", _pants.visible)
	_complexion.set_shader_parameter("gloves", _gloves.visible)
	_complexion.set_shader_parameter("boots", bool(equipment & Gear.SLOT_MASKS.Shoes))
	var hat := bool(equipment & Gear.SLOT_MASKS.Hat)
	var collar_height := 1.0 if _cape.visible else (0.68 if armor else 0.0)
	var tied: bool = _look.hair in ["Ponytail", "Bun"]
	var plait: bool = _look.hair in ["LongBraid", "TwinBraids", "CrownBraid"]
	skeleton.get_node("Tucked").visible = _look.hair != "Bald"
	skeleton.get_node("Tied").visible = not hat and (tied or _look.hair == "Bob")
	skeleton.get_node("Fringe").visible = not hat and tied
	if tied:
		var fringe := skeleton.get_node("Fringe") as MeshInstance3D
		fringe.set_blend_shape_value(fringe.find_blend_shape_by_name("Collar"), collar_height)
	skeleton.get_node("Crop").visible = not hat and _look.hair in ["Crop", "Sweep"]
	skeleton.get_node("Parted").visible = not hat and (plait or _look.hair in ["LooseWaves", "Ringlets"])
	skeleton.get_node("Forelocks").visible = not hat and plait
	if _look.hair != "Bald":
		var style := skeleton.get_node(_look.hair) as MeshInstance3D
		style.visible = not hat
		var collar := style.find_blend_shape_by_name("Collar")
		if collar >= 0:
			style.set_blend_shape_value(collar, collar_height)
	hair_motion.configure(_look, hat, _cape.visible, armor.hair_clearance() if armor else Vector2.ZERO)
	if _cape.visible and not cloak:
		cloak = Cloak.new(skeleton, _look)
		_cape.add_child(cloak)
	elif not _cape.visible and cloak:
		cloak.free()
	if weapon.visible:
		carrier.fit(_look)
		fit_weapon()
	pose_details(1.0, 0.0)


func _wear_part(slot: String) -> void:
	var bit: int = equipment & Gear.SLOT_MASKS[slot]
	var base: MeshInstance3D = skeleton.get_node(slot)
	var part: ArmorPart = armor_parts.get(slot)
	if part and Gear.ITEMS[part.name] != bit:
		part.free()
		armor_parts.erase(slot)
	if bit and bit != Gear.ITEMS[slot] and not part:
		part = ArmorPart.new(Gear.ITEMS.find_key(bit), _shirt, _look)
		skeleton.add_child(part)
		armor_parts[slot] = part
	if slot == "Hat":
		base.visible = bit == Gear.ITEMS.Hat
	else:
		base.visible = bool(bit)
		base.material_override = part.lining if part else null
		skeleton.get_node(Gear.COVERED[slot]).visible = not base.visible


func pose_details(progress: float, guard: float, curl := 0.0) -> void:
	var hand := _gloves if _gloves.visible else _hands
	var fist := smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.52, 0.86, progress))
	# Tighten the brow and lips just before contact, then ease back to the saved face.
	var focus := maxf(fist, 0.72 * guard)
	if weapon_id:
		focus = maxf(focus, 0.28 * (1.0 - stow))
	for part in _expressions:
		if part.visible:
			part.set_blend_shape_value(_expressions[part], focus)
	var free := (1.0 - guard) * (1.0 - fist) * (1.0 - curl)
	var release := smoothstep(0.60, 0.94, stow) if weapon_id else 1.0
	var support := 0.0 if off_weapon or spacing > 0.0 else 0.56
	var empty_left := 1.0 if support > 0 else release
	# The wrist turns progressively from the lower forearm into the hand.
	# Both sides of the cuff must follow the same morph, including clothing.
	for part: MeshInstance3D in [hand, _body if _body.visible else _shirt]:
		part.set_blend_shape_value(part.find_blend_shape_by_name("Relax_Right"), release * free)
		part.set_blend_shape_value(part.find_blend_shape_by_name("Relax_Left"), lerpf(support, 1.0, release) * free)
	hand.set_blend_shape_value(hand.find_blend_shape_by_name("Clench_Right"), release * (1.0 - free))
	hand.set_blend_shape_value(hand.find_blend_shape_by_name("Clench_Left"), empty_left * (1.0 - free))


func blink(delta: float) -> void:
	# Character-local timing keeps this cosmetic motion out of gameplay RNG.
	_blink_in -= delta
	if _blink_in > 0.0 and not _blinking:
		return
	var t := -_blink_in
	var closed := smoothstep(0.0, 0.065, t) * (1.0 - smoothstep(0.085, 0.19, t))
	var aperture := lerpf(_look.eye_size / 100.0, REST_LIDS.x, closed)
	if _look.gender == "Female":
		_eyes.set_shader_parameter("closed", closed)
		_face.set_blend_shape_value(_seal, closed)
		_lids.set_blend_shape_value(_lash_seal, closed)
	_face.set_blend_shape_value(_blink, closed)
	_face.set_blend_shape_value(_eye_size, aperture)
	_lids.set_blend_shape_value(_lids.find_blend_shape_by_name("Blink"), closed)
	_lids.set_blend_shape_value(_lids.find_blend_shape_by_name("Eye_Size"), aperture)
	_sclera.set_blend_shape_value(_sclera.find_blend_shape_by_name("Eye_Size"), aperture)
	_sclera.set_blend_shape_value(_sclera.find_blend_shape_by_name("Blink"), smoothstep(0.55, 1.0, closed))
	_blinking = t < 0.19
	if not _blinking:
		_blink_in = 3.2 + 0.021 * _look.brow_height + 0.007 * _look.jaw


func joint(bone: String) -> Node3D:
	# Transform controls let the player skeleton share motion with the rigid raider.
	var control := Node3D.new()
	control.name = bone
	add_child(control)
	_drivers[skeleton.find_bone(bone)] = control
	return control


func apply_pose(breath := 0.0) -> void:
	# Offset from rest on every frame so the chest never drifts after a long idle.
	for bone in ["Torso", "LeftArm", "RightArm"]:
		var joint_id := skeleton.find_bone(bone)
		var rest := skeleton.get_bone_rest(joint_id).origin
		skeleton.set_bone_pose_position(joint_id, rest + Vector3.UP * breath * (1.0 if bone == "Torso" else 0.35))
	for index in _drivers:
		skeleton.set_bone_pose_rotation(index, _drivers[index].quaternion)
	var rise := Vector3.UP * breath * 1.35
	var main_rise := rise
	if reverse_grip and main_target == Transform3D.IDENTITY and stow < 1.0:
		# Preserve the animated point path on the single knife and special attacks.
		var animated := _hold(false, Transform3D.IDENTITY)
		main_rise = Vector3.ZERO # The animated hand already follows the chest.
		main_target = Transform3D(skeleton.global_basis.orthonormalized().inverse() * animated.basis,
				skeleton.to_local(animated.origin))
	if main_target != Transform3D.IDENTITY:
		Grip.fit(self, main_target.translated(main_rise), false, spacing)
	if left_target != Transform3D.IDENTITY:
		Grip.fit(self, left_target.translated(rise), true, 0.0)
	if stow > 0.6 and stow < 1.0:
		# Once the carrier takes the weight, let go of the IK grips gradually.
		var release := smoothstep(0.6, 1.0, stow)
		for index in _drivers:
			var current := skeleton.get_bone_pose_rotation(index)
			skeleton.set_bone_pose_rotation(index, current.slerp(_drivers[index].quaternion, release))
	_shape_arm("Left", _left)
	_shape_arm("Right", _hand)


func _shape_arm(side: String, hand: int) -> void:
	# Measure the angles after both the animation and weapon grip solver.
	# Elbow flexion uses two vectors in the same upper-arm space.
	var elbow := skeleton.get_bone_parent(hand)
	var shoulder := skeleton.get_bone_parent(elbow)
	var upper := skeleton.get_bone_rest(elbow).origin.normalized()
	var lower := skeleton.get_bone_pose_rotation(elbow) * skeleton.get_bone_rest(hand).origin.normalized()
	var bend := 1.0 - smoothstep(-0.38, 0.91, upper.dot(lower))
	var arm := skeleton.get_bone_pose_rotation(shoulder) * upper
	var lift := smoothstep(-0.83, 0.20, arm.y)
	var reach := lift * clampf(0.56 - 0.44 * arm.z, 0.18, 1.0)
	var part := _body if _body.visible else _shirt
	part.set_blend_shape_value(part.find_blend_shape_by_name("Flex_" + side), bend * _muscle_tone)
	part.set_blend_shape_value(part.find_blend_shape_by_name("Reach_" + side), reach * _muscle_tone)
	if _cape.visible:
		_cape.set_blend_shape_value(_cape.find_blend_shape_by_name("Lift_" + side), lift)
		_cape.set_blend_shape_value(_cape.find_blend_shape_by_name("Overhead_" + side),
				smoothstep(0.04, 0.65, arm.y))


func shape_knees() -> void:
	# Measure the final pose, including any planted weapon stance.
	var part := _legs if _legs.visible else _pants
	for i in _feet.size():
		var shin := skeleton.get_bone_parent(_feet[i])
		var angle := skeleton.get_bone_pose_rotation(shin).angle_to(Quaternion.IDENTITY)
		var key := "Knee_Left" if i == 0 else "Knee_Right"
		part.set_blend_shape_value(part.find_blend_shape_by_name(key), smoothstep(0.32, 1.99, angle))


func grip_offset(side: float) -> Vector3:
	return Vector3(_grip.x * side, _grip.y, _grip.z)


func _hold(left: bool, target: Transform3D) -> Transform3D:
	var palm := skeleton.global_transform * skeleton.get_bone_global_pose(_left if left else _hand)
	var hold := palm.translated_local(grip_offset(-1.0 if left else 1.0)).orthonormalized()
	if target != Transform3D.IDENTITY:
		hold.basis = skeleton.global_basis.orthonormalized() * target.basis
		return hold
	return hold.rotated_local(Vector3.RIGHT, -PI / 2.0)


func fit_weapon(crouch := 0.0) -> void:
	if not weapon.visible:
		return
	if cloak and weapon_id & Gear.HEAVY and stow > 0.0:
		carrier.fit_over_cloak(cloak, crouch)
	var hold := _hold(false, main_target).translated_local(Vector3.UP * grip_slide)
	if off_weapon:
		var second := _hold(true, left_target)
		var back := skeleton.global_transform.orthonormalized()
		back.origin = skeleton.to_global(Vector3(0.0, 1.18, 0.245))
		match off_id:
			Gear.ITEMS.Shield, Gear.ITEMS.RoundShield:
				back.basis = back.basis.rotated(back.basis.y, PI)
			Gear.ITEMS.Staff:
				back = back.rotated_local(Vector3.BACK, -0.52)
			Gear.ITEMS.SecondDagger:
				back.origin = skeleton.to_global(Vector3(0.25, 1.03, -0.13))
				back = back.rotated_local(Vector3.RIGHT, 2.25)
		off_weapon.global_transform = second.interpolate_with(back, smoothstep(0.08, 0.81, stow))
	var socket := carrier.global_transform
	if cloak and weapon_id == Gear.ITEMS.Greataxe:
		carrier.visible = stow >= 0.64
		weapon.global_transform = carrier.stow_axe(hold, stow)
		return
	if weapon_id == Gear.ITEMS.Greatsword:
		carrier.visible = stow >= 0.60
		weapon.global_transform = hold.interpolate_with(socket, smoothstep(0.55, 0.60, stow))
		return
	carrier.visible = not (weapon_id & (Gear.HEAVY | Gear.ITEMS.Staff)) or stow > 0.5
	# Turn the point toward the scabbard before transferring the grip to the belt.
	weapon.global_transform = Transform3D(hold.basis.slerp(socket.basis, smoothstep(0.26, 0.60, stow)),
			hold.origin.lerp(socket.origin, smoothstep(0.50, 0.64, stow)))


func plant_feet(weight: float, stance: float, guard: float) -> float:
	var toes := Vector2.ZERO
	if stance > 0.0:
		# Keep the toe turn proportional when blending into crouch or a low strike.
		toes = Footwork.plant(self, _feet, stance, guard) * (stance / weight)
	# Level the braced stance. Derive the drop from the lowest ankle at this height.
	var lowest := INF
	for i in _feet.size():
		var index: int = _feet[i]
		var shin := skeleton.get_bone_global_pose(skeleton.get_bone_parent(index))
		var level := shin.basis.get_rotation_quaternion().inverse() * Quaternion(Vector3.UP, toes[i])
		skeleton.set_bone_pose_rotation(index, skeleton.get_bone_pose_rotation(index).slerp(level, weight))
		var ankle := skeleton.get_bone_global_pose(index).origin.y
		var rest := skeleton.get_bone_global_rest(index).origin.y
		lowest = minf(lowest, ankle - rest)
	return -lowest * scale.y
