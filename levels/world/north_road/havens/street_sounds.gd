extends RefCounted
## Only the local listener starts samples. Events derive from the same clock
## as the animation, never from RPCs, and continue to respect the SFX slider.

const KNELL := preload("res://assets/audio/havens/knell.ogg")
const DIG := preload("res://assets/audio/havens/dig.ogg")
const BRUSH := [preload("res://assets/audio/havens/sweep.ogg"), preload("res://assets/audio/havens/brush.ogg")]
const TOLL := 57.4
const FIRST := 12.9

const CROW := preload("res://assets/audio/havens/crow.ogg")
const WINGS := preload("res://assets/audio/havens/wings.ogg")
const IRON := preload("res://assets/audio/havens/iron.ogg")
const SAW := preload("res://assets/audio/havens/saw.ogg")
const SOBS := preload("res://assets/audio/havens/sobs.ogg")
const RUMBLE := preload("res://assets/audio/havens/rumble.ogg")
const WIND := preload("res://assets/audio/havens/chill.ogg")
const MEADOW := preload("res://assets/audio/havens/orchard.ogg")
const MARKET := preload("res://assets/audio/havens/square.ogg")
const FIRE := preload("res://assets/audio/tavern/hearth.ogg")
const FOUNTAIN := preload("res://assets/audio/road/water_fountain.ogg")

var bell: AudioStreamPlayer3D
var _toll := -1.0
var _loop: AudioStreamPlayer3D
var _distant: AudioStreamPlayer3D
var _next := 0.0
var _faded := 0.0


# Leaving a town should release the decoders, even while the street is
# still loaded. Godot handles the continuous falloff inside the radius.
class LocalLoop extends AudioStreamPlayer3D:
	var check_in := 0.0

	func _process(delta: float) -> void:
		check_in -= delta
		if check_in > 0.0:
			return
		check_in = 0.2
		var ear := get_viewport().get_camera_3d()
		if not ear or not is_visible_in_tree() or global_position.distance_squared_to(ear.global_position) > max_distance * max_distance:
			if playing:
				stop()
		elif not playing:
			# Separate nearby pits in the same camp to avoid doubling crackles.
			play(fposmod(global_position.x + global_position.z, stream.get_length()))


static func ambience(parent: Node3D, clip: AudioStream, height: float) -> AudioStreamPlayer3D:
	var water := clip == FOUNTAIN
	var node := LocalLoop.new()
	node.name = "Basin" if water else "Crackle"
	node.stream = clip
	node.bus = &"SFX"
	node.position.y = height
	node.volume_db = -13.0 if water else -17.0
	node.max_db = node.volume_db
	node.max_distance = 17.0 if water else 13.0
	node.unit_size = 4.2
	parent.add_child(node)
	return node


static func source(parent: Node3D, clip: AudioStream, at: Vector3,
		level: float, reach: float, radius := 4.0) -> AudioStreamPlayer3D:
	var node := AudioStreamPlayer3D.new()
	node.name = clip.resource_path.get_file().get_basename().capitalize()
	node.stream = clip
	node.bus = &"SFX"
	node.position = at
	node.volume_db = level
	node.max_db = level
	node.max_distance = reach
	node.unit_size = radius
	parent.add_child(node, true)
	return node


static func cue(parent: Node3D, clip: AudioStream, at: Vector3,
		level: float, reach: float, pitch := 1.0) -> void:
	var sound := source(parent, clip, at, level, reach)
	sound.pitch_scale = pitch
	sound.finished.connect(sound.queue_free)
	sound.play()


func _init(parent: Node3D, kind: String, tier: int) -> void:
	if kind == "market":
		_loop = source(parent, MARKET, Vector3(0, 1.6, 12.0), -19.0, 44.0, 19.0)
	elif tier == 0:
		_loop = source(parent, MEADOW, Vector3(0, 27, 0), -16.3, 113.0, 62.0)
		_loop.pitch_scale = 0.924 + (kind.hash() % 17)*0.01
	else:
		_loop = source(parent, WIND, Vector3(0, 26, 0), -16.5 if tier == 2 else -22.0, 114, 59)
		_loop.pitch_scale = 1.1 if tier == 1 else 0.86
		if tier == 2:
			_distant = source(parent, RUMBLE, Vector3(-35, 18, -52), -10.0, 173, 64.0)


func advance(now: float, delta: float, distance: float, indoors: float) -> void:
	if not _loop:
		return
	var edge := _loop.max_distance
	var gain := (1.0 - smoothstep(edge*0.68, edge*0.95, distance)) * (1.0 - indoors)
	_faded = move_toward(_faded, gain, delta*1.35)
	if _faded < 0.001:
		stop()
		return
	_loop.volume_db = _loop.max_db + linear_to_db(_faded)
	if not _loop.playing:
		_loop.play()
	if bell:
		var cycle := fposmod(now-FIRST, TOLL)
		if _toll > TOLL - 0.5 and cycle < 0.5:
			bell.play()
		_toll = cycle
	if _distant:
		var was := _next
		_next += delta
		if floori((_next + 30.0)/44.7) > floori((was + 30.0)/44.7):
			_distant.pitch_scale = 0.91 + 0.1*sin(_next)
			_distant.play()


func stop() -> void:
	_toll = -1.0
	if bell and bell.playing:
		bell.stop()
	if _loop and _loop.playing:
		_loop.stop()
	if _distant and _distant.playing:
		_distant.stop()
	_faded = 0.0
