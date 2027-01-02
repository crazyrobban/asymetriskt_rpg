extends Node3D
## Adapter between the Blender rig, the appearance schema and the motion controller.

const Sword := preload("res://assets/weapons/sword.glb")
const Footwork := preload("res://player/footwork.gd")
const Grip := preload("res://player/grip_solver.gd")
const BackMount := preload("res://player/armor/back_mount.gd")
const Carrier := preload("res://player/weapon_carrier.gd")
const Cloak := preload("res://player/cloak.gd")
const HairMotion := preload("res://player/hair_motion.gd")
const Cinders := preload("res://player/armor/cinders.gd")
const Wardrobe := preload("res://player/armor/wardrobe.gd")
const Gear := preload("res://inventory/gear.gd")
const FireStaff := preload("res://spells/firebolt_staff.gd")
const Appearance := preload("res://characters/appearance.gd")

const REST_LIDS := Vector2(Appearance.FACE_REST.eye_size, Appearance.FACE_REST.eye_tilt) / 100.0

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
var equipment := 0
# Keep the real loadout for armor, durability and weapon validation.
var visible_equipment: int:
	get: return equipment & ~Gear.SLOT_MASKS.Hat if tailoring & Gear.Tailoring.HIDE_HELMET else equipment
var tailoring := 0
var _look: Dictionary
var _muscle_tone := 0.0
var cloak: Cloak
var wetness := 0.0
var _head_wetness := 0.0
var _skin_film := Vector2.ZERO
var _steam: FireStaff.Steam
var wading := preload("res://player/wading.gd").new()
var rain_layers: Array[MeshInstance3D] = []
var _film := 0.0
var cinders: Cinders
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
	"FireboltStaff": FireStaff.create(),
	"Staff": preload("res://assets/weapons/staff.glb").instantiate(),
	"SecondDagger": preload("res://assets/weapons/dagger.glb").instantiate(),
	"Torch": preload("res://levels/world/north_road/torch.gd").new(),
}
# Optional left and right palm rolls in radians. Zero lets the elbows guide the grip.
var fixed_grip_roll := Vector2.ZERO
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
@onready var rack := BackMount.new(skeleton)
@onready var _wardrobe := Wardrobe.new(skeleton)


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
	# The bind pose and its normals are already the neutral face. Drive all
	# attachments from signed offsets so old slots keep the same proportions.
	for key in Appearance.FACE_REST:
		weights[key] = (look[key] - Appearance.FACE_REST[key]) / 100.0
	if female:
		weights["contour_" + look.face_shape.to_lower()] = 1.0
		weights["cheek_pad"] = weights.cheeks
		weights["jaw_line"] = weights.jaw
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
		cloak = null
	# Palm centre between the knuckles and thumb, in RightHand coordinates.
	# Match the hand morphs in tools/avatar/anatomy.py at 0.779 metres.
	var shift: float = 0.0264 * look.fat / 100.0 - 0.016 * float(female)
	_grip = Vector3(shift - 0.005, -0.073, -0.024)
	_look = look
	wear(equipment, tailoring)


# Condition changes during a swing must not move either weapon, reset the
# stance or restart the cloth simulation. Size changes still go through wear().
func refinish(cloth: int) -> void:
	if cloth == tailoring or not Gear.Tailoring.valid(cloth):
		return
	if (tailoring ^ cloth) & Gear.Tailoring.HIDE_HELMET:
		# A remote player can toggle the checkbox with the same armor on.
		wear(equipment, cloth)
		return
	tailoring = cloth
	_wardrobe.dress(visible_equipment, _complexion, tailoring)
	if cloak:
		cloak.refinish(Gear.Tailoring.read(tailoring, "Cape"))


func wear(mask: int, cloth := 0) -> void:
	tailoring = cloth if Gear.Tailoring.valid(cloth) else 0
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
		grip_slide = 0.43 if weapon_id & Gear.STAVES else 0.0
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
	for item in Gear.ITEMS:
		if Gear.ITEMS[item] & (Gear.WEAPONS | Gear.ITEMS.Cape):
			skeleton.get_node(item).visible = bool(equipment & Gear.ITEMS[item])
	_wardrobe.dress(visible_equipment, _complexion, tailoring)
	if Cinders.worn(visible_equipment):
		if not cinders:
			cinders = Cinders.new()
			skeleton.add_child(cinders)
		cinders.fit(skeleton, visible_equipment, _look)
	elif cinders:
		cinders.free()
		cinders = null
	_complexion.set_shader_parameter("shirt", _shirt.visible)
	_complexion.set_shader_parameter("pants", _pants.visible)
	_complexion.set_shader_parameter("gloves", _gloves.visible)
	_complexion.set_shader_parameter("boots", bool(equipment & Gear.SLOT_MASKS.Shoes))
	_fit_visor()
	var hat := bool(visible_equipment & Gear.SLOT_MASKS.Hat)
	var shell := Wardrobe.hair_clearance(chest, _look)
	var collar_height := 1.0 if _cape.visible else (0.68 if shell.x > 0.0 else 0.0)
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
	hair_motion.configure(_look, hat, _cape.visible, shell)
	if _cape.visible and not cloak:
		cloak = Cloak.new(skeleton, _look)
		_cape.add_child(cloak)
	elif not _cape.visible and cloak:
		cloak.free()
		cloak = null
	var family := Wardrobe.LAYERS[chest].family if chest else 0
	if cloak:
		cloak.tailor(family, equipment, tailoring)
	_wet_gear()
	rack.fit(_look, family, equipment, cloak)
	if weapon.visible:
		carrier.fit(_look, cloak, chest, off_id)
		fit_weapon()
	pose_details(1.0, 0.0)


func rainfall(strength: float, delta: float) -> void:
	wetness = move_toward(wetness, strength, delta * (0.25 if strength > wetness else 0.085))
	# Skin under a visible hood dries independently. A cape draped over
	# the back, or a head item hidden in the inventory, leaves the face open.
	var exposed := 0.0 if visible_equipment & Gear.SLOT_MASKS.Hat else strength
	_head_wetness = move_toward(_head_wetness, exposed, delta * (0.25 if exposed > _head_wetness else 0.085))
	var skin := Vector2(wetness, _head_wetness).snapped(Vector2(0.02, 0.02))
	if skin != _skin_film:
		_skin_film = skin
		_complexion.set_shader_parameter(&"rain_film", skin)
	if strength > 0.0 and drawn_id == Gear.ITEMS.FireboltStaff and weapon.is_visible_in_tree():
		if not _steam:
			_steam = FireStaff.Steam.new()
			weapon.add_child(_steam)
		_steam.advance(strength, delta)
	var amount := snappedf(wetness, 0.02)
	if _film != amount:
		_film = amount
		_wet_gear()


func _wet_gear() -> void:
	_wardrobe.wet(_film, wading.film)
	for part in [_legs, skeleton.get_node("Feet"), _body]:
		if part.visible:
			part.set_instance_shader_parameter(&"wading", wading.film)
	for layer in rain_layers:
		layer.set_instance_shader_parameter(&"rain_wetness", _film)
	if cloak:
		cloak.set_instance_shader_parameter(&"rain_wetness", _film)
		cloak.set_instance_shader_parameter(&"wading", wading.film)


## Resolve the visible mesh for hit effects. The shirt and glove nodes can
## still be visible as linings beneath an independently animated shell.
func outer_mesh(slot: String) -> MeshInstance3D:
	var bit: int = visible_equipment & Gear.SLOT_MASKS[slot]
	if slot == "Pants" and equipment & Gear.ITEMS.Robes:
		bit = Gear.ITEMS.Robes
	if bit:
		return skeleton.get_node(Wardrobe.LAYERS[bit].node_name)
	return _face if slot == "Hat" else skeleton.get_node(Gear.COVERED[slot])


func _fit_visor() -> void:
	# Tuck the beard behind closed visors and face wraps without changing the saved face.
	var helm: int = visible_equipment & Gear.SLOT_MASKS.Hat
	var closed := helm in [Gear.ITEMS.IronHelm, Gear.ITEMS.SteelHelm, Gear.ITEMS.CutthroatHood,
			Gear.ITEMS.NightjarHood, Gear.ITEMS.CelestialHelm, Gear.ITEMS.InfernalHelm, Gear.ITEMS.DeathHelm]
	if _look.beard != "None":
		skeleton.get_node(_look.beard).visible = not closed
		skeleton.get_node("Mustache").visible = not closed


func pose_details(progress: float, guard: float, curl := 0.0) -> void:
	var hand := _gloves if _gloves.visible else _hands
	var fist := smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.52, 0.86, progress))
	# Tighten the brow and lips just before contact, then ease back to the saved face.
	var focus := maxf(fist, 0.72 * guard)
	if weapon_id:
		focus = maxf(focus, 0.28 * (1.0 - stow))
	set_focus(focus)
	var free := (1.0 - guard) * (1.0 - fist) * (1.0 - curl)
	var release := smoothstep(0.60, 0.94, stow) if weapon_id else 1.0
	var support := 0.0 if off_weapon or spacing > 0.0 else 0.56
	var empty_left := 1.0 if support > 0 else release
	# The wrist turns progressively from the lower forearm into the hand.
	# Both sides of the cuff must follow the same morph, including clothing.
	var sleeve := _body if _body.visible else _shirt
	var left_relax := lerpf(support, 1.0, release) * free
	var holding_torch := off_id == Gear.ITEMS.Torch and off_weapon.visible
	if holding_torch:
		left_relax = 0.0
	_wardrobe.pose(hand, &"Relax_Right", release * free)
	_wardrobe.pose(hand, &"Relax_Left", left_relax)
	sleeve.set_blend_shape_value(sleeve.find_blend_shape_by_name("Relax_Right"), release * free)
	sleeve.set_blend_shape_value(sleeve.find_blend_shape_by_name("Relax_Left"), left_relax)
	_wardrobe.pose(hand, &"Clench_Right", release * (1.0 - free))
	_wardrobe.pose(hand, &"Clench_Left", 0.65 if holding_torch else empty_left * (1.0 - free))


# Keep brows, lashes and facial hair attached as the mouth and eyelids move.
# Positive weights tense the face. The opposite direction softens the brow
# and raises the corners of the mouth for a greeting.
func set_focus(amount: float) -> void:
	for part in _expressions:
		if part.visible:
			part.set_blend_shape_value(_expressions[part], amount)


func blink(delta: float) -> void:
	# Character-local timing keeps this cosmetic motion out of gameplay RNG.
	_blink_in -= delta
	if _blink_in > 0.0 and not _blinking:
		return
	var t := -_blink_in
	var closed := smoothstep(0.0, 0.065, t) * (1.0 - smoothstep(0.085, 0.19, t))
	set_eyelids(closed)
	_blinking = t < 0.19
	if not _blinking:
		_blink_in = 3.2 + 0.021 * _look.brow_height + 0.007 * _look.jaw


# A sustained expression uses the same lid seal as a passing blink.
func set_eyelids(closed: float) -> void:
	var aperture := lerpf(_look.eye_size / 100.0 - REST_LIDS.x, 0.0, closed)
	if _look.gender == "Female":
		_eyes.set_shader_parameter("closed", closed)
		_face.set_blend_shape_value(_seal, closed)
		_lids.set_blend_shape_value(_lash_seal, closed)
	else:
		# A smile slightly widens this lid shape. Close the gap at the inner corner.
		closed *= 1.0 + 0.16 * maxf(0.0, -_face.get_blend_shape_value(_focus))
	_face.set_blend_shape_value(_blink, closed)
	_face.set_blend_shape_value(_eye_size, aperture)
	_lids.set_blend_shape_value(_lids.find_blend_shape_by_name("Blink"), closed)
	_lids.set_blend_shape_value(_lids.find_blend_shape_by_name("Eye_Size"), aperture)
	_sclera.set_blend_shape_value(_sclera.find_blend_shape_by_name("Eye_Size"), aperture)
	_sclera.set_blend_shape_value(_sclera.find_blend_shape_by_name("Blink"), smoothstep(0.55, 1.0, closed))


func joint(bone: String) -> Node3D:
	# Transform controls let the player skeleton share motion with the rigid raider.
	var control := Node3D.new()
	control.name = bone
	add_child(control)
	_drivers[skeleton.find_bone(bone)] = control
	return control


# The clavicles ride the chest, with only a little extra lift of their own.
# Apply the same offset to IK grips so a held weapon stays in the hands.
const SHOULDER_RISE := 0.18


func apply_pose(breath := 0.0) -> void:
	# Offset from rest on every frame so the chest never drifts after a long idle.
	for bone in ["Torso", "LeftArm", "RightArm"]:
		var joint_id := skeleton.find_bone(bone)
		var rest := skeleton.get_bone_rest(joint_id).origin
		skeleton.set_bone_pose_position(joint_id, rest + Vector3.UP * breath * (1.0 if bone == "Torso" else SHOULDER_RISE))
	for index in _drivers:
		skeleton.set_bone_pose_rotation(index, _drivers[index].quaternion)
	var rise := Vector3.UP * breath * (1.0 + SHOULDER_RISE)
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
		if off_id == Gear.ITEMS.Torch:
			Grip.fit(self, left_target.translated(rise), true, 0.0)
	_shape_arm("Left", _left)
	_shape_arm("Right", _hand)
	if cinders:
		cinders.follow(skeleton)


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
	_wardrobe.pose(part, "Flex_" + side, bend * _muscle_tone)
	_wardrobe.pose(part, "Reach_" + side, reach * _muscle_tone)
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
		_wardrobe.pose(part, key, smoothstep(0.32, 1.99, angle))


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
	if off_id == Gear.ITEMS.Torch:
		off_weapon.global_transform = Transform3D(Basis.IDENTITY, _hold(true, left_target).origin)
	if not weapon.visible:
		return
	if off_weapon and off_id != Gear.ITEMS.Torch:
		var second := _hold(true, left_target)
		off_weapon.global_transform = carrier.secondary(second, off_id, stow, rack)
	var hold := _hold(false, main_target).translated_local(Vector3.UP * grip_slide)
	weapon.global_transform = carrier.primary(hold, stow, rack, crouch)


func plant_feet(weight: float, stance: float, guard: float, step := Vector3.ZERO) -> float:
	var toes := Vector2.ZERO
	if stance > 0.0:
		# Keep the toe turn proportional when blending into crouch or a low strike.
		toes = Footwork.plant(self, _feet, stance, guard, step) * (stance / weight)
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
