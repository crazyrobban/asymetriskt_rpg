extends "res://tests/party.gd"
## Real host and guests, shared practice XP, private save files and live titles.

const Progression := preload("res://characters/progression.gd")
const CHOICES := {"Robert": "battle_mage", "Paul": "trickster", "Astrid": "defender", "Björn": "sorcerer"}


func host() -> void:
	Progression.new(Slots.active).grant(2650)
	await super()


func guest(nickname: String, invite: String) -> void:
	if nickname != "Overflow":
		var progress := Progression.new(Slots.active)
		if nickname == "Paul":
			progress.grant(2650)
		else:
			progress.grant(3400)
			if not progress.choose_subclass(CHOICES[nickname]):
				fail("Couldn't prepare an existing save")
				return
	await super(nickname, invite)


func check_world() -> void:
	var player: CharacterBody3D = lobby.level.player
	var progress: Progression = player.progression
	var local_id := lobby.multiplayer.get_unique_id()
	var nickname: String = Slots.active.name
	var ready := nickname in ["Robert", "Paul"]
	var screen = lobby.level.inventory.screen
	var gallery = screen.subclasses
	var practice = lobby.level.get_node("Practice")
	var camera := root.get_camera_3d()
	if camera == null or not player._controls_enabled:
		fail("Missing local camera or controls")
		return
	for id in session.players:
		var remote: Dictionary = session.players[id]
		var expected: String = "" if remote.name in ["Robert", "Paul"] else CHOICES[remote.name]
		if remote.get("subclass", "") != expected or lobby.seat(id)._subclass != expected:
			fail("Lobby did not reflect the saved subclass")
			return
	if ready:
		press(KEY_P)
		screen.sheet.subclass_button.pressed.emit()
		if paused or not gallery.visible or gallery.confirm.visible or player._controls_enabled:
			fail("Level 9 preview should block only the local controller")
			return
		session.share_subclass(CHOICES[nickname], 9)
		session.share_subclass("defender", 10)
	practice.raider.health = 1
	if not await sync_pose("gallery open"):
		return
	if session.hosting:
		practice.record(0, practice.Melee.PUNCH, practice.position, false, 1)
		practice.raider.receive_hit(practice.Melee.PUNCH, 0, Vector3.FORWARD, 0)
	while practice._kills < 1:
		await process_frame
	await process_frame
	await process_frame
	if ready:
		if progress.level != 10 or progress.total_xp != 2700 or not gallery.confirm.visible \
				or session.players[local_id].has("subclass"):
			fail("Shared XP did not unlock the gallery, or a foreign or early title was accepted")
			return
		gallery.cards[2].pressed.emit()
		gallery.confirm.pressed.emit()
		press(KEY_P)
	else:
		if progress.total_xp != 3450 or not player._controls_enabled:
			fail("Another player's choice interfered with a companion")
			return
	for i in 5:
		await physics_frame
	if not await sync_pose("subclass saved"):
		return
	while session.players.values().any(func(hero): return not hero.has("subclass")):
		await process_frame
	if Progression.new(Slots.read(0)).subclass != CHOICES[nickname] \
			or player.model.base_class != CLASSES[nickname] or not player._controls_enabled \
			or camera != root.get_camera_3d() or progress.subclass != CHOICES[nickname]:
		fail("Wrong character, base class, camera or control state")
		return
	session.share_subclass("wizard" if nickname != "Paul" else "assassin", 11)
	if not await sync_pose("no second selection"):
		return
	for id in session.players:
		var hero: Dictionary = session.players[id]
		if hero.subclass != CHOICES[hero.name] or hero.base_class != CLASSES[hero.name] \
				or hero.has("slot") or hero.has("level") or hero.has("total_xp"):
			fail("Wrong roster label or private data in the roster")
			return
	if count > 2 and nickname not in ["Robert", "Paul"]:
		session.migration.restored.connect(_check_handoff)


func _check_handoff(_ids: Dictionary, _world: Dictionary) -> void:
	for hero: Dictionary in session.players.values():
		if hero.get("subclass", "") != CHOICES[hero.name]:
			fail("Host migration lost a subclass")


func report_success() -> void:
	print("PASS: %d players, existing titles, shared level 10 unlock, independent choices and private saves" % count)
