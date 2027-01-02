extends Node3D
## Two local loops and small spatial cues. No global bus effects, music or
## network audio events. Start a cue only on its corresponding state change.

const HEARTH := preload("res://assets/audio/tavern/hearth.ogg")
const MURMUR := preload("res://assets/audio/tavern/murmur.ogg")
const HINGE := preload("res://assets/audio/tavern/hinge.ogg")
const CHAIR := preload("res://assets/audio/tavern/chair.ogg")
const POUR := preload("res://assets/audio/tavern/pour.ogg")
const DOWN := preload("res://assets/audio/tavern/set_down.ogg")
const SLIDE := preload("res://assets/audio/tavern/slide.ogg")

var _fire: AudioStreamPlayer3D
var _voices: AudioStreamPlayer3D
var _hinge: AudioStreamPlayer3D
var _chair: AudioStreamPlayer3D
var _pour: AudioStreamPlayer3D
var _down: AudioStreamPlayer3D
var _slide: AudioStreamPlayer3D
var _seats := {}
var _time := 2.0
var _fade := 0.0


func _ready() -> void:
	_fire = _source("Hearth", HEARTH, Vector3(-6.43, 0.82, 0), -16.0)
	_voices = _source("Murmur", MURMUR, Vector3(1.5, 1.31, 0.2), -15.0)
	_hinge = _source("Hinge", HINGE, Vector3(0, 1.42, 4.77), -10.0)
	_chair = _source("Chair", CHAIR, Vector3.ZERO, -12.0)
	_pour = _source("Pour", POUR, Vector3.ZERO, -5.0)
	_down = _source("SetDown", DOWN, Vector3.ZERO, -7.0)
	_slide = _source("Slide", SLIDE, Vector3.ZERO, -11.0)


func _source(label: String, clip: AudioStream, p: Vector3, gain: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.name = label
	source.stream = clip
	source.bus = &"SFX"
	source.position = p
	source.unit_size = 4.75
	source.max_distance = 15.0
	source.max_db = gain
	source.volume_db = gain
	add_child(source)
	return source


func opening() -> void:
	if not _hinge.playing:
		_hinge.play()


func seats(state: Dictionary, placements: Array[Transform3D]) -> void:
	for id: int in state:
		if not _seats.has(id) and _fade > 0.0:
			_chair.position = placements[state[id]].origin + Vector3.UP * 0.36
			_chair.pitch_scale = 0.95 + 0.032 * (state[id] % 5)
			_chair.play()
	_seats = state.duplicate()


func pour(place: Vector3) -> void:
	if _fade > 0.0:
		_time = 0.0
		_pour.position = place + Vector3.FORWARD * 1.15
		_down.position = place + Vector3.FORWARD * 0.77
		_slide.position = place
		_pour.play()


func ambience(delta: float, point: Vector3, door: float, indoors: float) -> void:
	var spill := (1.0 - smoothstep(0.6, 4.3, point.distance_to(Vector3(0, 0, 4.82)))) * door
	_fade = move_toward(_fade, maxf(indoors, spill * 0.62), delta * 1.62)
	for source: AudioStreamPlayer3D in [_fire, _voices]:
		if _fade > 0.001:
			source.volume_db = source.max_db + linear_to_db(_fade)
			if not source.playing:
				source.play()
		elif source.playing:
			source.stop()
	if _time >= 1.4:
		return
	var before := _time
	_time += delta
	if before < 0.89 and _time >= 0.89:
		_down.play()
	if before < 1.23 and _time >= 1.23:
		_slide.play()
