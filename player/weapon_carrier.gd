extends Node3D
## Hip and back mounts. Weapon meshes share a grip origin and point along local +Y.

const BackMount := preload("res://player/armor/back_mount.gd")
const Cloak := preload("res://player/cloak.gd")
const Gear := preload("res://inventory/gear.gd")
const Harness := preload("res://player/armor/harness.gd")
const BUCKLE := 0.81

static var _cases: Dictionary[int, ArrayMesh] = {}
var _back := false
var _greatsword := false
var _socket: Vector3
var _angle: float
var _item: int
var _hip: Vector3
var _axis: Vector3
var _fold := 0.0
var _second: MeshInstance3D


func _init(id: int) -> void:
	name = "WeaponCarrier"
	_item = id
	_greatsword = id == Gear.ITEMS.Greatsword
	_back = bool(id & (Gear.HEAVY | Gear.ITEMS.Staff))
	if _back:
		_angle = PI - 0.63 if _greatsword else -0.63
		_socket = Vector3(0.32, 1.56, 0.26) if _greatsword else Vector3(-0.16, 1.00, 0.24)
		if id == Gear.ITEMS.Greataxe:
			# Carry the wide blade beside the helm, even on a short neck.
			_socket.x = -0.058
	# Every party member can share the same rigid fittings.
	var pattern := Gear.ITEMS.Staff if _back else (Gear.ITEMS.Axe if id == Gear.ITEMS.Mace else id)
	if not _cases.has(pattern):
		_cases[pattern] = Harness.new().carrier(pattern)
	var sleeve := MeshInstance3D.new()
	sleeve.mesh = _cases[pattern]
	add_child(sleeve)


func primary(hold: Transform3D, stow: float, mount: BackMount, crouch: float) -> Transform3D:
	if _back and stow > 0.0:
		# Carry the long blade more diagonally as the hips lower.
		var angle := _angle - 0.22 * crouch if _greatsword else _angle
		global_transform = mount.place(_socket, angle, _item)
	var socket := global_transform
	var pose: Transform3D
	if _item == Gear.ITEMS.Staff:
		visible = stow >= BUCKLE
		pose = _swing_to_back(hold, socket, stow, false)
	elif _greatsword:
		visible = stow >= 0.60
		pose = hold.interpolate_with(socket, smoothstep(0.55, 0.60, stow))
	elif _back:
		visible = stow >= 0.78
		pose = _stow_axe(hold, stow)
	else:
		# Turn the point towards the scabbard before sliding it home.
		visible = true
		pose = Transform3D(hold.basis.slerp(socket.basis, smoothstep(0.26, 0.60, stow)),
				hold.origin.lerp(socket.origin, smoothstep(0.50, 0.64, stow)))
	if _back:
		mount.attach(pose, _item, false, stow)
	return pose


func secondary(hold: Transform3D, id: int, stow: float, rack: BackMount) -> Transform3D:
	if id == Gear.ITEMS.SecondDagger:
		# The leather is mirrored across the hips. Reverse the blade's
		# thickness axis too so the weapon transform stays right-handed.
		var other := _second.global_transform
		other.basis *= Basis.FLIP_Z
		return hold.interpolate_with(other, smoothstep(0.08, BUCKLE, stow))
	var body := get_parent_node_3d()
	var mount := body.global_transform.orthonormalized()
	var socket := Vector3(0.0, 1.18, 0.245)
	var shield := bool(id & Gear.SHIELDS)
	var angle := 0.0 if shield else -0.52
	if stow > 0.0:
		mount = rack.place(socket, angle, id, 0.063 if shield else 0.085)
	else:
		mount.origin = body.to_global(socket)
		mount = mount.rotated_local(Vector3.BACK, angle)
	if shield:
		mount = mount.rotated_local(Vector3.UP, PI)
	var pose := _swing_to_back(hold, mount, stow, true)
	rack.attach(pose, id, true, stow)
	return pose


func _stow_axe(hold: Transform3D, stow: float) -> Transform3D:
	# Swing around the right edge, then slide along the outside of the cloth.
	var side := global_transform.rotated_local(Vector3.BACK, -_angle)
	side.origin += side.basis.x * 0.75
	var sweep := hold.interpolate_with(side, smoothstep(0.365, 0.53, stow))
	return sweep.interpolate_with(global_transform, smoothstep(0.53, 0.78, stow))


func _swing_to_back(hold: Transform3D, mount: Transform3D, stow: float, left: bool) -> Transform3D:
	# Press the equipment into the sling from the side. The arc stays
	# outside the cloak, even when the spine is pitched for a sprint.
	if stow <= 0.37:
		return hold
	if stow >= BUCKLE:
		return mount
	var along := smoothstep(0.37, BUCKLE, stow)
	var sweep := hold.interpolate_with(mount, along)
	var arc := Vector3(-0.19 if left else 0.19, 0.105, 0.255 if left else 0.185) * sin(PI * along)
	sweep.origin += get_parent_node_3d().global_basis.orthonormalized() * arc
	return sweep


func fit(look: Dictionary, cloak: Cloak, chest: int, off_hand: int) -> void:
	var robe := chest == Gear.ITEMS.Robes
	if off_hand == Gear.ITEMS.SecondDagger and not _second:
		_second = MeshInstance3D.new()
		_second.name = "OffHandCase"
		_second.mesh = _cases[Gear.ITEMS.Dagger]
		add_child(_second)
	if _second:
		_second.visible = off_hand == Gear.ITEMS.SecondDagger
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
	var body := get_parent_node_3d()
	var frame := body.global_basis.orthonormalized()
	var axis := _axis.slerp(Vector3.BACK, amount)
	var across := axis.cross(Vector3.LEFT).normalized()
	var mount := Basis(across, axis, across.cross(axis))
	global_transform = Transform3D(frame * mount, body.to_global(_hip))
	if _second and _second.visible:
		_second.global_transform = Transform3D(frame * Basis.FLIP_X * mount, body.to_global(Basis.FLIP_X * _hip))

	if cloak:
		# Keep the inside edge of a hanging cape off the belt scabbard.
		match _item:
			Gear.ITEMS.Sword: cloak.avoid_sheath(global_transform, 0.99)
			Gear.ITEMS.Dagger: cloak.avoid_sheath(global_transform, 0.52)
			Gear.ITEMS.Mace: cloak.avoid_sheath(global_transform, 0.72, 0.163)
			Gear.ITEMS.Axe: cloak.avoid_sheath(global_transform, 0.62, 0.140)
