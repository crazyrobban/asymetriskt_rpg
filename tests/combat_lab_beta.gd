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
	editor.settings_path = "res://.godot/beta-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	await physics_frame
	await process_frame
	var rig = editor.preview
	editor.set_physics_process(false)
	check(rig.tuning.path != rig.Tuning.new().path, "Stable preset must be isolated")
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
	var before: Dictionary = rig.snapshot()
	var marker: int = rig.cursor
	editor._expand(false)
	var work = editor.workspace
	check(editor.mode == 1 and work.fields.size() == 6, "Expand animation")
	work.fields[0].slider.value = 300
	editor._physics_process(0)
	check(rig.tuning.profiles[1][0] == 300 and editor.unsaved, "Edit animation graph")
	if "--screenshot" in OS.get_cmdline_user_args():
		await capture("animation-split")
	work.fields[1].slider.value = 500
	work.fields[0].reset.pressed.emit()
	editor._physics_process(0)
	check(rig.tuning.profiles[1][0] == 180 and rig.tuning.profiles[1][1] == 500, "Reset one phase only")
	work.fields[1].reset.pressed.emit()
	work.fields[0].slider.value = 300
	editor._physics_process(0)
	work._switch(true)
	check(work.enabled.keys() == ["parry", "dodge", "light", "bash"], "Heavy cancel destinations")
	check(work.fields.size() == 8, "Each heavy cancel needs preparation and windup controls")
	for target in ["light", "bash"]:
		var track: Array = rig.tracks[rig.cancel_track(target)]
		check(track.has(true) and track.count(true) == rig.cancel_parts.count("prep"), "Default preparation cancel " + target)
	if "--screenshot" in OS.get_cmdline_user_args():
		await capture("cancel-expanded")
	work.layouts[2].pressed.emit()
	check(editor.mode == 2, "Full screen layout")
	work.fields[1].field.value = 65
	editor._physics_process(0)
	check(rig.tuning.values.parry_heavy_pct == 65, "Change parry windup")
	check(work.fields[1].slider.value == 65, "Keep slider and number in sync")
	if "--screenshot" in OS.get_cmdline_user_args():
		await capture("cancellation")
	check(work.guide_labels[2].text.contains("65%") and work.guide_labels[2].text.contains("%d frames" % work.fields[1].count),
		"Guide must report measured frames for the edited percentage")
	work.fields[0].slider.value = 70
	work.fields[1].reset.pressed.emit()
	editor._physics_process(0)
	check(rig.tuning.values.parry_heavy_pct == 40 and work.fields[0].field.value == 70,
		"Reset only the parry windup to Balanced")
	work.fields[0].reset.pressed.emit()
	work.enabled["light"].button_pressed = false
	work.fields[7].slider.value = 50
	editor._physics_process(0)
	check(not rig.tracks["Light cut cancel"].has(true), "Disable light cut")
	check(rig.tracks["Shaft bash cancel"].count(true) > rig.cancel_parts.count("prep"), "Extend bash into windup")
	work.enabled["dodge"].button_pressed = false
	editor._physics_process(0)
	check(not rig.tracks["Dodge cancel"].has(true), "Disable dodge")
	work.cancel_button.pressed.emit()
	editor._physics_process(0)
	check(editor.mode == 0 and not editor.unsaved and rig.snapshot() == before and rig.cursor == marker,
		"Cancel restores all values and frame")
	editor.inspector.expand.emit(false, 1)
	check(editor.mode == 1, "Expand always returns to expanded view")
	work.layouts[0].pressed.emit()
	editor.inspector.expand.emit(false, 2)
	check(editor.mode == 2, "Direct full screen from compact view")
	work.fields[2].field.value = 280
	editor._physics_process(0)
	if "--screenshot" in OS.get_cmdline_user_args():
		await capture("animation")
	work._switch(true)
	work.fields[1].slider.value = 50
	work.fields[5].slider.value = 30
	work.enabled.bash.button_pressed = false
	editor._physics_process(0)
	work.save_button.pressed.emit()
	check(editor.mode == 0 and not editor.unsaved, "Save and return to preview")
	editor._expand(true)
	work.fields[1].reset.pressed.emit()
	check(rig.tuning.values.parry_heavy_pct == 40 and editor.unsaved, "Reset must not use a custom saved value")
	work.fields[0].field.value = 25
	editor._physics_process(0)
	check(rig.tuning.values[rig.Tuning.Rules.key("heavy", "parry", "prep")] == 25, "Independent preparation setting")
	editor._guard(editor.select_action.bind(A.DODGE))
	check(editor.prompt.visible and rig.selected == A.HEAVY, "Guard unsaved action changes")
	editor.prompt.hide()
	editor._cancel_changes()
	editor._physics_process(0)
	check(rig.tuning.values.parry_heavy_pct == 50, "Cancel undoes individual resets")
	var reopened = Editor.instantiate()
	reopened.settings_path = editor.settings_path
	root.add_child(reopened)
	check(reopened.preview.tuning.values.parry_heavy_pct == 50 and reopened.preview.tuning.profiles[1][2] == 280,
		"Reopen saved edits")
	check(reopened.preview.tuning.values.light_heavy_pct == 30 and not reopened.preview.tuning.values.allow_heavy_bash,
		"Reopen attack cancellation edits")
	reopened.free()
	editor._preset(2)
	editor._physics_process(0)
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
	for move in [A.DRAW, A.OVERHEAD, A.LIGHT, A.BASH]:
		editor.select_action(move)
		editor.playing = false
		editor._physics_process(0)
		editor._expand(true)
		editor._layout(2)
		check(work.enabled.keys() == rig.cancel_targets(), "All valid targets listed")
		check(not work.enabled.has(rig.SOURCES[move]), "No self cancellation")
		check(work.enabled.heavy.disabled, "Heavy replacement disabled by default")
		work._reset_section()
		work.cancel_button.pressed.emit()
		editor._physics_process(0)
	editor.select_action(A.LIGHT)
	rig.tuning.values.cut_style = 0
	editor.playing = false
	editor._physics_process(0)
	editor._expand(false, 2)
	work.fields[1].field.value = 444
	work.fields[1].reset.pressed.emit()
	check(rig.tuning.profiles[0][1] == rig.Tuning.PanelData.Light.TIMES[1], "Reset uses selected variant timing")
	work.cancel_button.pressed.emit()
	editor.select_action(A.HEAVY)
	rig.tuning.values.grip = 1
	rig.tuning.values.allow_heavy_bash = 1
	editor._physics_process(0)
	check(rig.tracks["Light cut cancel"].has(true) and rig.tracks["Shaft bash cancel"].has(true), "Left grip attack cancels")
	editor.free()
	if not failed:
		print("PASS: beta action playback, windows, search and isolated presets")
	quit(int(failed))


func capture(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
