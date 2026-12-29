extends SceneTree
## Matched Combat Practice views. Use a graphics driver with VSync off.
## Pass -- live=6 to fight two packs. Append warband for specialist packs.

const Arena := preload("res://levels/block_practice.tscn")
const Imp := preload("res://enemies/demon_imp.tscn")
const Slots := preload("res://characters/slots.gd")
const G := preload("res://inventory/gear.gd").ITEMS
const DIRECTIONS := [&"move_forward", &"move_back", &"move_right", &"move_left"]
const ATTACKS := [56, 111, 168, 223, 277, 331, 385, 440]
const CLIPS := [&"Idle", &"Walk", &"Attack"]

var saves := DirAccess.create_temp("imp-profile")
var folder := ""
var live := 0
var warband := false
var rows: Array[Dictionary] = []


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")
		elif arg == "warband":
			warband = true
		elif arg.begins_with("live="):
			live = int(arg.trim_prefix("live="))
			if live not in [3, 6]:
				push_error("Use live=3 or live=6")
				quit(1)
				return
	if folder and DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create output directory " + folder)
		quit(1)
		return
	if DisplayServer.get_name() == "headless" or not saves:
		push_error("Use a graphics driver and a writable temporary directory")
		quit(1)
		return
	await process_frame
	root.borderless = true
	var prefs := root.get_node("Preferences")
	prefs.values.shadows = true
	prefs.values.high_quality = true
	prefs.values.gore = true
	prefs.values.compact_hud = true
	prefs.set_display("Windowed", Vector2i(1920, 1080))
	Slots.directory = saves.get_current_dir()
	if Slots.create(0, "Sage", "Warrior") != OK or not Slots.select(0):
		quit(1)
		return
	var level := Arena.instantiate()
	root.add_child(level)
	current_scene = level
	level.raider.target = null
	if live:
		level.player.model.human.wear(G.Sword | G.IronChain | G.ChainHelm | G.ChainGloves | G.ChainPants | G.ChainBoots)
		for i in 130:
			await process_frame
		await measure(live, 480)
	else:
		await lineup(level)
	if folder:
		var file := FileAccess.open(folder.path_join("profile.json"), FileAccess.WRITE)
		if not file:
			quit(1)
			return
		file.store_string(JSON.stringify({
			"adapter": RenderingServer.get_video_adapter_name(),
			"renderer": RenderingServer.get_current_rendering_method(),
			"engine": Engine.get_version_info().string, "size": str(root.size),
			"camera": str(root.get_camera_3d().global_transform),
			"live": live, "warband": warband, "views": rows,
		}, "\t"))
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit()


func lineup(level: Node) -> void:
	level.imp_timer.stop()
	level.raider.hide()
	var imps := level.get_node("Imps")
	for count in [0, 1, 3, 12, 24]:
		for i in range(imps.get_child_count(), count):
			var imp := Imp.instantiate()
			var row := i / 6
			var x: float = [0, -1, 1, -2, 2, 3][i % 6] * 1.35 + (0.46 if row % 2 else 0.0)
			imp.position = Vector3(x, 0, -2.05 - row * 2.4)
			imp.rotation.y = PI
			imps.add_child(imp)
			imp.set_physics_process(false)
			var clip: StringName = CLIPS[i % CLIPS.size()]
			var anim: AnimationPlayer = imp.get_node("Model/AnimationPlayer")
			anim.play(clip)
			anim.seek(fmod(0.13 * i, anim.current_animation_length), true)
			if clip == &"Attack":
				anim.animation_finished.connect(func(done): anim.play(done))
		for frame in 60:
			await process_frame
		await measure(count, 240)
		if folder:
			root.get_texture().get_image().save_jpg(folder.path_join("pack-%d.jpg" % count), 0.94)


func measure(count: int, frames: int) -> void:
	var times := PackedFloat64Array()
	var calls := 0.0
	var primitives := 0.0
	if live:
		# Compare the same armor rolls and attack sequence across launches.
		seed(136)
	var last := Time.get_ticks_usec()
	if live:
		for i in live / 3:
			if warband:
				current_scene._spawn_pack([current_scene.ImpAxeman, current_scene.CrossbowImp, current_scene.ImpShaman])
			else:
				current_scene._spawn_pack()
	for frame in frames:
		if live and frame == 23:
			current_scene.player.target_lock.cycle()
		var attack := ATTACKS.find(frame) if live else -1
		if attack >= 0:
			Input.action_press(DIRECTIONS[attack % DIRECTIONS.size()])
			Input.action_press("attack")
		await process_frame
		if attack >= 0:
			Input.action_release("attack")
			Input.action_release(DIRECTIONS[attack % DIRECTIONS.size()])
		var now := Time.get_ticks_usec()
		times.append((now - last) * 0.001)
		last = now
		calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var first := times[0]
	times.sort()
	var median := (times[frames / 2 - 1] + times[frames / 2]) * 0.5
	var p95 := times[ceili(frames * 0.95) - 1]
	var memory := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	rows.append({"imps": count, "frames": frames, "median": median, "p95": p95,
			"first": first, "max": times[-1],
			"over_16_7ms": frames - times.bsearch(1000.0 / 60.0, false),
			"over_33_3ms": frames - times.bsearch(1000.0 / 30.0, false),
			"draws": calls / frames, "primitives": primitives / frames, "vram": memory})
	if live:
		print("Live fight with %d HP left, spawn %.2f ms, worst %.2f ms" % [
				current_scene.player.health, first, times[-1]])
	print("%2d imps  %5.2f ms  p95 %5.2f  %5.0f draws  %8.0f primitives  %.2f MiB" % [
			count, median, p95, calls / frames, primitives / frames, memory / 1048576.0])
