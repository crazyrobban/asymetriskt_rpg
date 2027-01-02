extends "res://tests/game_lab_weapons.gd"
## Editor, persistence and projection checks use an isolated copy of the starter library.
const Book := preload("res://game_data/library.gd")
const Design := Book.Weapons
const Stats := preload("res://game_data/character_stats.gd")
const Catalog := preload("res://tools/game_lab/weapon_effect_catalog.gd")


func penetration_checks() -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	for kind in ["Weapons","Weapon types"]:
		for field in ["armour_penetration","flat_penetration","penetration"]:
			check(not book.properties(kind).has(field),"No direct "+field+" on "+kind)
	var old := book.snapshot()
	old.rows.great_axe.fields.armour_penetration = 15
	old.rows.great_axe.fields.flat_penetration = 5
	old.rows.iron_axe.fields.armour_penetration = 0
	old.rows.iron_axe.fields.flat_penetration = 9
	var original := old.duplicate(true)
	check(book.restore_data(old),"Legacy load: "+book.error)
	check(old==original,"Migration leaves the input alone")
	var iron: Dictionary = Design.damage(book,"iron_axe").penetration
	var steel: Dictionary = Design.damage(book,"steel_axe").penetration
	check(iron.size()==1 and iron.values()[0].points==9 and iron.values()[0].target=="Armour","Local points replace inherited points and zero suppresses inherited percent")
	check(steel.size()==2 and steel.values().any(func(e): return e.percent==15) and steel.values().any(func(e): return e.points==5),"Other axes inherit the original amounts")
	var restored := preload("res://tests/game_lab_fixtures.gd").library()
	var codec := Book.Ids.new()
	check(restored.restore_data(codec.encode(book.data())) and Design.damage(restored,"iron_axe").penetration==iron,"Converted values survive reload once")
	check(restored.restore_data(old) and restored.rows==book.rows,"Migration uses the same identities every time")
	var shared := book.create("Traits","Armour piercer")
	book.rows[shared].fields = {"penetration_target":"Armour","penetration":10,"flat_penetration":5,"allow_penetration_override":true}
	book.edit_field("great_axe","traits",book.values("great_axe").traits+[shared])
	check(book.Entries.override_value(book,"iron_axe","traits","great_axe",shared,"flat_penetration",8),"Override points")
	check(book.Entries.override_value(book,"iron_axe","traits","great_axe",shared,"penetration",25),"Override percent")
	book.Entries.override_value(book,"iron_axe","traits","great_axe",shared,"flat_penetration",5)
	book.edit_field(shared,"flat_penetration",6)
	var entry: Dictionary = Design.damage(book,"iron_axe").penetration[shared]
	check(entry.points==6 and entry.percent==25 and Design.damage(book,"steel_axe").penetration[shared].percent==10,"Reset points without losing percent or editing other axes")
	var penetration_stat := Book.Owners.register_field(book,"Traits","penetration")
	Book.Local.add(book,shared,"modifiers",{"stat":penetration_stat,"amount":5,"recipient":"Item"})
	check(Design.damage(book,"iron_axe").penetration[shared].percent==30,"Apply modifiers on the assigned trait amount")
	book.edit_field(penetration_stat,"modifiable",false)
	check(Design.damage(book,"iron_axe").penetration[shared].percent==25,"Locked percentage ignores the bonus")
	check(book.validate().contains("Modifiers disabled"),"A conflicting modifier still blocks publication")
	book.edit_field(shared,"modifiers",[])
	var old_binding := book.snapshot()
	old_binding.rows[penetration_stat].stat_config.merge({"field":"armour_penetration","modes":{"Weapons":"Universal","Weapon types":"Universal"}},true)
	check(restored.restore_data(old_binding) and restored.rows[penetration_stat].stat_config.field=="penetration" and not restored.values(penetration_stat).modifiable,"Retain migrated stat identity and lock: "+restored.error)
	book.Entries.enable(book,"iron_axe","traits","great_axe",shared,false)
	check(not Design.damage(book,"iron_axe").penetration.has(shared),"Disabling a trait removes both bonuses")


func thrust_checks() -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	check(book.values("bash").fits_thrust and Design.skill_issue(book,"iron_axe","thrust","bash").is_empty(),"Shaft bash fits Thrust")
	var attack: Dictionary = book.slots("iron_axe").thrust
	check(attack.skill=="bash" and attack.fields.clip=="Bash" and attack.fields.animation=="bash_motion","Thrust keeps the dedicated shaft bash motion")
	check("thrust" not in book.slots("executioner"),"Executioner still trades away its shaft bash")
	book.patch("iron_axe","thrust","cost","Override",17)
	var old := Book.Ids.new().encode(book.data())
	for record in old.definitions:
		record.schema_version = 10
		if record.internal_name=="bash": record.fields.erase("fits_thrust")
		if record.get("moves",{}).has("thrust"):
			record.moves.bash = record.moves.thrust
			record.moves.erase("thrust")
			record.slot_order[record.slot_order.find("thrust")] = "bash"
	var restored := Book.new(false)
	check(restored.restore_data(old),"Read older moveset: "+restored.error)
	var actions := restored.slots("iron_axe")
	check(actions.keys()==book.slots("iron_axe").keys() and actions.thrust.fields.cost==17,"Keep move order and per-weapon changes")
	check("bash" not in actions and "thrust" not in restored.slots("executioner"),"No duplicate action or restored removal")
	check(restored.values("bash").fits_thrust,"Upgrade the skill's compatibility")


func model_checks() -> void:
	thrust_checks()
	penetration_checks()
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var weapon := "iron_axe"
	var iron := book.create("Materials","Test iron")
	book.edit_field(iron,"weight_factor",0.5)
	book.edit_field(iron,"weapon_durability",130)
	book.edit_field(weapon,"material",iron)
	book.edit_field("great_axe","mass",8)
	book.reset_field(weapon,"mass")
	check(book.values(weapon).mass==4 and book.values(weapon).durability==130,"Use material factors")
	book.edit_field(weapon,"mass",5)
	book.edit_field(iron,"weight_factor",1)
	check(book.values(weapon).mass==5,"Preserve weight override")
	book.edit_field(weapon,"mass",8)
	check(not book.customised(weapon,"mass"),"Entering calculated weight restores inheritance")
	var first := book.create("Traits","Heavy head")
	var second := book.create("Traits","Blunt mastery")
	book.rows[first].fields = {"damage_rule":"Gain additional damage","damage_source":"Slashing","damage_type":"Blunt","damage_amount":25}
	book.rows[second].fields = {"damage_rule":"Increase or decrease","damage_source":"Blunt","damage_amount":25}
	book.edit_field(iron,"traits",[second])
	check(Design.damage(book,weapon).inactive==[second],"An increase cannot introduce blunt damage")
	book.edit_field("great_axe","traits",[first])
	check(Design.damage(book,weapon).low=={"Slashing":80.0,"Blunt":25.0},"Type and material grants compose")
	book.edit_field(first,"damage_rule","Convert damage")
	check(Design.damage(book,weapon).low.Slashing==60,"Conversion subtracts only transferred damage")
	book.edit_field(first,"damage_rule","Add damage")
	book.edit_field(first,"damage_max",40)
	check(Design.damage(book,weapon).high.Blunt==50,"Range includes matching modifiers")
	book.edit_field(second,"incompatible_traits",[first])
	check(book.validate(true,true)=="" and book.validate().contains("Incompatible"),"Conflicts remain draftable")
	book.edit_field(second,"incompatible_traits",[])
	var effect := Book.Local.add(book,first,"effects",{"expose_chance":true,"chance":25},"Bash")
	var catalog := Catalog.new()
	var overview := catalog.collect(book,weapon)
	check(overview.any(func(item): return item.identity==effect and item.section==0),"Inherited effect is active")
	Book.Entries.enable(book,weapon,"traits","great_axe",first,false)
	overview = catalog.collect(book,weapon)
	check(overview.any(func(item): return item.identity==effect and item.section==2),"Disabled last source moves the effect")
	Book.Entries.enable(book,weapon,"traits","great_axe",first,true)
	var param := Design.param(book,effect,"chance")
	check(Book.Entries.override_value(book,weapon,"traits","great_axe",first,"chance",40,effect),"Override one chance")
	var stats := Stats.new(book)
	stats.compute("erik",weapon)
	check(stats.effect_params[effect].chance==40,"Use the assigned parameter in Playtest")
	check(not Book.Entries.override_value(book,weapon,"traits","great_axe",first,"amount",20,effect),"Unexposed field stays fixed")
	var copy := book.create("Traits","Variant",first)
	Design.apply_variant(book,weapon,first,copy)
	var token: String = book.values(copy).effects[0]
	check(token!=effect and Book.Entries.resolve(book,copy,"effects").settings[token].chance==40,"Independent local effect carries current values")
	Design.replace(book,weapon,first,copy)
	check(copy in book.values(weapon).traits and first not in book.values(weapon).traits,"Swap trait on one axe")
	Design.restore(book,weapon,first)
	check(first in book.values(weapon).traits and copy not in book.values(weapon).traits,"Restore original")
	Book.Entries.override_value(book,weapon,"traits","great_axe",first,"chance",25,effect)
	check(not Design.trait_data(book,weapon,first).has(param),"Restore exposed number")
	check(book.validate()=="","Valid after changes: "+book.validate())
	var executioner := book.create("Traits","Executioner test")
	book.edit_field(executioner,"effects",["kill_energy"])
	book.edit_field(weapon,"traits",book.values(weapon).traits+[executioner])
	stats.compute("erik",weapon)
	var rewards := stats.trigger("On kill",{}).filter(func(e): return e.id=="kill_energy")
	check(rewards.size()==1 and rewards[0].target=="Self" and rewards[0].stat=="stamina" and rewards[0].operation=="Add" and rewards[0].amount==10,"One qualifying kill grants ten stamina once")
	book.edit_field("kill_energy","trigger","")
	overview = catalog.collect(book,weapon)
	check(catalog.issues==1 and book.validate(true,true)=="" and book.validate()!="","Missing trigger allows a draft and blocks publication")
	book.edit_field("kill_energy","trigger","kill")
	catalog.collect(book,weapon)
	check(catalog.issues==0 and book.validate()=="","Repairing a trigger clears the error")
	Design.replace(book,weapon,executioner,"")
	stats.compute("erik",weapon)
	check(not stats.trigger("On kill",{}).any(func(e): return e.id=="kill_energy"),"Removing the last source removes the reward")


func overview_checks(b, book: Book) -> void:
	var original := book.snapshot()
	b.start(book,"Weapons","iron_axe")
	var work: Book = b.work
	var push := Book.Owners.register_field(work,"Weapons","push")
	var block := Book.Owners.register_field(work,"Weapons","block_efficiency")
	var shove := work.create("Traits","Repelling")
	var guard := work.create("Traits","Reinforced guard")
	var unrelated := work.create("Traits","Unrelated bonus")
	var target := Book.Targets.rule("Weapons")
	Book.Local.add(work,shove,"modifiers",{"stat":push,"targeting":target,"amount":10},"Stronger push")
	Book.Local.add(work,guard,"modifiers",{"stat":block,"targeting":target,"amount":20,"operation":"Percent"},"Guard bonus")
	var during_skill := Book.Targets.rule("Weapons")
	during_skill.activation = "Using skill"
	Book.Local.add(work,unrelated,"modifiers",{"stat":push,"targeting":during_skill,"amount":40},"Only during an attack")
	Book.Local.add(work,"erik","modifiers",{"stat":push,"targeting":target,"amount":99},"Character bonus")
	work.edit_field("great_axe","traits",[shove,guard])
	work.edit_field("iron_axe","traits",work.values("iron_axe").traits+[unrelated])
	var snapshot := work.snapshot()
	var rows := Design.overview(work,"iron_axe",["push","stagger","block_efficiency"])
	check(rows.push.total==rows.push.base+10 and rows.push.changes.size()==1,"Exclude skill and character bonuses while applying the weapon trait once")
	var family := Design.overview(work,"great_axe",["push"])
	check(family.push.total==rows.push.total,"Type and inherited weapon agree")
	check(is_equal_approx(rows.block_efficiency.total,rows.block_efficiency.base*1.2),"Relative defence change")
	check(rows.stagger.changes.is_empty() and rows.stagger.total==rows.stagger.base,"Unrelated outcome unchanged")
	for page in ["Impact","Defence"]:
		b.open_group(page)
		var impact: bool = page=="Impact"
		var key := "source_push_"+shove if impact else "source_block_efficiency_"+guard
		var other := "source_block_efficiency_"+guard if impact else "source_push_"+shove
		check(b.fields.has(key) and not b.fields.has(other),"Only relevant sources on "+page)
		check(not b.body.get_children().any(func(node): return node is SpinBox or node is LineEdit or node is OptionButton or node is CheckBox),"No editing controls in "+page)
		for node in b.body.get_children():
			if node is Button:
				check(not node.text.contains("Add ") and not node.text.contains("Unrelated bonus") and not node.text.contains("Shaft bash"),"No add actions or unrelated entries")
		await capture("weapon-"+page.to_lower())
		var topics := ["interruption","stagger","structural_damage","push","knockdown"] if impact else ["block_efficiency","parry_efficiency"]
		for topic in topics:
			var field: String = "explain_"+topic
			check(b.fields.has(field),"Outcome for "+topic)
			var before: int = b.body.get_child_count()
			b.fields[field].pressed.emit()
			check(b.body.get_child_count()>before,"Expands "+topic)
			if topic=="push":
				b.fields.base_source_push.pressed.emit()
				check(b.linked==push and b.group=="Definition","Follow the stat supplying the base")
				b.fields.back.pressed.emit()
				check(b.group=="Impact" and b.expanded[field],"Restore the open outcome")
			b.fields[field].pressed.emit()
		var systems: String = page.to_lower()+"_systems"
		var math: String = page.to_lower()+"_math"
		b.fields[systems].pressed.emit()
		b.fields[math].pressed.emit()
		check(b.expanded[systems] and b.expanded[math],"Independent explanations")
		await process_frame
		await process_frame
		check(b.scroll.scroll_vertical>0,"Reveal expanded help on "+page)
		await capture("weapon-"+page.to_lower()+"-help")
		b.fields[key].pressed.emit()
		check(b.group=="Trait" and b.linked==(shove if impact else guard),"Open contributing trait from "+page)
		b.fields.back.pressed.emit()
		check(b.group==page and b.expanded[systems] and b.expanded[math],"Back restores "+page)
		check(work.data()==snapshot,"Inspecting "+page+" leaves the draft untouched")
	Book.Entries.enable(work,"iron_axe","traits","great_axe",shove,false)
	work.edit_field(block,"modifiable",false)
	rows = Design.overview(work,"iron_axe",["push","block_efficiency"])
	check(rows.push.changes.is_empty() and rows.block_efficiency.changes.is_empty(),"Exclude disabled and locked bonuses")
	var local := Book.Local.add(work,"iron_axe","modifiers",{"recipient":"Item","stat":push,"amount":4},"Item bonus")
	rows = Design.overview(work,"iron_axe",["push"])
	check(rows.push.total==rows.push.base+4 and rows.push.changes.front().source==local,"Item modifier only appears once with its own link")
	b.cancel()
	check(book.data()==original,"Overview fixtures stay isolated")


func approve_edit(b) -> void:
	b.fields.edit_shared.pressed.emit()
	check(b.confirmation.visible and b.group=="Definition","Review shared impact before editing")
	b.confirmation.confirmed.emit()
	b.confirmation.hide()


func scope_checks(b, book: Book) -> void:
	var before := book.snapshot()
	b.start(book,"Weapons","iron_axe")
	b.open_group("Traits")
	b.fields.trait_winter_edge_ii.pressed.emit()
	check("Local" in b.scope.badge.text and not b.fields.has("edit_shared"),"Local trait controls stay separate")
	b.fields.penetration.value = 52
	b.scope.explain("Create a variant")
	check(b.scope.explanation.visible and "original" in b.scope.explanation.dialog_text,"Explain what a variant keeps")
	b.scope.explanation.hide()
	await capture("weapon-scope")
	b.scope.shared_button.pressed.emit()
	check(b.fields.has("inspect_great_axe") and b.fields.has("inspect_winter_edge_ii"),"List type and linked trait")
	check("iron_axe" in b.scope.linked_users("great_axe") and "steel_axe" in b.scope.linked_users("great_axe"),"Count linked weapons")
	await capture("weapon-shared")
	b.fields.inspect_great_axe.pressed.emit()
	check("VIEW ONLY" in b.scope.badge.text and not b.fields.has("mass"),"Open the type read-only")
	await capture("weapon-inspect")
	b.fields.edit_shared.pressed.emit()
	b.confirmation.hide()
	check(b.group=="Definition","Declining an edit keeps inspection read-only")
	approve_edit(b)
	var child = b.get_node("TypeEditor")
	check(child.nested_type and "Shared" in child.scope.badge.text,"Type has its own editing scope")
	var old_mass: float = child.fields.mass.value
	child.fields.mass.value = old_mass+1
	child.next_button.pressed.emit()
	await process_frame
	check(b.work.values("great_axe").mass==old_mass+1 and book.data()==before,"Apply shared type to private draft only")
	b.fields.back.pressed.emit()
	b.fields.inspect_winter_edge_ii.pressed.emit()
	check(not b.fields.has("penetration"),"Trait inspection is read-only")
	approve_edit(b)
	b.fields.penetration.value = 55
	check("Shared" in b.scope.badge.text and b.scope.pending_names.size()==2,"Shared edits remain visible")
	await capture("weapon-shared-edit")
	b.fields.new_effect.pressed.emit()
	b.fields.create_local.pressed.emit()
	check("Shared" in b.scope.badge.text and "Winter edge II" in b.scope.badge.text,"Local effect belongs to shared trait")
	b.fields.back.pressed.emit()
	b.fields.back.pressed.emit()
	b.fields.back.pressed.emit()
	check(b.group=="Definition" and not b.fields.has("penetration"),"Leaving shared edit returns to inspection")
	b.fields.back.pressed.emit()
	b.fields.back.pressed.emit()
	check(b.group=="Trait" and b.fields.penetration.value==52 and "Local" in b.scope.badge.text,"Preserve local draft and return path")
	check("2 shared" in b.next_button.text and "Winter edge II" in b.scope.detail.text,"Keep pending edits visible on local pages")
	await capture("weapon-pending")
	b.scope.explain("")
	check(b.scope.explanation.visible and "Winter edge II" in b.scope.explanation.dialog_text,"Scope lists unsaved sources")
	b.scope.explanation.hide()
	b._enter("Definition","fx_freeze")
	approve_edit(b)
	check(b.fields.has("chance"),"Explicitly edit shared effect")
	b.fields.back.pressed.emit()
	check(not b.fields.has("chance") and b.fields.has("edit_shared"),"Effect edit permission never sticks")
	b.cancel()
	check(book.data()==before,"Cancel discards shared, embedded and local changes together")


func modifier_checks(builder) -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var b = builder.get_script().new()
	root.add_child(b)
	var initial := book.snapshot()
	b.start(book,"Weapons","iron_axe")
	b.open_group("Modifiers")
	b.fields.modifiers.pressed.emit()
	await process_frame
	var form = b.fields.modifier_form
	check(form.search.has_focus() and b.next_button.disabled,"Focus search and pause Save")
	form.search.text = "damage"
	form.search.text_changed.emit("damage")
	await capture("weapon-modifier-search")
	form.choose(form.options_list.filter(func(v): return v.field=="base_damage" and not v.damage).front())
	form.mod.operation = "Percent"
	form.draw()
	form.amount_input.value = 10
	form.value_kind = "Scaled"
	form.mod.scale_stat = "strength"
	form.mod.scale_owner = "Wielder"
	form.mod.operation = "Add"
	form.mod.amount = 0.5
	form.sample_values.strength = 20
	form.draw()
	check(form.comparison.after.low==90,"Temporary Strength changes only the preview")
	form.close()
	check(b.work.data()==initial,"Cancel discards binding and staged amount")
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.choose(form.options_list.filter(func(v): return v.field=="base_damage" and not v.damage).front())
	form.mod.operation = "Percent"
	form.draw()
	form.amount_input.value = 10
	form.commit()
	var local: String = b.work.values("iron_axe").modifiers.front()
	var key := "modifier/iron_axe/"+local+"/iron_axe/"+local
	check(local.begins_with("@") and not b.next_button.disabled,"Confirm one local modifier")
	b.fields["edit_"+key].pressed.emit()
	form = b.fields.modifier_form
	for amount in [15,20]:
		form.amount_input.value = amount
		check(form.comparison.before.low==88 and form.comparison.after.low==80+0.8*amount,"A fixed opening baseline")
	form.title_input.text = "Honed edge"
	form.custom_title = "Honed edge"
	await capture("weapon-modifier-edit")
	form.commit()
	check(b.fields["name_"+key].text=="Honed edge","Custom name follows the entry")
	b.fields["duplicate_"+local].pressed.emit()
	var copy: String = b.work.values("iron_axe").modifiers.back()
	check(copy!=local and Design.damage(b.work,"iron_axe").total==112,"Duplicate gives an independent grant")
	b.fields["remove_"+copy].pressed.emit()
	b.open_group("Stats")
	check(b.fields.total_base_damage.text=="96 pts","Removing one duplicate leaves the other")
	b.fields["edit_"+key].pressed.emit()
	b.fields.modifier_form.amount_input.value = 30
	b.fields.modifier_form.close()
	b.open_group("Damage")
	check(b.fields.total_base_damage.text=="96 pts","Cancel affects only the open row")
	b.next_button.pressed.emit()
	check(book.values(local).amount==20 and Design.damage(book,"steel_axe").total==book.values("steel_axe").base_damage,"Save local data only")
	var inherited := Book.Local.add(book,"great_axe","modifiers",{"stat":book.values(local).stat,"amount":5,"numeric_only":true,"targeting":Book.Targets.rule("Weapons")})
	b.start(book,"Weapons","iron_axe")
	b.open_group("Modifiers")
	var source_key := "modifier/great_axe/"+inherited+"/great_axe/"+inherited
	check(b.fields["edit_"+source_key].disabled,"Inherited rows stay locked")
	b.fields["remove_"+inherited].pressed.emit()
	b.fields.disabled_modifiers.pressed.emit()
	Book.Local.edit(b.work,inherited,"amount",10)
	b.fields["enable_"+inherited].pressed.emit()
	check(Design.damage(b.work,"iron_axe").total==108,"Restore current parent value alongside the local percentage")
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.filters_button.pressed.emit()
	select_text(form.picker.controls.Category,"Damage")
	select_text(form.picker.controls.Operation,"Increase by percentage")
	select_text(form.picker.controls.Availability,"Currently inactive")
	form.search.text = "Frost"
	form.search.text_changed.emit("Frost")
	check(form.picker.buttons.keys()==["Frost damage"],"Search and all three filters narrow the same list")
	await capture("weapon-modifier-filters")
	form.picker.buttons["Frost damage"].pressed.emit()
	check(form.mod.operation=="Percent","Carry the filtered operation into the form")
	form.amount_input.value = 50
	check("Inactive" in form.summary.text,"Explain an absent damage type before confirmation")
	form.commit()
	var frost: String = b.work.values("iron_axe").modifiers.back()
	var typed_key := "modifier/iron_axe/"+frost+"/iron_axe/"+frost
	b.open_group("Damage")
	check(b.fields.has("edit_"+typed_key),"Edit the same typed entry from Damage")
	b.fields["edit_"+typed_key].pressed.emit()
	b.fields.modifier_form.close()
	b.cancel()
	b.queue_free()


func modifier_picker_checks(builder) -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var b = builder.get_script().new()
	root.add_child(b)
	b.start(book,"Weapons","iron_axe")
	b.open_group("Modifiers")
	b.fields.modifiers.pressed.emit()
	var form = b.fields.modifier_form
	form.filters_button.pressed.emit()
	select_text(form.picker.controls.Operation,"Convert damage")
	check("Slashing damage" in form.picker.buttons and "Base Damage" not in form.picker.buttons and form.picker.filter.choices.Category==["Damage"],"Show only compatible sources")
	form.picker.buttons["Slashing damage"].pressed.emit()
	check(form.mod.damage_mode=="Convert damage" and form.mod.damage_source=="Slashing","Choose the operation first")
	form.close()
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.filters_button.pressed.emit()
	select_text(form.picker.controls.Category,"Damage")
	select_text(form.picker.controls.Operation,"Decrease by percentage")
	form.search.text = "Frost"
	form.search.text_changed.emit("Frost")
	check("Frost damage" in form.picker.buttons,"Include inactive matches while searching")
	form.picker.controls.remove_Operation.pressed.emit()
	check(form.picker.filter.filters=={"Category":"Damage"},"Remove just one filter")
	form.picker.controls.clear_all.pressed.emit()
	check(not form.picker.filter.active() and not form.search.text,"Clear all filters and search")
	form.picker.buttons["Frost damage"].pressed.emit()
	check(form.mod.operation=="Add","Choose the property first to add frost directly")
	form.body.get_node("ValueMethods/Range").pressed.emit()
	form.amount_input.value = 4
	form.body.find_children("*","SpinBox",false,false)[1].value = 10
	check(form.comparison.after.low==84 and form.comparison.after.high==90,"Preview a new damage range")
	await capture("weapon-modifier-range")
	form.commit()
	var local: String = b.work.values("iron_axe").modifiers.back()
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.filters_button.pressed.emit()
	select_text(form.picker.controls.Operation,"Increase by percentage")
	select_text(form.picker.controls.Availability,"Currently applicable")
	form.picker.buttons["Frost damage"].pressed.emit()
	form.amount_input.value = 50
	form.commit()
	for group in ["Damage","Stats"]:
		b.open_group(group)
		check(b.fields.total_base_damage.text=="86–95 pts",group+" includes the new type with its own percentage")
	b.open_group("Modifiers")
	var key := "modifier/iron_axe/"+local+"/iron_axe/"+local
	var edit: Button = b.fields["edit_"+key]
	check(edit.position.y==b.fields["duplicate_"+local].position.y and edit.position.y==b.fields["remove_"+local].position.y,"One row of actions")
	await capture("weapon-modifier-list")
	edit.pressed.emit()
	form = b.fields.modifier_form
	form.folded.merge({"changes":true,"explain":true,"damage_Frost":true},true)
	form.draw()
	form.amount_input.value = 6
	form.body.find_children("*","SpinBox",false,false)[1].value = 14
	check(form.comparison.before.low==86 and form.comparison.after.high==101,"Compare ranges from the original baseline")
	var changes: Dictionary = form.comparison.report
	check(changes.direct.size()==1 and changes.direct.front().low==2 and changes.direct.front().high==4,"Isolate direct frost changes")
	check(changes.other.size()==1 and changes.other.front().low==1 and changes.other.front().high==2,"Trace percentage consequences")
	form.inspect(changes.other.front().id,changes.other.front().hint)
	check(form.inspector.pane.visible and b.next_button.disabled,"Read-only inspection protects the open edit")
	await process_frame
	await process_frame
	b.scroll.scroll_vertical = 600
	await capture("weapon-modifier-inspect")
	form.inspector.close()
	check(form.mod.amount==6 and form.mod.amount_max==14,"Keep editing after inspecting a dependency")
	form.close()
	b.fields["remove_"+local].pressed.emit()
	b.open_group("Damage")
	check(b.fields.total_base_damage.text=="80 pts","Removing the last source deactivates the percentage")
	b.cancel()
	b.queue_free()


func modifier_settings_checks(builder) -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var stat := Book.Owners.register_field(book,"Weapons","base_damage")
	var group := book.create("Stacking groups","Weapon damage bonuses")
	book.rows[group].fields = {"stat":stat,"basis":"Percent","direction":"Increase","method":"Add together","capped":true,"strength_cap":25}
	var b = builder.get_script().new()
	root.add_child(b)
	var formula := book.create("Formulas","Strength and endurance")
	book.rows[formula].fields = {"expression":"x * 0.5 + rate * 0.25","parameters":"rate=10","input_unit":"Any","output_unit":"Any"}
	b.start(book,"Weapons","iron_axe")
	b.open_group("Modifiers")
	b.fields.modifiers.pressed.emit()
	var form = b.fields.modifier_form
	check(form.body.get_node("AppliesTo").item_count==4,"Hide unrelated weapon targets")
	form.picker.buttons["Base Damage"].pressed.emit()
	form.folded.calculation = true
	form.folded.order_example = true
	form.draw()
	select_text(form.body.get_node("Setting_stage"),"After percentage bonuses and multipliers")
	check(form.mod.stage=="Final","Apply points after multiplication")
	form.body.get_node("Reset_stage").pressed.emit()
	check(form.mod.stage=="Automatic","Restore automatic order")
	form.close()
	var permanent := Book.Local.add(b.work,"iron_axe","modifiers",{"targeting":Book.Targets.rule("Weapons"),"numeric_only":true,"stat":stat,"operation":"Percent","amount":20})
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.picker.buttons["Base Damage"].pressed.emit()
	select_text(form.body.get_node("Operation"),"Increase by percentage")
	form.amount_input.value = 15
	check(form.comparison.after.low==100 and form.comparison.current.unused==10,"Explain the 25 percent stacking limit")
	form.folded.merge({"calculation":true,"stacked":true},true)
	form.draw()
	check("unused" in form.summary.text,"Show requested and applied percentage")
	select_text(form.body.get_node("Setting_assignment"),"Exclude from stacking groups")
	check(form.comparison.after.low==108,"Exclusion keeps the ordinary bonus")
	form.body.get_node("Reset_assignment").pressed.emit()
	check(form.comparison.after.low==100,"Reset to automatic stacking")
	form.close()
	b.fields["remove_"+permanent].pressed.emit()
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.picker.buttons["Base Damage"].pressed.emit()
	select_text(form.body.get_node("Operation"),"More operations…")
	select_text(form.body.get_node("Operation"),"Set base · bonuses still apply")
	form.amount_input.value = 50
	check(form.comparison.current.negative,"Explain automatic negative classification")
	form.folded.calculation = true
	form.draw()
	select_text(form.body.get_node("Setting_polarity"),"Positive")
	check(not form.comparison.current.negative,"Manual classification")
	form.body.get_node("Reset_polarity").pressed.emit()
	select_text(form.body.get_node("Operation"),"Add points")
	form.value_kind = "Formula"
	form.mod.formula = formula
	form.mod.scale_stat = "strength"
	form.mod.scale_owner = "Wielder"
	form.mod.argument_sources = [{"key":"rate","uuid":book.rows.strength.uuid}]
	form.sample_values.strength = 20
	form.folded.examples = true
	form.draw()
	check(form.comparison.get("after",{}).get("low")==95,"Two formula inputs use example stats")
	var extra: Array = book.stat_ids().filter(func(k): return k!="strength" and not book.values(k).derived_from and Book.Owners.mode(book,k,"Characters")!="Incompatible")
	form.mod.argument_sources[0].uuid = book.rows[extra[0]].uuid
	form.sample_values[extra[0]] = 40
	form.draw()
	check(form.comparison.get("after",{}).get("low")==100,"Two independent example inputs")
	form.commit()
	var local: String = b.work.values("iron_axe").modifiers.back()
	check(not b.work.values(local).has("sample_values") and not b.work.record(local).fields.has("sample_values"),"Do not save temporary examples")
	b.fields["edit_modifier/iron_axe/"+local+"/iron_axe/"+local].pressed.emit()
	form = b.fields.modifier_form
	form.sample_values.strength = 20
	form.sample_values[extra[0]] = 40
	form.draw()
	check(form.comparison.before.low==100 and form.comparison.after.low==100,"Same temporary inputs on both sides")
	form.close()
	b.cancel()
	b.queue_free()


func damage_range_checks(builder) -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var b = builder.get_script().new()
	root.add_child(b)
	var frost := book.create("Traits","Ice edge")
	var mastery := book.create("Traits","Frost mastery")
	book.rows[frost].fields = {"damage_rule":"Add damage","damage_type":"Frost","damage_amount":10,
		"damage_max":20,"allow_damage_override":true}
	book.rows[mastery].fields = {"damage_rule":"Increase or decrease","damage_source":"Frost","damage_amount":10}
	book.edit_field("iron_axe","traits",[frost,mastery])
	var key := "damage_trait/"+frost
	b.start(book,"Weapons","iron_axe")
	b.open_group("Damage")
	check(b.fields.total_base_damage.text=="91–102 pts","Apply matching percentages to both ends of a damage range")
	b.fields["edit_"+key].pressed.emit()
	b.fields[key+"/damage_amount"].value = 15
	b.fields[key+"/damage_max"].value = 25
	b.fields["confirm_"+key].pressed.emit()
	b.open_group("Stats")
	check(b.fields.total_base_damage.text=="96.5–107.5 pts","Stats follows both changed endpoints")
	b.fields["edit_"+key].pressed.emit()
	b.fields["reset_"+key+"/damage_amount"].pressed.emit()
	b.fields["confirm_"+key].pressed.emit()
	b.open_group("Damage")
	check(b.fields.total_base_damage.text=="91–107.5 pts","Reset only the low end")
	b.fields["edit_"+key].pressed.emit()
	b.fields[key+"/damage_max"].value = 0
	b.fields["confirm_"+key].pressed.emit()
	check(b.fields.total_base_damage.text=="91 pts","A fixed value can be restored to a range")
	b.fields["edit_"+key].pressed.emit()
	b.fields["reset_"+key+"/damage_max"].pressed.emit()
	b.fields["confirm_"+key].pressed.emit()
	check(not Book.Entries.rule(b.work.rows.iron_axe,"traits").has("patches"),"Reset the high end independently")
	b.cancel()
	book.rows[frost].fields = {"damage_rule":"Convert damage","damage_source":"Slashing","damage_type":"Frost","damage_amount":25}
	book.rows[mastery].fields = {"damage_rule":"Convert damage","damage_source":"Slashing","damage_type":"Blunt","damage_amount":75,"allow_damage_override":true}
	var report := Design.damage(book,"iron_axe")
	check(report.total==80 and report.low.Slashing==0 and report.low.Frost==20 and report.low.Blunt==60,"Conversion moves damage and preserves the total")
	book.edit_field(mastery,"damage_amount",80)
	b.start(book,"Weapons","iron_axe")
	for page in ["Damage","Stats"]:
		b.open_group(page)
		check(b.fields.total_base_damage.text=="80 pts","Show the proportionally adjusted total in "+page)
	key = "damage_trait/"+mastery
	b.fields["edit_"+key].pressed.emit()
	b.fields[key+"/damage_amount"].value = 75
	b.fields["confirm_"+key].pressed.emit()
	b.open_group("Damage")
	check(b.fields.total_base_damage.text=="80 pts","Resolve the conflict using the same local assignment")
	b.cancel()
	b.queue_free()


func shared_damage_checks(builder) -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var b = builder.get_script().new()
	root.add_child(b)
	var heavy := book.create("Traits","Heavy Hitter")
	book.rows[heavy].fields = {"damage_rule":"Increase or decrease","damage_source":"Slashing",
		"damage_amount":10,"allow_damage_override":true}
	book.edit_field("iron_axe","traits",[heavy])
	var key := "damage_trait/"+heavy
	var field := key+"/damage_amount"
	var initial := book.data()
	b.start(book,"Weapons","iron_axe")
	for page in ["Damage","Stats"]:
		b.open_group(page)
		check(b.fields.total_base_damage.text=="88 pts" and b.fields["change_"+key].text=="+8 pts","Show the same 10% slashing increase in "+page)
		await capture("weapon-shared-"+page.to_lower())
	check(b.work.data()==initial,"Viewing damage leaves the draft unchanged")
	b.fields["edit_"+key].pressed.emit()
	b.fields[field].value = 20
	check(Design.damage(b.work,"iron_axe").total==88,"Stage the local damage rule")
	b.fields["confirm_"+key].pressed.emit()
	b.open_group("Damage")
	check(b.fields.total_base_damage.text=="96 pts" and b.markers.Damage.text.ends_with("•"),"Stats change reaches Damage")
	b.fields.base_damage.value = 100
	check(b.fields.total_base_damage.text=="120 pts","Base input recalculates the entire report")
	b.fields.base_damage.value = 80
	b.fields["edit_"+key].pressed.emit()
	check(not b.fields.base_damage.editable,"Pause live base input during inline edits")
	b.fields[field].value = 15
	await capture("weapon-damage-trait-edit")
	b.fields["cancel_"+key].pressed.emit()
	check(b.fields.total_base_damage.text=="96 pts" and b.fields.base_damage.editable,"Cancel keeps the earlier override")
	b.fields["edit_"+key].pressed.emit()
	b.fields["reset_"+field].pressed.emit()
	b.fields["confirm_"+key].pressed.emit()
	check(not Book.Entries.rule(b.work.rows.iron_axe,"traits").has("patches"),"Restore the inherited trait without leaving a patch")
	b.open_group("Traits")
	b.fields.trait_heavy_hitter.pressed.emit()
	check(b.fields.damage_amount.value==10,"Trait inspector sees Damage reset")
	b.fields.damage_amount.value = 25
	b.open_group("Stats")
	check(b.fields.total_base_damage.text=="100 pts","Stats follows the assigned trait")
	b.fields["edit_"+key].pressed.emit()
	b.fields[field].value = 10
	b.fields["confirm_"+key].pressed.emit()
	check(not Book.Entries.rule(b.work.rows.iron_axe,"traits").has("patches"),"Typing the inherited amount restores the trait")
	b.cancel()
	var stat := Book.Owners.register_field(book,"Weapons","base_damage")
	var extra := Book.Local.add(book,"iron_axe","modifiers",{"stat":stat,"amount":10,"targeting":Book.Targets.rule("Weapons")},"Honed edge")
	Book.Local.add(book,"iron_axe","modifiers",{"stat":"bonus_damage","amount":10})
	var mod_key := "modifier/iron_axe/"+extra+"/iron_axe/"+extra
	b.start(book,"Weapons","iron_axe")
	b.open_group("Damage")
	check(b.fields.total_base_damage.text=="99 pts","Apply weapon modifiers before damage traits and exclude the wielder")
	b.fields.calc_base_damage.pressed.emit()
	await capture("weapon-shared-calculation")
	b.fields["edit_"+mod_key].pressed.emit()
	b.fields["amount_"+mod_key].value = 20
	b.fields["confirm_"+mod_key].pressed.emit()
	b.open_group("Stats")
	check(b.fields.total_base_damage.text=="110 pts","Edit a direct modifier in Damage")
	b.fields["edit_"+key].pressed.emit()
	b.fields[field].value = 15
	b.fields["confirm_"+key].pressed.emit()
	b.next_button.pressed.emit()
	var saved := preload("res://tests/game_lab_fixtures.gd").library()
	check(not b.visible and saved.restore_data(Book.Ids.new().encode(book.data())),"Save and reopen shared damage")
	for page in ["Damage","Stats"]:
		b.start(saved,"Weapons","iron_axe")
		b.open_group(page)
		check(b.fields.total_base_damage.text=="115 pts","Both overrides survive in "+page)
		b.cancel()
	check(saved.values(extra).amount==20 and saved.values(heavy).damage_amount==10 and Design.trait_data(saved,"steel_axe",heavy).damage_amount==10,"Shared sources and sibling stay unchanged")
	book.edit_field(heavy,"allow_damage_override",false)
	book.edit_field(heavy,"damage_source","Blunt")
	Book.Local.edit(book,extra,"operation","Percent")
	book.edit_field(stat,"modifiable",false)
	check(Design.damage(book,"iron_axe").total==80,"Locked base ignores a weapon modifier and an unmatched rule stays inactive")
	book.edit_field(stat,"modifiable",true)
	b.start(book,"Weapons","iron_axe")
	b.open_group("Damage")
	check(not b.fields.has("edit_"+key) and b.fields["change_"+key].text=="Inactive" and b.fields.total_base_damage.text=="96 pts","Locked trait stays visible and percent modifier applies to the weapon")
	b.cancel()
	b.queue_free()


func stats_checks(builder) -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var b = builder.get_script().new()
	root.add_child(b)
	var damage := Book.Owners.register_field(book,"Weapons","base_damage")
	var heavy := book.create("Traits","Heavy Hitter")
	var bonus := book.create("Modifiers","Extra damage")
	book.edit_field(bonus,"stat",damage)
	book.edit_field(bonus,"amount",15)
	book.edit_field(bonus,"targeting",Book.Targets.rule("Weapons"))
	book.edit_field(heavy,"modifiers",[bonus])
	var penalty := book.create("Modifiers","Poor Craftsmanship")
	book.edit_field(penalty,"stat",damage)
	book.edit_field(penalty,"operation","Subtract")
	book.edit_field(penalty,"recipient","Item")
	book.edit_field(penalty,"amount",5)
	book.edit_field("great_axe","modifiers",[penalty])
	var strength := Book.Local.add(book,"iron_axe","modifiers",{"stat":"strength","amount":5})
	var sharp := book.create("Stats","Sharpness")
	var optional := book.create("Stats","Balance")
	Book.Owners.configure(book,optional,{"modes":{"Weapons":"Optional"}})
	Book.Owners.configure(book,sharp,{"modes":{"Weapons":"Granted"}})
	var sharpenable := book.create("Traits","Sharpenable")
	Book.Owners.assign(book,sharpenable,sharp,{"grant":true,"value":20})
	book.edit_field("great_axe","traits",[heavy,sharpenable])
	var key := "modifier/great_axe/heavy_hitter/heavy_hitter/extra_damage"
	var initial := book.data()
	b.start(book,"Weapons","iron_axe")
	b.open_group("Stats")
	check(b.fields.base_base_damage.text=="80 pts" and b.fields.total_base_damage.text=="90 pts","Count the trait and direct modifier once")
	check(b.fields["change_"+key].text=="+15 pts","Show the change beside the trait")
	check(not b.fields.has("edit_base_attack_speed") and not b.fields.has("edit_base_critical_damage"),"Keep planned stats read only")
	check(b.fields.has("total_stat/"+sharp) and not b.fields.has("total_stat/"+optional),"Show granted stats and offer optional ones separately")
	await capture("weapon-stats")
	b.fields.calc_base_damage.pressed.emit()
	check(b.expanded.calc_base_damage and b.group=="Stats","Inspect calculation in place")
	for i in [2,3,0]:
		b.fields.stats_filter.item_selected.emit(i)
		check(b.fields.total_base_damage.text=="90 pts","Filters preserve the complete calculation")
	check(b.work.data()==initial,"Opening Stats, filters and calculation leave the draft alone")
	b.fields.edit_base_base_damage.pressed.emit()
	b.fields.base_damage.value = 100
	check(b.next_button.disabled and b.work.values("iron_axe").base_damage==80,"Stage base edit until Confirm")
	await capture("weapon-stats-edit")
	b.fields.cancel_base_base_damage.pressed.emit()
	check(b.fields.total_base_damage.text=="90 pts","Cancel base edit")
	b.fields.edit_base_base_damage.pressed.emit()
	b.fields.base_damage.value = 100
	b.fields.confirm_base_base_damage.pressed.emit()
	check(b.fields.total_base_damage.text=="110 pts","Apply modifiers after changing the base")
	b.open_group("Damage")
	check(b.fields.base_damage.value==100,"Damage shows the same override")
	b.fields.base_damage.value = 96
	b.open_group("Stats")
	check(b.fields.total_base_damage.text=="106 pts","Stats follows Damage")
	check(not b.fields.has("edit_"+key),"Trait modifiers are read only on the weapon")
	b.fields.edit_base_mass.pressed.emit()
	b.fields.mass.value = 11
	b.fields.confirm_base_mass.pressed.emit()
	b.open_group("Physical")
	check(b.fields.mass.value==11,"Physical properties show the local weight")
	b.open_group("Stats")
	b.fields.edit_base_mass.pressed.emit()
	b.fields.reset_base_mass.pressed.emit()
	b.fields.confirm_base_mass.pressed.emit()
	check(not b.work.customised("iron_axe","mass"),"Restore material weight")
	b.fields.edit_base_base_damage.pressed.emit()
	b.fields.base_damage.value = b.work.inherited("iron_axe","base_damage")
	b.fields.confirm_base_base_damage.pressed.emit()
	check(not b.work.customised("iron_axe","base_damage"),"Typing the inherited base restores inheritance")
	b.fields["edit_base_stat/"+sharp].pressed.emit()
	b.fields["stat/"+sharp].value = 25
	b.fields["confirm_base_stat/"+sharp].pressed.emit()
	check(Book.Owners.resolve(b.work,"iron_axe",sharp).base==25 and Book.Owners.resolve(b.work,"steel_axe",sharp).base==20,"A granted stat override stays on one weapon")
	b.fields.stats_filter.item_selected.emit(4)
	check(b.fields.has("total_stat/"+sharp) and not b.fields.has("total_reach"),"Overridden shows only stats with local changes")
	b.fields["edit_base_stat/"+sharp].pressed.emit()
	b.fields["reset_base_stat/"+sharp].pressed.emit()
	b.fields["confirm_base_stat/"+sharp].pressed.emit()
	check(not b.fields.has("total_stat/"+sharp) and Book.Owners.resolve(b.work,"iron_axe",sharp).base==20,"Reset the granted stat and update the filter")
	b.fields.add_stat.item_selected.emit(1)
	check(b.fields.has("total_stat/"+optional),"Add an optional stat to the draft")
	Book.Owners.configure(b.work,sharp,{"overrides":false})
	b.work.edit_field(bonus,"expose_amount",false)
	b.open_group("Stats")
	check(not b.fields.has("edit_base_stat/"+sharp) and not b.fields.has("edit_"+key),"Respect both stat and modifier locks in Stats")
	b.cancel()
	check(initial==book.data(),"Cancel discards the Stats draft")
	b.start(book,"Weapons","iron_axe")
	b.open_group("Stats")
	var direct := "modifier/iron_axe/"+strength+"/iron_axe/"+strength
	b.fields.wielder_rules.pressed.emit()
	check(b.fields["value_"+direct].text=="+5 pts" and not b.fields.has("total_stat/strength"),"Show the axe’s Strength bonus without creating a wielder")
	b.fields["edit_"+direct].pressed.emit()
	b.fields["amount_"+direct].value = 10
	b.fields["confirm_"+direct].pressed.emit()
	check(not b.modifier_edit and b.work.values(strength).targeting.is_empty(),"Legacy Strength edit finishes and preserves recipient")
	b.fields.edit_base_base_damage.pressed.emit()
	b.fields.base_damage.value = 89
	b.fields.confirm_base_base_damage.pressed.emit()
	b.next_button.pressed.emit()
	check(not b.visible,"Save the Stats draft")
	var saved := preload("res://tests/game_lab_fixtures.gd").library()
	check(saved.restore_data(Book.Ids.new().encode(book.data())),"Reload the saved stats")
	b.start(saved,"Weapons","iron_axe")
	b.open_group("Stats")
	check(b.fields.total_base_damage.text=="99 pts","Base and bonus survive reopening")
	b.open_group("Modifiers")
	check(b.fields["value_"+direct].text=="+10 pts" and b.fields.has("mods_From traits"),"Both assignments survive in Modifiers")
	b.open_group("Traits")
	b.fields.trait_heavy_hitter.pressed.emit()
	check(b.fields["value_"+key].text=="+15 pts","Traits shows the inherited bonus")
	b.cancel()
	b.queue_free()


func run() -> void:
	model_checks()
	var lab = Lab.instantiate()
	var path := "res://.godot/design-%s" % OS.get_process_id()
	setup_library(lab,path,true)
	lab.project_path = path+".tres"
	lab.tuning_path = path+".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var b = lab.builder
	var book: Book = lab.book
	var start := book.snapshot()
	# These controls belong to Library tools, after choosing an entry.
	lab.desk.jump("iron_axe")
	check(not lab.desk.column.visible and not lab.desk.side.visible,"A direct link opens the inspector")
	lab.desk.library_nav.library_button.pressed.emit()
	lab.desk.library_nav.list_button.pressed.emit()
	check(lab.desk.column.visible and lab.desk.side.visible,"Open both panels from the strips")
	lab.desk.library_nav.list_button.pressed.emit()
	check(not lab.desk.column.visible and lab.desk.side.visible,"Collapse list independently")
	lab.desk.library_nav.library_button.pressed.emit()
	check(not lab.desk.side.visible and not lab.desk.column.visible,"Collapse both panes")
	lab.desk.view(0)
	lab.desk.nav.get_node("EditWeapon").pressed.emit()
	check(b.visible and b.group=="Physical","Open the real builder")
	select_text(b.fields.material,"Iron")
	await capture("weapon-physical")
	b.open_group("Identity")
	select_text(b.fields.icon_path,"Greataxe")
	select_text(b.fields.model_path,"Greataxe")
	await capture("weapon-identity")
	for page in ["Requirements","Impact","Defence","Damage","Stats","References","Skills"]: b.open_group(page)
	check(not b.next_button.disabled,"Identity keeps Save available on an existing weapon")
	check(b.fields.open_thrust.text.contains("Shaft bash"),"Thrust displays the inherited skill")
	check(not b.body.get_children().any(func(node): return node is Button and node.text=="Shaft bash"),"Shaft bash has no Other actions row")
	b.fields.open_thrust.pressed.emit()
	select_text(b.fields.skill_thrust,"Empty")
	check("thrust" not in b.work.slots("iron_axe"),"Unequip Shaft bash")
	select_text(b.fields.skill_thrust,"Shaft bash")
	check(b.work.slots("iron_axe").thrust.skill=="bash" and not b.work.slots("iron_axe").has("bash"),"Equip Shaft bash directly in Thrust")
	b.fields.reset_slot_thrust.pressed.emit()
	check(b.work.slots("iron_axe").thrust.source=="axe_set","Reset restores the moveset assignment")
	b.fields.open_thrust.pressed.emit()
	b.fields.open_overhead.pressed.emit()
	b.fields.slot_overhead.button_pressed = false
	check(b.work.slots("iron_axe",true).overhead.removed and not b.work.slots("iron_axe").has("overhead"),"Disabled slot retains skill")
	b.fields.off_slots.pressed.emit()
	b.fields.reset_state_overhead.pressed.emit()
	check(b.work.slots("iron_axe").overhead.skill=="overhead","Availability reset")
	select_text(b.fields.grant_skill,"Frost nova")
	check("frost_nova" in b.work.values("iron_axe").grants,"Grant separately")
	b.fields.open_overhead.pressed.emit()
	await capture("weapon-skills")
	b.open_group("Effects")
	b.fields.add_effect.pressed.emit()
	b.fields.create_with_effect.pressed.emit()
	b.fields.trait_name.text_changed.emit("Winter edge")
	b.fields.create_trait.pressed.emit()
	select_text(b.fields.link_effect,"Freeze")
	select_text(b.fields.damage_rule,"Gain additional damage")
	b.fields.damage_amount.value = 20
	select_text(b.fields.penetration_target,"Armour")
	b.fields.penetration.value = 40
	check(Design.damage(b.work,"iron_axe").penetration.winter_edge.target=="Armour","Armour target is independent of frost damage")
	select_text(b.fields.penetration_target,"Match damage type (Frost)")
	b.fields.flat_penetration.value = 5
	b.fields.allow_penetration_override.button_pressed = true
	b.fields.allow_damage_override.button_pressed = true
	b.open_group("Traits")
	b.fields.trait_winter_edge.pressed.emit()
	b.fields.damage_amount.value = 30
	b.fields.penetration.value = 60
	b.fields.flat_penetration.value = 8
	b.fields.variant.pressed.emit()
	b.fields.trait_name.text_changed.emit("Winter edge II")
	b.fields.create_trait.pressed.emit()
	check(b.work.values("winter_edge_ii").damage_amount==30 and b.work.values("winter_edge").damage_amount==20,"Variant uses displayed numbers")
	check(b.work.values("iron_axe").traits.size()==2,"A variant leaves the original active")
	b.work.edit_field("iron_axe","traits",["winter_edge_ii"])
	b.open_group("Traits")
	await capture("weapon-traits")
	b.open_group("Damage")
	b.fields.base_damage.value = 120
	b.fields.base_damage.value = 80
	check(not b.fields.has("armour_penetration") and not b.fields.has("flat_penetration") and not b.fields.has("penetration"),"Read-only damage page")
	check(b.fields.has("penetration_winter_edge_ii"),"Clickable penetration source")
	await capture("weapon-damage")
	b.fields.penetration_winter_edge_ii.pressed.emit()
	check(b.linked=="winter_edge_ii" and b.fields.penetration.value==60 and b.fields.flat_penetration.value==8,"Open the variant with both copied amounts")
	b.fields.back.pressed.emit()
	check(b.group=="Damage","Return to damage from a penetration source")
	b.open_group("Effects")
	b.fields.fx_fx_freeze.pressed.emit()
	check(b.body.get_children().any(func(node): return node is Label and node.text.begins_with("Target") and node.size.y>10),"Visible expanded details")
	await capture("weapon-effects")
	b.fields.fx_search.text_changed.emit("Freeze")
	b.fields.filters.pressed.emit()
	select_text(b.fields.filter_Source,"Trait")
	check(b.query.filters.Source=="Trait" and b.query.query=="Freeze","Combine filters")
	b.fields.clear.pressed.emit()
	check(not b.query.active() and b.expanded.fx_fx_freeze,"Restore expansion")
	check(book.data()==start,"Private changes")
	await click_control(lab.workspace.commands.unfinished)
	var review = lab.workspace.review
	check(review.boxes.has("winter_edge_ii") and not review.boxes.winter_edge_ii.button_pressed,"Select the shared variant explicitly")
	for box in review.boxes.values(): box.button_pressed = true
	review.accept()
	check(not review.dialog.visible,"Save selected related definitions "+review.notice.text)
	b.cancel()
	var reopened := preload("res://tests/game_lab_fixtures.gd").library()
	check(reopened.read_file(lab.library_path),"Reopen "+reopened.error)
	check(reopened.values("iron_axe").traits==["winter_edge_ii"],"Assignment saved")
	check(reopened.values("winter_edge_ii").effects==["fx_freeze"],"Shared link survived")
	check(reopened.values("steel_axe").traits.is_empty(),"Other axes unchanged")
	var piercing: Dictionary = Design.damage(reopened,"iron_axe").penetration.winter_edge_ii
	check(piercing.target=="Frost" and piercing.percent==60 and piercing.points==8,"Penetration follows frost damage and survives save")
	check(reopened.values("winter_edge").penetration==40 and reopened.values("winter_edge").flat_penetration==5,"Shared values are unchanged")
	var stats := Stats.new(reopened)
	stats.compute("erik","iron_axe")
	check(stats.active_links.count("fx_freeze")==1 and "frost_nova" in stats.grants,"Weapon grants reach stats")
	var before := book.snapshot()
	b.start(book,"Weapons","iron_axe")
	b.open_group("Requirements")
	b.fields.new_requirement.pressed.emit()
	check(b.rule_editor.creating and b.work.values("iron_axe").requirements.is_empty(),"New rule stays private until confirmed")
	b.rule_editor._use_property(b.rule_editor.selected,Book.Checks.stat(b.work,"Actor","strength"))
	b.rule_editor.right.get_node("Input_value").value = 15
	b.rule_editor.commit()
	var condition: String = b.work.values("iron_axe").requirements[0]
	select_text(b.fields["rule_"+condition],"Recommended")
	b.fields["rules_"+condition].pressed.emit()
	check("Local" in b.rule_editor.heading.text,"Local requirement shows the weapon owner")
	b.rule_editor.root = Book.Conditions.group(b.work,[b.rule_editor.root])
	b.rule_editor.commit()
	check(not b.rule_editor.visible and b.work.values(condition).logic.type=="Group","Nested requirement in private draft")
	b.open_group("Effects")
	b.fields.add_effect.pressed.emit()
	b.fields.create_with_effect.pressed.emit()
	b.fields.trait_name.text_changed.emit("Cancelled trait")
	b.fields.create_trait.pressed.emit()
	b.fields.create_local.pressed.emit()
	b.fields.chance.value = 0
	b.open_group("Effects")
	check(b.fx_count == 1 and b.markers.Effects.text.ends_with("1 issue"),"Zero chance warning in navigation")
	b.fields.add_effect.pressed.emit()
	b.fields.find_with_effect.pressed.emit()
	b.fields.find.text_changed.emit("Freeze")
	b.fields.find.text_submitted.emit("Freeze")
	b.fields.choose_winter_edge.pressed.emit()
	b.open_group("Effects")
	var shared: Array = b.grouped.filter(func(item): return item.identity=="fx_freeze")
	check(shared.size()==1 and shared.front().sources.size()==2,"Group the same reusable effect once")
	b.fields.fx_fx_freeze.pressed.emit()
	await capture("weapon-groups")
	for item in b.grouped:
		if item.section == 0:
			check(b.fields["fx_"+item.identity].size.x <= 186,"Effect name stays in its column")
	b.fields.fx_fx_freeze_0.pressed.emit()
	b.fields.explain_fx_fx_freeze_0.pressed.emit()
	check(b.expanded.fx_fx_freeze_0 and b.expanded.explain_fx_fx_freeze_0,"Reading an explanation keeps its source open")
	b.fields.explain_fx_fx_freeze_0.pressed.emit()
	check(b.expanded.fx_fx_freeze_0 and not b.expanded.explain_fx_fx_freeze_0,"Closing the explanation keeps its source open")
	b.fields.add_effect.pressed.emit()
	select_text(b.fields.existing_trait,"Cancelled trait")
	check(b.fields.has("new_effect"),"Add to an existing trait in the current draft")
	b.cancel()
	check(book.data()==before,"Cancel discards nested drafts")
	await overview_checks(b,book)
	await scope_checks(b,book)
	await modifier_checks(b)
	await modifier_picker_checks(b)
	await modifier_settings_checks(b)
	await stats_checks(b)
	await shared_damage_checks(b)
	await damage_range_checks(b)
	lab.queue_free()
	await process_frame
	await process_frame
	print("Weapon design checks complete, %d failures" % failures)
	quit(int(failures>0))
