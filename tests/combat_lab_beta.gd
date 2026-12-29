extends SceneTree

const Editor := preload("res://tools/combat_lab_beta/combat_lab_beta.tscn")
const A := preload("res://tools/combat_lab_beta/preview.gd").Action
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _run() -> void:
	var editor = Editor.instantiate()
	root.add_child(editor)
	await physics_frame
	await process_frame
	var rig = editor.preview
	editor.set_physics_process(false)
	check(rig.tuning.path != rig.Tuning.new().path, "Stable preset must be isolated")
	rig.tuning.path = "res://.godot/beta-test.cfg"
	for action in editor.library:
		check(editor.library[action].is_visible_in_tree(), "Missing action in library")
		editor.select_action(action)
		editor.playing = false
		editor._physics_process(0.0)
		print(rig.NAMES[action], "  ", rig.length, " ticks, hit ", rig.contact, " ", rig.tracks.keys())
		check(rig.length > 10 and rig.length < 600, "Invalid action length")
		var tick := int(rig.length / 2)
		editor._scrub(tick)
		var pose: Transform3D = rig.model.human.weapon.global_transform
		editor._step(1)
		editor._step(-1)
		check(rig.cursor == tick and pose.is_equal_approx(rig.model.human.weapon.global_transform),
			"Replay diverged for " + rig.NAMES[action])
		editor._scrub(rig.length)
		check(rig.action == A.IDLE, "Action failed to complete")
		if action == A.KICK:
			check("Kick" in rig.phases, "Kick was not triggered")
	editor.select_action(A.HEAVY)
	editor.playing = false
	editor._physics_process(0)
	check(rig.tracks.Combo.has(true) and rig.tracks.Hit.has(true), "Expected heavy windows")
	check(rig.tracks["Input buffer"].has(true) and rig.tracks["Parry cancel"].has(true), "Expected buffer and cancel")
	editor._scrub(rig.contact if rig.contact > 0 else 49)
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/combat-lab-beta.png")
	var original: Array = rig.tuning.profiles[1].duplicate()
	editor._phase(0, 40)
	editor._combo(0, 3)
	rig.cuts[A.HEAVY] = Vector2(10, 70)
	check(rig.preset(true, 0), "Cannot save beta slot")
	editor._preset(2)
	check(rig.tuning.profiles[1] == original, "Reset failed")
	check(rig.preset(false, 0), "Cannot load beta slot")
	check(rig.cuts.get(A.HEAVY) == Vector2(10, 70), "Lost hit window")
	check(rig.tuning.profiles[1][0] == original[0] + 40 and rig.tuning.profiles[1][1] == original[1] - 40, "Lost phase change")
	editor._physics_process(0)
	check(rig.tracks.Combo.find(true) == 3, "Incorrect combo opening")
	rig.cuts[A.HEAVY] = Vector2(0, 1)
	editor._edit()
	editor._physics_process(0)
	check(rig.contact == -1, "Narrowed sweep should miss")
	editor._preset(2)
	editor._physics_process(0)
	check(rig.contact > 0, "Default sweep should hit")
	var prep = editor.inspector.rows.get_children().filter(func(node): return node is SpinBox)[0]
	prep.value = 230
	editor._physics_process(0)
	check(rig.tuning.profiles[1][0] == 230, "Inspector must update the active profile")
	editor.looping = false
	editor._scrub(rig.length - 1)
	editor._toggle()
	editor._physics_process(0.1)
	check(not editor.playing and rig.cursor == rig.length, "Loop disabled must stop on the last frame")
	editor._filter("dodge")
	check(editor.library[A.DODGE].visible and not editor.library[A.HEAVY].visible, "Search failed")
	editor._filter("")
	check(editor.library[A.HEAVY].visible, "Clearing search must show the whole list")
	editor.free()
	if not failed:
		print("PASS: beta action playback, windows, search and isolated presets")
	quit(int(failed))
