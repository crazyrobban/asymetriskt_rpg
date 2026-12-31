extends RefCounted
## Check the live world while walking. Only jump to inspect a distant
## landmark. Timed traversals and walks between gates use normal input.

const Route := preload("res://levels/world/north_road/route.gd")


# A stopped character could stay on the floor, then complete a walk
# after a loading pause. Check every step, including the side trails.
static func uninterrupted(road: Node) -> bool:
	return not road.arriving and not road.has_node("Arrival") and road.player.is_physics_processing() \
			and road.stream.contains(road.player.position) and road.get_node("Valley").get_child_count() <= 3


# A fixed-FPS headless run can advance minutes of game time while
# background threads generate the approach. Bound real time instead.
static func time_limit(tree: SceneTree, seconds: int, label: String) -> void:
	var deadline := Time.get_ticks_msec() + seconds * 1000
	tree.process_frame.connect(func():
		if Time.get_ticks_msec() > deadline:
			push_error(label + " timed out")
			tree.quit(1))


static func section(road: Node, index: int) -> void:
	await at(road, road.plan.route_point(-(index + 0.5) * Route.LENGTH))


static func at(road: Node, point: Vector3) -> void:
	var player: CharacterBody3D = road.player
	player.position = point + Vector3.UP * 0.12
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await settled(road)


static func settled(road: Node) -> void:
	var tree := road.get_tree()
	var deadline := Time.get_ticks_msec() + 30000
	# Allow the normal process step to notice the new position first.
	await tree.process_frame
	await tree.process_frame
	while not road.stream.contains(road.player.position) or not road.stream.settled():
		if Time.get_ticks_msec() > deadline:
			push_error("Road did not settle at %s. Resident sections %s" % [
					road.player.position, str(road.stream.resident.keys())])
			tree.quit(1)
			return
		await tree.process_frame
	await tree.physics_frame
	await tree.physics_frame


static func trunks(section: Node) -> PackedVector3Array:
	var points := PackedVector3Array()
	for grove: StaticBody3D in section.get_node("Trunks").get_children():
		for id in grove.get_shape_owners():
			points.append(grove.shape_owner_get_transform(id).origin)
	return points
