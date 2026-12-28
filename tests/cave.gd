extends SceneTree

const Route := preload("res://levels/world/north_road/route.gd")
const Cave := preload("res://levels/world/north_road/cave.gd")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	var layouts := {}
	for seed_value in 64:
		var plan := Route.new(seed_value + 1)
		var cave := plan.cave
		var replay := Route.new(seed_value + 1).cave
		check(cave.entrance == replay.entrance and cave.cells == replay.cells, "Cave seed did not replay")
		layouts[str(cave.cells.keys())] = true
		var queue: Array[Vector2i] = [Vector2i.ZERO]
		var visited := {Vector2i.ZERO: true}
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_front()
			for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = cell + direction
				if cave.cells.has(next) and not visited.has(next):
					visited[next] = true
					queue.append(next)
		check(visited.size() == cave.cells.size(), "Disconnected cave")
		for cell: Vector2i in cave.cells:
			var p := cave.entrance + Vector3(cell.x * Cave.CELL, 0, cell.y * Cave.CELL)
			check(plan.reserved(p.x, p.z, 2), "Cave is not reserved from vegetation")
			if cell.x >= 4:
				for dx in [-2, 2]:
					for dz in [-2, 2]:
						check(cave.floor_height(p.x + dx) + Cave.HEIGHT < plan.height(p.x + dx, p.z + dz),
								"Cave ceiling is not below ground")
		check(cave.floor_height(cave.entrance.x + 40) <= cave.entrance.y - 10.0,
				"Cave does not descend underground")
	check(layouts.size() > 1, "Cave layouts do not vary")
	change_scene_to_file("res://levels/world/north_road/north_road.tscn")
	await scene_changed
	for i in 12:
		await physics_frame
	var level := current_scene
	var cave: Cave = level.plan.cave
	check(level.get_node("Valley/thornwood").has_node("Cave"), "Cave was not built")
	var space: PhysicsDirectSpaceState3D = level.player.get_world_3d().direct_space_state
	var exclude: Array[RID] = [level.player.get_rid()]
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	var opening_ray := PhysicsRayQueryParameters3D.create(cave.entrance + Vector3(2, 3, 0),
			cave.entrance + Vector3(2, -3, 0), 1, exclude)
	var opening_hit := space.intersect_ray(opening_ray)
	check(not opening_hit.is_empty() and opening_hit.collider.name == "CaveRock"
			and absf(opening_hit.position.y - cave.floor_height(cave.entrance.x + 2)) < 0.05,
			"Terrain collision blocks the cave entrance")
	for cell: Vector2i in cave.cells:
		var p := cave.entrance + Vector3(cell.x * Cave.CELL, 0, cell.y * Cave.CELL)
		p.y = cave.floor_height(p.x)
		var floor_ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN, 1, exclude)
		var floor_hit := space.intersect_ray(floor_ray)
		check(not floor_hit.is_empty() and absf(floor_hit.position.y - p.y) < 0.05,
				"Cave floor gap at %s: %s" % [cell, floor_hit])
		if cell.x >= 4:
			var roof := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.UP * 5.2, 1, exclude)
			var roof_hit := space.intersect_ray(roof)
			check(not roof_hit.is_empty() and roof_hit.collider.name == "CaveRock", "Missing cave roof")
		for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not cave.cells.has(cell + direction):
				continue
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = p + Vector3.UP * 1.3
			query.motion = Vector3(direction.x, 0, direction.y) * Cave.CELL
			query.motion.y = cave.floor_height(p.x + query.motion.x) - p.y
			query.collision_mask = 1
			query.exclude = exclude
			var motion := space.cast_motion(query)
			check(motion[0] > 0.99, "Cave passage blocked at %s towards %s: %s" % [cell, direction, motion])
	var entry := PhysicsShapeQueryParameters3D.new()
	entry.shape = capsule
	entry.transform.origin = cave.entrance + Vector3(-2, 1.3, 0)
	entry.motion = Vector3(2, cave.floor_height(cave.entrance.x) - cave.entrance.y, 0)
	entry.collision_mask = 1
	entry.exclude = exclude
	check(space.cast_motion(entry)[0] > 0.99, "Cave entrance blocked")
	var player: CharacterBody3D = level.player
	player.set_physics_process(false)
	player.global_position = cave.entrance + Vector3(-2, 0.5, 0)
	check(player.move_and_collide(entry.motion) == null, "Player cannot enter cave")
	if failed:
		quit(1)
		return
	var parents := {Vector2i.ZERO: Vector2i.ZERO}
	var open: Array[Vector2i] = [Vector2i.ZERO]
	while not open.is_empty():
		var current: Vector2i = open.pop_front()
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = current + direction
			if cave.cells.has(next) and not parents.has(next):
				parents[next] = current
				open.append(next)
	for chamber in cave.chambers:
		var path: Array[Vector2i] = []
		var cell := chamber
		while cell != Vector2i.ZERO:
			path.push_front(cell)
			cell = parents[cell]
		path.push_front(Vector2i.ZERO)
		for i in range(1, path.size()):
			var step := path[i] - path[i - 1]
			var motion := Vector3(step.x, 0, step.y) * Cave.CELL
			motion.y = cave.floor_height(player.position.x + motion.x) - cave.floor_height(player.position.x)
			check(player.move_and_collide(motion) == null,
					"Player cannot reach cave chamber")
		for i in range(path.size() - 1, 0, -1):
			var step := path[i - 1] - path[i]
			var motion := Vector3(step.x, 0, step.y) * Cave.CELL
			motion.y = cave.floor_height(player.position.x + motion.x) - cave.floor_height(player.position.x)
			check(player.move_and_collide(motion) == null,
					"Player cannot return from cave chamber")
	check(player.move_and_collide(-entry.motion) == null, "Player cannot leave cave")
	player.position = cave.entrance + Vector3(-6, 0.1, 0)
	player.velocity = Vector3.ZERO
	await walk_slope(player, cave, 1)
	check(player.position.x >= cave.entrance.x + 32 and player.position.y < cave.entrance.y - 10,
			"Player cannot walk down the cave slope: %s" % player.position)
	await walk_slope(player, cave, -1)
	check(player.position.x <= cave.entrance.x - 4,
			"Player cannot walk back up the cave slope: %s" % player.position)
	var chamber: Vector2i = cave.chambers.back()
	player.position = cave.entrance + Vector3(chamber.x * Cave.CELL, 0, chamber.y * Cave.CELL)
	player.position.y = cave.floor_height(player.position.x) + 0.12
	var underground := player.position
	level._physics_process(1.0 / 60.0)
	check(player.position == underground, "Player respawned inside the cave")
	level._process(0)
	check(level.get_node("WorldEnvironment").environment.ambient_light_energy < 0.004
			and level.get_node("Sun").light_energy < 0.001, "Cave is not dark")
	check(level._torch_hint.visible and level._torch_hint.text == "T: Equip torch",
			"Torch control hint is missing near the cave")
	check(not level.torch.visible, "Torch should start unequipped")
	var key := InputEventKey.new()
	key.keycode = KEY_T
	key.pressed = true
	level._unhandled_input(key)
	check(level.torch.visible and level.torch.light.light_energy > 0.0, "Torch did not light")
	level._process(0)
	check(level._torch_hint.text == "T: Put away torch", "Torch control hint did not update")
	level._unhandled_input(key)
	check(not level.torch.visible, "Torch did not switch off")
	player.position = cave.entrance + Vector3(-8, 0.12, 0)
	level._process(0)
	check(level.get_node("WorldEnvironment").environment.ambient_light_energy > 0.4,
			"Daylight did not return after leaving the cave")
	player.position = cave.entrance + Vector3(-30, 0.12, 0)
	level._process(0)
	check(not level._torch_hint.visible, "Torch control hint remains visible far from the cave")
	if not failed:
		print("PASS: underground cave seeds, collision, player traversal, darkness and torch")
	quit(1 if failed else 0)


func walk_slope(player: CharacterBody3D, cave: Cave, direction: int) -> void:
	for i in 1100:
		player.velocity.x = 3.4 * direction
		player.velocity.z = 0.0
		player.velocity.y = -0.3 if player.is_on_floor() else maxf(player.velocity.y - 0.3, -20.0)
		player.move_and_slide()
		if (direction > 0 and player.position.x >= cave.entrance.x + 32) \
				or (direction < 0 and player.position.x <= cave.entrance.x - 4):
			return
		await physics_frame
