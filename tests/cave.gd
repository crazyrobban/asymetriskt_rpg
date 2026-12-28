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
			check(is_equal_approx(plan.height(p.x, p.z), cave.entrance.y), "Uneven cave floor")
			check(plan.reserved(p.x, p.z, 2), "Cave is not reserved from vegetation")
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
	for cell: Vector2i in cave.cells:
		var p := cave.entrance + Vector3(cell.x * Cave.CELL, 0, cell.y * Cave.CELL)
		var floor_ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN, 1, exclude)
		var floor_hit := space.intersect_ray(floor_ray)
		check(not floor_hit.is_empty() and absf(floor_hit.position.y - p.y) < 0.05, "Cave floor gap")
		var roof := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.UP * 7.0, 1, exclude)
		check(not space.intersect_ray(roof).is_empty(), "Missing cave roof")
		for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not cave.cells.has(cell + direction):
				continue
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = p + Vector3.UP * 1.1
			query.motion = Vector3(direction.x, 0, direction.y) * Cave.CELL
			query.collision_mask = 1
			query.exclude = exclude
			var motion := space.cast_motion(query)
			check(motion[0] > 0.99, "Cave passage blocked")
	var entry := PhysicsShapeQueryParameters3D.new()
	entry.shape = capsule
	entry.transform.origin = cave.entrance + Vector3(-4, 1.1, 0)
	entry.motion = Vector3.RIGHT * 4
	entry.collision_mask = 1
	entry.exclude = exclude
	check(space.cast_motion(entry)[0] > 0.99, "Cave entrance blocked")
	var player: CharacterBody3D = level.player
	player.set_physics_process(false)
	player.global_position = cave.entrance + Vector3(-4, 0.12, 0)
	check(player.move_and_collide(Vector3.RIGHT * 4) == null, "Player cannot enter cave")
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
			check(player.move_and_collide(Vector3(step.x, 0, step.y) * Cave.CELL) == null,
					"Player cannot reach cave chamber")
		for i in range(path.size() - 1, 0, -1):
			var step := path[i - 1] - path[i]
			check(player.move_and_collide(Vector3(step.x, 0, step.y) * Cave.CELL) == null,
					"Player cannot return from cave chamber")
	check(player.move_and_collide(Vector3.LEFT * 4) == null, "Player cannot leave cave")
	if not failed:
		print("PASS: 64 cave seeds, connected chambers, terrain and collision")
	quit(1 if failed else 0)
