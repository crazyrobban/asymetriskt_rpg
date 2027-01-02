extends "res://tests/party.gd"
## Four local instances exercise a host Mage, guest Mage and two non-casters.

const Staff := preload("res://spells/firebolt_staff.gd")
var launches := 0


func check_world() -> void:
	var player: CharacterBody3D = lobby.level.player
	var practice: Node = lobby.level.get_node("Practice")
	var foe: CharacterBody3D = practice.raider
	player.firebolts.child_entered_tree.connect(func(_shot): launches += 1)
	lobby.level.inventory._toggle("FireboltStaff")
	await create_timer(0.52).timeout
	for actor in lobby.companions.values():
		if actor.model.human.weapon.name != "FireboltStaff":
			fail("Guest could not see the new crystal")
			return
	var before: int = foe.health
	if not player.door or not session.hosting:
		# Reject a non-Mage, or an origin well beyond the reported staff reach.
		var away := 40.0 if player.door else 1.0
		player.firebolts._request.rpc_id(1, player.position + Vector3.UP * away, Vector3.FORWARD)
	await create_timer(0.21).timeout
	if launches != 0:
		fail("Invalid cast accepted")
		return
	if not await sync_pose("staff checked"):
		return
	press(KEY_TAB)
	for turn in (2 if count == 4 else 1):
		var caster: bool = player.door != null and session.hosting == (turn == 0)
		if caster:
			Input.action_press("attack")
			await physics_frame
			await physics_frame
			Input.action_release("attack")
		await create_timer(0.93).timeout
		if launches != turn + 1 or foe.health != before - Staff.DAMAGE * (turn + 1):
			fail("Shots %d, health %d after cast %d" % [launches, foe.health, turn + 1])
			return
		if player.health != 100 or player.mana != (100 - Staff.COST if player.door and (session.hosting or turn == 1) else 100):
			fail("Guest mana or friendly damage")
			return
		if not await sync_pose("spell %d" % turn):
			return


func report_success() -> void:
	print("PASS: %d players, class checks, visible staves, one shared projectile and hit per cast, personal mana" % count)
