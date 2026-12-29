extends RefCounted

const Crow := preload("res://levels/world/north_road/havens/crow.gd")


static func highhaven(parent: Node3D, ridges: Array[Vector3], rng: RandomNumberGenerator) -> void:
	for ridge in ridges:
		var direction := 1 if rng.randi() % 2 else -1
		var z := direction * rng.randf_range(3.21, 4.12)
		var heading := PI if direction < 0 else 0.0
		perch(parent, ridge + Vector3.BACK * z, heading + rng.randf_range(-1.28, 1.28), rng)
		if rng.randf() < 0.32:
			perch(parent, ridge + Vector3.BACK * (z - 0.83 * direction), heading + 1.17, rng)
	var inn := parent.get_node("AmberHart")
	perch(inn, Vector3(8.14, 7.90, 0), 0.91, rng)
	perch(inn, Vector3(7.37, 7.90, 0), -0.55, rng)
	var well := parent.get_node("VillageWell")
	perch(well, Vector3(-1.58, 3.94, 0), -0.45, rng)
	# Both sides still have a cottage on the northern row. The second
	# flight uses the fascia of the actual inn, whichever bank it occupies.
	var cottages := PackedVector3Array()
	for ridge in ridges:
		if absf(ridge.z - (inn.position.z - 15.0)) < 0.1:
			cottages.append(ridge)
		elif absf(ridge.z - (inn.position.z + 5.0)) < 0.1:
			cross(parent, inn.transform * Vector3(4.79, 7.9, 0), ridge, rng)
	if cottages.size() == 2:
		cross(parent, cottages[0], cottages[1], rng)


static func cross(parent: Node3D, start: Vector3, end: Vector3, rng: RandomNumberGenerator) -> Crow:
	var delta := end - start
	var yaw := atan2(delta.x, delta.z)
	var bird := Crow.new(rng.randf_range(0, 75.0), delta.rotated(Vector3.UP, -yaw), true)
	bird.position = start
	bird.rotation.y = yaw
	parent.add_child(bird, true)
	return bird


static func perch(parent: Node3D, p: Vector3, yaw: float, rng: RandomNumberGenerator,
		belfry := -1) -> Crow:
	var bird := Crow.new(rng.randf_range(0, 75.0), Vector3.ZERO, false, belfry)
	bird.position = p
	bird.rotation.y = yaw
	bird.scale = Vector3.ONE * rng.randf_range(1.0, 1.16)
	parent.add_child(bird, true)
	return bird
