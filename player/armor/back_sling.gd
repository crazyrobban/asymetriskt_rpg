extends Node3D
## A buckled pair of straps between the shoulders and a stowed grip.
## Only the transforms change through a stride. The swept leather and
## brass meshes are shared by all characters.

const Gear := preload("res://inventory/gear.gd")
const Harness := preload("res://player/armor/harness.gd")
static var _strap: ArrayMesh
static var _loop: ArrayMesh
var _left := MeshInstance3D.new()
var _right := MeshInstance3D.new()
var _band := MeshInstance3D.new()


func _init() -> void:
	name = "BackSling"
	if not _strap:
		_strap = Harness.new().shoulder_strap()
		_loop = Harness.new().keeper()
	for piece in [_left, _right, _band]:
		piece.mesh = _loop if piece == _band else _strap
		add_child(piece)


func fit(mount: Transform3D, id: int, left: Vector3, right: Vector3, paired: bool) -> void:
	var shield := bool(id & Gear.SHIELDS)
	var staff := id == Gear.ITEMS.Staff
	var reach := 0.49 if id == Gear.ITEMS.Greatsword else 0.23
	if shield or paired:
		reach = 0.0
	var grip := mount * (Vector3.UP * reach)
	var outward := -mount.basis.z if shield else mount.basis.z
	var width := 0.037 if staff or shield else 0.060
	var depth := 0.035 if staff or shield else 0.029
	var across := mount.basis.y.cross(outward)
	_band.global_transform = Transform3D(
			Basis(across * width, mount.basis.y, outward * depth), grip)
	var hook := grip - outward * depth * 0.81
	_attach(_left, left, hook - across * width * 0.51, outward)
	_attach(_right, right, hook + across * width * 0.51, outward)


func _attach(piece: MeshInstance3D, anchor: Vector3, hook: Vector3, outward: Vector3) -> void:
	var length := hook - anchor
	var across := length.cross(outward).normalized()
	var normal := across.cross(length).normalized()
	piece.global_transform = Transform3D(Basis(across, length, normal), anchor)
