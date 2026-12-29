extends RefCounted
## The villager, grip, leather drive and hanging pail share one turn angle.
## The frame stays attached to the post when the worker goes out of range.

const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const LOWER := preload("res://assets/audio/havens/winch.ogg")
const WIND := preload("res://assets/audio/havens/ratchet.ogg")
const Craft := preload("res://levels/world/architecture.gd")
const FINISH := preload("res://assets/tavern/finish.tres")
const CENTER := Vector3(-1.957, 0, -0.477)
const CRANK := 1.335
const AXLE := CRANK + 0.716
const DROP := TAU*2.0*0.09
const FULL := 1.819

var _beat := -1.0
var _handle: Vector3
var _turn := 0.0
var _tension := 0.0
var _wheel: MeshInstance3D
var _drum: MeshInstance3D
var _rope: MeshInstance3D
var _pail: MeshInstance3D


static func install(post: Node3D) -> void:
	var winch := Node3D.new()
	winch.name = "Winch"
	winch.position = CENTER
	post.add_child(winch)
	_piece(winch, "Pulley", preload("res://assets/havens/drive.res"), CRANK)
	_piece(winch, "Crank", preload("res://assets/havens/crank.res"), CRANK)
	_piece(winch, "Drum", preload("res://assets/havens/drum.res"), AXLE)
	var pail := _piece(winch, "Pail", preload("res://assets/havens/pail.res"), FULL)
	pail.scale = Vector3.ONE*1.39
	pail.position.z = 0.094
	var strand := Craft.new()
	strand.taper(Vector3.DOWN, 0.012, 0.012, 1, Color("b8955b"), 7)
	var rope := strand.place(winch, "Cord", Vector3(0, AXLE, 0.094))
	rope.scale.y = AXLE - FULL


static func _piece(parent: Node3D, label: String, mesh: ArrayMesh, at: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = FINISH
	part.lod_bias = 0.54
	part.position.y = at
	parent.add_child(part)
	return part


func _init(post: Node3D) -> void:
	_wheel = post.get_node("Winch/Crank")
	_drum = post.get_node("Winch/Drum")
	_rope = post.get_node("Winch/Cord")
	_pail = post.get_node("Winch/Pail")


func prepare(actor, t: float) -> void:
	var beat := fposmod(t, 11.31)
	# A catch on each full turn. Ignore clock jumps and the first pose
	# after streaming in, so approaching the well never replays old beats.
	if _beat >= 0.0 and beat - _beat < 0.25:
		for mark: float in [1.01, 2.37, 5.47, 7.94]:
			if _beat < mark and mark <= beat:
				var clip := LOWER if mark < 4.0 else WIND
				Sounds.cue(actor, clip, CENTER + Vector3.UP*AXLE, -12.0, 19.0, 1.0 + 0.11*cos(mark))
	_beat = beat
	var lower := smoothstep(0.61, 3.93, beat)
	var hoist := smoothstep(4.86, 7.16, beat) + smoothstep(7.23, 9.79, beat)
	var depth := lower-0.5*hoist
	_turn = depth*2.0*TAU
	_tension = 0.5 + 0.5*sin(_turn)
	_wheel.rotation.x = _turn
	_drum.rotation.x = _turn
	_pail.position.y = FULL - DROP*depth
	_rope.scale.y = AXLE - _pail.position.y
	_handle = CENTER + _wheel.transform * Vector3(2.013, -0.185, 0)
	actor.torso.rotation = Vector3(-0.108 - _tension*0.317, _tension*0.26, 0.048*cos(_turn))
	actor.head.rotation = Vector3(-0.21, 0.34 + 0.31*depth, 0.016*sin(t))


func operate(actor) -> void:
	actor.grasp(false, _handle, Vector3.RIGHT, Vector3.UP)
	actor.grasp(true, CENTER + Vector3(1.601, CRANK, 0.263), Vector3.LEFT, Vector3.UP)
