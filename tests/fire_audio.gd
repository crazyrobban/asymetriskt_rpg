extends SceneTree
## Use real time so the mixer and the game can both reach each loop point.

const Sites := preload("res://levels/world/north_road/landmarks.gd")
const Town := preload("res://levels/world/north_road/highhaven.gd")
const Inn := preload("res://levels/world/tavern/soundscape.gd")

var capture := AudioEffectCapture.new()
var ear := Camera3D.new()
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func level() -> float:
	await create_timer(0.35).timeout
	capture.clear_buffer()
	await create_timer(0.36).timeout
	var samples := capture.get_buffer(capture.get_frames_available())
	var power := 0.0
	for frame in samples:
		power += frame.length_squared()
	return sqrt(power / maxi(1, samples.size()))


func run() -> void:
	var land := Node3D.new()
	root.add_child(land)
	current_scene = land
	land.add_child(ear)
	var sites := Sites.new()
	sites._root = land
	sites._camp(Vector3.ZERO)
	var town := Town.new()
	town._root = land
	town._rng = RandomNumberGenerator.new()
	town._fountain(Vector3.RIGHT * 45.0)
	var sfx := AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_mute(sfx, false)
	AudioServer.set_bus_volume_linear(sfx, 1.0)
	capture.buffer_length = 1.0
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, capture)
	var fire: AudioStreamPlayer3D = land.get_node("Campfire/Crackle")
	var water: AudioStreamPlayer3D = land.get_node("Fountain/Basin")
	for voice: AudioStreamPlayer3D in [fire, water]:
		var clip := voice.stream as AudioStreamOggVorbis
		check(clip.loop and clip.get_length() > 12.0 and voice.bus == &"SFX" and voice.max_db <= -12.0,
				"Loop, gain or bus on " + voice.name)
		ear.position = voice.global_position + Vector3.BACK * 2.8
		var near := await level()
		check(voice.playing and near > 0.0005 and near < 0.045, "Expected quiet loop on " + voice.name)
		voice.seek(clip.get_length() - 0.15)
		ear.position.z += 7.0
		var far := await level()
		check(voice.playing and voice.get_playback_position() < 2.0 and far > 0.0 and far < near * 0.66,
				"Distance falloff or wrap failed on " + voice.name)
		AudioServer.set_bus_mute(sfx, true)
		check(await level() < 0.00001, "Mute did not silence " + voice.name)
		AudioServer.set_bus_mute(sfx, false)
		ear.position.z += 14.0
		check(await level() < 0.00001 and not voice.playing, "Decoder kept running outside town")
	var inn := Inn.new()
	inn.position.x = 100.0
	land.add_child(inn)
	ear.global_position = inn._fire.global_position + Vector3.BACK * 3.0
	inn.ambience(1.0, Vector3.ZERO, 0.0, 1.0)
	inn._voices.stop()
	check(inn._fire.stream == fire.stream and inn._fire.max_db <= -15.0 and await level() > 0.0005,
			"The tavern did not reuse the quiet fire loop")
	inn.ambience(1.0, Vector3.BACK * 10.0, 0.0, 0.0)
	check(not inn._fire.playing, "Hearth stayed audible outside the closed door")
	AudioServer.remove_bus_effect(0, slot)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: fire pits, fountain and hearth wrap, attenuation, SFX mute and release")
	quit(1 if failed else 0)
