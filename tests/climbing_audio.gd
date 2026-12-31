extends "res://tests/climbing.gd"
## Real-time mixer check for emitted audio, volume, distance, mute and silence.

var capture := AudioEffectCapture.new()
var foley := Sounds.new()
var state := Motion.new()
var heard: Array[StringName] = []
var bus: int


func peak() -> float:
	var result := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		result = maxf(result, maxf(absf(sample.x), absf(sample.y)))
	capture.clear_buffer()
	return result


func listen(kind: int, cue: StringName, wood := false, distance := 0.0) -> float:
	state.start(Motion.FREE)
	foley.sync(state)
	await frames(9)
	foley.position = player.position + Vector3.RIGHT * distance
	heard.clear()
	capture.clear_buffer()
	state.start(kind)
	state.wood = wood
	state.height = 1.81
	foley.sync(state)
	# Repeated copies of the same network pose must be silent.
	for i in 16:
		foley.sync(state)
		await frames(4)
	check(heard == [cue], "Expected one %s event, heard %s" % [cue, heard])
	return peak()


func run() -> void:
	Slots.directory = saves.get_current_dir()
	if Slots.create(0, "Rook", "Rogue") != OK:
		quit(1)
		return
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	player = current_scene.player
	pose = player.climb.pose
	current_scene.add_child(foley)
	foley.played.connect(heard.append)
	bus = AudioServer.get_bus_index(&"SFX")
	AudioServer.set_bus_mute(bus, false)
	AudioServer.set_bus_volume_linear(bus, 1.0)
	capture.buffer_length = 2.5
	AudioServer.add_bus_effect(0, capture)
	await frames(36)
	capture.clear_buffer()
	await frames(8)
	check(peak() < 0.0001, "The scene was not quiet")
	var full := await listen(Motion.CATCH, &"grip")
	check(full > 0.01 and full < 0.99, "Stone grip out of range")
	check(await listen(Motion.CATCH, &"timber", true) > 0.01, "Missing wooden grip")
	check(await listen(Motion.BRACE, &"wall") > 0.01, "Missing boot plant")
	check(await listen(Motion.PULL, &"haul") > 0.01, "Missing pull-up")
	check(await listen(Motion.DROP, &"let_go") > 0.01, "Missing release")
	check(await listen(Motion.KICK, &"let_go") > 0.01, "Missing wall jump")
	var far := await listen(Motion.CATCH, &"grip", false, 12.0)
	check(far < full and far > 0.0001, "Wrong attenuation")
	check(await listen(Motion.CATCH, &"grip", false, 30.0) < 0.0001, "Hearing out-of-range contact")
	AudioServer.set_bus_volume_linear(bus, 0.25)
	var quiet := await listen(Motion.CATCH, &"grip")
	check(quiet > full * 0.20 and quiet < full * 0.30, "SFX volume not applied")
	AudioServer.set_bus_mute(bus, true)
	check(await listen(Motion.PULL, &"haul") < 0.0001, "Climbing ignored SFX mute")
	AudioServer.set_bus_mute(bus, false)
	state.start(Motion.HANG)
	for i in 48:
		foley.sync(state)
		await physics_frame
	check(peak() < 0.0001, "Idle hang was audible")
	AudioServer.remove_bus_effect(0, 0)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: stone, timber, boot, haul, release, kick, distance, volume, mute and quiet hold")
	quit(1 if failed else 0)
