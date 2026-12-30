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
	check(book.read_file(Book.Project.ROOT), "Read beta")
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
	print("Game Lab conditions complete, errors ", errors)
	quit(errors)
