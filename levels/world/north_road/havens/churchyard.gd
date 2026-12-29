extends RefCounted
## Markers face the lane. Each row has its own gaps, ages and carved or
## makeshift memorials. Always leave the path from the doors to the road.

const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const B := preload("res://levels/world/north_road/havens/buildings.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const MOUND := preload("res://assets/havens/mound.res")
const STONE := preload("res://assets/havens/marker.res")
const HIGH := preload("res://assets/havens/memorial.res")
const WOOD := preload("res://assets/havens/waycross.res")
const FLOWERS := preload("res://assets/havens/wreath.res")
const TRIBUTE := preload("res://assets/havens/tribute.res")
const PARISH := ["Alva", "Asta", "Bjarne", "Dag", "Ebbe", "Embla", "Freja", "Gerda",
		"Gorm", "Gunnar", "Halvor", "Hedda", "Jorun", "Knut", "Lars", "Liv", "Magnhild",
		"Olav", "Otto", "Signe", "Stig", "Sune", "Tora", "Ylva"]
const COUNTRY := ["Arne", "Axel", "Bente", "Bodil", "Einar", "Ester", "Farald", "Folke",
		"Gunhild", "Helga", "Ivar", "Jarl", "Kari", "Leona", "Nils", "Oskar", "Ragnhild",
		"Rikard", "Sigrid", "Solveig", "Sven", "Tove", "Viggo", "Yrsa"]
const SPADE := preload("res://assets/havens/spade.res")


static func grave(q: Quarter, x: float, z: float, marker: ArrayMesh, fresh: bool) -> MeshInstance3D:
	var angle := -90.0 if marker == HIGH else q.rng.randf_range(-98.0, -82.0)
	var base := B.plot(q, marker, x, z, angle, 106.0)
	var radius := 0.146 if marker == WOOD else 0.376
	Craft.column(base, Vector3.ZERO, radius, 1.24, "Grave")
	if fresh:
		B.detail(base, MOUND, "Earth", Vector3(0, 0, 1.22), 0.0, 52)
	if marker == HIGH:
		Heraldry.inscription(base, "Eirik", Vector3(0, 0.68, 0.218), 0.369, 0.203, 0)
		var wreath := B.detail(base, FLOWERS, "Wreath", Vector3(0, 0.215, 1.074), 0, 24)
		Embers.flame(wreath, Vector3.UP*0.102, 0.084, 1.63)
	else:
		base.rotation.z = q.rng.randf_range(-0.122, 0.122)
		if fresh:
			# Keep the soil level even when a rough-hewn cross has tilted.
			base.get_node("Earth").transform = Transform3D(Basis.IDENTITY, Vector3.BACK*1.22) \
					.rotated(Vector3.BACK, -base.rotation.z)
	return base


static func _sexton(q: Quarter, x: float, z: float, yaw: float) -> void:
	var shift := q.station(&"sexton", x, z, yaw)
	var heap := B.detail(shift, MOUND, "Spoil", Vector3(-0.086, 0, -0.706), 90, 43)
	heap.scale = Vector3(0.613, 0.736, 0.411)


static func parish(q: Quarter) -> MeshInstance3D:
	q.station(&"mourner", 6.69, 4.96, -51.4, 1.02)
	var remembered := grave(q, 8.19, 3.91, HIGH, true)
	var perch := grave(q, 7.38, -3.48, WOOD, true)
	for x in [7.82, 11.6]:
		for z in [-9.14, -7.3, -5.59, -3.67, -1.96, 2.26, 4.12, 6.32, 8.04]:
			if x < 8.0 and z in [4.12, -3.67, -7.3, 6.32]:
				continue
			if x < 8.0 and z == -9.14:
				grave(q, x, z, WOOD, true)
				continue
			var stone := q.rng.randf() > 0.52
			grave(q, x+q.rng.randf_range(-0.17, 0.2), z+q.rng.randf_range(-0.1, 0.1),
					STONE if stone else WOOD, not stone or q.rng.randf() < 0.44)
	var tool := B.detail(remembered, SPADE, "Spade", Vector3(0.57, -0.07, 0.064), 12, 22)
	tool.rotation.z = 0.24
	_sexton(q, 6.37, -7.53, 0)
	_remember(q, PARISH)
	return perch


static func country(q: Quarter) -> MeshInstance3D:
	for col in 3:
		for j in range(-7, 8):
			if col == 0 and j >= 6:
				continue
			if j == 0 or q.rng.randf() < 0.21:
				continue
			var wood := col == 0 or q.rng.randf() < 0.46
			grave(q, 7.71 + 3.91*col + q.rng.randf_range(-0.32, 0.32),
					j*1.92 + q.rng.randf_range(-0.16, 0.16), WOOD if wood else STONE, wood)
	grave(q, 7.71, 13.44, WOOD, true)
	_sexton(q, 6.37, 11.83, 180)
	var marker := grave(q, 11.97, 0, WOOD, true)
	B.detail(marker, SPADE, "Spade", Vector3(0.36, -0.12, 0.14), -24, 23).rotation.z = 0.21
	_remember(q, COUNTRY)
	return marker


static func _remember(q: Quarter, register: Array) -> void:
	# Leave some makeshift markers blank. Keep this stream separate so
	# adding a name cannot move the tents, carts or other graves.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([q.rng.seed, "names"])
	var names := register.duplicate()
	var offerings := 0
	for grave_marker in q.get_children():
		if not grave_marker is MeshInstance3D or grave_marker.mesh not in [WOOD, STONE]:
			continue
		if names.is_empty() or rng.randf() < 0.33:
			continue
		var wood: bool = grave_marker.mesh == WOOD
		var p := Vector3(0, 0.677, 0.127) if wood else Vector3(0, 0.736, 0.126)
		var words: String = names.pop_at(rng.randi() % names.size())
		var label := Heraldry.inscription(grave_marker, words, p, 0.406 if wood else 0.369, 0.119, 0.0)
		label.rotation.z = deg_to_rad(6) if wood else 0.0
		label.modulate = Color("20100a" if wood else "d3c4b1")
		label.outline_size = 2 if wood else 6
		label.visibility_range_end = 12.0
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var earth := grave_marker.get_node_or_null("Earth") as MeshInstance3D
		if earth and offerings < 3 and rng.randf() < 0.34:
			var gift := B.detail(earth, TRIBUTE, "Poppies", Vector3(0, 0.209, -0.216), rng.randf_range(-18, 18), 21)
			Embers.flame(gift, Vector3.UP*0.138, 0.079, 1.36)
			offerings += 1
