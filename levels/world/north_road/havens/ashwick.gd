extends RefCounted
## People still repair the first town on the far side of the pass.
## All positions are relative to the seeded road, including the side alleys.

const Care := preload("res://levels/world/north_road/havens/care.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const B := preload("res://levels/world/north_road/havens/buildings.gd")
const Roosts := preload("res://levels/world/north_road/havens/roosts.gd")
const Fort := preload("res://levels/world/north_road/havens/fortifications.gd")


static func populate(q: Quarter) -> void:
	match q.kind:
		"smithy":
			_square(q)
		"sawyard":
			_yard(q)
		"refuge":
			_camp(q)
		"abbey":
			_cloister(q)
		"kilns":
			_brickyard(q)


static func _checkpoint(q: Quarter) -> void:
	var gate := B.plot(q, preload("res://assets/havens/trestle_gate.res"), 0, 27.64, 0, 173)
	for s: int in [-1, 1]:
		Craft.column(gate, Vector3(4.32*s, 0, 0), 0.441, 5.79, "Upright")
		Fort.banner(gate, Vector3(3.43*s, 5.02, 0.69), 0, 1.17, Color("26534d"), 0.66)
		var front := s > 0
		var label := Heraldry.inscription(gate, "Ashwick", Vector3(0, 3.941, 0.12*s), 3.43, 0.872, 0 if front else PI)
		label.rotation.z = deg_to_rad(-s)
	Craft.solid(gate, Vector3(0, 4.36, 0), Vector3(5.36, 1.96, 0.27), "TradeSign")
	Roosts.perch(gate, Vector3(1.33, 5.349, 0), -0.57, q.rng)


static func _square(q: Quarter) -> void:
	var forge := B.lot(q, B.FORGE, 10.1, 3.68, -90)
	var smith := B.detail(forge, preload("res://assets/havens/guildsign.res"), "Trade", Vector3(0, 2.98, 3.41))
	Heraldry.inscription(smith, "Ashwick Forge", Vector3(0, 0, 0.107), 2.82, 0.52, 0)
	var guild := B.lot(q, B.GUILD, 10.33, -5.41, -90)
	var shell := B.lot(q, B.RUIN, 10.83, 12.62, -90)
	var embers := B.lot(q, B.RUIN, -11.12, -9.56, 90)
	var lodging := B.lot(q, B.TENEMENT, -10.44, 10.89, 90)
	B.lot(q, B.TENT, -9.29, -1.08, 83)
	B.lot(q, B.TENT, -15.44, -0.87, 87)
	B.cargo(q, B.SUPPLIES, 6.61, 0.052, -96)
	B.cargo(q, B.LOGS, 7.05, 7.64, -73)
	B.cargo(q, B.SUPPLIES, -6.68, 5.52, 69)
	B.cargo(q, B.HEAP, -5.77, -9.94, 52)
	B.cargo(q, B.HEAP, 6.24, -10.94, 91)
	B.cargo(q, B.BOARDS, -9.67, -16.22, 7)
	B.cargo(q, B.FIRE, 6.48, -14.56)
	B.lot(q, B.OAK, -6.71, -14.23, 0)
	B.cart(q, -5.45, 15.92, 14)
	B.cart(q, 4.92, -20.86, 157)
	for s: int in [-1, 1]:
		var north := q.rng.randf() < 0.5
		if s > 0: # The opposite lot is reserved for the tavern.
			B.lot(q, B.RUIN if north else B.TENEMENT, s*10.48, -26.91, -90*s)
		B.lot(q, B.GUILD if north else B.RUIN, s*10.54, 25.71, -90*s)
		B.lot(q, B.OAK, s*6.37, 31.7, 0)
		B.cargo(q, B.HEAP, s*5.73, 22.72, -90*s)
		# Each side yard can be on a different stage of reconstruction.
		for i in range(-2, 3):
			var x := s*q.rng.randf_range(21.86, 23.91)
			var z := i*11.74 + q.rng.randf_range(-0.74, 0.74)
			var face: ArrayMesh = [B.RUIN, B.TENEMENT, B.GUILD][q.rng.randi()%3]
			if i == 0:
				face = B.KILN if s == 1 else B.TENT
			B.lot(q, face, x, z, -90*s + q.rng.randf_range(-3.9, 3.9))
		for k in range(-2, 3):
			B.lot(q, B.OAK, s*q.rng.randf_range(29.0, 37.9), 13*k+q.rng.randf_range(-3, 3), 0)
	Roosts.cross(q, shell.transform * B.ridge(B.RUIN), lodging.transform * B.ridge(B.TENEMENT), q.rng)
	Roosts.cross(q, guild.transform * B.ridge(B.GUILD), embers.transform * B.ridge(B.RUIN), q.rng)
	q.station(&"smith", 6.81, 3.68, 90)
	q.station(&"cook", -5.81, -0.29, -88)
	q.station(&"sawyer", -5.33, -16.95, -79)
	q.station(&"guard", -3.61, 24.44, 224)
	q.station(&"sweep", 5.73, -4.18, 68)
	q.talk(-4.83, 9.31, -8)
	q.talk(13.17, -16.11, -43)
	q.errand(&"water", [Vector2(-1.74, 15.67), Vector2(-1.76, -0.42), Vector2(-1.81, -24.21)], 1.02)
	q.errand(&"porter", [Vector2(1.82, -16.42),Vector2(1.86, 7.8),Vector2(4.48, 7.9),
			Vector2(1.76, 9.78),Vector2(1.82, 25.57)], 1.17)
	q.errand(&"walk", [Vector2(16.33, 16.95),Vector2(16.29, -22.45)], 1.27)
	q.errand(&"basket", [Vector2(-4.1, 19.96),Vector2(-15.38, 19.93)], 1.21)
	q.errand(&"patrol", [Vector2(4.41, 18.51),Vector2(15.52, 18.43)], 0.94)
	_checkpoint(q)


static func _yard(q: Quarter) -> void:
	B.lot(q, B.TENEMENT, 12.17, 0.0, -89)
	B.lot(q, B.RUIN, -11.41, -7.43, 97)
	for i in range(3):
		B.cargo(q, B.LOGS, -6.21-i*3.47, 5.54, q.rng.randf_range(-9, 9))
		B.cargo(q, B.BOARDS, 6.17+i*3.8, -8.13, 4.1)
	B.cargo(q, B.BOARDS, 6.57, 6.57, -78)
	B.cart(q, 5.07, 13.41, 22)
	B.lot(q, B.OAK, -7.36, -14.82, 0)
	q.station(&"sawyer", 5.81, 0.11, 104)
	q.station(&"sawyer", -5.94, -0.04, -78)
	q.errand(&"porter", [Vector2(2.08, -8.23),Vector2(2.05, 10.61)])
	q.talk(6.51, -5.25, 12)


static func _camp(q: Quarter) -> void:
	B.lot(q, B.TENEMENT, -12.41, 6.99, 90)
	B.cart(q, -5.43, 5.1, -8)
	for i in range(-1, 2):
		B.lot(q, B.TENT, Quarter.Route.VISITS.refuge+i*0.51, i*7.63, -87+i*7)
		B.lot(q, B.TENT, 17.42+i*0.48, i*7.64, -90)
	B.lot(q, B.TENT, -11.02, -4.17, 116)
	B.lot(q, B.OAK, -6.34, -9.3, 0)
	B.cargo(q, B.FIRE, 5.8, -6.21)
	B.cargo(q, B.SUPPLIES, 5.78, 2.85, -88)
	B.cargo(q, B.SUPPLIES, -9.49, 0.63)
	q.station(&"cook", 5.71, 0, 79)
	q.talk(5.72, 8.85, 22)
	q.errand(&"water", [Vector2(-1.65, 15.82), Vector2(-1.76,-4.05), Vector2(-5.4,-3.9), Vector2(-2.01,-5.69)])
	q.errand(&"basket", [Vector2(1.78, -15.91),Vector2(1.79, 10.45)], 0.94)
	q.station(&"sweep", -5.2, -1.42, -70)
	Care.rest(q.station(&"warm", 6.27, -4.88, 19.5, 1.14))
	Care.rest(q.station(&"supper", 6.18, -7.63, 165, 1.14))


static func _brickyard(q: Quarter) -> void:
	B.lot(q, B.TENEMENT, -11.94, 1.32, 90)
	B.cargo(q, B.HEAP, -6.33, -4.73)
	B.lot(q, B.RUIN, 10.49, -12.76, -89)
	B.cart(q, -6.2, 6.77, 12)
	for i in range(2):
		B.lot(q, B.KILN, Quarter.Route.VISITS.kilns, -3.48+7*i, -91)
		B.cargo(q, B.LOGS, 14.19, -4.09+i*7.9, -74)
	B.lot(q, B.OAK, -7.18, -9.02, 0)
	B.cargo(q, B.HEAP, 7.12, 9.25, 62)
	q.errand(&"porter", [Vector2(4.44, -4.09), Vector2(4.39, 4.21)], 0.88)
	q.errand(&"walk", [Vector2(-2.01,-20.4),Vector2(-2.1,20.55)])
	q.station(&"sweep", -6.53, 1.03, -55)


static func _cloister(q: Quarter) -> void:
	Fort.abbey(q, Quarter.Route.VISITS.abbey, 0, -90)
	B.lot(q, B.RUIN, -11.18, -4.45, 91)
	B.lot(q, B.OAK, -6.55, 5.13, 0)
	B.lot(q, B.OAK, 6.23, -8.85, 0)
	B.cargo(q, B.HEAP, -5.3, -0.17, 73)
	B.cargo(q, B.FIRE, -4.83, 7.91)
	B.cargo(q, B.SUPPLIES, 6.12, 7.5, 31)
	q.station(&"guard", 5.06, 3.38, 132)
	q.errand(&"patrol", [Vector2(1.83, -16.72), Vector2(1.88, 17.39)], 0.96)
