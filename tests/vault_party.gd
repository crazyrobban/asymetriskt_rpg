extends "res://tests/party.gd"
## The host Mage and guest Warrior cross the real farm rail in front of a Rogue.

const Motion := preload("res://player/climbing/motion.gd")


func start_destination() -> void:
	session.launch(true, "highhaven")


func report_success() -> void:
	print("PASS: %d peers see the Mage and Warrior vault and return to idle" % count)


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var player: CharacterBody3D = lobby.level.player
	var farm: Node3D = lobby.level.get_node("Valley/highhaven")
	var rail: Node3D = farm.find_child("Fence*", true, false)
	if not rail:
		fail("Missing Highhaven rail")
		return
	var role: String = player.model.base_class
	player.position = rail.global_position + Vector3({"Warrior":-0.8, "Mage":0.8, "Rogue":2.1}[role],
			-0.4, 2.5 if role == "Rogue" else 0.56)
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = 0.0
	player.reset_physics_interpolation()
	await create_timer(0.35).timeout
	if not await sync_pose("farm rail"):
		return
	var actors: Array = [player]
	actors.append_array(lobby.companions.values())
	var seen := {}
	if role != "Rogue":
		Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	var finish := create_timer(1.35)
	while finish.time_left > 0.0:
		for actor in actors:
			if actor.model.climb.move == Motion.VAULT and actor.jumping:
				seen[actor.model.base_class] = true
		await physics_frame
	for actor in actors:
		var job: String = actor.model.base_class
		if job == "Rogue":
			if seen.has(job):
				fail("Stationary Rogue vaulted")
				return
		elif not seen.has(job) or actor.model.climb.active or actor.jumping or actor.position.z >= rail.global_position.z:
			fail("Missing vault or landing for %s on %s" % [job, role])
			return
	await sync_pose("landed")
