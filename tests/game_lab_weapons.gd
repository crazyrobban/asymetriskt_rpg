extends "res://tests/game_lab.gd"
## Drive the same controls used by the creator without touching live profiles.


func enter_name(builder, title: String) -> void:
	builder.name_field.text = title
	builder.name_field.text_changed.emit(title)


func select_text(field: OptionButton, text: String) -> void:
	for i in field.item_count:
		if field.get_item_text(i).strip_edges() == text:
			select_option(field, i)
			return
	check(false, "Missing option " + text)


func click_at(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event, true)
	await process_frame


func click_control(control: Control) -> void:
	await click_at(control.get_global_rect().get_center())


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/weapon-builder-%s" % OS.get_process_id()
	setup_library(lab, path)
	lab.project_path = path + ".tres"
	lab.tuning_path = path + ".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var d = lab.desk
	var b = lab.builder
	var book = lab.book
	var before = book.snapshot()
	d.browse("Weapon types")
	await process_frame
	await click_control(d.create_button)
	check(b.visible and b.next_button.disabled, "No silent functionality choices")
	await click_control(b.checks.one_handed)
	check(b.next_button.disabled, "Require a combat method")
	await click_control(b.checks.two_handed)
	await click_control(b.checks.melee)
	await capture("game-lab-wielding")
	# The old shortcut directly beneath Melee switched to individual weapons.
	await click_at(Vector2(210, 603))
	if not b.is_type:
		check(false, "Wielding page switched from weapon type to individual weapon")
		quit(1)
		return
	await click_control(b.next_button)
	check(b.is_type and b.name_field.visible and b.next_button.disabled, "Name an independent type after choosing grips and combat")
	check(not b.stage.find_child("SwitchCreation", true, false), "Naming a type cannot switch to an individual weapon")
	select_text(b.type_field, "Great Axes")
	enter_name(b, "Sword")
	b.note_field.text = "A family of bladed melee weapons."
	b.note_field.text_changed.emit()
	await click_control(b.next_button)
	check(b.is_type and b.next_button.text == "Save weapon type", "Type editor keeps the correct save target")
	check(b.group == "Physical" and b.work.rows.sword.parent == "", "Independent weapon type")
	b.fields.mass.value = 1.5
	b.fields.reach.value = 95
	b.markers.Damage.pressed.emit()
	b.fields.base_damage.value = 35
	b.markers.Physical.pressed.emit()
	check(b.fields.mass.value == 1.5 and book.data() == before, "Groups preserve private edits")
	await capture("game-lab-property-groups")
	b.open_group("Skills")
	select_text(b.fields.add_skill, "Heavy attack")
	select_text(b.fields.add_skill, "Parry")
	b.open_group("Animations")
	check(b.fields.has("heavy") and b.fields.has("parry"), "Skills automatically supply animations")
	select_text(b.fields.heavy, "Heavy diagonal   /   Explosive diagonal")
	b.open_group("Property groups")
	check(not b.markers.has("Magic"), "Melee recommendations")
	b.fields.show_magic.button_pressed = true
	check(b.markers.has("Magic"), "Add optional group")
	b.open_group("Magic")
	b.fields.spell_power.value = 25
	for title in b.LINKS:
		b.open_group(title)
		if title == "Effects":
			b.fields.add_effect.pressed.emit()
			b.fields.create_with_effect.pressed.emit()
			b.fields.trait_name.text_changed.emit("Sword effect")
			b.fields.create_trait.pressed.emit()
			select_option(b.fields.link_effect, 1)
		elif title == "Modifiers":
			b.fields.modifiers.pressed.emit()
			var form = b.fields.modifier_form
			form.choose(form.options_list.filter(func(item): return item.field=="base_damage" and not item.damage).front())
			form.amount_input.value = 5
			check(b.next_button.disabled,"Finish the open modifier before saving the type")
			var confirm: Array = b.fields.keys().filter(func(k): return k.begins_with("confirm_modifier/"))
			check(confirm.size()==1,"Only the new modifier is open")
			b.fields[confirm.front()].pressed.emit()
			check(not b.next_button.disabled and b.work.values(b.id).modifiers.size()==1,"Confirm adds the modifier to the type draft")
		else: select_option(b.fields[b.LINKS[title][0]], 1)
	b.next_button.pressed.emit()
	check(not b.visible and d.selected == "sword" and book.past.size() == 1, "Save all groups in one edit")
	check(book.values("sword").modifiers.size()==1,"Confirmed modifier saved with the type")
	check(book.values("sword").one_handed and book.values("sword").two_handed, "Both grips")
	check(book.values("sword").effects.is_empty() and "sword_effect" in book.values("sword").traits and book.values("sword_effect").effects.size() == 1 and book.values("sword").profile != "", "Resources saved")
	check(book.slots("sword").heavy.fields.animation == "greataxe_heavy_1", "Motion assigned")
	d.create_button.pressed.emit()
	b.checks.one_handed.button_pressed = true
	b.checks.melee.button_pressed = true
	b.next_button.pressed.emit()
	enter_name(b, " sword ")
	check(b.next_button.disabled, "Duplicate type names rejected")
	enter_name(b, "Scimitar")
	select_text(b.type_field, "Great Axes")
	await capture("game-lab-weapon-type")
	b.next_button.pressed.emit()
	check(b.fields.mass.value != 1.5 and not b.markers.has("Magic"), "Sharing training does not copy settings")
	b.work.rows.scimitar.fields.base_damage = 35
	b.work.rows.scimitar.fields.moveset = "axe_set"
	b.work.assign_motion("scimitar","heavy","greataxe_heavy_1")
	b.fields.mass.value = 1.2
	b.next_button.pressed.emit()
	check(book.rows.scimitar.parent == "" and not book.values("scimitar").two_handed, "Independent type and specific grip")
	d.browse("Weapons")
	d.create_button.pressed.emit()
	select_text(b.picker.grip, "One-handed")
	select_text(b.picker.method, "Melee")
	check(b.picker.buttons.keys() == ["sword", "scimitar"], "Picker combines type filters")
	b.picker.show_type("scimitar")
	await capture("game-lab-new-weapon")
	await process_frame
	await click_control(b.picker.buttons.scimitar)
	check(b.group == "Identity" and b.next_button.disabled and b.next_button.text == "Create weapon", "Pick goes straight to the editor")
	check(b.work.rows[b.id].parent == "scimitar" and b.work.rows[b.id].fields.is_empty(), "No copied values")
	enter_name(b, "Iron great axe")
	check(b.next_button.disabled, "Reject duplicate weapon name")
	enter_name(b, "Iron Scimitar")
	await capture("game-lab-new-identity")
	b.open_group("Physical")
	check(is_equal_approx(b.fields.mass.value, 1.2), "Inherited stat in editor")
	b.fields.mass.value = 1.4
	b.open_group("Damage")
	b.fields.base_damage.value = 40
	b.open_group("Physical")
	await capture("game-lab-weapon-editor")
	b.next_button.pressed.emit()
	check(book.lineage("iron_scimitar") == ["scimitar", "iron_scimitar"], "One direct type")
	check(book.values("scimitar").base_damage == 35 and book.values("iron_scimitar").base_damage == 40, "Isolated overrides")
	check(book.slots("iron_scimitar").heavy.fields.animation == "greataxe_heavy_1", "Inherited skill and variation")
	select_text(d.weapon_filter, "Scimitar")
	check(d.keys == ["iron_scimitar"], "Filter on direct type")
	await capture("game-lab-weapon-summary")
	d.nav.get_node("EditWeapon").pressed.emit()
	b.fields.mass.value = 7
	b.open_group("Effects")
	b.cancel()
	check(is_equal_approx(book.values("iron_scimitar").mass, 1.4) and book.past.size() == 3, "Cancel drops all changes")
	d.nav.get_node("EditWeapon").pressed.emit()
	b.body.find_child("Restore_mass", true, false).pressed.emit()
	b.next_button.pressed.emit()
	check(not book.rows.iron_scimitar.fields.has("mass"), "Restore follows current base")
	d.history(true)
	check(is_equal_approx(book.values("iron_scimitar").mass, 1.4), "One-step undo")
	d.history(false)
	d.jump("scimitar")
	d.nav.get_node("EditWeapon").pressed.emit()
	b.fields.reach.value = 110
	b.open_group("Identity")
	check(b.type_field.item_count == book.ids("Weapon proficiencies").size(), "Select training independently of types")
	b.next_button.pressed.emit()
	d.save_profile()
	var reload = preload("res://tests/game_lab_fixtures.gd").library()
	check(reload.read_file(lab.library_path), "Save and reload")
	check(reload.values("iron_scimitar").reach == 110 and reload.values("iron_scimitar").base_damage == 40, "Live inheritance after reload")
	check(reload.values("iron_scimitar").spell_power != 25 and reload.values("sword").spell_power == 25 and reload.slots("iron_scimitar").has("parry"), "Group and skill persistence")
	var committed = book.snapshot()
	d.create_button.pressed.emit()
	b.checks.two_handed.button_pressed = true
	b.checks.ranged.button_pressed = true
	b.checks.spellcasting.button_pressed = true
	b.next_button.pressed.emit()
	select_text(b.type_field, "Great Axes")
	enter_name(b, "Test hybrid")
	b.next_button.pressed.emit()
	check(b.markers.has("Ranged combat") and b.markers.has("Ammunition") and b.markers.has("Magic"), "Hybrid recommendations")
	b.cancel()
	check(book.data() == committed, "Cancel creation leaves no partial record")
	d.browse("Weapons")
	d.create_button.pressed.emit()
	b.stage.find_child("SwitchCreation", true, false).pressed.emit()
	b.checks.one_handed.button_pressed = true
	b.checks.melee.button_pressed = true
	b.next_button.pressed.emit()
	enter_name(b, "Rapier")
	select_text(b.type_field, "Great Axes")
	b.next_button.pressed.emit()
	b.next_button.pressed.emit()
	check(b.visible and b.parent_id == "rapier" and b.group == "Identity", "A newly saved type opens its weapon editor")
	select_text(b.type_field, "Scimitar")
	check(b.step_label.text.ends_with("Scimitar") and b.work.rows[b.id].parent == "scimitar", "Changing the type updates the header and inheritance")
	select_text(b.type_field, "Rapier")
	enter_name(b, "Bronze Rapier")
	b.cancel()
	check(book.rows.has("rapier") and not book.rows.has("bronze_rapier"), "Cancel weapon keeps separately saved type")
	d.browse("Weapons")
	select_text(d.weapon_filter, "Rapier")
	check(d.keys.is_empty() and not d.selected, "Empty type filter does not expose a different weapon")
	select_text(d.weapon_filter, "All weapon types")
	select_text(d.grip_filter, "One-handed")
	select_text(d.combat_filter, "Melee")
	check(d.keys == ["iron_scimitar"], "Main weapon filters")
	select_text(d.combat_filter, "Ranged")
	check(not d.selected and d.keys.is_empty(), "No stale weapon after filtering")
	d.browse("Weapon types")
	select_text(d.grip_filter, "Two-handed")
	select_text(d.combat_filter, "Melee")
	check("sword" in d.keys and "scimitar" not in d.keys, "Two-handed includes dual grip, excludes single")
	d.search.text = "Sword"
	d.search.text_changed.emit("Sword")
	check(d.keys == ["sword"] and d.selected == "sword", "Type search and filters combine")
	await capture("game-lab-type-filters")
	print("Weapon builder checks complete, %d failures" % failures)
	quit(int(failures > 0))
