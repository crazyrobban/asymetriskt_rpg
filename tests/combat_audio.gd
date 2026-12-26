extends SceneTree
## Use real time so the mixer and the attack clock advance together.

const Imp := preload("res://enemies/demon_imp.tscn")
const Blade := preload("res://player/one_handed_blade.gd")
const Gear := preload("res://inventory/gear.gd")
const Flesh := preload("res://assets/audio/combat/hit_flesh.ogg")
var capture := AudioEffectCapture.new()
var failed := false
var player: CharacterBody3D
var swing: AudioStreamPlayer3D


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	current_scene.imp_timer.stop()
	player = current_scene.player
	swing = player.get_node("SwingSound")
	# The player may have muted effects in their saved preferences.
	check(swing.bus == &"SFX", "Swing is not routed to effects")
	var sfx := AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_mute(sfx, false)
	AudioServer.set_bus_volume_linear(sfx, 1.0)
	var bank: AudioStreamRandomizer = swing.stream
	check(bank.streams_count == 15 and not Flesh.loop, "Missing clips or looping impact")
	for i in bank.streams_count:
		var clip: AudioStreamOggVorbis = bank.get_stream(i)
		check(not clip.loop and clip.get_length() > 0.1 and clip.get_length() < 0.8,
				"Each woosh should be a single short swing")

	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, capture)
	await strike(null, true)
	var imp := Imp.instantiate()
	imp.position = Vector3.FORWARD * 1.2
	current_scene.get_node("Imps").add_child(imp)
	imp.set_physics_process(false)
	await physics_frame
	var flesh: AudioStreamPlayer3D = imp.hit_sound
	check(flesh.bus == &"SFX", "Impact is not routed to effects")
	check(flesh.stream == Flesh, "Wrong imp impact clip")
	await strike(flesh, false)
	check(imp.health == 35, "Punch missed the imp")
	imp.health = 10
	player.model.human.wear(Gear.ITEMS.Sword)
	await strike(flesh, false)
	check(not is_instance_valid(imp) and is_instance_valid(flesh), "Death cut off the impact")
	await strike(null, true)
	# Cancelling a windup must not produce either sound.
	player.attack.start(Gear.ITEMS.Sword)
	player.attack.cancel()
	await strike(null, false, false)
	await check_trauma_sound()
	AudioServer.remove_bus_effect(0, 0)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: audible punch and sword misses, imp impacts, killing blow, silent cancellation and Trauma audio")
	quit(1 if failed else 0)


func check_trauma_sound() -> void:
	var raider: CharacterBody3D = current_scene.raider
	raider.target = null
	raider.position = Vector3.FORWARD * 1.1
	raider.apply_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
	raider.apply_hit(Blade.Move.OVERHEAD, raider.opening(), Vector3.ZERO, Gear.ITEMS.Mace)
	await create_timer(1.0).timeout
	capture.clear_buffer()
	raider.apply_hit(Blade.Move.LOW_TRAUMA, 0, Vector3.ZERO, Gear.ITEMS.Dagger, true)
	var sound: AudioStreamPlayer3D = current_scene.get_node("TraumaImpact/Sound")
	check(sound.bus == &"SFX" and sound.playing, "Missing 3D Trauma sound on SFX")
	await create_timer(0.5).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, sample.length())
	check(peak > 0.01, "Silent Trauma application")


func strike(flesh: AudioStreamPlayer3D, expect_miss: bool, click := true) -> void:
	capture.clear_buffer()
	if click:
		Input.action_press("attack")
	var heard_swing := false
	var heard_impact := false
	for i in 90:
		await physics_frame
		if i == 3:
			Input.action_release("attack")
		heard_swing = heard_swing or swing.playing
		heard_impact = heard_impact or (flesh != null and flesh.playing)
	check(heard_swing == expect_miss, "Unexpected woosh playback state")
	check(heard_impact == (flesh != null), "Unexpected impact playback state")
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, sample.length())
	check((peak > 0.01) == click, "Unexpected mixer output, peak %f" % peak)
