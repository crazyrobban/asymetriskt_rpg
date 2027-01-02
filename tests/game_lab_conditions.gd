extends SceneTree
const Stats := preload("res://game_data/character_stats.gd")
const Book := Stats.Library
const P := Book.Checks
var book := Book.new(false)
var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	var ctx := Book.Targets.context(book, "erik", "frost", "heavy", "heavy", {"stamina":25, "max_stamina":200})
	var test := {"left":P.stat(book, "Actor", "stamina"), "op":"Between", "value":25, "until":50}
	check(P.check(book, test, ctx).state == P.YES, "Inclusive range")
	test.left.points = true
	check(P.check(book, test, ctx).left.value == 50, "Stamina in points")
	test = {"left":P.stat(book, "Actor", "strength"), "op":"Below", "right":P.stat(book, "Target", "strength")}
	check(P.check(book, test, ctx).state == P.UNKNOWN, "Missing target")
	ctx.target = "erik"
	ctx.target_inputs = {"strength":999}
	check(P.check(book, test, ctx).state == P.YES, "Compare actors")
	test.right = P.operand("Weapon used", "mass")
	check(P.problem(book, test) != "", "Reject incompatible units")
	test = {"left":P.operand("Weapon used","two_handed", ["weapon_type"]), "op":"Is", "value":true}
	check(P.check(book, test, ctx).state == P.YES, "Related property")
	var material := book.create("Materials", "Test steel")
	test = {"left":P.operand("Target","material",["Armour / Chest"]), "op":"Is not", "value":book.rows[material].uuid}
	check(P.check(book, test, ctx).state == P.UNKNOWN, "Negative comparison never matches missing subject")
	test = {"left":P.operand("Target","Armour / Chest"), "op":"Missing"}
	check(P.check(book, test, ctx).state == P.YES, "Explicit empty slot")
	var tag := book.create("Tags", "Ancient test")
	var second := book.create("Tags", "Old test")
	check(not book.create("Tags", "ancient TEST"), "Prevent duplicate names")
	book.edit_field(material,"tags",[tag])
	book.edit_field("frost","material",material)
	var parent := book.type_of("frost")
	book.edit_field(parent,"tags",book.values(parent).tags + [tag])
	var state := Book.Entries.resolve(book,"frost","tags")
	check(state.ids.count(tag) == 1 and state.active.filter(func(g): return g.id == tag).size() == 2, "Two grants")
	Book.Entries.enable(book,"frost","tags",parent,tag,false)
	check(tag in book.values("frost").tags, "Second grant remains")
	book.edit_field(second, "applies_to","Characters")
	check(Book.Tags.preview(book,tag,second).error != "", "Unsafe merge refused")
	book.reset_field(second, "applies_to")
	var merged := Book.Tags.preview(book,tag,second)
	check(not merged.error and tag in book.rows, "Merge preview " + merged.error)
	book.install(merged.state)
	check(second in book.values("frost").tags and tag not in book.rows, "Repoint links")
	check(not book.validate(), "Tag validation " + book.validate())
	const C := Book.Conditions
	var leaf := C.node(book,"Test",{"left":P.stat(book,"Actor","stamina"),"op":"At least","value":25})
	var target := C.node(book,"Test",{"left":P.operand("Target","tags"),"op":"Has","value":book.rows[second].uuid})
	var group := C.group(book,[leaf,target])
	var rule := book.create("Conditions","Winter test")
	book.edit_field(rule,"logic",group)
	var use := C.link(book,rule)
	var current := C.resolve(book,use)
	current.nodes[0].value = 26
	current.nodes[1].disabled = true
	use.edits = C.delta(group,current)
	var linked := book.create("Conditions","Linked test")
	book.edit_field(linked,"logic",use)
	check(C.check_id(book,linked,ctx).state == P.NO, "Local override")
	group.nodes.append(C.fresh(book,leaf))
	check(C.resolve(book,use).nodes.size() == 3, "Inherit future additions")
	current.only = C.child_ids(current)
	use.edits = C.delta(group,current)
	check(C.resolve(book,use).nodes.size() == 2, "Selected only")
	check(not C.delta(group,group.duplicate(true)), "Reset automatically")
	check(rule in book.links(linked) and second in book.links(rule), "Stable publication references")
	check(C.combine([P.NO,P.UNKNOWN],"None") == P.UNKNOWN and C.combine([P.YES,P.UNKNOWN],"Any") == P.YES,"Unknown is not negated")
	group.nodes.append(C.link(book,linked))
	check(book.validate().contains("Circular"),"Reject cycles")
	group.nodes.pop_back()
	var pieces := []
	for slot in ["Head","Chest","Feet"]:
		var id := book.create("Armour",slot)
		book.rows[id].fields = {"slot":slot,"material":material}
		pieces.append(id)
	book.edit_field("erik","armour",pieces)
	var check_piece := C.node(book,"Test",{"left":P.operand("Item","material"),"op":"Is","value":book.rows[material].uuid})
	var item_tag := C.node(book,"Test",{"left":P.operand("Item","tags"),"op":"Has","value":book.rows[second].uuid})
	var count := C.node(book,"Collection",{"op":"All","collection":"Armour","subject":"Actor","count":"Exactly","min":3,"nodes":[check_piece,item_tag]})
	check(C.evaluate(book,count,ctx).state == P.YES,"Three items each match both")
	book.edit_field(pieces[0],"tags",[])
	check(C.evaluate(book,count,ctx).state == P.NO,"Re-evaluate equipment")
	count.slots = ["Chest","Hands"]
	count.occupied = true
	count.count = "All"
	check(C.evaluate(book,count,ctx).state == P.NO,"Require all selected slots")
	count.collection = "Weapons"
	count.slots = []
	count.count = "Exactly"
	count.min = 1
	count.nodes = [C.node(book,"Test",{"left":P.operand("Item","two_handed"),"op":"Is","value":true})]
	check(C.evaluate(book,count,ctx).state == P.YES,"Two hands count once")
	book.rows[linked].fields.logic = C.group(book,[use,count])
	check(not book.validate(), "Tree validation " + book.validate())
	var copy := Book.new(false)
	check(copy.restore_data(Book.Ids.new().encode(book.data())) and copy.validate() == "", "Round trip " + copy.error)
	check(copy.values(linked).logic == book.values(linked).logic, "Stable node ids")
	var stats := Stats.new(book)
	var scale := Book.Owners.register_field(book,"Skills","damage_scale")
	var cfg := Book.Targets.rule("Skills")
	cfg.mode = "Specific"
	cfg.include = [Book.Targets.one(book,"heavy")]
	var fields := {"stat":scale,"targeting":cfg,"operation":"Percent","amount":50,"condition":rule}
	var token := Book.Local.add(book,"frost","modifiers",fields,"Winter bonus")
	book.rows[rule].fields.logic = leaf
	check(book.validate().contains("removed condition"),"Flag stale local changes")
	book.rows[linked].fields.logic = count
	var start := stats.begin_attack("erik","frost","heavy",{"stamina":48})
	var event := {"start":start,"inputs":{"stamina":24}}
	var hit := stats.attack("erik","steel_axe","light",event)
	check(hit.damage == 100 and hit.trace[0].condition.timing == "On hit","Check after cost")
	book.record(token).fields.timing = "On attack start"
	hit = stats.attack("erik","steel_axe","light",event)
	check(hit.damage == 150 and hit.trace[0].condition.left.value == 48,"Capture source and starting value")
	book.record(token).fields.erase("timing")
	book.rows[rule].fields.logic = target
	var foe := book.create("Characters","Test target", "erik")
	book.edit_field(foe,"tags",[second])
	event.target = foe
	check(stats.attack("erik","frost","heavy",event).damage == 150, "Struck target matches")
	event.target = "erik"
	check(stats.attack("erik","frost","heavy",event).damage == 100, "Isolate target")
	check(not book.validate(), "Timing validation " + book.validate())
	const Publisher := preload("res://tools/game_lab/publication.gd")
	var path := "res://.godot/condition-release-" + Book.Ids.fresh()
	book.bound = "frost"
	check(book.save_file(path), "Save " + book.error)
	var service := Publisher.new()
	service.open(path + "-release.tres")
	service.saved(book.snapshot(),book.store)
	var ids := [book.rows.frost.uuid,book.rows.erik.uuid,book.rows[foe].uuid]
	ids.append_array(service.plan(ids).suggested)
	check(book.rows[rule].uuid in ids and book.rows[second].uuid in ids, "Include condition and tag dependencies")
	var problem := service.confirm_all(ids)
	check(not problem, "Confirm " + problem)
	problem = service.apply_plan(service.plan(ids))
	check(not problem, "Publish " + problem)
	if not problem:
		var live := Stats.new(service.release.library)
		check(live.attack("erik","frost","heavy",{"target":foe}).damage == 150, "Published check")
		check(live.attack("erik","frost","heavy",{"target":"erik"}).damage == 100,"Other target unaffected")
		book.rows[rule].fields.logic = leaf
		check(book.save_file(path),"Edit condition")
		service.saved(book.snapshot(),book.store)
		check(live.attack("erik","frost","heavy",{"target":"erik"}).damage == 100,"Publication isolated")
		var changed := [book.rows[rule].uuid]
		changed.append_array(service.plan(changed).suggested)
		check(book.rows.stamina.uuid in changed or book.rows.stamina.uuid in service.live, "New stat dependency")
		check(not service.confirm_all(changed),"Confirm shared change")
		var report := service.plan(changed)
		check(report.impact.has(book.rows.frost.uuid),"Shared change impact")
		check(not service.apply_plan(report),"Republish condition")
		check(Stats.new(service.release.library).attack("erik","frost","heavy").damage == 150,"Published updated definition")
		var property_test := C.node(book,"Test",{"left":P.operand("Weapon used","two_handed"),"op":"Is","value":true})
		book.rows[rule].fields.logic = property_test
		check(book.save_file(path),"Author published weapon condition")
		service.saved(book.snapshot(),book.store)
		changed = [book.rows[rule].uuid]
		check(not service.confirm_all(changed),"Confirm property check")
		check(not service.apply_plan(service.plan(changed)),"Release property check")
		const Rules := preload("res://game_data/game_rules.gd")
		Rules._load_publication(path + "-release.tres")
		check(Rules.damage(1,0) == 150 and Rules.damage(0,0) == 60,"Bound axe uses published condition only for Heavy Attack")
	var missing := book.create("Stats","Optional test")
	Book.Owners.configure(book,missing,{"modes":{"Characters":"Optional"}})
	var absent := C.node(book,"Test",{"left":P.stat(book,"Actor",missing),"op":"Below","value":1,"negate":true})
	check(C.evaluate(book,absent,ctx).state == P.UNKNOWN,"Missing stat not treated as zero or negated")
	absent.op = "Missing"
	absent.erase("negate")
	check(C.evaluate(book,absent,ctx).state == P.YES,"Explicit missing optional stat")
	var legacy := book.create("Conditions","Legacy missing")
	book.rows[legacy].fields = {"stat":missing,"threshold":30,"negate":true}
	check(not Book.Local.allowed(book,legacy,{}),"Negative legacy comparison also stays unavailable")
	var impossible := C.fresh(book,leaf)
	impossible.op = "Below"
	check(C.warnings(book,C.group(book,[leaf,impossible])).size() > 0,"Contradictory limits")
	check(C.warnings(book,C.group(book,[leaf,C.fresh(book,leaf)])).size() > 0,"Repeated checks")
	check(C.warnings(book,C.group(book)).size() > 0,"Empty group warning")
	check(Book.Timing.evaluate(book,{"stat":missing,"condition":legacy},ctx).has("warning"),"Self-read uses pre-modifier snapshot")
	var demon := book.create("Tags","Demon")
	var is_demon := C.node(book,"Test",{"left":P.operand("Target","tags"),"op":"Has","value":book.rows[demon].uuid})
	book.rows[rule].fields.logic = is_demon
	book.record(token).fields.amount = 25
	book.edit_field("erik","tags",[demon])
	book.edit_field(pieces[1],"tags",[demon])
	check(stats.attack("erik","frost","heavy",{"target":foe}).damage == 100,"Armour and attacker tags cannot qualify the target")
	book.edit_field(foe,"tags",[demon])
	check(stats.attack("erik","frost","heavy",{"target":foe}).damage == 125,"Demon Slayer")
	var merge := Book.Tags.preview(book,demon,second)
	check(not merge.error,"Review tag replacement " + merge.error)
	book.install(merge.state)
	check(stats.attack("erik","frost","heavy",{"target":foe}).damage == 125 and second in book.links(rule), "Merge tag preserves conditions")
	var grip := C.node(book,"Test",{"left":P.operand("Weapon used","two_handed"),"op":"Is","value":true})
	var axe := C.node(book,"Test",{"left":P.operand("Weapon used","weapon_type"),"op":"Is","value":book.rows.great_axe.uuid})
	var is_axe := C.group(book,[grip,axe])
	check(C.evaluate(book,is_axe,ctx).state == P.YES,"Two-handed great axe")
	var sword_type := book.create("Weapon types","Test sword type")
	book.rows[sword_type].fields.training = "great_axe_training"
	var sword := book.create("Weapons","Test sword","",sword_type)
	check(C.evaluate(book,is_axe,ctx.merged({"weapon":sword},true)).state == P.NO,"Other two-handed weapon")
	book.edit_field("frost","two_handed",false)
	check(C.evaluate(book,is_axe,ctx).state == P.NO,"No longer two-handed")
	book.reset_field("frost","two_handed")
	var trait_id := book.create("Traits","Sharpenable")
	book.edit_field(parent,"traits",[trait_id])
	var can_sharpen := C.node(book,"Test",{"left":P.operand("Weapon used","traits"),"op":"Has","value":book.rows[trait_id].uuid})
	check(C.evaluate(book,can_sharpen,ctx).state == P.YES,"Inherited capability")
	book.edit_field("frost","traits",[])
	check(C.evaluate(book,can_sharpen,ctx).state == P.NO,"Disabled inherited capability")
	var mithril := book.create("Materials","Test Mithril")
	var rare := book.create("Tags","Royal equipment")
	book.edit_field("frost","tags",book.values("frost").tags + [rare])
	book.edit_field("frost","material",mithril)
	check(second not in book.values("frost").tags and rare in book.values("frost").tags,"Replacing material removes only material grants")
	var none := C.node(book,"Collection",{"op":"All","collection":"Armour","subject":"Actor","count":"All","nodes":[check_piece]})
	ctx.actor = "gruk"
	check(C.evaluate(book,none,ctx).state == P.NO,"Empty armour fails all")
	none.count = "None"
	check(C.evaluate(book,none,ctx).state == P.YES,"Known empty armour passes none")
	check(not book.validate(), "Final validation " + book.validate())
	print("Game Lab conditions complete, errors ", errors)
	quit(errors)
