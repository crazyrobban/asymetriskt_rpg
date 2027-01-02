extends SceneTree
## Use real time so the mixer and the animation clock advance together.

const Slots := preload("res://characters/slots.gd")
const Steps := preload("res://player/footsteps.gd")
const Companion := preload("res://multiplayer/companion.gd")
var saves := DirAccess.create_temp("steps")
var capture := AudioEffectCapture.new()
var contacts: Array[StringName] = []
var failed := false
var player: CharacterBody3D


func _initialize() -> void:
	run.call_deferred()
	create_timer(35.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func peak() -> float:
	var result := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		result = maxf(result, frame.length())
	capture.clear_buffer()
	return result


func measure() -> int:
	await frames(24)
	capture.clear_buffer()
	contacts.clear()
	# Sample enough full strides to distinguish jogging from sneaking
	# regardless of which foot is about to land at the start of the clip.
	await frames(150)
	return contacts.size()


func check_companion(distance: float, audible: bool) -> void:
	var start := player.position + Vector3.RIGHT * distance
	var guest := Companion.new(Slots.active, start)
	current_scene.add_child(guest)
	contacts.clear()
	guest.footsteps.stepped.connect(contacts.append)
	capture.clear_buffer()
	for tick in 20:
		var target := start + Vector3.FORWARD * (tick * 0.17)
		guest.update_target(target, 0.0, 3.4, false, false, false, 0, 0, 0.0)
		await frames(3)
	check(contacts.size() >= 2, "Companion produced no stride")
	check((peak() > 0.01) == audible, "Unexpected companion volume at %s metres" % distance)
	# Stop sending poses without a final zero-speed packet.
	await frames(36)
	contacts.clear()
	await frames(24)
	check(contacts.is_empty() and guest.model.gait == 0.0, "Companion kept walking at its last position")
	guest.queue_free()
	await frames(30)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Rook", "Rogue") == OK, "Could not create Rogue")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	player = current_scene.player
	player.footsteps.stepped.connect(contacts.append)
	for voice in player.footsteps.voices:
		check(voice.bus == &"SFX" and voice.max_distance == 20.0, "Wrong spatial audio settings")
	for surface in Steps.CLIPS:
		check(Steps.CLIPS[surface].size() >= 2, "Missing variations")
		for clip in Steps.CLIPS[surface]:
			check(not clip.loop and clip.get_length() < 0.5 and clip.get_length() > 0.1, "Invalid step")
	var sfx := AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_mute(sfx, false)
	AudioServer.set_bus_volume_linear(sfx, 1.0)
	capture.buffer_length = 3.0
	AudioServer.add_bus_effect(0, capture)
	await frames(25)
	check(contacts.is_empty(), "Idle steps")
	Input.action_press("move_forward")
	var walking := await measure()
	check(peak() > 0.01 and contacts.has(&"stone"), "No audible stone steps")
	var ground := current_scene.get_node("Ground")
	ground.set_meta(&"footstep_surface", &"wood")
	Input.action_press("sprint")
	var running := await measure()
	check(peak() > 0.01 and contacts.has(&"wood"), "No audible wood steps")
	Input.action_release("sprint")
	ground.set_meta(&"footstep_surface", &"water")
	Input.action_press("sneak")
	await frames(2)
	Input.action_release("sneak")
	var quiet := await measure()
	check(peak() > 0.001 and contacts.has(&"water"), "No audible water steps")
	ground.remove_meta(&"footstep_surface")
	check(running > walking and walking > quiet and quiet > 0, "Cadence did not follow gait")
	for voice in player.footsteps.voices:
		check(voice.volume_db < -10.0, "Sneaking too loud")
	AudioServer.set_bus_mute(sfx, true)
	await frames(12)
	capture.clear_buffer()
	check(await measure() > 0 and peak() < 0.001, "SFX mute did not silence steps")
	AudioServer.set_bus_mute(sfx, false)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	contacts.clear()
	await frames(36)
	check(player.jumping and contacts.is_empty(), "Footsteps in midair")
	Input.action_release("move_forward")
	await frames(52)
	contacts.clear()
	await frames(44)
	check(contacts.is_empty(), "Steps continued at rest")
	await check_companion(2.0, true)
	await check_companion(30.0, false)
	AudioServer.remove_bus_effect(0, 0)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: stone, wood and water audio, SFX mute, no idle or air steps. Walk/sprint/sneak counts ", [walking, running, quiet])
	quit(1 if failed else 0)
