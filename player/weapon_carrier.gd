extends Node3D
## Hip and back mounts. Weapon meshes share a grip origin and point along local +Y.

const Cloak := preload("res://player/cloak.gd")
const Gear := preload("res://inventory/gear.gd")
const LEATHER := Color("47291f")
const BRASS := Color("d5a252")


var _back := false
var _greatsword := false
var _socket: Vector3
var _angle: float
var _item: int
var _hip: Vector3
var _axis: Vector3
var _fold := 0.0


func _init(id: int) -> void:
	name = "WeaponCarrier"
	_item = id
	_greatsword = id == Gear.ITEMS.Greatsword
	_back = bool(id & (Gear.HEAVY | Gear.ITEMS.Staff))
	if _back:
		_angle = PI - 0.63 if _greatsword else -0.63
		_socket = Vector3(0.32, 1.56, 0.26) if _greatsword else Vector3(-0.16, 1.00, 0.24)
		_band(-0.08, 0.08, 0.037, 0.037, LEATHER)
		_band(-0.09, -0.07, 0.04, 0.04, BRASS)
		return
	# A leather tab wraps inwards from the scabbard to the waistband.
	_tab(Vector3(0.096, 0.058, 0.114), Vector3(-0.032, 0.216, -0.056))
	if id in [Gear.ITEMS.Mace, Gear.ITEMS.Axe]:
		# The haft hangs in a short leather frog, leaving the head exposed.
		_band(0.186, 0.26, 0.045, 0.038, LEATHER)
		_band(0.178, 0.181, 0.036, 0.036, Color("211514"))
		_band(0.18, 0.196, 0.047, 0.047, BRASS)
		_band(0.254, 0.27, 0.041, 0.041, BRASS)
	else:
		var length := 0.99 if id == Gear.ITEMS.Sword else 0.52
		_band(0.15, length, 0.055, 0.018, LEATHER, 0.54)
		_band(0.138, 0.141, 0.047, 0.047, Color("211514"), 0.54)
		_band(0.14, 0.17, 0.059, 0.059, BRASS, 0.54)
		_band(0.19, 0.20, 0.056, 0.056, BRASS, 0.54)
		_band(length - 0.054, length + 0.006, 0.027, 0.017, BRASS, 0.54)


func fit_over_cloak(cloak: Cloak, crouch: float) -> void:
	# Carry the long blade more diagonally as the hips lower.
	var angle := _angle - 0.22 * crouch if _greatsword else _angle
	global_transform = cloak.back_mount(_socket, angle, _item)


func stow_axe(hold: Transform3D, stow: float) -> Transform3D:
	# Swing around the right edge, then slide along the outside of the cloth.
	var side := global_transform.rotated_local(Vector3.BACK, -_angle)
	side.origin += side.basis.x * 0.75
	var sweep := hold.interpolate_with(side, smoothstep(0.44, 0.51, stow))
	return sweep.interpolate_with(global_transform, smoothstep(0.51, 0.64, stow))


func fit(look: Dictionary, cloak: Cloak = null, robe := false) -> void:
	if _back:
		var body := get_parent_node_3d()
		global_transform = Transform3D(body.global_basis.orthonormalized() * Basis(Vector3.BACK, _angle),
				body.to_global(_socket))
		return
	# Follow the hips but keep the fittings rigid on short and tall characters.
	var width: float = 0.224 + 0.052 * look.fat / 100.0 + 0.021 * float(look.gender == "Female")
	# Flare away from a split skirt and leave room for the cape to
	# gather on the inside of a long scabbard.
	if robe:
		width += 0.023
	var flare := 0.215 if robe else (0.145 if cloak else 0.09)
	_hip = Vector3(-width, 1.045, -0.156)
	_axis = Vector3(-flare, -0.56, 0.82).normalized()
	_fold = -1.0
	fold(0.0, cloak)


func fold(amount: float, cloak: Cloak) -> void:
	if _back or _fold == amount:
		return
	# A scabbard can swing on the belt when the hips tuck. Keep the
	# cloth collider on the shaft throughout the turn and recovery.
	_fold = amount
	var hip := get_parent_node_3d().to_global(_hip)
	var axis := _axis.slerp(Vector3.BACK, amount)
	var across := axis.cross(Vector3.LEFT).normalized()
	var mount := Basis(across, axis, across.cross(axis))
	global_transform = Transform3D(get_parent_node_3d().global_basis.orthonormalized() * mount, hip)

	if cloak:
		# Keep the inside edge of a hanging cape off the belt scabbard.
		match _item:
			Gear.ITEMS.Sword: cloak.avoid_sheath(global_transform, 0.99)
			Gear.ITEMS.Dagger: cloak.avoid_sheath(global_transform, 0.52)
			Gear.ITEMS.Mace: cloak.avoid_sheath(global_transform, 0.72, 0.163)
			Gear.ITEMS.Axe: cloak.avoid_sheath(global_transform, 0.62, 0.140)


func _tab(size: Vector3, offset: Vector3) -> MeshInstance3D:
	var tab := BoxMesh.new()
	tab.size = size
	var leather := StandardMaterial3D.new()
	leather.albedo_color = LEATHER
	tab.material = leather
	var strap := MeshInstance3D.new()
	strap.mesh = tab
	strap.position = offset
	add_child(strap)
	return strap


func _band(start: float, end: float, width: float, tip: float, color: Color, depth := 1.0) -> void:
	var shape := CylinderMesh.new()
	shape.radial_segments = 10
	shape.rings = 1
	shape.height = end - start
	shape.bottom_radius = width
	shape.top_radius = tip
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.55 if color == BRASS else 0.0
	shape.material = material
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.position.y = (start + end) / 2.0
	part.scale.z = depth
	add_child(part)
