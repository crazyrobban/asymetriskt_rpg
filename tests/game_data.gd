extends SceneTree
const Book := preload("res://game_data/library.gd")
const Stats := preload("res://game_data/character_stats.gd")
const Rules := preload("res://game_data/game_rules.gd")
const Melee := preload("res://player/melee.gd")
const Raider := preload("res://enemies/raider.tscn")
var book := preload("res://tests/game_lab_fixtures.gd").library()
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	check(book.validate() == "", book.error)
	print("%d definitions, %d stats, %d modifiers, %d effects" % [book.rows.size(), book.ids("Stats").size(), book.ids("Modifiers").size(), book.ids("Effects").size()])
	for key in ["iron_axe", "steel_axe", "executioner", "frost"]:
		check(key in book.ids("Weapons") and book.slots(key).has("heavy"), "Axe moveset for " + key)
	for actor in ["hero", "erik", "gruk"]:
		check(actor in book.ids("Characters") and book.values(actor).weapon in book.ids("Weapons"), "Equipped character " + actor)
	for clip in Book.S.Motions.STYLES:
		check(book.variants(clip).size() == Book.S.Motions.STYLES[clip].size(), "All variants of " + clip)
	for kind in ["Armour", "Armour types", "Materials", "Perks", "Subclasses", "Progression"]:
		check(book.ids(kind).is_empty(), "No starter examples for " + kind)
	inheritance()
	book = preload("res://tests/game_lab_fixtures.gd").library()
	mechanics()
	book = preload("res://tests/game_lab_fixtures.gd").library()
	files()
	game()
	await process_frame
	print("Game data checks complete, %d failures" % failures)
	quit(int(failures > 0))


func inheritance() -> void:
	var second := book.create("Weapons", "Royal", "", "heavy_axe")
	book.patch("heavy_axe", "heavy", "preparation", "Override", 250)
	book.rows.heavy.fields.damage_scale = 200
	var special: Dictionary = book.slots("executioner")
	check(special.heavy.fields.preparation == 250 and book.slots(second).heavy.fields.preparation == 250, "Family edit")
	check(book.slots("iron_axe").heavy.fields.preparation != 250, "Unaffected lighter axe")
	check(special.heavy.fields.damage_scale == 180 and special.heavy.fields.cost == 30, "Two local overrides")
	check("dot_bleed" in special.heavy.fields.effects and "execution" in special and not "thrust" in special, "Unique effects and moves")
	check(book.slots(second).get("thrust", {}).get("skill") == "bash" and not "execution" in book.slots(second), "Sibling keeps Shaft bash in Thrust")
	book.patch("executioner", "heavy", "damage_scale", "", 0)
	check(book.slots("executioner").heavy.fields.damage_scale == 200, "Restore current base")
	for op in [["Add", 30, 230], ["Multiply", 1.2, 240], ["Percent", 25, 250]]:
		book.patch(second, "heavy", "damage_scale", op[0], op[1])
		check(book.slots(second).heavy.fields.damage_scale == op[2], op[0])
	var copy := book.detach(second, "heavy")
	book.rows.heavy.fields.damage_scale = 100
	check(book.slots(second).heavy.fields.damage_scale == 250, "Independent attack")
	check(not book.remove(copy), "Protect used record")
	book.travel(true)
	check(not book.rows.has(copy), "Undo detach")
	book.travel(false)
	check(book.rows.has(copy), "Redo detach")
	book.rows[second].erase("action_settings")
	book.rows[second].moves.heavy = {"skill": "flaming_strike"}
	check("dot_burn" in book.slots(second).heavy.fields.effects, "Replacement")
	check(book.remove(copy), "Delete unused copy")
	check(book.validate() == "", "Valid variants")
	var state := book.snapshot()
	state.rows.heavy_axe.parent = "heavy_axe"
	check(not book.restore_data(state) and book.validate() == "", "Reject circular parent atomically")
	state = book.snapshot()
	state.rows.strength.fields.derived_from = "carry_capacity"
	check(not book.restore_data(state), "Reject circular formula")
	state = book.snapshot()
	state.rows.hero.fields.weapon = ""
	check(not book.restore_data(state), "Reject missing weapon")
	state = book.snapshot()
	state.rows.heavy.fields.animation = "missing"
	check(not book.restore_data(state), "Reject broken link")
	state = book.snapshot()
	state.rows.executioner.action_settings.heavy.patch.cost = ["Multiply", 10000]
	check(not book.restore_data(state), "Reject invalid resolved cost")


func mechanics() -> void:
	for id in book.ids("Triggers"):
		check(book.values(id).event == book.title(id), "Event binding for " + id)
	var unit := Stats.new(book)
	var values := unit.compute("gruk", "iron_axe", {"health": 20})
	check(values.strength == 10 and values.carry_capacity == 50, "Derived attributes")
	check(is_equal_approx(values.attack_speed, 100) and values.bonus_damage == 0, "Gruk has no starter bonuses")
	values = unit.compute("gruk", "iron_axe")
	check(values.attack_speed == 100, "No speed bonus at full health")
	unit.compute("hero", "iron_axe")
	var fx := unit.trigger("On parry", {})
	check(fx.size() == 1 and fx[0].amount == 10, "Ring supplies effect")
	book.rows.hero.fields.accessories = []
	unit.compute("hero", "iron_axe")
	check(unit.trigger("On parry", {}).is_empty(), "Unequip removes effect")
	unit.compute("hero", "iron_axe", {}, book.values("flaming_strike"))
	check(unit.trigger("On hit", {}).is_empty(), "No early tick")
	check(unit.advance(0.75).is_empty() and unit.advance(0.25).size() == 1, "Fractional tick")
	unit.trigger("On hit", {})
	check(unit.advance(9.0).size() == 6 and unit.pending.is_empty(), "Refresh and expiry")
	book.rows.dot_burn.fields.stacking = "Stack"
	book.rows.dot_burn.fields.max_stacks = 2
	for i in 3: unit.trigger("On hit", {})
	check(unit.advance(1.0).size() == 2, "Stack cap")
	check(Stats.new(book).pending.is_empty(), "Independent combatants")


func files() -> void:
	book.bound = "executioner"
	book.npcs = {"raider": {"max_health": 500, "damage": 17, "sight_range": 8.0}}
	for ext in ["json", "tres"]:
		var path := "res://.godot/test-%s-%s.%s" % [ext, OS.get_process_id(), ext]
		check(book.save_file(path), book.error)
		book.patch("heavy_axe", "heavy", "preparation", "Override", 250)
		check(book.save_file(path), "Overwrite " + ext + " " + book.error)
		var other := preload("res://tests/game_lab_fixtures.gd").library()
		check(other.read_file(path), "Reopen " + ext + " " + other.error)
		check(other.bound == book.bound and other.slots("executioner").heavy.fields.preparation == 250, "Preserve edits")
		check(other.npcs.raider.max_health == 500 and other.npcs.raider.damage == 17 and other.npcs.raider.sight_range == 8.0, "NPC round trip")
		book = other


func game() -> void:
	Rules._load_publication("res://.godot/empty-" + Book.Ids.fresh() + ".tres")
	check(Rules.damage(1, 55) == 55 and Rules.timing(1).is_empty(), "Original defaults")
	Rules._load_publication("res://.godot/test-tres-%s.tres" % OS.get_process_id())
	check(Rules.damage(1, 55) == 216 and Rules.timing(1)[0] == 250, "Mapped attack")
	check(Rules.damage(3, 55) == 55 and Rules.timing(3).is_empty(), "Unbound attack")
	var enemy := Raider.instantiate()
	root.add_child(enemy)
	check(enemy.max_health == 500 and enemy.health == 500 and enemy.damage == 17, "Game actor settings")
	check(enemy.get_node("Detection").sight_range == 8.0, "Game perception")
	var attack := Melee.new("Warrior", enemy)
	attack.begin({"drawn_id": Melee.Gear.ITEMS.Greataxe, "off_id": 0}, Melee.Blade.Move.RIGHT)
	check(attack.timing.total_ms == Rules.timing(1).reduce(func(a, b): return a + b), "Actual melee timing")
	enemy._damage_hit(Melee.Blade.Move.RIGHT, 0, Vector3.ZERO, Melee.Gear.ITEMS.Greataxe, false)
	check(enemy.health == 284, "Actual axe hit")
	enemy.free()
	Rules._load_publication("res://.godot/empty-" + Book.Ids.fresh() + ".tres")
