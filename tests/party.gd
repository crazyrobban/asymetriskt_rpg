extends SceneTree
## Real loopback peers. Run with -- 3 for a smaller party.

const Livery := preload("res://player/armor/livery.gd")
const Cloth := preload("res://player/cloak.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Dodge := preload("res://player/dodge.gd")
const Slots := preload("res://characters/slots.gd")
const Session := preload("res://multiplayer/session.gd")
const NAMES := ["Robert", "Paul", "Astrid", "Björn"]
const CLASSES := {"Robert": "Mage", "Paul": "Rogue", "Astrid": "Warrior", "Björn": "Mage"}
const LOOKS := {
	"Robert": {"hair": "Bald", "beard": "Goatee", "nose_width": 9, "scar": "NoseBridge"},
	"Paul": {"height": 203, "fat": 87, "freckles": 76, "brow_angle": 81, "eye_spacing": 12},
	"Astrid": {"gender": "Female", "face_shape": "Heart", "hair": "LooseWaves", "skin": 4, "breast_size": 76},
	"Björn": {"hair": "Bob", "eyes": 0, "jaw": 98},
}

var saves := DirAccess.create_temp("party")
var lobby: Node
var session: Session
var children: Array[int] = []
var count := 4
var samples := PoseSamples.new()


# Test-only acknowledgements. Each client must see the current outfit or
# stance before any of the test drivers can replace it with the next one.
class PoseSamples extends Node:
	var seen := {}

	@rpc("any_peer", "call_remote", "reliable")
	func observed(label: String) -> void:
		if not seen.has(label):
			seen[label] = {}
		seen[label][multiplayer.get_remote_sender_id()] = true


func sync_pose(label: String, timeout := 3.0) -> bool:
	samples.observed.rpc(label)
	var deadline := create_timer(timeout)
	while samples.seen.get(label, {}).size() < count - 1:
		if deadline.time_left <= 0.0:
			fail("Not all peers observed " + label)
			return false
		await process_frame
	await physics_frame
	return true


func _initialize() -> void:
	run.call_deferred()
	create_timer(85.0).timeout.connect(func(): fail("Timed out"))


func fail(message: String) -> void:
	push_error("%s, party %s" % [message, session.players.values() if is_instance_valid(session) else []])
	for pid in children:
		if OS.is_process_running(pid):
			OS.kill(pid)
	quit(1)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var nickname: String = args[1] if args.size() == 3 else NAMES[0]
	Slots.directory = saves.get_current_dir()
	if Slots.create(0, nickname, CLASSES.get(nickname, "Warrior"), LOOKS.get(nickname, {})) != OK:
		push_error("Could not create test character")
		quit(1)
		return
	if nickname == "Robert":
		var path := Slots.slot_path(0).path_join("perks.json")
		if Slots.write_json(path, {"unlocked": ["teleport_dodge"]}) != OK or not Slots.select(0):
			fail("Cannot prepare the host's Mage")
			return
	change_scene_to_file("res://multiplayer/lobby.tscn")
	await scene_changed
	lobby = current_scene
	session = lobby.session
	samples.name = "PoseSamples"
	lobby.add_child(samples)
	if args.size():
		count = args[0].to_int()
	if args.size() == 3:
		await guest(args[1], args[2])
	else:
		await host()


func spawn_guest(nickname: String) -> int:
	var pid := OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", get_script().resource_path, "--", str(count), nickname,
		session.invite(session.addresses.find("127.0.0.1"))])
	if pid < 0:
		fail("Could not start guest")
	children.append(pid)
	return pid


func host() -> void:
	lobby.get_node("%Automatic").button_pressed = false
	lobby.get_node("%Action").pressed.emit()
	for i in range(1, count):
		spawn_guest(NAMES[i])
	while session.players.size() < count:
		await process_frame
	if count == 4:
		if lobby.get_node("%Sharing").visible:
			fail("Invites should be hidden when full")
			return
		var extra := spawn_guest("Overflow")
		while OS.is_process_running(extra):
			await process_frame
		if OS.get_process_exit_code(extra) != 0 or session.players.size() != 4:
			fail("Fifth player was not rejected cleanly")
			return
	await create_timer(0.35).timeout
	start_destination()
	await session.started
	await check_world()
	while session.players.size() == count:
		await process_frame
	await create_timer(0.45).timeout
	if count == 2:
		if session.state != Session.State.WAITING or lobby.level:
			fail("Last guest leaving should return the host to the lobby")
			return
		session.close()
	else:
		check_departure()
		var cancel := InputEventKey.new()
		cancel.keycode = KEY_ESCAPE
		cancel.pressed = true
		root.push_input(cancel)
		if paused or not lobby.level.escape_menu.visible:
			fail("Host should be able to open the menu without pausing")
			return
		lobby.level.escape_menu.get_node("%Quit").pressed.emit()
		await scene_changed
		if not current_scene.has_node("Actions/Play"):
			fail("Host should return to main menu")
			return
	for pid in children:
		while OS.is_process_running(pid):
			await process_frame
		if OS.get_process_exit_code(pid) != 0:
			fail("A guest failed")
			return
	report_success()
	quit()


func start_destination() -> void:
	var practice: Button = lobby.get_node("%Action")
	if practice.text != "Combat Practice" or not lobby.get_node("%NorthRoad").is_visible_in_tree():
		fail("The host is missing a destination")
		return
	practice.pressed.emit()


func report_success() -> void:
	print("PASS: %d players, outfits, torches, shields, punches, alternating hands, four sword attacks with movement lock, jumps, sneaking, class dodges, spatial footsteps, synchronized motion, independent HUDs and skill slots, live co-op menus, walking speeds and cameras, shared sweep combo and guest departure" % count)


func guest(nickname: String, invite: String) -> void:
	lobby.get_node("%Join").button_pressed = true
	lobby.get_node("%Invite").text = invite
	lobby.get_node("%Action").pressed.emit()
	while session.state == Session.State.CONNECTING:
		await process_frame
	if nickname == "Overflow":
		if session.state != Session.State.IDLE:
			fail("Fifth player admitted")
			return
		print("PASS: fifth player refused")
		quit()
		return
	if session.state != Session.State.READY or lobby.get_node("%NorthRoad").is_visible_in_tree():
		fail("Could not join as a guest")
		return
	await session.started
	await check_world()
	if nickname == "Paul":
		await create_timer(0.45).timeout
		session.close()
	else:
		while session.players.size() == count:
			await process_frame
		check_departure()
		var cancel := InputEventKey.new()
		cancel.keycode = KEY_ESCAPE
		cancel.pressed = true
		root.push_input(cancel)
		var before: Node = lobby.level
		var camera := root.get_camera_3d()
		await session.migration.began
		if not paused or not lobby.get_node("HostMigration").visible:
			fail("Host departure did not pause the game")
			return
		await session.migration.restored
		if paused or session.state != Session.State.PLAYING or session.players.size() != count - 2 \
				or lobby.level != before or root.get_camera_3d() != camera or not before.escape_menu.visible:
			fail("The host handoff reset the level, changed the camera or closed the open menu")
			return
		if session.hosting:
			while session.players.size() > 1:
				await process_frame
		session.close()
	# Let the session finish emitting its disconnect signal before scene teardown.
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit()


# Exercise every slot on one guest, including the high bits for fitted boots and chests.
# Stage only the equipment used in this part of the test. The complete
# gear catalog lives in the chest and cannot all fit in a 9x8 pack.
func pack(inventory: Node, items: Array) -> void:
	for item in inventory.gear.cells.keys():
		if item not in items and not inventory.gear.transfer(item):
			fail("Cannot stow " + item)
	for item in items:
		if inventory.gear.stored(item) and inventory.gear.owns(item) and not inventory.gear.transfer(item):
			fail("Cannot take " + item)
	inventory._refresh()


func check_fitted_set(inventory: Node, player: Node, local_id: int, owner_id: int, style: String) -> bool:
	var pieces: Array = inventory.Gear.SETS[style]
	var outfit: Array = pieces + ["Cape"]
	var rare: bool = style in inventory.Gear.RELICS
	if local_id == owner_id:
		pack(inventory, outfit)
		if rare:
			for piece: String in pieces:
				if not inventory.gear.discover(piece, Vector3.ZERO, 23) or not inventory.gear.pickup(piece, Vector3.ZERO):
					fail("Could not stage personal drop " + piece)
					return false
			if not inventory.gear.tailor({style: 6}, 0):
				fail("Could not dye " + style)
				return false
		for item in outfit:
			inventory._toggle(item)
	await create_timer(0.48).timeout
	var actor: Node = player if local_id == owner_id else lobby.companions[owner_id]
	var rig: Skeleton3D = actor.model.human.skeleton
	var names := pieces if style != "Shirt" else [
		"LeatherHelm", "LeatherVest", "LeatherBracers", "LeatherKnees", "LeatherGaiters"]
	for name in names + ["CloakYoke"]:
		var part := rig.get_node(name) as MeshInstance3D
		if not part or not part.is_visible_in_tree() or not part.get_skin_reference():
			fail("Missing fitted piece on peer " + name)
			return false
	if rare:
		var human = actor.model.human
		var cloth = inventory.Gear.Tailoring
		if cloth.read(human.tailoring, "Shirt") != cloth.finish(6, 23):
			fail("Wrong dye or wear grade on " + style)
			return false
		if (human.cinders != null) != (style == "Infernal"):
			fail("Mismatched sparks on " + style)
			return false
		if local_id != owner_id and inventory.gear.owns(style):
			fail("Received another player's inventory item")
			return false
	var chest := rig.get_node(names[1]) as MeshInstance3D
	var shirt := rig.get_node("Shirt") as MeshInstance3D
	for key in ["Fat", "Fit", "Soft", "Female", "Female_Fit", "Female_Fat", "Female_Soft", "Breast_Size"]:
		if not is_equal_approx(chest.get_blend_shape_value(chest.find_blend_shape_by_name(key)),
				shirt.get_blend_shape_value(shirt.find_blend_shape_by_name(key))):
			fail("Wrong fitted shape on peer " + key)
			return false
	if not await sync_pose(style + " worn"):
		return false
	if style == "Cutthroat":
		for hidden in [true, false]:
			if local_id == owner_id:
				inventory.board.helmet.button_pressed = hidden
			await create_timer(0.42).timeout
			if rig.get_node(names[0]).visible == hidden or not actor.model.human.equipment & inventory.Gear.ITEMS[names[0]]:
				fail("Hide helmet changed the loadout or failed to reach the party")
				return false
			if not await sync_pose("Hood hidden %s" % hidden):
				return false
	if local_id == owner_id:
		for item in outfit:
			inventory._toggle(item)
	await create_timer(0.35).timeout
	for name in names + ["CloakYoke"]:
		if rig.get_node(name).visible:
			fail(name + " remained visible after removal")
			return false
	return await sync_pose(style + " removed")


# Simultaneously dress every participant before any item has been dropped.
# A material shared between peers would give everybody the last crest.
func check_cloaks(inventory: Node, player: Node, ids: Array, local_id: int) -> bool:
	var sets := ["IronPlate", "IronChain", "Robes", "SteelPlate"]
	var style: String = sets[ids.find(local_id)]
	var outfit: Array = inventory.Gear.SETS.get(style, [style]) + ["Cape"]
	pack(inventory, outfit)
	for item in outfit:
		inventory._toggle(item)
	await create_timer(0.48).timeout
	var fabrics := {}
	for i in ids.size():
		var actor: Node = player if ids[i] == local_id else lobby.companions[ids[i]]
		var human = actor.model.human
		var drape := human.cloak as Cloth
		var chest: MeshInstance3D = human.outer_mesh("Shirt")
		if chest.name != sets[i] or not drape or not drape.is_visible_in_tree() \
				or not human.skeleton.get_node("CloakYoke").visible:
			fail("Missing cloak or fitted chest on " + str(ids[i]))
			return false
		var dye := drape.material_override as ShaderMaterial
		if fabrics.has(dye) or dye.get_shader_parameter("family") != Livery.OUTFITS[sets[i]] \
				or not drape.points[Cloth.HEM].is_finite():
			fail("Shared cloth state or incorrect crest on " + str(ids[i]))
			return false
		fabrics[dye] = true
	if not await sync_pose("cloaks"):
		return false
	for item in outfit:
		inventory._toggle(item)
	await create_timer(0.36).timeout
	for id in ids:
		var actor: Node = player if id == local_id else lobby.companions[id]
		if is_instance_valid(actor.model.human.cloak) or actor.model.human.equipment:
			fail("Stale cloth on " + str(id))
			return false
	return await sync_pose("cloaks removed")


func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		root.push_input(event)


func check_pages(player: CharacterBody3D, local_id: int) -> bool:
	var panel = lobby.level.inventory
	var screen = panel.screen
	var party = player.hud.get_node("Party")
	if party._companions.size() != count - 1 or party._faces.size() != count:
		fail("Missing party indicators")
		return false
	if local_id == 1:
		Input.action_press("block")
	else:
		press(KEY_K)
		screen.skills.get_node("Trauma").pressed.emit()
		press(KEY_Q)
		Input.action_press("attack")
	if not await sync_pose("skills open"):
		return false
	await create_timer(0.35).timeout
	if paused or player.attack.progress < 1.0 or not panel.online:
		fail("Skill preview interrupted co-op or performed a real attack")
		return false
	if local_id == 1:
		if not player._controls_enabled or not player.is_blocking or screen.visible \
				or player.skill_slots.at(0) != player.skill_slots.SWEEP:
			fail("A guest changed the host's controls or skills")
			return false
	else:
		if player._controls_enabled or not screen.skills.is_visible_in_tree() or not screen.get_node("Online").visible \
				or not lobby.companions[1].is_blocking or player.skill_slots.at(0) != player.skill_slots.TRAUMA:
			fail("Co-op did not continue while browsing skills")
			return false
		Input.action_release("attack")
		press(KEY_E)
		press(KEY_P)
		if screen.sheet._nickname != player.character.name or screen.sheet._role != player.model.base_class:
			fail("Guest sheet showed another player")
			return false
		press(KEY_B)
		if not screen.spell_book.is_visible_in_tree() or paused:
			fail("Co-op book paused the level")
			return false
		press(KEY_ESCAPE)
	if not await sync_pose("guests read book"):
		return false
	Input.action_release("block")
	await create_timer(0.18).timeout
	if screen.visible or panel.menu.visible or not player._controls_enabled or not party.is_visible_in_tree():
		fail("Did not return from co-op book")
		return false
	return await sync_pose("closed pages")


func check_world() -> void:
	await physics_frame
	var player: CharacterBody3D = lobby.level.player
	var local_id := session.multiplayer.get_unique_id()
	var ids := session.players.keys()
	if ids.size() != count or lobby.companions.size() != count - 1 \
			or lobby.companions.has(local_id) or root.get_camera_3d() != player.get_node("Orbit/Shoulder/Camera3D"):
		fail("Invalid roster, companions or local camera")
		return
	var hud: Control = player.hud
	if not hud.is_visible_in_tree() or hud.nickname != session.players[local_id].name \
			or hud.role != session.players[local_id].base_class:
		fail("HUD did not match the local character")
		return
	for i in count:
		var id: int = ids[i]
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		var character: Dictionary = session.players[id]
		var expected_class: String = CLASSES[character.name]
		var expected := Slots.Appearance.normalize(expected_class, LOOKS[character.name])
		if character.base_class != expected_class or actor.model.base_class != expected_class \
				or actor.model.rig.scene_file_path != "res://player/human.glb" \
				or actor.model.appearance != expected:
			fail("Incorrect model for %s" % character.name)
			return
		var body := actor.model.human.skeleton.get_node("Body") as MeshInstance3D
		var size := body.find_blend_shape_by_name("Breast_Size")
		var weight: float = expected.breast_size / 100.0 if expected.gender == "Female" else 0.0
		if size < 0 or not is_equal_approx(body.get_blend_shape_value(size), weight):
			fail("Incorrect body shape for %s" % character.name)
			return
		if expected.gender == "Female":
			var face := actor.model.human.skeleton.get_node("Face") as MeshInstance3D
			for shape in ["Heart", "Round", "Angular"]:
				var contour := face.find_blend_shape_by_name("Contour_" + shape)
				if contour < 0 or face.get_blend_shape_value(contour) != float(shape == expected.face_shape):
					fail("Incorrect face for %s" % character.name)
					return
			if not actor.model.human.skeleton.get_node(expected.hair).visible:
				fail("Incorrect hair for %s" % character.name)
				return
		if not actor.position.is_equal_approx(lobby.SPAWNS[i]) \
				or not lobby.get_node("%Slots").get_child(i).text.contains(character.name):
			fail("Spawn or roster mismatch")
			return
	if local_id == 1 and "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/screenshots/party-health.png")
	if not await check_pages(player, local_id):
		return
	# Each peer equips a distinct item. A local drop should remove only that garment.
	var inventory: Node = lobby.level.inventory
	var own: String = inventory.Gear.ITEMS.keys()[ids.find(local_id)]
	inventory.open()
	if paused or player._controls_enabled:
		fail("Inventory should disable only local controls")
		return
	if not await sync_pose("inventory open"):
		return
	var wearer: int = ids[1]
	for id in ids:
		if session.players[id].appearance.gender == "Female":
			wearer = id
			break
	for style in ["Shirt", "Brigandine", "Cutthroat", "Nightjar", "Celestial", "Infernal", "Death"]:
		if not await check_fitted_set(inventory, player, local_id, wearer, style):
			return
	if not await check_cloaks(inventory, player, ids, local_id):
		return
	pack(inventory, [own])
	inventory.board.get_node(own).activated.emit()
	await create_timer(0.45).timeout
	for i in count:
		var id: int = ids[i]
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		var item: String = inventory.Gear.ITEMS.keys()[i]
		if actor.model.human.equipment != inventory.Gear.ITEMS[item] \
				or not actor.model.human.skeleton.get_node(item).visible:
			fail("On %s, missing %s for %s" % [Slots.active.name, item, session.players[id].name])
			return
		if (item == "Cape") != is_instance_valid(actor.model.human.cloak):
			fail("Cloth simulation missing or assigned to the wrong player")
			return
	if not await sync_pose("first outfit"):
		return
	inventory.board.get_node(own).drop_requested.emit()
	inventory.close()
	await create_timer(0.45).timeout
	if inventory.bundles.get_child_count() != 1 or not inventory.gear.ground.has(own):
		fail("Personal drops leaked across peers")
		return
	for companion in lobby.companions.values():
		if companion.model.human.equipment != 0 or is_instance_valid(companion.model.human.cloak):
			fail("Expected an empty outfit on %s, got mask %d" % [Slots.active.name, companion.model.human.equipment])
			return
	if not await sync_pose("dropped outfit"):
		return
	# Exercise the high equipment bits on the wire, including a full-length robe.
	var armor := ["Robes", "SteelPlate", "Oriental", "IronScale"]
	var local_style: String = armor[ids.find(local_id)]
	var local_pieces: Array = inventory.Gear.SETS.get(local_style, [local_style])
	pack(inventory, local_pieces)
	for piece in local_pieces:
		inventory._toggle(piece)
	await create_timer(0.45).timeout
	for i in count:
		var actor: Node3D = player if ids[i] == local_id else lobby.companions[ids[i]]
		var human = actor.model.human
		var mask := 0
		for piece in inventory.Gear.SETS.get(armor[i], [armor[i]]):
			mask |= inventory.Gear.ITEMS[piece]
			var part: MeshInstance3D = human.skeleton.get_node_or_null(piece)
			if not part or not part.visible or not part.get_skin_reference():
				fail("Missing replicated " + piece)
				return
		var chest: MeshInstance3D = human.outer_mesh("Shirt")
		if human.equipment != mask or chest.name != armor[i] or not chest.is_visible_in_tree() \
				or chest.get_skin_reference() == null:
			fail("Wrong armor on peer %s" % ids[i])
			return
		var style: String = actor.model.appearance.hair
		if style != "Bald" and mask & inventory.Gear.SLOT_MASKS.Hat and human.skeleton.get_node(style).visible:
			fail("Hair protruded through a replicated helmet on peer %s" % ids[i])
			return
	if not await sync_pose("armor"):
		return
	for piece in local_pieces:
		inventory._toggle(piece)
	await create_timer(0.45).timeout
	for companion in lobby.companions.values():
		var human = companion.model.human
		if human.equipment != 0 or human.outer_mesh("Shirt").name != &"Body":
			fail("Unequipped armor remained on a companion")
			return
		for layer in human.Wardrobe.LAYERS.values():
			if human.skeleton.get_node(layer.node_name).visible:
				fail("Still wearing " + layer.node_name)
				return
		var style: String = companion.model.appearance.hair
		if style != "Bald" and not companion.model.human.skeleton.get_node(style).visible:
			fail("Missing %s after helmet removal" % style)
			return
	if not await sync_pose("helmet removal"):
		return
	pack(inventory, ["Sword", "Staff", "Dagger", "SecondDagger", "Mace", "Torch", "RoundShield", "Shield"])
	inventory._toggle("Torch")
	await create_timer(0.45).timeout
	for id in ids:
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		var human = actor.model.human
		var torch = human.weapons.Torch
		var hand: int = human.skeleton.find_bone("LeftHand")
		var grip: Vector3 = human.skeleton.to_global(human.skeleton.get_bone_global_pose(hand).origin)
		if human.equipment != inventory.Gear.ITEMS.Torch or not torch.is_visible_in_tree() \
				or not torch.light.is_visible_in_tree() or torch.global_position.distance_to(grip) > 0.15:
			fail("Torch equipment or light did not replicate on peer %s" % id)
			return
	if not await sync_pose("torches worn"):
		return
	inventory._toggle("Torch")
	await create_timer(0.45).timeout
	for actor in lobby.companions.values():
		if actor.model.human.weapons.Torch.visible:
			fail("Unequipped torch remained visible on a companion")
			return
	if not await sync_pose("torches removed"):
		return
	# A single guest punches. Check that the host and the other guests see it.
	var attacker: int = ids[1]
	if local_id == attacker:
		Input.action_press("attack")
	await create_timer(0.20).timeout
	Input.action_release("attack")
	for id in ids:
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		if (actor.attack.progress < 1.0) != (id == attacker) or player.health != 100:
			fail("Punch was not isolated to its sender")
			return
	await create_timer(0.5).timeout
	# Only the guest who punched now guards. Verify both transitions on every peer.
	if local_id == attacker:
		Input.action_press("block")
	for raised in [true, false]:
		await create_timer(0.45).timeout
		for id in ids:
			var actor: Node3D = player if id == local_id else lobby.companions[id]
			var expected_guard: bool = raised and id == attacker
			if actor.is_blocking != expected_guard or (actor.model.left_forearm.rotation.x > 1.5) != expected_guard \
					or (actor.model.right_forearm.rotation.x > 1.5) != expected_guard:
				fail("Guard mismatch for %s on %s (expected %s, got %s)" % [
					session.players[id].name, Slots.active.name, expected_guard, actor.is_blocking])
				return
		# Let every peer sample the raised guard before the guest lowers it.
		if raised:
			await create_timer(0.2).timeout
			Input.action_release("block")
	# Only the attacking guest equips and swings a sword.
	if local_id == attacker:
		inventory.open()
		inventory.board.get_node("Sword").activated.emit()
		inventory.close()
	await create_timer(0.45).timeout
	var swordsman: Node3D = player if local_id == attacker else lobby.companions[attacker]
	if not swordsman.brandish.playing or swordsman.brandish.stream != swordsman.Brandish.SWORD:
		fail("Missing guest sword draw on equip")
		return
	for stowed in [true, false]:
		if local_id == attacker:
			var toggle := InputEventKey.new()
			toggle.physical_keycode = KEY_H
			toggle.pressed = true
			root.push_input(toggle)
		# Listen halfway through the short draw clip. Sampling at the end of
		# the pose can miss playback on a peer that started the transition early.
		if not stowed:
			await create_timer(0.375).timeout
			if not swordsman.brandish.playing or swordsman.brandish.stream != swordsman.Brandish.SWORD:
				fail("Missing guest sword draw after unsheathing")
				return
		await create_timer(0.75 if stowed else 0.375).timeout
		if stowed and swordsman.brandish.playing:
			fail("Guest sheathing should be silent")
			return
		var human = swordsman.model.human
		if human.sheathed != stowed or human.weapon_id != inventory.Gear.ITEMS.Sword \
				or human.weapon.global_position.is_equal_approx(human.carrier.global_position) != stowed:
			fail("Guest sword draw or sheathe did not replicate")
			return
		# A fast guest can start the next draw while another peer is still
		# checking for silence. Keep the pose until every peer has sampled it.
		if not await sync_pose("sword stowed" if stowed else "sword drawn"):
			return
	# Only the guest raises a shield. Both models must reach every peer.
	for item in ["RoundShield", "Shield"]:
		if local_id == attacker:
			inventory._toggle(item)
			Input.action_press("block")
		await create_timer(0.45).timeout
		for id in ids:
			var actor: Node3D = player if id == local_id else lobby.companions[id]
			var expected: int = inventory.Gear.ITEMS[item] if id == attacker else 0
			if actor.model.human.off_id != expected or actor.is_blocking != (id == attacker) \
					or actor.model.human.skeleton.get_node(item).visible != (id == attacker):
				fail("Wrong shield or guard for %s" % session.players[id].name)
				return
		await create_timer(0.20).timeout
	if local_id == attacker:
		Input.action_release("block")
		inventory._toggle("Shield")
	await create_timer(0.4).timeout
	var strokes := {
		"move_right": Blade.Move.RIGHT, "move_left": Blade.Move.LEFT,
		"move_forward": Blade.Move.OVERHEAD, "move_back": Blade.Move.STAB,
	}
	# Start the first swing at a sprint. Replicas must stop interpolating too.
	if local_id == attacker:
		Input.action_press("sprint")
		Input.action_press("move_forward")
	await create_timer(0.35).timeout
	Input.action_release("move_forward")
	Input.action_release("sprint")
	for key in strokes:
		if local_id == attacker:
			Input.action_press(key)
			Input.action_press("attack")
		await create_timer(0.22).timeout
		Input.action_release("attack")
		Input.action_release(key)
		for id in ids:
			var actor: Node3D = player if id == local_id else lobby.companions[id]
			var swinging: bool = actor.attack.armed and actor.attack.progress < 1.0
			if actor.model.human.sword.visible != (id == attacker) or swinging != (id == attacker) \
					or (id == attacker and actor.attack.move != strokes[key]) \
					or (id == attacker and actor.model.right_hand.rotation.x > -0.55) or player.health != 100:
				fail("Sword equipment or animation mismatch for " + key)
				return
		var stop := swordsman.position
		if local_id == attacker:
			Input.action_press("move_back" if key != "move_back" else "move_right")
		await create_timer(0.19).timeout
		for id in ids:
			var actor: Node3D = player if id == local_id else lobby.companions[id]
			if actor.get_node("SwingSound").playing != (id == attacker):
				fail("Woosh did not match the swinging player")
				return
		await create_timer(0.14).timeout
		Input.action_release("move_back")
		if not swordsman.position.is_equal_approx(stop) or swordsman.attack.move != strokes[key]:
			fail("Sword movement or direction changed during " + key)
			return
		# Only the final stab keeps a new direction held through recovery.
		await create_timer(0.55).timeout
		Input.action_release("move_right")
		if key == "move_back":
			if swordsman.position.x <= stop.x or not is_equal_approx(swordsman.position.z, stop.z):
				fail("Held direction did not resume after the stab")
				return
		elif not swordsman.position.is_equal_approx(stop):
			fail("Released movement resumed after " + key)
			return
	if local_id == attacker:
		inventory.open()
		inventory.board.get_node("Sword").activated.emit()
		inventory.close()
	await create_timer(0.4).timeout
	for pair in [["Dagger", "SecondDagger"], ["Sword", "Staff"]]:
		if local_id == attacker:
			inventory.open()
			for item in pair:
				inventory.board.get_node(item).activated.emit()
			inventory.close()
		await create_timer(0.35).timeout
		for left in [false, true]:
			if local_id == attacker:
				Input.action_press("attack")
			await create_timer(0.19).timeout
			Input.action_release("attack")
			var off: int = inventory.Gear.ITEMS[pair[1]]
			var expected: int = off if left and pair[1] == "Staff" else inventory.Gear.ITEMS[pair[0]]
			if swordsman.attack.weapon_id != expected:
				fail("Wrong striking weapon for guest " + pair[1])
				return
			if swordsman.model.human.off_id != off or not swordsman.attack.locks_movement() \
					or swordsman.model.striking_left != left:
				fail("Wrong hand for guest " + pair[1])
				return
			await create_timer(0.86).timeout
		if local_id == attacker:
			inventory.open()
			for i in [1, 0]:
				inventory.board.get_node(pair[i]).activated.emit()
			inventory.close()
		await create_timer(0.3).timeout
	# Every peer presses jump. Only the Rogue should leave the ground.
	Input.action_press("jump")
	await create_timer(0.35).timeout
	Input.action_release("jump")
	for id in ids:
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		var rogue: bool = session.players[id].base_class == "Rogue"
		if actor.jumping != rogue or (actor.position.y > 0.4) != rogue \
				or (actor.model.left_thigh.rotation.x > 0.9) != rogue:
			fail("Incorrect jump for %s" % session.players[id].name)
			return
	await create_timer(1.0).timeout
	for id in ids:
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		if actor.jumping or absf(actor.position.y) > 0.05:
			fail("Landing did not replicate")
			return
	# Each class should visibly crouch on every machine, then stand again.
	for enabled in [true, false]:
		Input.action_press("sneak")
		await create_timer(0.45).timeout
		Input.action_release("sneak")
		for id in ids:
			var actor: Node3D = player if id == local_id else lobby.companions[id]
			if actor.sneaking != enabled or (actor.model.position.y < -0.2) != enabled:
				fail("Sneak pose mismatch for %s" % session.players[id].name)
				return
		if not await sync_pose("crouching" if enabled else "standing"):
			return
	# The attacking guest moved away from spawn during the sword tests.
	var walk_start := swordsman.position
	var heard := {}
	for id in ids:
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		actor.footsteps.stepped.connect(func(surface): heard[id] = surface)
	# Only the host selects slow walking. Guests keep their normal pace.
	if local_id == 1:
		Input.action_press("toggle_walk")
	# Each player walks in a different cardinal direction.
	player.get_node("Orbit").rotation.y = ids.find(local_id) * PI / 2.0
	Input.action_press("move_forward")
	await create_timer(0.55).timeout
	for id in ids:
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		if actor.model.gait <= 0.0:
			fail("Moving character should animate")
			return
	Input.action_release("toggle_walk")
	await create_timer(0.15).timeout
	Input.action_release("move_forward")
	if local_id == 1:
		await physics_frame
		Input.action_press("toggle_walk")
	if not await sync_pose("movement released"):
		return
	await create_timer(0.5).timeout
	Input.action_release("toggle_walk")
	for i in count:
		var id: int = ids[i]
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		if heard.get(id) != &"stone":
			fail("Missing test-plane footsteps for %s" % id)
			return
		if actor.model.gait > 0.0:
			fail("Stationary character should return to idle")
			return
		var direction := Vector3.FORWARD.rotated(Vector3.UP, i * PI / 2.0)
		var start: Vector3 = walk_start if id == attacker else lobby.SPAWNS[i]
		var speed: float = player.slow_walk_speed if id == 1 else player.walk_speed
		if id != 1 and actor.model.human.drawn_id:
			speed *= 0.9
		var expected := start + direction * speed * 0.7
		if actor.position.distance_to(expected) > 0.4:
			fail("Position mismatch for %s on %s" % [id, local_id])
			return

	if not await sync_pose("idle"):
		return
	# Each peer dodges in its own camera space. Only the host has the teleport perk.
	var before_stamina: float = player.stamina.current
	var before: Vector3 = player.position
	for down in [true, false, true, false]:
		var tap := InputEventKey.new()
		tap.physical_keycode = KEY_D
		tap.pressed = down
		root.push_input(tap)
	await create_timer(0.22).timeout
	for id in ids:
		var actor: Node3D = player if id == local_id else lobby.companions[id]
		var expected := Dodge.kind_for(session.players[id].base_class, id == 1)
		if actor.dodge.move != expected or actor.dodge.phase <= 0.0:
			fail("Dodge pose did not replicate for %s" % id)
			return
	await create_timer(0.65).timeout
	var travel: Vector3 = player.orbit.basis.x * Dodge.DISTANCE[Dodge.kind_for(player.model.base_class, local_id == 1)]
	if player.dodge.active or player.position.distance_to(before + travel) > 0.05 or absf(player.stamina.current - (before_stamina - 30.0)) > 0.4:
		fail("Dodge error %.3f m, stamina %.2f to %.2f" % [player.position.distance_to(before + travel), before_stamina, player.stamina.current])
		return

	# Reverse roles in a two-player session to exercise both RPC paths.
	var sweeper := attacker if count == 2 else 1
	var finisher := 1 if count == 2 else attacker
	var practice: Node = lobby.level.get_node("Practice")
	var raider: CharacterBody3D = practice.raider
	if local_id in [1, attacker]:
		player.position = practice.position + Vector3.BACK * 1.3
		player.orbit.rotation.y = 0.0
		inventory.open()
		inventory.board.get_node("Sword").activated.emit()
		inventory.close()
	await create_timer(0.55).timeout
	if not practice._bar.is_visible_in_tree() or practice._bar.value != 100 \
			or practice._bar.get_node("Trauma").visible or not practice._caption.text.contains("100 / 100"):
		fail("Missing enemy health before any hits")
		return
	# Only the host locks on. The guest must keep its own camera and controls.
	if count == 2:
		if local_id == 1:
			player.orbit.rotation.y = 0.45
			var tab := InputEventKey.new()
			tab.physical_keycode = KEY_TAB
			tab.pressed = true
			root.push_input(tab)
		await create_timer(0.45).timeout
		if (player.target_lock.target == raider) != (local_id == 1) \
				or player.target_lock.visible != (local_id == 1) or absf(player.orbit.rotation.y) > 0.02:
			fail("Local target lock or camera leaked between players")
			return
	if local_id == sweeper:
		Input.action_press("skill_q")
	for i in 90:
		await physics_frame
		if raider.opening():
			break
	await create_timer(0.22).timeout
	Input.action_release("skill_q")
	if not raider.opening() or (local_id in [1, attacker] and not raider.indicator.visible):
		fail("Missing shared Prone opening")
		return
	if local_id == finisher:
		Input.action_press("move_forward")
		Input.action_press("attack")
	for i in 90:
		await physics_frame
		if raider.consumed:
			break
	Input.action_release("attack")
	Input.action_release("move_forward")
	await create_timer(0.15).timeout
	if not practice._bar.visible or practice._bar.value != 80:
		fail("Enemy HP did not update before Trauma")
		return
	if raider.health != 80 or not raider.consumed or not practice.has_node("CriticalHit"):
		fail("Missing teammate critical hit")
		return
	# With two peers, reverse roles and leave two ticks of health after the stab.
	if count == 2:
		raider.health = 14
		root.get_node("Preferences").values.gore = local_id == 1
		await create_timer(0.9).timeout
		if local_id == 1:
			Input.action_press("skill_q")
		for i in 90:
			await physics_frame
			if raider.opening():
				break
		Input.action_release("skill_q")
		await create_timer(0.28).timeout
		if local_id == attacker:
			Input.action_press("move_back")
			Input.action_press("attack")
		for i in 60:
			await physics_frame
			if raider.bleed_ticks:
				break
		Input.action_release("attack")
		Input.action_release("move_back")
		if raider.health != 4 or raider.bleed_ticks != 6 or not raider.has_node("Bleeding"):
			fail("Guest stab did not apply shared Bleed")
			return
		if raider.get_node("Bleeding/Drops").emitting != (local_id == 1):
			fail("Local gore preference did not match the bleed particles")
			return
		await create_timer(1.35).timeout
		if raider.health != 2 or raider.bleed_ticks != 5:
			fail("Bleed tick did not replicate exactly once")
			return
		await create_timer(1.0).timeout
		if player.target_lock.target or player.target_lock.visible:
			fail("Raider death did not release local lock")
			return
		if raider.health != 0 or raider.has_node("Bleeding"):
			fail("Lethal Bleed did not end on both peers")
			return
		if hud.level != 1 or hud.values.w != 50:
			fail("Each peer should get one reward for the Bleed defeat")
			return
		# A fresh raider starts armored. The guest breaks its helm for the host.
		for i in 240:
			await physics_frame
			if practice.raider != raider:
				break
		raider = practice.raider
		if not raider.helmet_on or raider.health != 100:
			fail("Respawn did not restore armor")
			return
		inventory.open()
		inventory.board.get_node("Dagger" if local_id == 1 else "Mace").activated.emit()
		inventory.close()
		player.position = practice.position + Vector3.BACK * (1.1 if local_id == 1 else 1.26)
		await create_timer(0.5).timeout
		var other = lobby.companions[attacker if local_id == 1 else 1]
		if not (other.model.human.mace.visible if local_id == 1 else other.model.human.dagger.visible):
			fail("Mace or dagger did not replicate")
			return
		if local_id == attacker:
			Input.action_press("skill_q")
		await create_timer(1.1).timeout
		Input.action_release("skill_q")
		if not raider.opening():
			fail("Mace sweep did not open a shared reaction")
			return
		if local_id == attacker:
			Input.action_press("move_forward")
			Input.action_press("attack")
		await create_timer(0.8).timeout
		Input.action_release("move_forward")
		Input.action_release("attack")
		if raider.hit_sound.stream != raider.ARMOR[0]:
			fail("Guest helmet impact did not reach both peers")
			return
		if raider.helmet_on or raider.health != 95 or not practice.has_node("FallenHelmet"):
			fail("Guest mace did not expose head on both peers")
			return
		await create_timer(1.2).timeout
		if local_id == 1:
			player.position = practice.position + Vector3.BACK * 1.1
			Input.action_press("move_forward")
			Input.action_press("attack")
		await create_timer(0.65).timeout
		Input.action_release("move_forward")
		Input.action_release("attack")
		if raider.hit_sound.stream != raider.FLESH:
			fail("Host dagger hit on exposed head sounded armored")
			return
		if raider.health != 80 or raider.helmet_on:
			fail("Host dagger follow-up did not replicate")
			return
		if local_id == 1:
			Input.action_press("skill_e")
		await create_timer(0.35).timeout
		Input.action_release("skill_e")
		var effect := practice.get_node_or_null("TraumaImpact")
		if not effect or not effect.get_node("Sparks").emitting or not effect.get_node("Sound").playing:
			fail("Trauma feedback missing on this peer")
			return
		await create_timer(0.30).timeout
		if not raider.trauma_active or raider.trauma_units != 325 or raider.health != 75 \
				or not practice._bar.visible or not practice._bar.get_node("Trauma").visible:
			fail("Dagger Trauma did not replicate")
			return
		if local_id == attacker:
			player.position = practice.position + Vector3.BACK * 1.26
			Input.action_press("move_forward")
			Input.action_press("attack")
		await create_timer(0.8).timeout
		Input.action_release("move_forward")
		Input.action_release("attack")
		if raider.trauma_units != 1105 or raider.health != 63:
			fail("Guest mace did not build shared Trauma")
			return
		await create_timer(4.0).timeout
		if raider.trauma_active or raider.trauma_units != 1105:
			fail("Shared Trauma did not expire and retain its meter")
			return
		# Three dagger hits leave 18 HP. The guest's 12 damage crosses 11.05.
		for i in 3:
			if local_id == 1:
				Input.action_press("move_forward")
				Input.action_press("attack")
			await create_timer(0.15).timeout
			Input.action_release("move_forward")
			Input.action_release("attack")
			await create_timer(0.55).timeout
		if raider.health != 18 or raider.trauma_units != 1105:
			fail("Inactive Trauma changed during dagger hits")
			return
		if local_id == attacker:
			Input.action_press("move_forward")
			Input.action_press("attack")
		await create_timer(0.7).timeout
		Input.action_release("move_forward")
		Input.action_release("attack")
		if raider.health != 0 or practice._bar.visible or not practice.has_node("TraumaDeath"):
			fail("Guest mace did not trigger shared Trauma death")
			return
		await create_timer(3.0).timeout
		if not practice._bar.visible or practice._bar.value != 100 or practice._bar.get_node("Trauma").visible:
			fail("Respawn did not restore the clean health bar")
			return
		if hud.level != 2 or hud.values.w != 0 or hud.limits.w != 150:
			fail("Trauma defeat should level up each peer once, with no XP for respawning")
			return
		if not practice.raider.helmet_on or practice.raider.trauma_units != 0 or practice.raider.health != 100:
			fail("Respawn retained Trauma")
			return

		# The guest finishes a fresh raider with a sword. Both peers must
		# display the same severed part and stain the guest's weapon.
		root.get_node("Preferences").values.gore = true
		raider = practice.raider
		raider.health = 1
		if local_id == attacker:
			inventory.open()
			inventory.board.get_node("Sword").activated.emit()
			inventory.close()
			player.position = practice.position + Vector3.BACK * 1.3
		await create_timer(0.55).timeout
		var wielder: Node = player if local_id == attacker else lobby.companions[attacker]
		var edge: MeshInstance3D = wielder.model.human.sword.get_child(0)
		var hits: int = edge.get_meta("blood_hits", 0)
		if local_id == attacker:
			Input.action_press("move_forward")
			Input.action_press("attack")
		await create_timer(0.75).timeout
		Input.action_release("move_forward")
		Input.action_release("attack")
		if raider.severed != "Head" or not practice.has_node("RaiderRemains/Head") \
				or edge.get_meta("blood_hits", 0) != hits + 1:
			fail("Guest finishing blow did not replicate the head and blade stain")
			return

		# Resolve a controlled low contact after the high finishing blow.
		# Both peers should see the near player marked and the distant one clean.
		player.position = practice.position + Vector3.BACK * (1.25 if local_id == 1 else 4.0)
		await create_timer(3.2).timeout
		raider = practice.raider
		raider.health = 1
		await create_timer(0.25).timeout
		if local_id == 1:
			var sword := preload("res://inventory/gear.gd").ITEMS.Sword
			practice.record(sword, Blade.Move.RIGHT, player.position, false, 1)
			raider.receive_hit(Blade.Move.RIGHT, 0, Vector3.RIGHT * 6.0, sword, true,
					raider.model.torso.to_global(Vector3(0, 0.6, -0.15)), Vector3.UP)
		await create_timer(0.85).timeout
		var near_player: Node = player if local_id == 1 else lobby.companions[1]
		if not raider.jugular_cut or not raider.severed.is_empty() \
				or not near_player.model.human.find_child("Wounds", true, false) \
				or wielder.model.human.find_child("Wounds", true, false):
			fail("Jugular outcome or player splatter disagreed with the host")
			return


func check_departure() -> void:
	if session.state != Session.State.PLAYING or lobby.companions.size() != count - 2 \
			or session.players.size() != count - 1 \
			or session.players.values().any(func(character): return character.name == "Paul"):
		fail("One departing guest disrupted the game")
