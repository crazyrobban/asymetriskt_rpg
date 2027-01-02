extends SceneTree
const Stats := preload("res://game_data/character_stats.gd")
const Publication := preload("res://tools/game_lab/publication.gd")
const Book := Stats.Library
const F := Book.Formulas
const M := F.Math
var failures := 0
var book := Book.new(false)


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)


func evaluate(expr: String) -> Dictionary:
	var data := F.preset(0)
	data.expression = expr
	return M.evaluate(F.compile_formula(book, data), 10)


func _initialize() -> void:
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	var expected := [20,120,150,60,48,100,110,10,121,10 * log(10),25,70,20,15]
	for i in F.TEMPLATES.size():
		var data := F.preset(i)
		var program := F.compile_formula(book, data)
		var out := M.evaluate(program, data.sample, {}, true)
		check(not out.error and is_equal_approx(out.value, expected[i]), F.TEMPLATES[i][0] + str(out))
		if not program.error:
			var roundtrip := evaluate(M.expression(program.tree)) if i == 0 else M.new().parse(M.expression(program.tree), program.defaults, [])
			check(not roundtrip.error, "Visual round-trip")
	check(F.rating(80,100,10).value == 700 and not F.rating(80,100,80).error.is_empty(), "Calibrate")
	check(evaluate("2 + 3 * 4 ^ 2").value == 50 and evaluate("-2^2").value == -4, "Precedence")
	check(evaluate("if(x > 5, x * rate, 1 / 0)").value == 20, "Lazy condition")
	for expr in ["unknown", "x / 0", "sqrt(-1)", "log(0)", "x +", "1.2.3", "obj.foo()", "x = 0", "randf()", "load(x)", "clamp(2,7,3)", "exp(9999)", "min(x)", "if(x,1)", "min((x),)", "f1(x)"]:
		check(evaluate(expr).error != "", "Reject " + expr)
	var bounded := F.preset(7)
	var curve := F.compile_formula(book, bounded)
	check(M.evaluate(curve, -1).error != "", "Reject negative armour")
	check(M.evaluate(curve, 100, {"rating":0}).error != "", "Reject impossible override")
	check(M.evaluate(curve, 100, {"unknown":5}).error != "", "Reject unknown parameter")
	check(M.evaluate(curve, 100, {"rating":300}).value == 20, "Override coefficient")
	var first := book.create("Formulas","Strength benefit")
	book.rows[first].fields = F.preset(0)
	var second := book.create("Formulas","Double benefit")
	book.rows[second].fields = {"calls":[first], "expression":"f1(x) * rate"}
	var damage := Book.Owners.register_field(book,"Weapons","base_damage")
	var token := Book.Local.add(book,"frost","modifiers",{"stat":damage,"operation":"Add","formula":second,
		"scale_stat":"strength","scale_owner":"Wielder","targeting":Book.Targets.rule("Weapons"),"arguments":"rate=3"}, "Frost runes")
	var mod := book.values(token)
	book.rows[first].fields.output_unit = "%"
	book.rows[second].fields.output_unit = "%"
	check(F.issue(book,mod).contains("Expected result"),"Incompatible output")
	book.rows[first].fields.output_unit = "Any"
	book.rows[second].fields.output_unit = "Any"
	book.rows[second].fields.input_unit = "kg"
	check(F.issue(book,mod).contains("Expected input"),"Incompatible input")
	book.rows[second].fields.input_unit = "Any"
	var fixed := mod.merged({"scale_stat":"","amount":4},true)
	check(Book.Graph.new(book,"erik","frost").scaled("frost",fixed).amount == 24,"Fixed input")
	var stats := Stats.new(book)
	check(stats.attack("erik","frost","heavy").weapon == 160, "Strength → linked formula → weapon")
	check(F.indirect(book,first).any(func(item):return item.id == "frost"), "Find indirect use")
	check(book.validate() == "", book.validate())
	var path := "res://.godot/formula-" + Book.Ids.fresh()
	check(book.save_file(path), "Save " + book.error)
	var copy := Book.new(false)
	check(copy.read_file(path) and Stats.new(copy).attack("erik","frost","heavy").weapon == 160, "Reload " + copy.error)
	var service := Publication.new()
	service.open(path + "-published.tres")
	service.saved(book.snapshot(), book.store)
	var ids := [book.rows.frost.uuid, book.rows.erik.uuid]
	ids.append_array(service.plan(ids).suggested)
	check(book.rows[first].uuid in ids and book.rows[second].uuid in ids, "Include linked formulas")
	check(not service.confirm_all(ids), "Review test formulas")
	var issue := service.apply_plan(service.plan(ids))
	check(not issue, "Publish test copy " + issue)
	if not issue:
		check(Stats.new(service.release.library).attack("erik","frost","heavy").weapon == 160, "Published and preview agree")
	book.rows[first].fields.calls = [second]
	book.rows[first].fields.expression = "f1(x)"
	check(book.validate().contains("Circular formula"), "Reject cycle")
	check(book.save_file(path), "Keep unresolved draft")
	service.saved(book.snapshot(),book.store)
	check(service.plan(ids).problem != "", "Block cyclic publication")
	check(Stats.new(book).attack("erik","frost","heavy").weapon == 100,"Invalid grant cannot modify damage")
	var local := Book.Local.add(copy,"frost","formula",F.preset(0),"Local","",token)
	check(local.begins_with("@") and Stats.new(copy).attack("erik","frost","heavy").weapon == 130, "Local override")
	copy.store = Book.Project.new()
	check(copy.save_file(path + "-local"), "Save nested local " + copy.error)
	check(book.read_file(path + "-local"), "Reload nested local " + book.error)
	check(Stats.new(book).attack("erik","frost","heavy").weapon == 130, "Nested result")
	print("Formula checks complete, %d failures" % failures)
	quit(1 if failures else 0)
