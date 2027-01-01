extends "res://tests/game_lab_weapons.gd"
## Editor, persistence and projection checks use an isolated copy of the starter library.
const Book := preload("res://game_data/library.gd")
const Design := Book.Weapons
const Stats := preload("res://game_data/character_stats.gd")
const Catalog := preload("res://tools/game_lab/weapon_effect_catalog.gd")


func penetration_checks() -> void:
	var book := Book.new()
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
	var restored := Book.new()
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
	var book := Book.new()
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
	var book := Book.new()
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
	lab.desk.full.pressed.emit()
	check(not lab.desk.column.visible and lab.desk.side.visible,"Collapse list independently")
	lab.desk.toggle.pressed.emit()
	check(not lab.desk.side.visible and not lab.desk.column.visible,"Collapse both panes")
	lab.desk.view(0)
	lab.desk.jump("iron_axe")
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
	select_text(b.fields.slot_overhead,"Disabled")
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
	await click_control(b.next_button)
	check(not b.visible,"Save all edits: "+b.notice.text if b.visible else "Saved")
	var reopened := Book.new()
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
	var condition: String = b.work.values("iron_axe").requirements[0]
	select_text(b.fields["rule_"+condition],"Recommended")
	b.fields["rules_"+condition].pressed.emit()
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
	lab.queue_free()
	await process_frame
	await process_frame
	print("Weapon design checks complete, %d failures" % failures)
	quit(int(failures>0))
