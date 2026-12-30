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
	editor._expand("Animation")
	var work = editor.workspace
	check(editor.mode == 1 and work.fields.size() == 7, "Expand heavy animation with pull hold")
	work.fields[6].slider.value = 100
	check(rig.tuning.values.hold == 100, "Pull hold in Animation")
	work.fields[6].reset.pressed.emit()
	check(rig.tuning.values.hold == rig.Tuning.BASE.hold, "Reset pull hold")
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
	work._switch("Cancellation")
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
	check(not rig.tracks["Light attack cancel"].has(true), "Disable light attack")
	check(rig.tracks["Shaft bash cancel"].count(true) > rig.cancel_parts.count("prep"), "Extend bash into windup")
	work.enabled["dodge"].button_pressed = false
	editor._physics_process(0)
	check(not rig.tracks["Dodge cancel"].has(true), "Disable dodge")
	work.cancel_button.pressed.emit()
	editor._physics_process(0)
	check(editor.mode == 0 and not editor.unsaved and rig.snapshot() == before and rig.cursor == marker,
		"Cancel restores all values and frame")
	editor.inspector.expand.emit("Animation", 1)
	check(editor.mode == 1, "Expand always returns to expanded view")
	work.layouts[0].pressed.emit()
	editor.inspector.expand.emit("Animation", 2)
	check(editor.mode == 2, "Direct full screen from compact view")
	work.fields[2].field.value = 280
	editor._physics_process(0)
	if "--screenshot" in OS.get_cmdline_user_args():
		await capture("animation")
	work._switch("Cancellation")
	work.fields[1].slider.value = 50
	work.fields[5].slider.value = 30
	work.enabled.bash.button_pressed = false
	editor._physics_process(0)
	work.save_button.pressed.emit()
	check(editor.mode == 0 and not editor.unsaved, "Save and return to preview")
	editor._expand("Cancellation")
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
		editor._expand("Cancellation")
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
	editor._expand("Animation", 2)
	work.fields[1].field.value = 444
	work.fields[1].reset.pressed.emit()
	check(rig.tuning.profiles[0][1] == rig.Tuning.PanelData.Light.TIMES[1], "Reset uses selected variant timing")
	work.cancel_button.pressed.emit()
	editor.select_action(A.HEAVY)
	rig.tuning.values.grip = 1
	rig.tuning.values.allow_heavy_bash = 1
	editor._physics_process(0)
	check(rig.tracks["Light attack cancel"].has(true) and rig.tracks["Shaft bash cancel"].has(true), "Left grip attack cancels")
	await _remaining_settings(editor)
	await _combos(editor)
	editor.free()
	if not failed:
		print("PASS: transition studies, chain builder, combo guide and pose comparison, heavy chain, beta playback, all settings layouts, guides, resets, search and isolated presets")
	quit(int(failed))


func capture(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/" + name + ".png")


func _remaining_settings(editor) -> void:
	var work = editor.workspace
	var rig = editor.preview
	var sections := []
	for move in [A.HEAVY, A.LIGHT, A.DRAW, A.OVERHEAD, A.KICK, A.PARRY, A.DODGE, A.BASH, A.IDLE]:
		editor.select_action(move)
		editor.playing = false
		editor._physics_process(0)
		var before: Dictionary = rig.snapshot()
		for section in editor.Settings.sections(rig):
			if section in ["Animation", "Cancellation"]:
				continue
			editor.inspector.expand.emit(section, 1)
			check(work.group.controls.size() > 0, "Empty section " + section)
			check(not work.quick_help.text.is_empty(), "Missing short explanation")
			if section == "Recovery" and move == A.HEAVY and "--screenshot" in OS.get_cmdline_user_args():
				await capture("recovery-expanded")
			work.layouts[2].pressed.emit()
			for key in work.group.controls:
				work._show_setting(key)
				var row = work.group.controls[key]
				check(not row.reset.text.is_empty(), "Reset missing for " + key)
				for guide in work.guide_labels:
					check(not guide.text.is_empty(), "Empty help for " + key)
			if section == "Recovery": work._show_setting("buffer_ms")
			if not section in sections and "--screenshot" in OS.get_cmdline_user_args():
				await capture(section.to_lower().replace(" ", "-"))
			sections.append(section)
			work.cancel_button.pressed.emit()
			editor._physics_process(0)
			check(rig.snapshot() == before, "Inspecting settings changed values")
		if move == A.HEAVY:
			check(not editor.Settings.sections(rig).has("Swing style"), "Hide swing variants")
			editor.inspector.folded["Animation"] = false
			editor.inspector.rebuild(true)
			var compact = editor.inspector.rows.get_children().filter(func(node): return node is SpinBox)
			compact[6].value = 100
			check(rig.tuning.values.hold == 100, "Compact editor updates the shared draft")
			editor._cancel_changes()
			editor._physics_process(0)
			editor._expand("Hit window", 2)
			work.group.controls.hit_open.slider.value = 25
			work.group.controls.hit_close.field.value = 80
			editor._physics_process(0)
			check(rig.cuts[A.HEAVY] == Vector2(25, 80), "Hit window edits")
			work.group.controls.hit_open.reset.pressed.emit()
			check(rig.cuts[A.HEAVY] == Vector2(0, 80), "Reset only the start")
			work._switch("Recovery")
			check(work.group.controls.has("miss"), "Move extra recovery on miss to Recovery")
			work.group.controls.buffer_ms.slider.value = 50
			editor._physics_process(0)
			check(rig.tracks["Input buffer"].count(true) == 3, "Measured input buffer")
			work._switch("Movement")
			work.group.controls.step.slider.value = 0.35
			editor._physics_process(0)
			check(is_equal_approx(rig.tuning.values.step, 0.35), "Fractional movement")
			work._switch("Preview setup")
			work.group.controls.range.field.value = 3.5
			work.group.controls.speed.selector.item_selected.emit(2)
			editor._physics_process(0)
			check(rig.contact == -1 and editor.rate.selected == 2, "Dummy and speed controls")
			work.cancel_button.pressed.emit()
			editor._physics_process(0)
			check(rig.snapshot() == before, "Restore edits across sections")
		if move == A.LIGHT:
			editor._expand("Combo window", 2)
			work.group.controls.early.selector.item_selected.emit(1)
			await process_frame
			editor._physics_process(0)
			work.group.controls.combo_open.field.value = 30
			work.group.controls.combo_close.field.value = 80
			editor._physics_process(0)
			check(rig.tuning.windows[0].is_equal_approx(Vector2(0.3, 0.8)), "Early input bounds")
			work.group.controls.combo_open.reset.pressed.emit()
			check(is_equal_approx(rig.tuning.windows[0].y, 0.8), "Restoring combo start keeps the customized end")
			work._reset_section()
			check(not rig.tuning.windows.has(0) and not rig.tuning.values.early, "Restore default reaction timing")
			work.cancel_button.pressed.emit()
		if move == A.PARRY:
			editor._expand("Parry", 1)
			work.group.controls.parry_success.field.value = 17
			check(work.group.controls.kick_window.field.max_value == 17, "Counter must fit in recovery")
			work.cancel_button.pressed.emit()
		if move == A.DODGE:
			editor._expand("Dodge", 2)
			work.group.controls.dodge_distance.field.value = 2.15
			work.group.controls.dodge_active.slider.value = 11
			editor._physics_process(0)
			work.save_button.pressed.emit()
			check(not editor.unsaved and rig.preset(false, rig.WORKING), "Persist dodge controls")
			check(is_equal_approx(rig.tuning.values.dodge_distance, 2.15) and rig.tuning.values.dodge_active == 11, "Load dodge controls")


func _combos(editor) -> void:
	editor.select_action(A.HEAVY)
	editor.playing = false
	editor._physics_process(0)
	editor._scrub(42)
	editor._expand("Animation")
	editor.workspace.fields[0].field.value = 340
	editor._physics_process(0)
	var draft: Dictionary = editor.preview.snapshot()
	var marker: int = editor.preview.cursor
	editor.tabs[1].pressed.emit()
	var page = editor.combos
	var rig = page.rig
	check(editor.active == rig and page.visible and not editor.workspace.visible, "Show combo preview only")
	await _transitions(editor)
	page.subtabs[1].pressed.emit()
	check(editor.playing and rig.cursor == 0 and page.builder.visible and not page.transitions.trail.visible,
		"Chain builder plays the full example without the analysis trail")
	print("Heavy chain starts ", rig.starts, ", hits ", rig.impacts, ", windows ", rig.windows, ", end ", rig.length)
	check(rig.starts.size() == 3 and rig.length < 1800, "Play the complete three-hit chain")
	if rig.starts.size() != 3:
		return
	for i in 3:
		editor._scrub(rig.starts[i])
		check(rig.action == [A.HEAVY, A.RISE, A.FINISH][i], "Wrong move at transition")
		check(rig.impacts[i] > rig.starts[i], "Each attack should hit")
		if i < 2:
			check(rig.windows[i].x >= rig.starts[i] and rig.windows[i].y <= rig.starts[i+1], "Invalid input window")
		page.selectors[i * 2].pressed.emit()
		check(not editor.playing and rig.cursor == rig.impacts[i] and rig.hit, "Card jumps to contact")
		var pose: Transform3D = rig.model.human.weapon.global_transform
		editor._step(1)
		editor._step(-1)
		check(pose.is_equal_approx(rig.model.human.weapon.global_transform), "Combo scrub must repeat the same pose")
		if i < 2:
			page.selectors[i * 2 + 1].pressed.emit()
			check(rig.cursor == rig.starts[i+1] and page.selected == i * 2 + 1, "Diamond jumps to transition")
	if "--screenshot" in OS.get_cmdline_user_args():
		page.selectors[1].pressed.emit()
		editor._scrub(rig.impacts[0])
		await capture("beta-combos")
		page.selectors[4].pressed.emit()
		await capture("beta-combo-attack")
	await _combo_guide(editor)
	editor._scrub(0)
	editor.rate.item_selected.emit(2)
	editor._toggle()
	editor._physics_process(0.1)
	check(rig.cursor == 3, "Half-speed combo playback")
	editor._scrub(rig.length - 1)
	editor._toggle()
	editor._physics_process(0.1)
	check(rig.action == A.HEAVY and rig.cursor == 2, "Loop from overhead to heavy")
	editor._loop()
	editor._scrub(rig.length - 1)
	editor._toggle()
	editor._physics_process(0.1)
	check(not editor.playing and rig.action == A.IDLE and rig.cursor == rig.length, "Stop at the end of the chain")
	editor.tabs[0].pressed.emit()
	check(editor.active == editor.preview and not page.visible and editor.workspace.visible, "Return to expanded Actions")
	check(editor.unsaved and editor.preview.snapshot() == draft and editor.preview.cursor == marker and not editor.playing,
		"Preserve unsaved Actions edits and paused frame")
	editor.workspace.cancel_button.pressed.emit()
	editor._physics_process(0)
	editor.tabs[1].pressed.emit()
	check(editor.combos == page and page.showing_transitions and rig.cursor == page.span.x and editor.playing,
		"Re-enter Combos in Action design")
	editor.tabs[0].pressed.emit()
	check(editor.panel.visible and editor.timeline.visible and editor.presets.visible, "Return to compact Actions")


func _combo_guide(editor) -> void:
	var page = editor.combos
	var rig = page.rig
	var screenshots := "--screenshot" in OS.get_cmdline_user_args()
	page.selectors[1].pressed.emit()
	page.expand_button.pressed.emit()
	check(page.expanded and not page.library.visible, "Expand the transition next to playback")
	if screenshots:
		await capture("beta-combo-expanded")
	page.selectors[3].pressed.emit()
	check(page.expanded and page.selected == 3, "Switch transitions in the expanded inspector")
	page.expand_button.pressed.emit()
	check(not page.expanded and page.library.visible, "Compact restores the library")
	editor._toggle()
	var saved: int = rig.cursor
	page.guide_button.pressed.emit()
	editor._physics_process(0.1)
	check(page.guide.visible and editor.playing and rig.cursor == saved, "Freeze the chain while reading")
	if screenshots:
		await capture("beta-combo-guide")
	for i in 2:
		page.guide.links[i].pressed.emit()
		var view = page.comparison
		check(view.visible and not page.guide.visible and view.move == i, "Open the right transition from the guide")
		check(view.mode == view.Mode.PAIR and view.spacing.selected == 0, "Default to adjacent poses")
		for side in 2:
			var sample = view.rigs[side]
			var tick: int = rig.starts[i + 1] + side
			rig.seek(tick)
			check(sample.cursor == tick and sample.model.human.weapon.global_transform.is_equal_approx(
				rig.model.human.weapon.global_transform), "Comparison must reproduce actual chained poses")
		rig.seek(saved)
		if screenshots and i == 0:
			await capture("beta-combo-pair")
		view.spacing.select(3)
		view.spacing.item_selected.emit(3)
		check(view.rigs[1].cursor - view.rigs[0].cursor == 23, "Widen comparison around the transition")
		if screenshots and i == 1:
			await capture("beta-combo-compare")
		view.modes[1].pressed.emit()
		check(view.panes[0].position == view.panes[1].position and view.panes[1].get_child(0).transparent_bg,
			"Overlay the later pose on the first")
		if screenshots and i == 0:
			await capture("beta-combo-overlay")
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(30, 12)
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		var initial: Transform3D = view.rigs[0].camera.transform
		view.panes[1].gui_input.emit(motion)
		check(not view.rigs[0].camera.transform.is_equal_approx(initial) and view.rigs[0].camera.transform.is_equal_approx(
			view.rigs[1].camera.transform), "Orbit from either pane keeps both cameras aligned")
		view.modes[2].pressed.emit()
		var first: int = view.rigs[0].cursor
		view._physics_process(1.0)
		check(view.rigs[0].cursor == first + 15, "Transition replays at quarter speed")
		view._physics_process(2.0)
		check(view.rigs[0].cursor < view.join_tick, "Replay loops around the selected transition")
		view.guide_requested.emit()
		page.handle_key(KEY_ESCAPE)
		check(view.visible and not page.guide.visible, "Return from guide to comparison")
		page.handle_key(KEY_SPACE)
		check(view.mode == view.Mode.PAIR, "Space switches between replay and comparison")
		page.handle_key(KEY_ESCAPE)
		check(not page.viewing_guide() and editor.playing and rig.cursor == saved, "Return to the original chain frame")
		page.guide_button.pressed.emit()
	page.guide.back.pressed.emit()
	page.compare_button.pressed.emit()
	check(page.comparison.move == 1 and page.comparison.visible, "Full screen follows the selected diamond")
	page.comparison.closed.emit()
	editor._physics_process(0.1)
	check(rig.cursor > saved, "Resume normal playback after closing comparison")


func _transitions(editor) -> void:
	var page = editor.combos
	var rig = page.rig
	var view = page.transitions
	var screenshots := "--screenshot" in OS.get_cmdline_user_args()
	check(page.showing_transitions and view.visible and not page.builder.visible, "Default to animation design")
	check(editor.playing and rig.cursor == view.span.x and rig.tips.size() == rig.length + 1, "Start a measured clip")
	check(is_equal_approx(rig.tuning.values.speed, 0.5), "Start the pose study at half speed")
	for i in 2:
		view.sources[i].pressed.emit()
		check(view.span.x < rig.impacts[i] and view.span.y > rig.impacts[i+1], "Show both impacts")
		for n in view.topics.size():
			view.topics[n].pressed.emit()
			check(not view.task.text.is_empty() and not view.advice.text.is_empty(), "Explain each design choice")
			check(view.task.get_line_count() <= 4 and view.advice.get_line_count() <= 4, "Fit animation guidance")
		view.topics[2 if i else 0].pressed.emit()
		for side in 2:
			view.endpoints[side].pressed.emit()
			var frame: int = rig.starts[i+1] + side
			check(not editor.playing and rig.cursor == frame, "Jump to last and first pose")
			check(rig.tips[frame].is_equal_approx(rig.model.human.weapon.global_transform * rig.TIP),
				"Match the actual axe trail when seeking")
			check(is_equal_approx(view.speeds[frame-1], rig.tips[frame-1].distance_to(rig.tips[frame]) * 60),
				"Measure axe speed from consecutive frames")
		if screenshots:
			await capture("beta-transition-%d" % i)
		view.compare_button.pressed.emit()
		check(page.comparison.visible and page.comparison.move == i, "Open selected pair in full screen")
		page.comparison.closed.emit()
		editor._scrub(rig.length)
		check(rig.cursor == view.span.y, "Stay in clip at end")
		editor._scrub(0)
		check(rig.cursor == view.span.x, "Home is the start of the selected clip")
		editor._scrub(view.span.y - 1)
		editor._toggle()
		editor._physics_process(0.1)
		check(rig.cursor == view.span.x + 2, "Loop only the selected transition")
		view.studies[i].pressed.emit()
		var comparison = page.comparison
		check(comparison.study and comparison.modes[2].disabled and not comparison.spacing.visible,
			"Unlinked samples have no animated connection")
		check(comparison.rigs[1].action == (A.OVERHEAD if i == 0 else A.HEAVY), "Use the separate windup")
		if screenshots:
			await capture("beta-unlinked-%d" % i)
		comparison.modes[1].pressed.emit()
		comparison.picker.item_selected.emit(i)
		check(not comparison.study and comparison.rigs[1].cursor == rig.starts[i + 1] + 1, "Restore chained pose")
		comparison.closed.emit()
	view.trail_button.pressed.emit()
	check(not view.trail.visible, "Turn off trail")
	view.trail_button.pressed.emit()
	page.subtabs[1].pressed.emit()
	check(page.span.y == rig.length and rig.tuning.values.speed == 1.0, "Builder speed and range")
	page.subtabs[0].pressed.emit()
	check(view.trail.visible and rig.tuning.values.speed == 0.5, "Restore analysis speed and trail")
