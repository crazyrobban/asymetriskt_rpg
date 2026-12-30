extends Node3D
## Short positional effects. A fixed pool bounds overlapping volleys.

const GROWL := preload("res://assets/audio/cinder_king/growl.ogg")
const LAMENT := preload("res://assets/audio/cinder_king/lament.ogg")
const WINGS := preload("res://assets/audio/cinder_king/wings.ogg")
const FLARE := preload("res://assets/audio/cinder_king/flare.ogg")
const RUPTURE := preload("res://assets/audio/cinder_king/rupture.ogg")
const TREAD := preload("res://assets/audio/cinder_king/tread.ogg")
const RING := preload("res://assets/audio/combat/greatsword_brandish.ogg")
const SWISH := preload("res://assets/audio/combat/attack_woosh_in_air_08.ogg")
const CLANG := preload("res://assets/audio/combat/hit_armor_2.ogg")
const HIT := preload("res://assets/audio/combat/hit_flesh.ogg")

var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0


func _ready() -> void:
	for i in 10:
		var voice := AudioStreamPlayer3D.new()
		voice.top_level = true
		voice.bus = &"SFX"
		voice.unit_size = 8.0
		voice.max_distance = 42.0
		voice.max_db = 0.0
		add_child(voice)
		_voices.append(voice)


func play(clip: AudioStream, point: Vector3, volume := -5.0, pitch := 1.0) -> void:
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.global_position = point
	voice.stream = clip
	voice.volume_db = volume
	voice.pitch_scale = pitch
	voice.play()


func silence() -> void:
	for voice in _voices:
		voice.stop()
