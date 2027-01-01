extends RefCounted
## Rigid back gear lies outside the finished cloth or, with the cape
## removed, just outside the fitted cuirass and moving legs. Measurements
## use the skeleton's local space. The weapon itself stays in metres.

const Sling := preload("res://player/armor/back_sling.gd")
const Cloth := preload("res://player/cloak.gd")
const Contact := preload("res://player/armor/cloth_contact.gd")
const Cut := preload("res://player/armor/cloak_cut.gd")
const Gear := preload("res://inventory/gear.gd")
const Livery := preload("res://player/armor/livery.gd")
const BACK := Gear.HEAVY | Gear.ITEMS.Staff | Gear.SHIELDS

var _rig: Skeleton3D
var _cloth: Cloth
var _sling: Sling
var _gear: int
var _roll := 0.0
var _floor := Plane(Vector3.UP, 0.04)
var _spine: int
var _bind: Transform3D
var _legs := PackedInt32Array()
var _anchors := PackedVector3Array()
var _depth: float
var _hip: float
var _torso: Transform3D
var _support := PackedVector3Array()
var _rake: float


func _init(rig: Skeleton3D) -> void:
	_rig = rig
	_spine = rig.find_bone("Torso")
	_bind = rig.get_bone_global_rest(_spine).affine_inverse()
	for side in ["Left", "Right"]:
		for part in ["Shin", "Foot"]:
			_legs.append(rig.find_bone(side + part))
	_support.resize(7)


func fit(look: Dictionary, family: int, gear: int, cloth: Cloth) -> void:
	if _sling:
		_sling.hide()
	_gear = gear
	_cloth = cloth
	if cloth or not (gear & BACK):
		return
	var fitness: float = look.fit / 100.0
	var fat: float = look.fat / 100.0
	var female: bool = look.gender == "Female"
	_depth = 0.135 + 0.009 * fitness + 0.020 * fat + Contact.EASE[family]
	_hip = 0.17 + 0.02 * fitness + 0.031 * fat + (0.014 if female else 0.0)
	if family in [Livery.RANGER, Livery.ROBE]:
		_hip += 0.031
	# The leather ends meet the shoulder seam. This is shallower than
	# the clearance at centre back used for the rigid weapon above.
	var depth := .121 + .016 * fitness + .004 * fat - .011 * fitness * fat
	if female:
		depth -= .003 + .003 * fat
	match family:
		Livery.PLAIN: depth -= .026
		Livery.RANGER: depth -= .003
		Livery.BRIGANDINE: depth -= .005
		Livery.SAMURAI: depth += .003
		Livery.ROBE: depth += .006
	_anchors.clear()
	for side: int in [-1, 1]:
		var pin := Cut.pin(0.58 * side, fitness, fat, female)
		pin.y = 1.417
		pin.z = depth
		_anchors.append(pin)


func roll_clearance(stow: float) -> float:
	if _gear & BACK and stow > 0.5:
		return 0.34 if _gear & Gear.SHIELDS else 0.275
	return 0.15 if _gear & (Gear.SHIELD_PARTNERS | Gear.ITEMS.Dagger) else 0.04


func orient(plane: Plane, roll: float) -> void:
	var axis := plane.normal / _rig.global_basis.get_scale()
	_floor = Plane(axis.normalized(), plane.d / axis.length())
	_roll = roll


func _fit_back() -> void:
	_torso = _rig.get_bone_global_pose(_spine) * _bind
	_rake = clampf(0.068 - 0.76 * _torso.basis.y.z, 0.06, 0.48)
	_support[0] = _torso * Vector3(0, 1.42, _depth)
	_support[1] = _torso * Vector3(0, 1.26, _depth)
	_support[2] = Vector3(0, 0.98, _hip)
	# A raised heel and a split robe can reach past the belt in a sprint.
	var skirt := bool(_gear & Gear.ITEMS.Robes)
	for i in _legs.size():
		var p := _rig.get_bone_global_pose(_legs[i]).origin
		p.z += (0.085 if i % 2 else 0.119) + (0.090 if skirt else 0.0)
		_support[i + 3] = p


func attach(mount: Transform3D, id: int, paired: bool, stow: float) -> void:
	# Catch the moving grip as it rounds the shoulder. Keep the straps
	# attached through the handoff, including a draw reversed mid-swing.
	var catch := 0.57 if id == Gear.ITEMS.Greatsword else 0.505
	if stow < catch:
		if _sling:
			_sling.hide()
		return
	if not _sling:
		_sling = Sling.new()
		_rig.add_child(_sling)
	_sling.show()
	var left := _cloth.anchor(true) if _cloth else _torso * _anchors[0]
	var right := _cloth.anchor(false) if _cloth else _torso * _anchors[1]
	_sling.fit(mount, id, _rig.to_global(left), _rig.to_global(right), paired)


func place(socket: Vector3, angle: float, item: int, padding := 0.095) -> Transform3D:
	# Tilt a rigid support plane with the drape, pivoting at mid-back.
	# Work in metres so character proportions never stretch the weapon.
	if not _cloth:
		_fit_back()
		# The bare lining doesn't need an allowance for rippling folds.
		padding = 0.071 if item & Gear.HEAVY else 0.047
	var points := _cloth.points if _cloth else _support
	var shield := bool(_gear & Gear.SHIELDS)
	var size := _rig.global_basis.get_scale()
	# Find the shallowest plane at the shoulder which clears the lower
	# cloth. A shield only spans the upper portion of the sheet.
	var pivot := Vector3.UP * 1.36 * size.y
	var edge := (points[Cloth.COLS / 2].z if _cloth else points[0].z) * size.z + 0.056
	var slope := (_cloth.rake if _cloth else _rake) * size.z / size.y
	var cutoff := 0.68 if shield else (0.0 if _cloth else 0.31)
	for point in points:
		if point.y > 1.16 or point.y < cutoff:
			continue
		var required := (point.z * size.z - edge) / (pivot.y - point.y * size.y)
		slope = maxf(slope, required)
	# During a deep tuck a long weapon needs to lie lengthwise along
	# the spine. Pivot at the strap instead of swinging its tip through
	# the floor as the character rolls over the opposite shoulder.
	var fold := _roll
	var pitch := lerpf(atan(minf(slope, 0.52)), PI * 0.5, fold)
	var tilt := Basis(Vector3.RIGHT, -pitch)
	var sword := item == Gear.ITEMS.Greatsword
	var reach := 0.49 if sword else (0.0 if shield else -0.20)
	socket.x *= 1.0 - fold
	angle = lerpf(angle, PI if sword else 0.0, fold)
	var depth := 0.0
	for point in points:
		if point.y >= cutoff:
			depth = maxf(depth, tilt.z.dot(point * size - pivot))
	var along := lerpf(socket.y * size.y - pivot.y, reach, fold)
	var offset := tilt * Vector3(socket.x * size.x, along, depth + padding)
	if fold < 0.5 and (sword or item == Gear.ITEMS.Staff):
		# Swing the tip uphill in the plane of the rack. Projecting the
		# floor into that plane also handles a short wearer on a slope.
		var n := tilt.inverse() * _floor.normal
		var span := 1.57 if sword else 0.82
		var range_y := span * maxf(0.001, Vector2(n.x, n.y).length())
		var height := _floor.distance_to(pivot + offset)
		if height < range_y:
			var required := atan2(n.x, n.y) + acos(clampf(height / range_y, -1.0, 1.0))
			var swing := (PI if sword else 0.0) - angle
			angle -= clampf(required - swing, 0.0, 0.52)
	return _rig.global_transform.orthonormalized() * Transform3D(
			tilt * Basis(Vector3.BACK, angle), pivot + offset)
