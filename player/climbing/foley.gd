extends Node3D
## Read animation transitions on both local and remote models. A pose packet
## can repeat for several frames, but each hand or foot should sound once.

signal played(cue: StringName)

const Motion := preload("res://player/climbing/motion.gd")
const CLIPS := {
	&"grip": preload("res://assets/audio/climbing/grip.ogg"),
	&"timber": preload("res://assets/audio/climbing/timber.ogg"),
	&"haul": preload("res://assets/audio/climbing/haul.ogg"),
	&"let_go": preload("res://assets/audio/climbing/let_go.ogg"),
	&"wall": preload("res://assets/audio/climbing/wall.ogg"),
}

var _last := Motion.FREE
var _phase := 0.0
var _voices: Array[AudioStreamPlayer3D] = []
var _index := 0


func _play(cue: StringName, height: float, volume: float, pitch := 1.0) -> void:
	if _voices.size() < 3:
		var voice := AudioStreamPlayer3D.new()
		voice.top_level = true
		voice.bus = &"SFX"
		voice.unit_size = 4.5
		voice.max_db = 0.0
		voice.max_distance = 21.0
		add_child(voice)
		_voices.append(voice)
	var sound := _voices[_index]
	_index = (_index + 1) % 3
	sound.global_position = global_position + Vector3.UP * height
	sound.stream = CLIPS[cue]
	sound.volume_db = volume
	sound.pitch_scale = pitch
	sound.play()
	played.emit(cue)


func sync(pose: Motion) -> void:
	if pose.move != _last:
		_last = pose.move
		_phase = 0.0
		match _last:
			Motion.BRACE: _play(&"wall", 0.6, -6.0)
			Motion.KICK: _play(&"let_go", 0.7, -6.0, 0.91)
			Motion.CATCH: _play(&"timber" if pose.wood else &"grip", pose.height, -3.0)
			Motion.PULL, Motion.LOWER: _play(&"haul", 1.2, -3.2)
			Motion.DROP: _play(&"let_go", 1.45, -5.0)
	if _last == Motion.LEFT or _last == Motion.RIGHT:
		# The one-tick pause between steps may fall between packets.
		# Count the first hand even if a late packet skipped its approach.
		if pose.phase < _phase:
			_phase = 0.0
		if _phase < 0.26 and pose.phase >= 0.26:
			_play(&"timber" if pose.wood else &"grip", pose.height, -9.0, 1.13)
		if _phase < 0.68 and pose.phase >= 0.68:
			_play(&"timber" if pose.wood else &"grip", pose.height, -11.0, 0.96)
	elif _last == Motion.VAULT and _phase < 0.22 and pose.phase >= 0.22:
		_play(&"timber", pose.height, -11.0, 1.06)
	elif _last == Motion.LOWER and _phase < 0.46 and pose.phase >= 0.46:
		_play(&"timber" if pose.wood else &"grip", pose.height, -6.0)
	_phase = pose.phase
