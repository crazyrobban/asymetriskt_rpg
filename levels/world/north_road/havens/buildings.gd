extends RefCounted
## Street-facing models, footprints, chimneys and perches. Attach details in
## building space after choosing the lot, so yaw, size and choice stay together.

const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const Roosts := preload("res://levels/world/north_road/havens/roosts.gd")
const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const FINISH := preload("res://assets/tavern/finish.tres")
const TENEMENT := preload("res://assets/havens/tenement.res")
const GUILD := preload("res://assets/havens/guildhall.res")
const RUIN := preload("res://assets/havens/shell.res")
const FORGE := preload("res://assets/havens/ironworks.res")
const KILN := preload("res://assets/havens/kiln.res")
const OAK := preload("res://assets/havens/burnt_oak.res")
const TENT := preload("res://assets/havens/marquee.res")
const WAGON := preload("res://assets/havens/wagon.res")
const FIRE := preload("res://assets/havens/firepit.res")
const HURDLES := preload("res://assets/havens/hurdles.res")
const SUPPLIES := preload("res://assets/havens/supplies.res")
const LOGS := preload("res://assets/havens/logpile.res")
const BOARDS := preload("res://assets/havens/board_stack.res")
const HEAP := preload("res://assets/havens/ruin_heap.res")


static func detail(parent: Node3D, model: ArrayMesh, label: String, p: Vector3,
		angle := 0.0, reach := 86.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = model
	part.material_override = FINISH
	part.lod_bias = 0.37
	part.position = p
	part.rotation.y = deg_to_rad(angle)
	part.visibility_range_end = reach
	part.visibility_range_end_margin = 5.0
	parent.add_child(part, true)
	# The sun samples four cascades. Reuse the coarser authored LODs in
	# shadow maps without losing window carvings or spokes in the colour pass.
	if model.surface_get_array_index_len(0) >= 6500:
		var shade := MeshInstance3D.new()
		shade.name = "Silhouette"
		shade.mesh = model
		shade.lod_bias = 0.018 if reach > 130.0 else 0.034
		shade.visibility_range_end = reach
		shade.visibility_range_end_margin = part.visibility_range_end_margin
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(shade)
	return part


static func plot(q: Quarter, model: ArrayMesh, x: float, z: float, yaw: float,
		reach := 125.0) -> MeshInstance3D:
	var label := model.resource_path.get_file().get_basename().capitalize().replace(" ", "")
	return detail(q, model, label, q.point(x, z), yaw*q.side, reach)


static func lot(q: Quarter, model: ArrayMesh, x: float, z: float, yaw: float) -> MeshInstance3D:
	var home := plot(q, model, x, z, yaw, 279)
	if model == FORGE:
		Craft.roof(home, Vector3(0, 3.18, 0.415), 3.373, 1.53, 5.806)
		Craft.solid(home, Vector3(0, 6.28, -0.16), Vector3(0.93, 4.45, 0.93), "Chimney")
		Craft.solid(home, Vector3(0, 1.53, -0.02), Vector3(5.64, 3.13, 4.12), "Foundry")
		for s in [-1, 1]:
			Craft.solid(home, Vector3(s*1.577, 3.57, -1.848), Vector3(0.93, 3.30, 0.93), "Chimney")
			Craft.column(home, Vector3(2.83*s, 0, 2.85), 0.18, 3.12, "Pillar")
		Embers.plume(home, Vector3(0, 8.44, -0.16), 1.93, 16.8)
		Embers.flame(home, Vector3(0, 1.071, 1.57), 0.87)
		Roosts.perch(home, Vector3(0, 4.753, 2.58), 0.43, q.rng)
	elif model == KILN:
		Craft.column(home, Vector3.ZERO, 2.2, 4.41, "Kiln")
		Embers.plume(home, Vector3.UP*4.44, 2.31, q.rng.randf_range(12.1, 19.2))
		Embers.flame(home, Vector3(0, 0.022, 2.49), 0.58)
	elif model == TENT:
		Craft.roof(home, Vector3.UP * 1.82, 2.246, 1.32, 4.7, false, 0.095)
		Embers.lamp(home, Vector3(0, 2.44, 2.381), 4.72, 1.12)
		for s in [-1, 1]:
			Craft.solid(home, Vector3(s*1.83, 1.0, 0), Vector3(0.65, 2.21, 4.61), "Canvas")
		Craft.solid(home, Vector3(0, 1.49, -2.29), Vector3(4.14, 3.21, 0.14), "Wall")
	elif model == OAK:
		home.rotation.y = q.rng.randf_range(-PI, PI)
		home.scale = Vector3.ONE*q.rng.randf_range(0.71, 1.29)
		Craft.column(home, Vector3.ZERO, 0.61, 3.26, "Trunk")
	else:
		var tall := model == GUILD
		var wreck := model == RUIN
		var wall := 8.67 if tall else 5.91
		Craft.solid(home, Vector3.UP*(wall*0.5), Vector3(7.43, wall, 7.43), "Walls")
		if not wreck:
			Craft.roof(home, Vector3.UP * wall, 4.36 if tall else 4.245,
					ridge(model).y - wall, 8.66 if tall else 8.424)
			Craft.gable(home, Vector3.UP * wall, 3.73 if tall else 3.62,
					ridge(model).y - wall - 0.16, 7.63 if tall else 7.39)
			Craft.solid(home, Vector3(2.06, wall + 2.31, -1.743), Vector3(0.79, 4.68, 0.79), "Chimney")
		else:
			# The burnt-out shell has only a ridge beam and exposed rafters.
			Craft.solid(home, Vector3.UP * 8.431, Vector3(0.21, 0.21, 7.43), "Ridge")
		if wreck:
			Craft.solid(home, Vector3(0, 0.34, 3.94), Vector3(6.99, 0.72, 1.12), "Collapse")
			if q.rng.randf() < 0.51:
				Embers.flame(home, Vector3(-1.55, 3.5, 0.5), 1.89)
				Embers.plume(home, Vector3(-1.55, 4.35, 0.5), 3.2, 17.68)
		elif tall:
			for s in [-1, 1]:
				Craft.column(home, Vector3(s*2.53, 0, 3.94), 0.426, 3.31, "Stone")
		if q.rng.randf() < 0.76:
			var perch := ridge(model) + Vector3.BACK*q.rng.randf_range(2.1, 3.39)
			Roosts.perch(home, perch, q.rng.randf_range(-1.4, 1.4), q.rng)
	return home


static func ridge(model: ArrayMesh) -> Vector3:
	return Vector3.UP * (8.532 if model == RUIN else (12.689 if model == GUILD else 9.219))


static func cart(q: Quarter, x: float, z: float, yaw: float) -> MeshInstance3D:
	var base := plot(q, WAGON, x, z, yaw)
	Craft.solid(base, Vector3(0, 0.55, 0), Vector3(2.39, 1.16, 3.03), "Cart")
	Craft.solid(base, Vector3(0, 0.667, 2.16), Vector3(1.13, 0.25, 1.39), "Shafts")
	return base


static func cargo(q: Quarter, model: ArrayMesh, x: float, z: float, yaw := 0.0) -> MeshInstance3D:
	var load := plot(q, model, x, z, yaw)
	if model == SUPPLIES:
		Craft.solid(load, Vector3(0.408, 0.377, 0), Vector3(2.05, 0.76, 0.96), "Sacks")
	elif model == HEAP:
		Craft.solid(load, Vector3.UP*0.213, Vector3(2.45, 0.468, 1.52), "Stones")
	elif model == HURDLES:
		Craft.solid(load, Vector3(0, 0.94, 0.126), Vector3(3.21, 1.85, 0.5), "Stakes")
	elif model == LOGS:
		Craft.solid(load, Vector3.UP*0.61, Vector3(1.94, 1.27, 2.67), "Timber")
	elif model == BOARDS:
		Craft.solid(load, Vector3.UP*0.553, Vector3(3.41, 1.174, 1.22), "Planks")
	elif model == FIRE:
		Craft.column(load, Vector3.ZERO, 0.569, 0.248, "Coals")
		Embers.flame(load, Vector3.UP*0.116, 0.745)
		Sounds.ambience(load, Sounds.FIRE, 0.42)
		Embers.plume(load, Vector3.UP*0.51, 0.73, 4.9)
	return load
