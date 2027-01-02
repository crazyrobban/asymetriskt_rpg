extends SceneTree
const Book := preload("res://game_data/library.gd")
const C := Book.Conditions
const P := Book.Checks
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)


func _initialize() -> void:
	var b := Book.new(false)
	b.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	var ctx := {"actor":"erik","weapon":"frost","skill":"heavy","inputs":{"strength":18,"max_stamina":100,"stamina":30},"skill_fields":{"cost":24}}
	var strength := C.node(b,"Test",{"left":P.stat(b,"Actor","strength"),"op":"At least","value":15})
	check(C.evaluate(b,strength,ctx).state==P.YES,"1. Erik meets 15")
	var parent := b.type_of("frost")
	var inherited := Book.Local.add(b,parent,"requirements",{"logic":C.group(b,[C.fresh(b,strength)])})
	check(inherited in b.values("frost").requirements,"Inherit requirement")
	Book.Entries.enable(b,"frost","requirements",parent,inherited,false)
	check(inherited not in b.values("frost").requirements and inherited in b.values(parent).requirements,"15. Mute inherited requirement only here")
	Book.Entries.enable(b,"frost","requirements",parent,inherited,true)
	check(inherited in b.values("frost").requirements,"Restore inherited requirement")
	var raised := C.fresh(b,strength)
	raised.value = 20
	check(C.evaluate(b,raised,ctx).state==P.NO,"2. Erik misses 20")
	var stamina := C.node(b,"Test",{"left":P.stat(b,"Actor","stamina"),"op":"At least","value":25})
	check(C.evaluate(b,stamina,ctx).state==P.YES,"4. Percent")
	var compare := C.fresh(b,strength)
	compare.right = P.stat(b,"Target","strength")
	compare.op = "Below"
	check(C.evaluate(b,compare,ctx).state==P.UNKNOWN,"24. Missing target")
	compare.negate = true
	check(C.evaluate(b,compare,ctx).state==P.UNKNOWN,"25. Still missing")
	compare.erase("negate")
	ctx.target = "gruk"
	ctx.target_inputs = {"strength":20}
	check(C.evaluate(b,compare,ctx).state==P.YES,"5. Actor below target")
	var cost := C.fresh(b,stamina)
	cost.left.points = true
	cost.erase("value")
	cost.right = P.operand("Skill","cost")
	cost.adjust = "Multiply by"
	cost.factor = 2
	var out := C.evaluate(b,cost,ctx)
	check(out.state==P.NO and out.get("required")==48 and out.get("difference")==18,"6. Double cost "+str(out))
	var formula := b.create("Formulas","Double requirement")
	b.rows[formula].fields = b.Formulas.preset(0)
	cost.adjust = "Formula"
	cost.calculation = b.rows[formula].uuid
	check(C.evaluate(b,cost,ctx).get("required")==48,"7. Named formula")
	var group := C.group(b,[C.fresh(b,stamina),C.fresh(b,strength),C.fresh(b,raised)],"At least")
	group.min = 2
	check(C.evaluate(b,group,ctx).state==P.YES,"Two of three")
	group.op = "Between"
	group.max = 2
	check(C.evaluate(b,group,ctx).state==P.YES,"Inclusive count")
	group.nodes[0].disabled = true
	group.nodes[1].disabled = true
	check(C.blockers(b,group).size()==1,"23. Insufficient checks")
	var empty := C.group(b)
	check(C.evaluate(b,empty,ctx).state==P.UNKNOWN,"Unfinished")
	empty.unrestricted = true
	check(C.evaluate(b,empty,ctx).state==P.YES,"Explicitly unrestricted")
	var upper := C.fresh(b,strength)
	upper.op = "Below"
	check(C.blockers(b,C.group(b,[strength,upper])).size()==1,"21. Conflicting limits")
	check(C.warnings(b,C.group(b,[strength,C.fresh(b,strength)])).size()==1,"22. Duplicate")
	var ring := b.create("Accessories","Winter ring")
	b.edit_field("erik","accessories",[ring])
	Book.Local.add(b,ring,"modifiers",{"stat":"strength","operation":"Add","amount":5})
	Book.Local.add(b,"frost","modifiers",{"stat":"strength","operation":"Add","amount":11})
	var stats := preload("res://game_data/character_stats.gd").new(b)
	stats.compute("erik","frost")
	var layers: Dictionary = stats.graph.character_layers("frost")
	check(layers.Equipped.strength==layers.Permanent.strength+5,"Equipped includes ring only "+str(layers.Equipped.strength)+" vs "+str(layers.Permanent.strength))
	check(stats.graph.character_layers().Equipped.strength==layers.Equipped.strength+11,"Frostbite cannot qualify itself")
	var material := b.create("Materials","Example Mithril")
	var family := b.create("Groups","Winter King")
	b.rows[family].fields = {"member_type":"Armour","members":[]}
	var ids := []
	for slot in ["Head","Chest","Feet"]:
		var id := b.create("Armour","Winter "+slot)
		b.rows[id].fields = {"slot":slot,"material":material}
		b.Selections.set_member(b,family,id,true)
		ids.append(id)
	b.edit_field("erik","armour",ids)
	var piece := C.node(b,"Test",{"left":P.operand("Item","material"),"op":"Is","value":b.rows[material].uuid})
	var collection := C.node(b,"Collection",{"op":"All","collection":"Armour","subject":"Actor","count":"At least","min":3,"nodes":[piece],"subset":b.rows[family].uuid})
	check(C.evaluate(b,collection,ctx).state==P.YES,"11. Three matching items")
	var rule := b.create("Conditions","Count Winter King")
	b.edit_field(rule,"logic",collection)
	var graph := b.Graph.new(b,"erik","frost")
	var mod := {"amount":5.0,"count_condition":rule}
	check(graph.scaled("erik",mod).amount==15,"Count drives modifier")
	mod.formula = formula
	check(graph.scaled("erik",mod).amount==6,"Count drives formula")
	b.edit_field(ids[1],"material","")
	check(C.evaluate(b,collection,ctx).matches==2,"12. Same item satisfies both")
	collection.slots = ["Head","Hands"]
	collection.count = "All"
	check(C.evaluate(b,collection,ctx).state==P.YES,"Only occupied")
	collection.occupied = true
	check(C.evaluate(b,collection,ctx).state==P.NO,"14. Missing hands")
	var weapon := C.node(b,"Collection",{"op":"All","collection":"Weapons","subject":"Actor","count":"Exactly","min":1,"nodes":[C.node(b,"Test",{"left":P.operand("Item","two_handed"),"op":"Is","value":true})]})
	check(C.evaluate(b,weapon,ctx).matches==1,"13. Count once")
	check(C.evaluate(b,weapon,{"equipment":{"Actor":["frost","frost"]}}).matches==1,"Temporary equipment without a character")
	weapon.min = 2
	check(C.blockers(b,weapon).size()==1,"Impossible weapon count")
	print("Condition rule checks complete, %d failures" % failures)
	quit(int(failures>0))
