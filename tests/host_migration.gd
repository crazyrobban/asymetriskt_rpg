extends "res://tests/party.gd"
## The first guest owns all test processes, including the disposable host.
## Killing only that child tests real ENet loss, without a farewell RPC.
## Example: godot --headless --path . --script tests/host_migration.gd -- 4 crash

const Gear := preload("res://inventory/gear.gd")
const Visit := preload("res://tests/road_visit.gd")
const Tab := preload("res://levels/world/tavern/tab.gd")
const Cleanup := preload("res://tests/audio_cleanup.gd")
const Court := preload("res://levels/rooftops/court.gd")
const Climb := preload("res://player/climbing/motion.gd")
const MODES := ["quit", "crash", "tavern", "road", "rooftop", "stream", "barns", "wildfire", "encounters", "respawn", "chain", "partial", "backup", "late"]
const CRASH := ["crash", "road", "rooftop", "stream", "barns", "wildfire", "encounters"]

var mode := "quit"
var seat := 1
var host_pid := -1
var level: Node
var player: CharacterBody3D
var started_at := 0
var original_count := 0
var journey := false
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(100.0).timeout.connect(func(): fail("Timed out in %s, seat %d" % [mode, seat]))


func fail(message: String) -> void:
	if failed:
		return
	failed = true
	super("%s seat %d. %s" % [mode, seat, message])


func _spawn(index: int, directory: String) -> int:
	var pid := OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", get_script().resource_path, "--", str(count), mode, str(index), directory])
	if pid < 0:
		fail("Could not start test process")
	children.append(pid)
	return pid


func run() -> void:
	var args := OS.get_cmdline_user_args()
	count = args[0].to_int() if args.size() else 3
	original_count = count
	if args.size() > 1:
		mode = args[1]
	if count < 2 or count > 4 or mode not in MODES:
		fail("Use 2–4 players and one of %s" % [MODES])
		return
	if mode in ["partial", "backup", "late"] and count != 4:
		fail("The %s test needs four seats" % mode)
		return
	journey = mode in ["tavern", "road", "rooftop", "stream", "barns", "wildfire", "encounters"]
	var directory := saves.get_current_dir()
	if args.size() == 4:
		seat = args[2].to_int()
		directory = args[3]
	else:
		host_pid = _spawn(0, directory)
	var exchange := directory.path_join("loopback")
	Slots.directory = saves.get_current_dir()
	# Two different guests deliberately share a display name.
	var hero: String = "Paul" if seat == 3 else NAMES[seat]
	# Put a Rogue on both sides of the handoff, the successor and a guest.
	var role: String = "Rogue" if mode == "rooftop" and seat == 2 else CLASSES[NAMES[seat]]
	if Slots.create(0, hero, role, LOOKS[NAMES[seat]]) != OK or not Slots.select(0):
		fail("Could not create temporary character")
		return
	change_scene_to_file("res://multiplayer/lobby.tscn")
	await scene_changed
	lobby = current_scene
	session = lobby.session
	samples.name = "PoseSamples"
	lobby.add_child(samples)
	if seat == 0:
		lobby.get_node("%Automatic").button_pressed = false
		lobby.get_node("%Action").pressed.emit()
		var file := FileAccess.open(exchange, FileAccess.WRITE)
		file.store_line(session.invite(session.addresses.find("127.0.0.1")))
		file.close()
		while session.players.size() != count:
			await process_frame
		await create_timer(0.35).timeout
		seed(2694787 if mode == "encounters" else 16294)
		session.launch(journey, {"road": "dunmourn", "rooftop": "highhaven"}.get(mode, ""))
	else:
		while not FileAccess.file_exists(exchange) or not "#" in FileAccess.get_file_as_string(exchange):
			await process_frame
		var invite := FileAccess.get_file_as_string(exchange).strip_edges()
		lobby.get_node("%Join").button_pressed = true
		lobby.get_node("%Invite").text = invite
		lobby.get_node("%Action").pressed.emit()
		while session.state == Session.State.CONNECTING:
			await process_frame
		if session.state != Session.State.READY:
			fail("Cannot join test lobby")
			return
		if mode == "backup" and seat == 2:
			# Deliver a synthetic result. Never discover a real router in a test.
			var spare := session.migration.spare
			spare.router = Session.Mapping.new()
			spare.add_child(spare.router)
			spare._mapping_finished("192.0.2.17", "", spare.router)
		if seat == 1:
			for i in range(2, count):
				_spawn(i, directory)
				while session.players.size() < i + 1:
					await process_frame
	await session.started
	level = lobby.level
	player = level.player
	while not session._loading.is_empty():
		await process_frame
	await create_timer(0.5).timeout
	await _prepare()
	if failed or not await sync_pose("primed", 20.0 if mode in ["stream", "barns", "wildfire", "encounters"] else 3.0):
		return
	started_at = Time.get_ticks_msec()
	if seat == 0:
		if mode in CRASH:
			# The parent stops this process. Do not send a disconnect.
			return
		await create_timer(0.56).timeout
		await _leave()
		await Cleanup.drain(self)
		quit()
		return
	if seat == 1 and mode in CRASH:
		await create_timer(0.56).timeout
		if host_pid <= 0 or not OS.is_process_running(host_pid) or OS.kill(host_pid) != OK:
			fail("Could not stop the disposable host")
			return
		children.erase(host_pid)
		if mode == "crash":
			# The relay never sees this last step or the hat.
			player.position.x += 1.0
			level.inventory.gear.tailor({"Hat": 6, "Cape": 5}, Gear.Tailoring.LONG)
			level.inventory._toggle("Hat")
			level.inventory._toggle("Cape")
	if mode == "partial" and seat == 2:
		await _lost_seat()
	else:
		await _survive()
	if failed:
		return
	await _finish_test()


func _leave() -> void:
	press(KEY_ESCAPE)
	await process_frame
	lobby.level.escape_menu.get_node("%Quit").pressed.emit()
	await scene_changed
	if not current_scene.has_node("Actions/Play"):
		fail("Quit did not return the previous host to the main menu")


func _lost_seat() -> void:
	# The other two survivors must be able to carry on without this guest.
	session.migration.offer.ticket = ""
	await session.migration.began
	var reason: String = await session.ended
	if paused or session.state != Session.State.IDLE or lobby.level or lobby.get_node("HostMigration").visible \
			or reason.is_empty() or not lobby.get_node("%Invite").is_visible_in_tree() \
			or session.migration.spare.socket or not session.migration.offer.is_empty():
		fail("Rejected guest did not return to a usable lobby")
		return
	print("Unconfirmed seat returned to setup. ", reason)


func _strike(weapon: int, move: int, head := false) -> void:
	var practice: Node = level.get_node("Practice")
	var enemy: Node = practice.raider
	practice.record(weapon, move, practice.position + Vector3.BACK, false, 1)
	enemy.receive_hit(move, enemy.opening(), Vector3.FORWARD, weapon, head,
			enemy.head_center() if head else enemy.global_position + Vector3.UP, Vector3.UP)


func _prepare() -> void:
	if mode == "encounters":
		await _ambush()
		return
	if mode == "wildfire":
		await _ignite_field()
		return
	if mode == "barns":
		await _open_barn()
		return
	if mode == "rooftop":
		await _hang_from_gallery()
		return
	if journey:
		await _prepare_inn()
		return
	level.inventory._toggle("Shirt")
	if mode == "respawn":
		# Everyone gets one personal roll before the host fails.
		preload("res://tests/relics.gd").seed_family(level.inventory._loot, seat % Gear.RELICS.size())
	player.position += Vector3(0, 0, 3.0 + seat)
	player.orbit.rotation.y = 0.21 * seat
	await create_timer(0.48).timeout
	if not await sync_pose("dressed"):
		return
	if mode == "backup":
		if seat == 3:
			player.door.prepare(player)
			_cast(true)
			await create_timer(0.26).timeout
			player.orbit.rotation.y -= 0.94
		await create_timer(0.55).timeout
		if not await sync_pose("door opened"):
			return
		if not _door_linked():
			fail("Expected a surviving Mage to hold an open doorway")
			return
	if session.hosting:
		if mode == "respawn":
			for i in 10:
				_strike(Gear.ITEMS.Sword, Blade.Move.RIGHT)
		else:
			_strike(Gear.ITEMS.Sword, Blade.Move.SWEEP)
			_strike(Gear.ITEMS.Sword, Blade.Move.STAB)
			_strike(Gear.ITEMS.Mace, Blade.Move.OVERHEAD, true)
			_strike(Gear.ITEMS.Dagger, Blade.Move.TRAUMA, true)
	var raider: Node = level.get_node("Practice").raider
	while raider.health > (0 if mode == "respawn" else 80):
		await process_frame
	if mode != "respawn" and (raider.helmet_on or not raider.trauma_active or raider.bleed_ticks == 0):
		fail("Missing test injuries")
	if seat == 2:
		level.inventory.open()


func _cast(down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = down
	root.push_input(click)


func _door_linked() -> bool:
	if player.door and player.door.linked:
		return true
	for actor: Node in lobby.companions.values():
		if actor.door and actor.door.linked:
			return true
	return false


func _at_gallery(hanging: bool) -> bool:
	var court := level.get_node("Valley/highhaven/KestrelCourt") as Court
	for actor in [player] + lobby.companions.values():
		if actor.model.base_class != "Rogue":
			continue
		var pose: Climb = actor.model.climb
		var height: float = actor.position.y - court.position.y
		if hanging:
			if pose.move != Climb.HANG or not pose.wood or absf(height + pose.height - Court.DECK) > 0.045:
				return false
		elif pose.active or absf(height - Court.DECK) > 0.045:
			return false
	return true


func _hang_from_gallery() -> void:
	var court := level.get_node("Valley/highhaven/KestrelCourt") as Court
	var rogue: bool = player.model.base_class == "Rogue"
	var spot := Vector3(0.7 if seat == 1 else -0.7, 0.05, 5.57 if rogue else 8.3)
	player.position = court.to_global(spot)
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = 0.0
	player.reset_physics_interpolation()
	await create_timer(0.5).timeout
	if not await sync_pose("at the court"):
		return
	if rogue:
		Input.action_press("move_forward")
		Input.action_press("jump")
		await create_timer(0.15).timeout
		Input.action_release("jump")
	await create_timer(1.46).timeout
	Input.action_release("move_forward")
	if not _at_gallery(true):
		fail("Could not establish the hanging poses")


func _finish_climb() -> void:
	if player.model.base_class == "Rogue":
		Input.action_press("jump")
		await create_timer(0.12).timeout
		Input.action_release("jump")
	await create_timer(1.72).timeout
	if not _at_gallery(false):
		fail("The Rogues could not pull up after the host changed")


func _ambush() -> void:
	var camp: Vector3 = level.plan.destination(level.plan.sites[14])
	await Visit.at(level, level.plan.route_point(camp.z + 24.0 + seat * 1.4))
	if not await sync_pose("at the second tent", 29.0):
		return
	# On seed 33, the second camp has two swordsmen and a bowman.
	# Simulate a long trip. Record a wound at every post and finish one
	# swordsman and a wolf. The resulting backup no longer fits in a single packet.
	var combat: Node = level.encounters.fight
	var total: int = level.encounters.patrols.size()
	if session.hosting:
		for i in total:
			combat.scorch.rpc(i, Vector3.FORWARD)
		for i in 3:
			combat.scorch.rpc(1, Vector3.FORWARD)
		# Wolves are placed after the camp rosters. Three firebolts kill one.
		for i in 2:
			combat.scorch.rpc(total - 1, Vector3.FORWARD)
	while combat.revision < total + 5:
		await process_frame
	if player.progression.total_xp != 25:
		fail("Missing wolf XP before migration")
		return
	if seat == 1:
		var wait := create_timer(3.0)
		while session.migration._checkpoint.get("encounters", {}).get("revision", 0) < total + 5:
			if wait.time_left <= 0.0:
				fail("The backup missed a large combat checkpoint")
				return
			await process_frame
		print("Journey backup with %d wounds, %d bytes" % [total, var_to_bytes(session.migration._checkpoint).size()])


func _check_ambush() -> void:
	var combat: Node = level.encounters.fight
	var enemies: Array = level.encounters.patrols
	if combat.revision != enemies.size() + 5 or enemies[1].actor.health != 0 or enemies[2].actor.health != 28 \
			or combat.checkpoint().wounds.size() != enemies.size():
		fail("The host handoff forgot a camp kill or an injury")
		return
	if enemies.back().actor.health != 0 or player.progression.total_xp != 25:
		fail("A host handoff revived the wolf or changed the XP reward")
		return
	if not await sync_pose("same camp"):
		return
	if session.hosting:
		combat.scorch.rpc(2, Vector3.FORWARD)
	await create_timer(0.39).timeout
	if enemies[2].actor.health != 4 or lobby._checkpoint().encounters.revision != enemies.size() + 6:
		fail("The new host failed to continue the ambush")


func _ignite_field() -> void:
	var field := preload("res://tests/wildfire.gd").first_field(level)
	var p := field.get_center()
	await Visit.at(level, level.plan.route_point(p.y + 1.4 * seat))
	player.orbit.rotation.y = 0.0
	if not await sync_pose("at field", 29.0):
		return
	if session.hosting:
		var origin := Vector3(p.x, 3.42, p.y)
		var plant: Dictionary = level.wildfire.trace(origin, origin + Vector3.RIGHT)
		if plant.is_empty():
			fail("Cannot light migration field")
			return
		level.wildfire.ignite(plant)
	while level.wildfire.roots.is_empty() or level.wildfire.fuel.active.size() < 4:
		await process_frame


func _barn() -> RefCounted:
	for cache in level.plan.barns.values():
		if not cache.locked:
			return cache
	return null


func _open_barn() -> void:
	var cache := _barn()
	await Visit.at(level, cache.origin + cache.CHEST + Vector3(0.41 * seat, 0, 1.43))
	player.orbit.rotation.y = PI
	await create_timer(0.38).timeout
	if not await sync_pose("inside barn", 21.0):
		return
	if seat == 0:
		press(KEY_F)
		press(KEY_1)
	while cache.taken[0] != 1 or cache.user != 1:
		await process_frame


func _check_barn() -> void:
	var cache := _barn()
	if cache.user != 0 or cache.taken[0] != -1 or cache.taken[1] or level.barns.active:
		fail("The lost host kept the chest open or its item was duplicated")
		return
	if not await sync_pose("free chest"):
		return
	if session.hosting:
		press(KEY_F)
		press(KEY_2)
		press(KEY_ESCAPE)
	while not cache.gone():
		await process_frame
	if player.gear.spares.has(cache.items[0]) or player.gear.spares.has(cache.items[1]) != session.hosting:
		fail("Handoff assigned chest loot to the wrong player")


func _prepare_inn() -> void:
	var inn: Node3D = level.tavern
	var service: Node = inn.service
	var id := session.multiplayer.get_unique_id()
	if mode == "road":
		if session.sanctuary != "dunmourn" or level.current_zone != 9:
			fail("The host chose the wrong town")
		return
	var approach: Vector3 = inn.chairs[seat] * Vector3(0, 0, 0.81)
	if seat == 1:
		approach = Vector3(inn.serving_place(service.tab.coasters[id]).x, 0, -0.83)
	player.position = inn.to_global(approach) + Vector3.UP * 0.045
	await create_timer(0.51).timeout
	if seat != 1:
		service._request(Tab.Action.SIT, seat)
	while service.tab.seats.size() != count - 1:
		await process_frame
	if seat == 1:
		service._request(Tab.Action.ROUND)
	while service.tab.mugs.size() != count:
		await process_frame
	if mode == "stream" and seat == 1:
		# The next host is at the far end of the road when the host
		# disconnects. The remaining guests keep their seats in Highhaven.
		await Visit.at(level, level.plan.sanctuary_approach("dunmourn"))
		if inn.room or level.current_zone != 9:
			fail("Successor never unloaded the taproom")


func _survive() -> void:
	var local_id := session.multiplayer.get_unique_id()
	var identity: Dictionary = session.players[local_id]
	var camera := root.get_camera_3d()
	var before := player.position
	var worn: int = player.model.human.equipment
	var road_seed := session.tavern_seed
	var previous: Dictionary = lobby.companions.duplicate()
	var leader := session.migration.successor
	var last: Vector3 = previous[leader].reported_position() if previous.has(leader) else Vector3.ZERO
	var world: Node = level.tavern if journey else level.get_node("Practice")
	var waiting: Array = await session.migration.began
	if mode == "late" and seat == 1:
		# Both other guests start their handshakes before the elected
		# player can service the reserved socket. Keep the UI responsive.
		session.migration.set_process(false)
		create_timer(3.0).timeout.connect(session.migration.set_process.bind(true))
	var screen := lobby.get_node("HostMigration")
	var arrival := Time.get_ticks_msec()
	var elected := 2 if mode == "backup" else original_count - count + 1
	if not paused or not screen.visible or screen.heading.text != "Host migration in progress" \
			or session.state != Session.State.MIGRATING or bool(waiting[1]) != (seat == elected):
		fail("No pause, no message or wrong successor")
		return
	var mark := player.position
	var clock: float = level.street_time if journey else world.raider.elapsed
	Input.action_press("move_forward")
	press(KEY_ESCAPE)
	await create_timer(0.37).timeout
	Input.action_release("move_forward")
	if not paused or not screen.visible or level.escape_menu.visible or mark != player.position \
			or clock != (level.street_time if journey else world.raider.elapsed):
		fail("Game, input or clock advanced behind the notice")
		return
	var result: Array = await session.migration.restored
	var ids: Dictionary = result[0]
	var now := session.multiplayer.get_unique_id()
	count -= 2 if mode == "partial" else 1
	print("Seat %d detected host loss after %d ms, resumed after %d ms with %d remaining" % [
			seat, arrival - started_at, Time.get_ticks_msec() - arrival, count])
	if Time.get_ticks_msec() - arrival < session.migration.DISPLAY_MS - 20:
		fail("The last guest did not have time to see the migration notice")
		return
	if session.state != Session.State.PLAYING or paused or screen.visible or not is_instance_valid(level) \
			or root.get_camera_3d() != camera or lobby.level != level or level.player != player \
			or session.hosting != (now == 1) or ids.get(local_id) != now or ids.has(1) \
			or session.players.size() != count or session.players[now] != identity \
			or lobby.companions.size() != count - 1 or session.tavern_seed != road_seed:
		fail("World, roster, player identity or camera changed")
		return
	if before.distance_to(player.position) > 0.11 or worn != player.model.human.equipment:
		fail("Position or equipment reset")
		return
	if mode == "rooftop" and not _at_gallery(true):
		fail("The handoff dropped a Rogue or lost their climbing pose")
		return
	if mode == "crash" and not session.hosting:
		var host: Node3D = lobby.companions[1]
		if host.position.distance_to(last + Vector3.RIGHT) > 0.05 or not host.model.human.equipment & Gear.ITEMS.Hat:
			fail("A stale position or outfit survived the handoff")
			return
		var human = host.model.human
		if not human.cloak or human.cloak.length != Gear.Tailoring.LONG \
				or Gear.Tailoring.read(human.tailoring, "Hat") % Gear.Tailoring.DYES.size() != 6 \
				or Gear.Tailoring.read(human.tailoring, "Cape") % Gear.Tailoring.DYES.size() != 5:
			fail("Cape and hood dyes did not survive the handoff")
			return
	for old: int in previous:
		if ids.has(old) and (lobby.companions.get(ids[old]) != previous[old] \
				or level.get_node_or_null("Companion_%d" % ids[old]) != previous[old]):
			fail("Existing companion was lost")
			return
	if not journey and mode != "chain" and level.inventory.screen.visible != (seat == 2):
		fail("The handoff changed the inventory state")
		return
	if level.inventory.screen.visible:
		await level.inventory.close()
	await create_timer(0.48).timeout
	if not player._controls_enabled or not await sync_pose("resumed%d" % count):
		fail("Controls unavailable after restoring")
		return
	if mode == "backup":
		if not _door_linked() or (session.hosting and session.public_address != "192.0.2.17"):
			fail("The backup mapping or the open portal was lost")
			return
		if not await sync_pose("door restored"):
			return
		if seat == 3:
			_cast(false)
		await create_timer(0.42).timeout
		if _door_linked():
			fail("The Mage could not close the portal after migrating")
			return
	if mode == "wildfire":
		if level.wildfire.roots.size() != 1 or level.wildfire.fuel.active.size() < 5 \
				or not level.wildfire.blaze.visible or lobby._checkpoint().fires != level.wildfire.roots:
			fail("Lost live fire during host migration")
			return
	elif mode == "encounters":
		await _check_ambush()
	elif mode == "rooftop":
		await _finish_climb()
	elif mode == "barns":
		await _check_barn()
	elif mode in ["tavern", "stream"]:
		await _check_inn()
	elif not journey:
		await _check_combat()
	if failed or not await sync_pose("exercise%d" % count):
		return
	if mode == "chain" and count > 1:
		started_at = Time.get_ticks_msec()
		if session.hosting:
			await create_timer(0.54).timeout
			await _leave()
			return
		await _survive()
		return
	await _walk()


func _check_inn() -> void:
	var tab: Tab = level.tavern.service.tab
	var id := session.multiplayer.get_unique_id()
	if tab.coins.size() != count or tab.coins[1] != Tab.PURSE - original_count * Tab.PRICE \
			or tab.mugs.size() != count or player.seated != (seat != 1) or tab.seats.size() != count - 1:
		fail("Incorrect seating or round payment %s" % tab.snapshot())
		return
	if mode == "stream":
		if seat == 1:
			if not session.hosting or level.tavern.room:
				fail("Restoring a distant tab recreated the taproom")
				return
			await Visit.at(level, level.tavern.to_global(Vector3(0, 0, 10.35)))
			if not level.tavern.room or level.tavern.service.tab != tab:
				fail("Returning to the market replaced the shared round")
				return
		if not await sync_pose("host returned", 20.0):
			return
	if not await sync_pose("checked seats and payment"):
		return
	if seat != 1:
		level.tavern.service._request(Tab.Action.STAND)
	while tab.mugs.values().count(Tab.Mug.SERVED) != count or player.seated:
		await process_frame
	if not await sync_pose("round completed"):
		return
	var place: Vector3 = level.tavern.serving_place(tab.coasters[id])
	player.position = level.tavern.to_global(Vector3(place.x, 0.045, -0.83))
	await create_timer(0.38).timeout
	level.tavern.service._request(Tab.Action.TAKE)
	while not player.hands_busy:
		await process_frame
	level.tavern.service._request(Tab.Action.DRINK)
	while tab.mug(id) != Tab.Mug.NONE:
		await process_frame


func _check_combat() -> void:
	var practice: Node = level.get_node("Practice")
	var enemy: Node = practice.raider
	if mode == "respawn":
		var items: Array = level.inventory.gear.relics
		var family: String = Gear.RELICS[seat % Gear.RELICS.size()]
		if items.size() != 1 or items[0] not in Gear.SETS[family] or not level.inventory.gear.ground.has(items[0]):
			fail("Unexpected personal loot after handoff")
			return
		if enemy.health != 0 or player.progression.total_xp != 50:
			fail("Death replayed or kill reward changed")
			return
		await create_timer(3.2).timeout
		if is_instance_valid(enemy) or practice.raider.health != 100 or player.progression.total_xp != 50 \
				or level.inventory.gear.relics.size() != 1:
			fail("A replacement host lost the respawn timer or paid extra XP")
		return
	if enemy.helmet_on or enemy.health > 80 or enemy.health < 68:
		fail("Raider health or helmet was reset")
		return
	if mode == "chain":
		return
	var deadline := create_timer(9.0)
	while (enemy.bleed_ticks or enemy.trauma_active) and deadline.time_left > 0.0:
		await process_frame
	if enemy.bleed_ticks or enemy.trauma_active or enemy.health != 68:
		fail("Expected 68 HP after Bleed and Trauma, got %d HP and %d ticks" % [enemy.health, enemy.bleed_ticks])
		return
	if not await sync_pose("effects resolved"):
		return
	# Exercise the new authority's attack signals and a real guest's
	# contact report. The injury fixture above deliberately bypasses input.
	var fighters := [1]
	if count > 1:
		fighters.append(session.players.keys().back())
	var expected := 68
	for fighter: int in fighters:
		var striking := session.multiplayer.get_unique_id() == fighter
		if striking:
			level.inventory._toggle("Sword")
			player.position = practice.position + Vector3.BACK * 1.29
			player.orbit.rotation.y = 0.0
		await create_timer(0.48).timeout
		if not await sync_pose("in range %d" % fighter):
			return
		if striking:
			Input.action_press("attack")
		deadline = create_timer(1.7)
		while enemy.health == expected and deadline.time_left > 0.0:
			await physics_frame
		Input.action_release("attack")
		expected -= 10
		await create_timer(0.55).timeout
		if enemy.health != expected:
			fail("Expected %d HP after a shared sword hit by %d, got %d" % [expected, fighter, enemy.health])
			return
		if striking:
			player.orbit.rotation.y = PI * 0.5


func _walk() -> void:
	var origin := player.position
	var peers := {}
	for id in lobby.companions:
		peers[id] = lobby.companions[id].reported_position()
	if not await sync_pose("ready to walk"):
		return
	Input.action_press("move_forward")
	await create_timer(0.45 + seat * 0.08).timeout
	Input.action_release("move_forward")
	await create_timer(0.4).timeout
	if player.position.distance_to(origin) < 0.25:
		fail("Local movement stopped")
		return
	for id in lobby.companions:
		var companion: Node = lobby.companions[id]
		var point: Vector3 = companion.reported_position()
		if not point.is_finite() or not session.players.has(id) or point.distance_to(peers[id]) < 0.25:
			fail("Missing remote motion")
			return
	if mode == "crash" and count > 1:
		# A reliable packet from the beginning of the walk can arrive after
		# the latest movement. Stop sending fresh samples to expose a rewind.
		lobby.set_physics_process(false)
		if not await sync_pose("settled"):
			return
		for id in lobby.companions:
			peers[id] = lobby.companions[id].reported_position()
		session._confirm_pose.rpc(1, origin, 0.0, 0.0, false, false, false, 0, 0, 0.0, false)
		if not await sync_pose("late sample"):
			return
		for id in lobby.companions:
			if peers[id].distance_to(lobby.companions[id].reported_position()) > 0.05:
				fail("Delayed motion rewound a teammate")
				return
		lobby.set_physics_process(true)
	await sync_pose("walked")
	# Let the last reliable acknowledgement reach the other peers before
	# disconnecting this client's socket.
	await create_timer(0.18).timeout


func _finish_test() -> void:
	if is_instance_valid(session):
		# Leave one at a time, checking that the new host still updates
		# the roster for the other guests until the last guest departs.
		while session.players.size() > 1 and session.players.keys().back() != session.multiplayer.get_unique_id():
			await process_frame
		session.close()
	if seat == 1:
		for pid in children:
			while OS.is_process_running(pid):
				await process_frame
			if OS.get_process_exit_code(pid) != 0:
				fail("A participant failed")
				return
		print("PASS: %d players, %s host migration" % [original_count, mode])
	await Cleanup.drain(self)
	quit()
