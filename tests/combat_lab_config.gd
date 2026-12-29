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
	editor.settings_path = "res://.godot/config-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	await physics_frame
	await process_frame
	editor.set_physics_process(false)
	var rig = editor.preview
	editor.select_action(A.HEAVY)
	editor._physics_process(0.0)
	var original: Dictionary = rig.snapshot()
	editor.tabs[2].pressed.emit()
	var page = editor.config
	check(page.visible and page.tabs.size() == 6 and not editor.transport_bar.visible, "Config layout")
	check(page.action_links.has(A.HEAVY) and not page.reset.disabled, "Heavy attack damage controls")
	await capture("beta-config")
	await _properties(editor)
	page.tabs[2].pressed.emit()
	for i in page.navigation.size():
		page.navigation[i].pressed.emit()
		for j in page.ATTACK_SECTIONS.size():
			if page.section != j:
				page._section(j)
			check(page.reset.disabled == (j not in [0, 1, 2]), "Damage, stamina and physical effects are editable")
	page.tabs[3].pressed.emit()
	await capture("beta-config-status")
	for i in page.navigation.size():
		page.navigation[i].pressed.emit()
		check(page.reset.disabled and not page.description.text.is_empty(), "Status explanations")
	page.tabs[1].pressed.emit()
	check(not page.moveset_open and page.action_links.is_empty(), "Start with a folded moveset")
	await capture("beta-config-weapons")
	page.moveset_button.pressed.emit()
	check(page.action_links.size() == 6 and page.reset.disabled, "Six read-only great axe actions")
	await capture("beta-config-moveset")
	for i in [1, 2]:
		page.navigation[i].pressed.emit()
		check(not page.moveset_open, "Changing weapons collapses the list")
		page.moveset_button.pressed.emit()
		check(page.action_links.is_empty(), "Future weapons have no live actions")
	check(rig.snapshot() == original and not editor.unsaved, "Browsing keeps the draft intact")
	page.navigation[0].pressed.emit()
	page.moveset_button.pressed.emit()
	page.action_links[A.LIGHT].pressed.emit()
	editor._physics_process(0.0)
	check(editor.current_tab == 0 and rig.selected == A.LIGHT, "Open light attack from moveset")
	editor.select_action(A.HEAVY)
	editor._physics_process(0.0)
	editor.tabs[2].pressed.emit()
	page.tabs[4].pressed.emit()
	await capture("beta-config-rules")
	check(page.cells.size() == 22 and page.cells.allow_light_heavy.disabled, "Non-self pairs respect global permissions")
	page.navigation[1].pressed.emit()
	page.cells.cancel_heavy.button_pressed = true
	page.navigation[0].pressed.emit()
	check(not page.cells.allow_light_heavy.disabled, "Global permission unlocks Heavy attack")
	page.navigation[1].pressed.emit()
	page.reset.pressed.emit()
	page.navigation[0].pressed.emit()
	check(page.cells.allow_light_heavy.disabled, "Reset global permissions")
	page.cells.allow_heavy_parry.button_pressed = false
	check(editor.unsaved and not page.cancel_button.disabled, "Config marks the shared draft")
	editor.tabs[0].pressed.emit()
	editor._physics_process(0.0)
	editor._expand("Cancellation", 1)
	check(not editor.workspace.enabled.parry.button_pressed and not rig.tracks["Parry cancel"].has(true),
		"Config controls the Actions checkbox and measured timing")
	editor.workspace.enabled.parry.button_pressed = true
	editor.tabs[2].pressed.emit()
	check(page.cells.allow_heavy_parry.button_pressed, "Actions also updates Config")
	page.cells.allow_heavy_parry.button_pressed = false
	page.tabs[0].pressed.emit()
	page.group.controls.buffer_ms.field.value = 50
	check(rig.tuning.values.buffer_ms == 50, "Input timing shared")
	page.tabs[1].pressed.emit()
	page.moveset_button.pressed.emit()
	page.action_links[A.LIGHT].pressed.emit()
	check(editor.prompt.visible and editor.current_tab == 2, "Moveset links protect pending edits")
	editor.prompt.hide()
	page.cancel_button.pressed.emit()
	check(rig.snapshot() == original and not editor.unsaved, "Cancel restores all edits across sections")
	page.tabs[0].pressed.emit()
	await capture("beta-config-general")
	for i in page.navigation.size():
		page.navigation[i].pressed.emit()
		check(page.reset.disabled == (i == 3), "General live sections")
	page.tabs[4].pressed.emit()
	for i in [2, 3, 4, 5]:
		page.navigation[i].pressed.emit()
		check(page.reset.disabled == (i >= 4), "Combat rules live sections")
	page.navigation[0].pressed.emit()
	page.cells.allow_heavy_parry.button_pressed = false
	page.tabs[0].pressed.emit()
	page.navigation[0].pressed.emit()
	page.group.controls.buffer_ms.field.value = 50
	page.tabs[1].pressed.emit()
	page.navigation[0].pressed.emit()
	page.group.controls.base_damage.slider.value = 175
	page.group.controls.reach.field.value = 132.4
	page.tabs[2].pressed.emit()
	page.navigation[1].pressed.emit()
	if page.section != 0:
		page._section(0)
	page.group.controls[rig.Balance.key("damage_scale", A.HEAVY)].slider.value = 120
	page.save_button.pressed.emit()
	check(not editor.unsaved and page.save_button.disabled, "Save shared draft")
	var reopened = Editor.instantiate()
	reopened.settings_path = editor.settings_path
	editor.free()
	root.add_child(reopened)
	await process_frame
	var saved = reopened.preview.tuning.values
	check(not saved.allow_heavy_parry and saved.buffer_ms == 50, "Reload local cancellation and buffer settings")
	check(reopened.preview.impact(A.HEAVY).damage == 210 and is_equal_approx(reopened.preview.balance.reach, 132.4),
		"Reload weapon and individual attack properties")
	var file := ConfigFile.new()
	file.load(reopened.settings_path)
	file.set_value("3", "balance", {"attack_speed": 0})
	file.save(reopened.settings_path)
	check(not reopened.preview.preset(false, 3) and reopened.preview.impact(A.HEAVY).damage == 210,
		"Reject malformed properties before applying a preset")
	file.erase_section_key("3", "balance")
	file.save(reopened.settings_path)
	check(reopened.preview.preset(false, 3) and reopened.preview.balance == reopened.preview.Balance.defaults(),
		"Legacy preset gets stock properties")
	reopened.free()
	if not failed:
		print("PASS: Weapon tuning, impact playback, per-move effects, older presets, Config examples, movesets, shared cancellation, draft protection, save and cancel")
	quit(int(failed))


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")


func _properties(editor) -> void:
	var rig = editor.preview
	var page = editor.config
	var start: Dictionary = rig.snapshot()
	var contact: int = rig.contact
	var stock_length: int = rig.length
	page.tabs[1].pressed.emit()
	var rows: Dictionary = page.group.controls
	for key in rig.Balance.WEAPON:
		var row = rows[key]
		row.slider.value = row.slider.max_value
		check(page.badge.text == "ACTIVE" and "Default" in page.advice.text, "Explain " + key)
		row.reset.pressed.emit()
		check(is_equal_approx(rig.balance[key], row.stock), "Reset " + key)
	check(not editor.unsaved, "Individual resets clear the draft")
	rows.mass.slider.value = 17
	rows.base_damage.field.value = 120
	rows.push.field.value = 30
	rows.reach.field.value = 135
	rows.reach.reset.pressed.emit()
	check(rig.balance.mass == 17 and "60.0 cm push" in page.outcome.text, "Edit weight independently")
	page.reset.pressed.emit()
	check(rig.snapshot() == start, "Reset only weapon properties")
	page.group.controls.attack_speed.slider.value = 150
	editor.tabs[0].pressed.emit()
	editor.playing = false
	editor._physics_process(0.0)
	check(rig.length < stock_length and rig.contact < contact and rig.tuning.profiles == start.profiles,
		"Attack speed shortens playback without editing the authored profile")
	editor.tabs[2].pressed.emit()
	page.group.controls.attack_speed.reset.pressed.emit()
	page.group.controls.handling.slider.value = 60
	editor.tabs[0].pressed.emit()
	editor._physics_process(0.0)
	check(rig.contact > contact and rig.attack.timing.durations[3] == start.profiles[1][3],
		"Slower handling delays contact without stretching the strike")
	rig.tuning.values.range = 2.7
	rig.measure()
	check(rig.contact < 0, "Stock axe misses the distant dummy")
	editor.tabs[2].pressed.emit()
	page.group.controls.reach.slider.value = 165
	editor.tabs[0].pressed.emit()
	editor._physics_process(0.0)
	check(rig.contact > 0, "Extending the actual blade trace reaches the dummy")
	editor.tabs[2].pressed.emit()
	page.cancel_button.pressed.emit()
	check(rig.snapshot() == start, "Cancel restores reach and handling")
	page.group.controls.base_damage.field.value = 120
	page.group.controls.mass.field.value = 17
	page.tabs[0].pressed.emit()
	page.navigation[4].pressed.emit()
	page.group.controls.hitstop.slider.value = 100
	page.tabs[2].pressed.emit()
	var damage: String = rig.Balance.key("damage_scale", A.HEAVY)
	page.group.controls[damage].slider.value = 150
	check("180 damage" in page.outcome.text and "120 base" in page.note.text and rig.impact(A.LIGHT).damage == 72, "Attack modifiers are independent")
	page._section(2)
	page.group.controls[rig.Balance.key("pause_scale", A.HEAVY)].slider.value = 150
	page.group.controls[rig.Balance.key("push_scale", A.HEAVY)].slider.value = 125
	page.group.controls[rig.Balance.key("stagger_scale", A.HEAVY)].slider.value = 150
	page.group.controls.step.slider.value = 0.25
	check(rig.tuning.values.step == 0.25 and "50.0 cm push" in page.outcome.text, "Step and final push")
	await capture("beta-config-impact")
	editor.tabs[0].pressed.emit()
	editor._physics_process(0.0)
	editor._scrub(rig.contact - 1)
	editor.playing = true
	editor._physics_process(1.0 / 60.0)
	check(rig.impact_tick == rig.contact and "180 damage" in editor.impact_label.text, "Live result on contact")
	editor._physics_process(0.1)
	check(rig.cursor == rig.contact, "150 ms hitstop holds contact")
	editor._step(1)
	check(rig.cursor == rig.contact + 1 and rig.target.model.torso.rotation.x > 0, "Frame step skips pause")
	editor._scrub(rig.contact + 14)
	check(is_equal_approx(rig.target.position.z, -0.5) and rig.result.stagger == 450, "Push and stagger playback")
	await capture("beta-action-impact")
	editor._scrub(0)
	editor._scrub(rig.contact + 14)
	check(is_equal_approx(rig.target.position.z, -0.5), "Scrubbing cannot double the impulse")
	editor.tabs[2].pressed.emit()
	page.reset.pressed.emit()
	check(rig.impact(A.HEAVY).damage == 180 and rig.tuning.values.step == start.settings.step, "Reset only this section")
	page.cancel_button.pressed.emit()
	check(start == rig.snapshot(), "Discard impact edits across all pages")
	page.tabs[0].pressed.emit()
	page.navigation[0].pressed.emit()
