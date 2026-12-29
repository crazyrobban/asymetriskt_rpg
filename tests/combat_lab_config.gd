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
	check(page.visible and page.tabs.size() == 5 and not editor.transport_bar.visible, "Config layout")
	check(page.action_links.has(A.HEAVY) and page.reset.disabled, "Read-only heavy attack example")
	await capture("beta-config")
	for i in page.navigation.size():
		page.navigation[i].pressed.emit()
		for j in page.ATTACK_SECTIONS.size():
			if page.section != j:
				page._section(j)
			check(page.badge.text in ["INHERITED", "EXAMPLE"], "Attack attributes are examples")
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
		check(page.reset.disabled == (i >= 2), "General live sections")
	page.tabs[4].pressed.emit()
	for i in [2, 3, 4, 5]:
		page.navigation[i].pressed.emit()
		check(page.reset.disabled == (i >= 4), "Combat rules live sections")
	page.navigation[0].pressed.emit()
	page.cells.allow_heavy_parry.button_pressed = false
	page.tabs[0].pressed.emit()
	page.navigation[0].pressed.emit()
	page.group.controls.buffer_ms.field.value = 50
	page.save_button.pressed.emit()
	check(not editor.unsaved and page.save_button.disabled, "Save shared draft")
	var reopened = Editor.instantiate()
	reopened.settings_path = editor.settings_path
	editor.free()
	root.add_child(reopened)
	await process_frame
	var saved = reopened.preview.tuning.values
	check(not saved.allow_heavy_parry and saved.buffer_ms == 50, "Reload local cancellation and buffer settings")
	reopened.free()
	if not failed:
		print("PASS: Config examples, movesets, shared cancellation, draft protection, save and cancel")
	quit(int(failed))


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
