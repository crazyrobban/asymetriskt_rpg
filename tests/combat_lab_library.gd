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
	page.tabs[5].pressed.emit()
	var npc = page.npc
	check(npc.matches.size() > 25 and npc.matches.has("astrid") and npc.matches.has("mourner"), "NPC templates and unique people")
	check(npc.Data.records.imp.stock.damage == 5 and npc.Data.records.raider.stock.max_health == 100, "Game defaults")
	await capture("beta-npc-library")
	npc.filters[1].pressed.emit()
	check(npc.matches == ["raider", "imp"], "Combat flag")
	npc.type_menu.item_selected.emit(1)
	check(npc.matches == ["imp"] and npc.selected == "imp", "Combat AND Demon")
	npc.sections[1].pressed.emit()
	await capture("beta-npc-combat")
	npc.controls.damage.value = 12
	check(rig.npc_edits.imp.damage == 12 and editor.unsaved, "Edit a scene value locally")
	npc._reset_one("damage")
	check(not editor.unsaved and npc.controls.damage.value == 5, "Reset individual enemy field")
	npc.controls.damage.value = 11
	npc.sections[2].pressed.emit()
	npc.controls.sight_range.value = 15
	page.reset.pressed.emit()
	check(npc.controls.sight_range.value == 10 and rig.npc_edits.imp.damage == 11, "Reset just the detection section")
	npc.sections[0].pressed.emit()
	npc.controls.combat.button_pressed = false
	check(not npc.matches.has("imp"), "Reclassifying updates filters")
	npc.filters[2].pressed.emit()
	npc.search.text = "imp"
	npc.search.text_changed.emit(npc.search.text)
	check(npc.matches.has("imp"), "Non-combat search")
	npc._select("imp")
	check(npc.sections.size() == 2, "Hide combat settings")
	npc.controls.combat.button_pressed = true
	npc.filters[1].pressed.emit()
	check(npc.matches == ["imp"] and rig.npc_edits.imp.damage == 11, "Re-enable without losing edits")
	npc._clear()
	npc.search.text = "astrid"
	npc.search.text_changed.emit(npc.search.text)
	check(npc.matches == ["astrid"], "Find a unique character")
	npc.controls.kind.item_selected.emit(1)
	npc.controls.combat.button_pressed = true
	npc.sections[1].pressed.emit()
	check(page.reset.disabled and npc.controls.is_empty(), "A flag never invents combat AI")
	npc._clear()
	npc.filters[1].pressed.emit()
	npc.type_menu.item_selected.emit(1)
	check(npc.matches == ["imp", "astrid"], "Combined type and flag after editing")
	npc.search.text = "no such name"
	npc.search.text_changed.emit(npc.search.text)
	check(npc.matches.is_empty() and page.reset.disabled, "Empty results")
	npc._clear()
	page.cancel_button.pressed.emit()
	check(rig.snapshot() == original and page.npc.matches.size() > 25, "Discard local NPC edits")
	npc = page.npc
	npc._select("imp")
	npc.sections[1].pressed.emit()
	npc.controls.max_health.value = 73
	npc.sections[0].pressed.emit()
	npc.controls.title.text = "Test imp"
	npc.controls.title.text_changed.emit("Test imp")
	page.tabs[0].pressed.emit()
	page.navigation[2].pressed.emit()
	await capture("beta-stamina-general")
	page.group.controls.capacity.slider.value = 120
	page.group.controls.rest_ms.slider.value = 100
	page.group.controls.regen.slider.value = 30
	page.group.controls.exhaustion.slider.value = 25
	page.tabs[1].pressed.emit()
	page.group.controls[page.Stamina.scale_key(0)].field.value = 150
	page.tabs[2].pressed.emit()
	page._section(1)
	var fields: Array = page.Stamina.keys(0, A.HEAVY)
	page.group.controls[fields[0]].slider.value = 20
	page.group.controls[fields[1]].slider.value = 7
	page.group.controls[fields[2]].slider.value = 3
	check("Hit 30" in page.stamina_summary.text and "Miss 37" in page.stamina_summary.text and
		"Early cancel 8" in page.stamina_summary.text, "Hit, miss and cancel costs")
	await capture("beta-stamina-attack")
	page.weapon_menu.item_selected.emit(1)
	check(page.action_links.is_empty() and page.navigation.size() == 4, "Prototype sword does not link to axe animation")
	page.navigation[2].pressed.emit()
	var thrust: String = page.Stamina.keys(1, "Thrust")[0]
	page.group.controls[thrust].field.value = 35
	check("Hit 28" in page.stamina_summary.text, "Sword uses its own multiplier")
	await capture("beta-sword-cost")
	check(page.group.controls[thrust].field.value == 35, "Sword slider shows saved value")
	page.tabs[1].pressed.emit()
	check(page.category == "Sword", "Weapon selection shared across Config")
	page.navigation[2].pressed.emit()
	page.tabs[2].pressed.emit()
	check(page.weapon_menu.selected == 2 and page.navigation.size() == 3, "Great sword list")
	page.weapon_menu.item_selected.emit(0)
	check(page.category == "Heavy attack" and page.group.controls[fields[0]].field.value == 20,
		"Switching weapons restores independent settings")
	editor.tabs[0].pressed.emit()
	editor.playing = false
	editor._physics_process(0.0)
	var wind: int = rig.phases.find("Windup")
	var accel: int = rig.phases.find("Acceleration")
	check(rig.stamina[0][3] == 5 and rig.stamina[wind][3] == 15 and rig.stamina[accel][3] == 30, "Charge by phase")
	editor._scrub(wind + 4)
	await capture("beta-stamina-preview")
	check(editor.energy_label.visible and "105 / 120" in editor.energy_label.text, "Scrub shows remaining stamina")
	check(rig.stamina[rig.contact][0] == 90 and rig.stamina[-1][0] > 90, "Delayed recovery after contact")
	editor._scrub(0)
	check(rig.stamina[0][0] == 115, "Seek never spends twice")
	rig.tuning.values.range = 3.5
	rig.measure()
	check(rig.contact < 0 and rig.stamina[-1][3] == 37, "Charge a miss once")
	rig.tuning.values.range = original.settings.range
	editor.tabs[2].pressed.emit()
	page.save_button.pressed.emit()
	var fresh = Editor.instantiate()
	fresh.settings_path = editor.settings_path
	editor.free()
	root.add_child(fresh)
	await process_frame
	var saved = fresh.preview
	check(saved.npc_edits.imp.max_health == 73 and saved.npc_edits.imp.title == "Test imp", "Reload NPC settings")
	check(saved.balance.capacity == 120 and saved.balance[thrust] == 35 and saved.balance[fields[0]] == 20, "Reload stamina")
	fresh._preset(2)
	check(saved.npc_edits.is_empty() and saved.balance == saved.Balance.defaults(), "Reset all")
	fresh._cancel_changes()
	check(saved.npc_edits.imp.max_health == 73, "Cancel reset")
	for move in [A.HEAVY, A.LIGHT, A.DRAW, A.OVERHEAD, A.KICK, A.BASH]:
		fresh.select_action(move)
		fresh._physics_process(0.0)
		var total = saved.Balance.Stamina.cost(saved.balance, 0, move)
		check(saved.stamina.size() == saved.length + 1 and saved.stamina[-1][3] == (total.hit if saved.contact >= 0 else total.miss), "Complete cost for move " + str(move))
	fresh.free()
	if not failed:
		print("PASS: NPC library, combined filters, scene defaults, weapon selector, stamina, scrub and saved settings")
	quit(int(failed))


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
