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
	create_timer(36.0).timeout.connect(func(): quit(1))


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
	await check_draws(sfx)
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
		print("PASS: blade draws, SFX mute, armor variants, misses, flesh hits, killing blow, cancellation and Trauma")
	quit(1 if failed else 0)


func toggle_blade() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	root.push_input(key)


func check_output(audible: bool, label: String) -> void:
	await create_timer(0.98).timeout
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, frame.length())
	capture.clear_buffer()
	check((peak > 0.01) == audible, "%s, mixer peak %f" % [label, peak])


func check_draws(sfx: int) -> void:
	var voice: AudioStreamPlayer3D = player.brandish
	var human = player.model.human
	check(voice.bus == &"SFX" and voice.max_distance > 0, "Draw must use spatial effects")
	await check_output(false, "Initial loadout")
	var panel = current_scene.inventory
	var clips := {
		Gear.ITEMS.Sword: "brandish_blade.ogg",
		Gear.ITEMS.Dagger: "brandish_dagger.ogg",
		Gear.ITEMS.Greatsword: "greatsword_brandish.ogg",
	}
	for weapon in clips:
		panel.open()
		panel.board.get_node(Gear.ITEMS.find_key(weapon)).activated.emit()
		panel.close()
		await check_output(true, "Equip " + clips[weapon])
		check(voice.stream != null and voice.stream.resource_path.get_file() == clips[weapon] and not voice.stream.loop,
				"Wrong draw stream")
		check(not voice.playing, "Held weapon replayed its draw")
		toggle_blade()
		await check_output(false, "Stow " + clips[weapon])
		toggle_blade()
		await check_output(true, "Draw " + clips[weapon])
		check(not human.sheathed, "Weapon stayed stowed")
	AudioServer.set_bus_mute(sfx, true)
	human.wear(Gear.ITEMS.Dagger | Gear.ITEMS.SecondDagger)
	await check_output(false, "Muted dual draw")
	AudioServer.set_bus_mute(sfx, false)
	human.wear(Gear.ITEMS.Dagger)
	await check_output(false, "Removed off-hand dagger")
	human.wear(Gear.ITEMS.Dagger | Gear.ITEMS.SecondDagger)
	await check_output(true, "Added off-hand dagger")
	human.wear(0)
	await physics_frame


func check_trauma_sound() -> void:
	var raider: CharacterBody3D = current_scene.raider
	raider.target = null
	raider.position = Vector3.FORWARD * 1.1
	var sound: AudioStreamPlayer3D = raider.hit_sound
	check(sound.bus == &"SFX" and sound.max_distance > 0.0, "Armor must use spatial effects")
	capture.clear_buffer()
	for clip in ["hit_armor.ogg", "hit_armor_2.ogg"]:
		raider.apply_hit(Blade.Move.STAB, 0, Vector3.ZERO, Gear.ITEMS.Dagger)
		check(sound.stream.resource_path.get_file() == clip and raider.health == 100,
				"Blocked dagger did not alternate armor clips")
		await check_output(true, clip)
	raider.apply_hit(Blade.Move.LEFT, 0, Vector3.ZERO, Gear.ITEMS.Sword)
	check(sound.playing and sound.stream == raider.ARMOR[0], "Missing armored sword hit")
	await check_output(true, "Sword against cuirass")
	raider.apply_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
	check(not sound.playing, "Leg sweep should not hit the cuirass")
	raider.apply_hit(Blade.Move.OVERHEAD, raider.opening(), Vector3.ZERO, Gear.ITEMS.Mace)
	check(sound.playing and sound.stream == raider.ARMOR[1], "Missing helmet knockoff")
	await check_output(true, "Helmet")
	raider.apply_hit(Blade.Move.OVERHEAD, 0, Vector3.ZERO, Gear.ITEMS.Dagger, true)
	check(sound.stream == Flesh, "Exposed head rang like armor")
	await check_output(true, "Exposed head")
	raider.apply_hit(Blade.Move.LOW_TRAUMA, 0, Vector3.ZERO, Gear.ITEMS.Dagger, true)
	check(not sound.playing, "Duplicate Trauma impact")
	sound = current_scene.get_node("TraumaImpact/Sound")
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
