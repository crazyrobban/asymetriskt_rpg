extends SceneTree
## Use real hit traces on an unguarded imp. Check the saved kit after every
## contact, including alternating hands and the hits on each boundary.

const Gear := preload("res://inventory/gear.gd")
const Cloth := Gear.Tailoring
const Blade := preload("res://player/one_handed_blade.gd")
const Slots := preload("res://characters/slots.gd")
const Imp := preload("res://enemies/demon_imp.tscn")
const G := Gear.ITEMS
const RANGE := preload("res://tests/weapon_contact.gd").RANGE
const WORN := {"Sword": 7, "Dagger": 11, "SecondDagger": 11, "Axe": 7, "Mace": 9,
		"Staff": 7, "Greatsword": 7, "Greataxe": 7}
var saves := DirAccess.create_temp("weapons")
var failed := false
var player: CharacterBody3D
var target: CharacterBody3D
var gear: Gear


func _initialize() -> void:
	run.call_deferred()
	create_timer(90.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Hilda", "Warrior") == OK, "Could not create test slot")
	check_ratings()
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	current_scene.imp_timer.stop()
	current_scene.raider.set_physics_process(false)
	player = current_scene.player
	gear = player.gear
	target = Imp.instantiate()
	target.position = Vector3.FORWARD * RANGE[G.Sword]
	current_scene.get_node("Imps").add_child(target)
	target.set_physics_process(false)
	for item: String in WORN:
		if item == "SecondDagger":
			continue
		gear.durability[item] = 31
		equip([item])
		await swing(item, Blade.base_damage(G[item]))
		await swing(item, WORN[item])
	gear.durability.Sword = 90
	gear.durability.Staff = 1
	equip(["Sword", "Staff"])
	await swing("Sword", 10)
	await swing("Staff", 7)
	await swing("Sword", 10)
	await swing("Staff", 7)
	gear.durability.Dagger = 100
	gear.durability.SecondDagger = 30
	equip(["Dagger", "SecondDagger"])
	await swing("Dagger", 15)
	await swing("SecondDagger", 11)
	await swing("Dagger", 15, true)
	check_repairs()
	check_travel_kit()
	if not failed:
		print("PASS: weapon grades, damage splits, misses, threshold hits, alternating hands, saves, travel and repairs")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_ratings() -> void:
	var kit := Gear.new({})
	check(WORN.size() == Gear.WEAPON_DAMAGE.size(), "A weapon is missing from condition checks")
	for bit: int in Gear.WEAPON_DAMAGE:
		var item := Gear.BY_ID[bit]
		for points in range(101):
			kit.durability[item] = points
			var grade := Cloth.DAMAGED if points <= 30 else (Cloth.PRISTINE if points >= 90 else Cloth.NORMAL)
			var damage := Blade.damage_types(bit, grade)
			var full: Dictionary = Gear.WEAPON_DAMAGE[bit]
			var expected: int = WORN[item] if grade == Cloth.DAMAGED else full.piercing + full.slashing + full.blunt
			check(kit.condition(item) == grade and kit.display_name(item).begins_with(Cloth.CONDITIONS[grade] + " "),
					"Missing weapon grade on %s at %d" % [item, points])
			check(damage.piercing + damage.slashing + damage.blunt == expected
					and Blade.base_damage(bit, grade) == expected, "Inconsistent damage for " + item)
			for kind in full:
				check(damage[kind] <= full[kind] and damage[kind] >= 0, "Invalid damage split")
	for item in Gear.SHIELD_STATS:
		kit.durability[item] = 30
		var packet := kit.tailoring(G.Sword | Gear.ITEMS[item], {}, -1, true)
		check(kit.display_name(item).begins_with("Damaged ") and not kit.wear_weapon(item)
				and Cloth.hand_grade(packet, true) == Cloth.DAMAGED, "Weapon repair changed shield " + item)
	for item in ["Hat", "Torch"]:
		check(not kit.wear_weapon(item) and kit.display_name(item) == Gear.item_name(item),
				"Weapon wear on " + item)
	kit.cape_length = Cloth.LONG
	kit.dyes.Cape = 7
	for a in [20, 60, 100]:
		for b in [20, 60, 100]:
			kit.durability.Dagger = a
			kit.durability.SecondDagger = b
			var packet := kit.tailoring(G.Dagger | G.SecondDagger | G.Cape)
			check(Cloth.valid(packet) and Cloth.hand_grade(packet, false) == Cloth.condition(a)
					and Cloth.hand_grade(packet, true) == Cloth.condition(b)
					and Cloth.cut(packet) == Cloth.LONG and Cloth.read(packet, "Cape") == Cloth.finish(7, 100),
					"Hands and cloak overlap")


func equip(items: Array) -> void:
	for bit: int in [Gear.off_hand(gear.worn), Gear.main_hand(gear.worn)]:
		if bit:
			check(gear.toggle(Gear.BY_ID[bit]), "Could not stow old gear")
	for item: String in items:
		check(gear.toggle(item), "Could not equip " + item)
	player.refresh_gear()


func swing(item: String, damage: int, miss := false) -> void:
	var kit := gear.worn & Gear.WEAPONS
	target.position = Vector3.FORWARD * (4.0 if miss else RANGE[kit])
	target.health = target.max_health
	var expected := gear.durability.duplicate()
	if not miss:
		expected[item] = maxi(0, expected[item] - 1)
	var rack = player.model.human.carrier
	for i in 6:
		await physics_frame
	Input.action_press("move_left")
	Input.action_press("attack")
	await player.attack_started
	Input.action_release("move_left")
	Input.action_release("attack")
	while player.attack.progress < 1:
		await physics_frame
	check(Gear.striking_item(player.attack.weapon_id, player.attack.use_left) == item, "Wrong hand for " + item)
	check(target.max_health - target.health == (0 if miss else damage), "Wrong impact from " + item)
	check(gear.durability == expected and Gear.new(Slots.active).durability == expected,
			"Durability was lost or spent twice on " + item)
	check(player.model.human.tailoring == gear.tailoring(gear.worn) and rack == player.model.human.carrier,
			"Contact reset the grip or left the old finish on " + item)


func check_repairs() -> void:
	check(gear.drop("SecondDagger", player.position, 0), "Could not set a dagger aside")
	var before := gear.durability.duplicate()
	check(not gear.tailor({"Sword": 3}, Cloth.SHORT, true) and gear.durability == before,
			"Invalid weapon dye repaired gear")
	check(gear.tailor({}, Cloth.MEDIUM, true) and gear.durability.Dagger == 100
			and gear.durability.SecondDagger == 29 and gear.durability.Staff == 100
			and not gear.needs_mending(), "Mending changed dropped gear or missed a weapon")
	var loaded := Gear.new(Slots.active)
	check(loaded.pickup("SecondDagger", player.position) and loaded.needs_mending()
			and loaded.durability.SecondDagger == 29, "Dropped blade lost its condition")
	var path := loaded._path
	loaded._path = path.path_join("unwritable")
	var worn := loaded.durability.duplicate()
	check(not loaded.tailor({"Hat": 3}, Cloth.SHORT, true) and loaded.durability == worn
			and loaded.dyes.is_empty(), "Failed save should roll back the repair and dye together")
	loaded._path = path
	check(loaded.tailor({}, Cloth.MEDIUM, true) and not Gear.new(Slots.active).needs_mending(),
			"Mending did not persist")


func check_travel_kit() -> void:
	var path := Slots.slot_path(0).path_join("inventory.json")
	var before := FileAccess.get_file_as_bytes(path)
	var trip := Gear.new(Slots.active, true)
	for i in Gear.MAX_DURABILITY:
		check(trip.wear_weapon("Dagger"), "Travel weapon stopped wearing early")
	check(not trip.wear_weapon("Dagger") and trip.durability.Dagger == 0
			and trip.display_name("Dagger") == "Damaged dagger", "Travel weapon at zero")
	check(trip.tailor({}, Cloth.MEDIUM, true) and trip.wear_weapon("Dagger")
			and trip.durability.Dagger == 99 and FileAccess.get_file_as_bytes(path) == before,
			"Travel wear or repairs changed the saved kit")
