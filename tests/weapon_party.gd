extends "res://tests/party.gd"
## Separate loopback clients with their own saves. Drive real attacks in both
## directions. Crossing a threshold must change only the striking item.

const Gear := preload("res://inventory/gear.gd")
const Finish := Gear.Tailoring
const G := Gear.ITEMS
var loadouts := {
	"Robert": {"Sword": 31, "RoundShield": 21},
	"Paul": {"Sword": 90, "Staff": 30},
	"Astrid": {"Dagger": 13, "SecondDagger": 98},
	"Björn": {"Mace": 79, "Shield": 90},
}
var practice: Node
var player: CharacterBody3D
var who: String
var gear: Gear


func report_success() -> void:
	print("PASS: %d peers share weapon condition, confirmed hits, independent hands and repairs" % count)


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	await physics_frame
	player = lobby.level.player
	practice = lobby.level.get_node("Practice")
	who = player.character.name
	gear = player.gear
	for item: String in loadouts[who]:
		gear.durability[item] = loadouts[who][item]
		lobby.level.inventory._toggle(item)
	lobby.level.inventory._toggle("Cape")
	if not gear.tailor({"Cape": 6}, Finish.LONG):
		fail("Could not save cape and weapons")
		return
	player.refresh_gear()
	if not await check_party("starting pairs"):
		return
	if not await strike("Robert", "Sword", 10):
		return
	if not await strike("Robert", "Sword", 7):
		return
	if not await strike("Paul", "Sword", 10):
		return
	if not await strike("Paul", "Staff", 7):
		return

	# A preview while the guest's journal is open must stay private.
	var bag = lobby.level.inventory
	if who == "Paul":
		bag.open()
		bag._open_tailor("Staff")
		bag.tailor.get_node("MendAll").pressed.emit()
		if Finish.hand_grade(bag.preview.model.human.tailoring, true) != Finish.PRISTINE:
			fail("Guest could not preview a pristine staff")
			return
	await create_timer(0.20).timeout
	if not await check_party("unapplied repairs"):
		return
	if who == "Paul":
		bag.tailor.apply()
		await bag.close()
	loadouts.Paul = {"Sword": 100, "Staff": 100}
	if not await check_party("applied repairs"):
		return
	if not await strike("Paul", "Sword", 10):
		return
	if not await strike("Paul", "Staff", 10):
		return

	# The armored raider deflects a dagger. Contact alone cannot spend a point.
	if who == "Paul":
		for item in ["Dagger", "SecondDagger"]:
			gear.durability[item] = 31 if item == "Dagger" else 90
			bag._toggle(item)
	loadouts.Paul = {"Dagger": 31, "SecondDagger": 90}
	if not await check_party("two daggers"):
		return
	if not await strike("Paul", "Dagger", 0):
		return
	if not await strike("Paul", "SecondDagger", 0):
		return
	await sync_pose("end of sparring")


func matches(id: int) -> bool:
	var actor: Node = player if id == session.multiplayer.get_unique_id() else lobby.companions[id]
	var human = actor.model.human
	var pair: Dictionary = loadouts[session.players[id].name]
	if Finish.cut(human.tailoring) != Finish.LONG or Finish.read(human.tailoring, "Cape") != Finish.finish(6, 100):
		return false
	for item: String in pair:
		if not human.equipment & G[item]:
			return false
		var expected := Finish.condition(pair[item])
		var mesh: MeshInstance3D = human.weapons[item].get_child(0)
		if Finish.hand_grade(human.tailoring, human.off_id == G[item]) != expected \
				or mesh.material_override.get_shader_parameter("wear_grade") != expected:
			return false
	return true


func check_party(label: String) -> bool:
	var saved := Gear.new(Slots.active)
	for item: String in loadouts[who]:
		if gear.durability[item] != loadouts[who][item] or saved.durability[item] != loadouts[who][item]:
			fail("%s got wrong wear on %s after %s" % [who, item, label])
			return false
	var deadline := create_timer(6.0)
	for id: int in session.players:
		while not matches(id):
			if deadline.time_left <= 0.0:
				fail("%s saw wrong finish on %s after %s" % [who, session.players[id].name, label])
				return false
			await process_frame
	return await sync_pose(label, 10.0)


func strike(attacker: String, item: String, damage: int) -> bool:
	var before: int = practice.raider.health
	var revision: int = practice._revision
	if who == attacker:
		var kit := gear.worn & Gear.WEAPONS
		var reach: float = preload("res://tests/weapon_contact.gd").RANGE[kit]
		player.position = practice.position + Vector3.BACK * reach
		player.orbit.rotation.y = 0.0
		for i in 12:
			await physics_frame
		Input.action_press("move_left")
		Input.action_press("attack")
		await player.attack_started
		Input.action_release("move_left")
		Input.action_release("attack")
		if Gear.striking_item(player.attack.weapon_id, player.attack.use_left) != item:
			fail("Unexpected attack hand for " + item)
			return false
		while player.attack.progress < 1:
			await physics_frame
	var timeout := create_timer(4.0)
	while practice._revision == revision:
		if timeout.time_left == 0:
			fail("%s saw no contact on %s by %s" % [who, item, attacker])
			return false
		await physics_frame
	if practice._revision != revision + 1 or practice.raider.health != before - damage:
		fail("%s saw wrong damage from %s at %d HP" % [who, item, before])
		return false
	if damage:
		loadouts[attacker][item] -= 1
	return await check_party("%s at %d HP" % [item, before])
