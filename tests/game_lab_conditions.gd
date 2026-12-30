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
	print("Game Lab conditions complete, errors ", errors)
	quit(errors)
