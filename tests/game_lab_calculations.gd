extends SceneTree
const Stats := preload("res://game_data/character_stats.gd")
const Book := Stats.Library
const Publication := preload("res://tools/game_lab/publication.gd")
const Calc := Book.S.Calc
var book := Book.new(false)
var errors := 0
var damage := ""


func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		errors += 1


func pair(op: String, n: float, extra := {}) -> Array:
	return [{"operation": op, "amount": n}.merged(extra), op + str(n)]


func run(pairs: Array, cfg := {}) -> Dictionary:
	return Calc.calculate(100, {"rounding":"None", "decimals":2, "floor":null, "ceiling":null}.merged(cfg, true), pairs)


func base(n: float, forced := false, seq := 0) -> Array:
	return pair("Set base", n, {"force_base":forced, "sequence":seq})


func check_math() -> void:
	check(run([pair("Percent",20),pair("Percent",20)]).effective == 140, "Add percentages")
	check(run([pair("Multiply",1.2),pair("Multiply",1.2)]).effective == 144, "Compound explicit factors")
	check(run([pair("Percent",50),pair("Add",20)]).effective == 180, "Flat before percent")
	check(run([pair("Percent",50),pair("Add",20,{"stage":"Final"})]).effective == 170, "Final points")
	check(run([pair("Override",20),pair("Multiply",2)]).effective == 20, "Legacy fixed override")
	var ring := base(180)
	var aura := base(140)
	check(run([ring,aura]).effective == 180 and run([aura,ring]).effective == 180, "Strongest despite order")
	check(run([ring,base(160,true)]).effective == 160, "Forced positive")
	check(run([base(170,true,2),base(160,true,1)]).effective == 170, "Newest forced wins")
	var curse := run([base(160,true),base(40),base(60),pair("Percent",20)])
	check(curse.effective == 48 and curse.lines[0].state == "Suppressed", "Negative wins, then ordinary bonuses")
	check(run([base(30),base(50)],{"higher":false}).effective == 30, "Lower cost is better")
	check(run([base(30,true),base(150)],{"higher":false}).effective == 150, "Higher cost is negative")
	var capped := run([pair("Percent",15)], {"ceiling":100})
	check(capped.effective == 100 and capped.excess == 15, "Show excess")
	var amount := run([base(17.5),pair("Percent",20)], {"rounding":"Nearest"})
	check(amount.effective == 21, "No intermediate rounding")
	var precise := run([base(1.375)])
	check(precise.display == "1.38" and precise.effective == 1.375, "Display only")
	var frost := [base(120), pair("Add",120),pair("Add",20),pair("Add",15),pair("Percent",25),pair("Multiply",1.6),pair("Add",10,{"stage":"Final"})]
	check(run(frost).effective == 560, "Full Frostbite")
	frost.remove_at(3)
	check(run(frost).effective == 530, "Potion contributes 30")


func grant(stat: String, op: String, n: float, extra := {}) -> String:
	var kind := "Weapons" if stat == damage else "Characters"
	return Book.Local.add(book, "frost", "modifiers", {"stat":stat,"operation":op,"amount":n,
		"targeting":Book.Targets.rule(kind)}.merged(extra), "Test " + op)


func check_frostbite() -> void:
	var before := book.snapshot()
	var stats := Stats.new(book)
	var ctx := {"inputs":{"strength":60}}
	grant(damage, "Set base", 120)
	grant(damage, "Set base", 110)
	grant(damage, "Add", 2, {"scale_stat":"strength", "scale_owner":"Wielder"})
	# A legacy local grant and targeted grants have to share one calculation.
	Book.Local.add(book, "frost", "modifiers", {"stat":damage, "recipient":"Item", "amount":20}, "Smith")
	grant(damage, "Percent", 25)
	grant(damage, "Multiply", 1.6)
	grant(damage, "Add", 10, {"stage":"Final"})
	stats.pending["potion"] = [{"target":"Self", "stat":damage, "operation":"Add", "amount":15,
		"interval":0, "remaining":5.0, "wait":0.0, "sequence":1}]
	var hit := stats.attack("erik","frost","heavy",ctx)
	check(hit.weapon == 560 and hit.damage == 560, "Complete attack from local, scaled and timed sources")
	check(hit.trace.any(func(line): return line.state == "Suppressed"), "Explain weaker replacement")
	var potion: Dictionary = stats.gear_details[damage].lines.filter(func(line): return line.temporary).front()
	stats.disabled_grants = [potion.token]
	check(stats.attack("erik","frost","heavy",ctx).damage == 530, "Compare without potion")
	stats.disabled_grants.clear()
	stats.pending["curse"] = [{"target":"Self", "stat":damage, "operation":"Set base", "amount":40,
		"interval":0, "remaining":2.0, "wait":0.0, "sequence":2}]
	check(stats.attack("erik","frost","heavy",ctx).damage == 400, "Curse replaces only the base")
	stats.advance(2.0)
	check(stats.attack("erik","frost","heavy",ctx).damage == 560, "Aura returns after curse")
	stats.advance(3.0)
	check(stats.attack("erik","frost","heavy",ctx).damage == 530, "Potion expires independently")
	book.install(before)


func _initialize() -> void:
	check_math()
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	damage = Book.Owners.register_field(book, "Weapons", "base_damage")
	check_frostbite()
	var stats := Stats.new(book)
	var token := grant("attack_speed", "Percent", 20)
	stats.pending["blessing"] = [{"target":"Self","stat":"attack_speed","operation":"Percent","amount":20,"interval":0,"remaining":2.0,"wait":0.0}]
	var unit := stats.compute("erik","frost",{"attack_speed":100})
	check(unit.attack_speed == 140, "Permanent + temporary percentage")
	stats.advance(2.0)
	check(stats.compute("erik","frost",{"attack_speed":100}).attack_speed == 120, "Expire temporary bonus")
	var upgrade := grant("strength","Add",10)
	var dynamic := grant(damage,"Add",2,{"scale_stat":"strength","scale_owner":"Wielder"})
	stats.pending["blessing"] = [{"target":"Self","stat":"strength","operation":"Percent","amount":50,"interval":0}]
	var ctx := {"inputs":{"strength":30}}
	stats.pending["potion"] = [{"target":"Self","stat":damage,"operation":"Add","amount":15,"interval":0}]
	check(stats.attack("erik","frost","heavy",ctx).weapon == 235, "Temporary effects on weapon stats")
	stats.pending.erase("potion")
	for mode in ["Effective","Persistent","Base"]:
		book.record(dynamic).fields.read_value = mode
		var attack := stats.attack("erik","frost","heavy",ctx)
		check(attack.weapon == {"Effective":220,"Persistent":180,"Base":160}[mode], "Scaling " + mode + " " + str(attack.weapon))
	book.record(dynamic).fields.read_value = "Effective"
	var state := book.snapshot()
	var active := stats.attack("erik","frost","heavy",ctx)
	stats.disabled_grants = [stats.gear_details[damage].lines[0].token]
	check(stats.attack("erik","frost","heavy",ctx).weapon == 100 and active.weapon == 220, "Independent grant comparison")
	check(state == book.snapshot(), "Preview isolated")
	check(book.validate() == "", "Valid calculation " + book.validate())
	var path := "res://.godot/calcs-" + Book.Ids.fresh()
	check(book.save_file(path), "Save " + book.error)
	var copy := Book.new(false)
	check(copy.read_file(path) and Stats.new(copy).attack("erik","frost","heavy",ctx).weapon == 180, "Reload source and factor " + copy.error)
	var service := Publication.new()
	service.open(path + "-published.tres")
	service.saved(book.snapshot(), book.store)
	var ids := [book.rows.frost.uuid, book.rows.erik.uuid]
	ids.append_array(service.plan(ids).suggested)
	check(book.rows[damage].uuid in ids and book.rows.strength.uuid in ids, "Include linked stats")
	check(not service.confirm_all(ids), "Confirm isolated set")
	var issue := service.apply_plan(service.plan(ids))
	check(not issue, "Publish new calculations " + issue)
	if not issue:
		check(Stats.new(service.release.library).attack("erik","frost","heavy",ctx).weapon == 180, "Published calculation")
	grant("strength","Add",1,{"scale_stat":damage,"scale_owner":"Weapon"})
	check(book.validate().contains("Circular formula"), "Reject cycle on release")
	check(book.save_file(path), "Keep unresolved draft")
	service.saved(book.snapshot(), book.store)
	check(not service.confirm_all(ids), "Review cyclic test draft")
	check(service.plan(ids).problem.contains("Circular formula"), "Reject publication of cyclic dependencies")
	stats.disabled_grants.clear()
	stats.compute("erik","frost")
	check(not stats.graph.errors.is_empty(), "Explain draft cycle without recursion")
	check(token != upgrade, "Separate permanent identities")
	var users: Array = copy.values("frost").modifiers.duplicate()
	users.erase(upgrade)
	copy.edit_field("frost", "modifiers", users)
	check(Stats.new(copy).attack("erik","frost","heavy",ctx).weapon == 160, "Remove only Strength upgrade")
	print("Calculation checks complete, %d failures" % errors)
	quit(1 if errors else 0)
