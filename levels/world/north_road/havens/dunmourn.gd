extends RefCounted
## The southern and northern gatehouses share one sightline. Incoming
## wounded are on one side of the road, the churchyard on the other.

const Budget := preload("res://levels/world/build_budget.gd")
const Aftermath := preload("res://levels/world/north_road/havens/aftermath.gd")
const Churchyard := preload("res://levels/world/north_road/havens/churchyard.gd")
const Care := preload("res://levels/world/north_road/havens/care.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const B := preload("res://levels/world/north_road/havens/buildings.gd")
const Lookout := preload("res://levels/rooftops/lookout.gd")
const Fort := preload("res://levels/world/north_road/havens/fortifications.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")


static func populate(q: Quarter, budget: Budget) -> void:
	match q.kind:
		"citadel":
			Fort.enclose(q)
			await budget.pause()
			Lookout.build(q)
			await budget.pause()
			_parish(q)
		"pickets":
			_barricades(q)
		"infirmary":
			_field_hospital(q)
		"burial":
			_graveyard(q)
		"pyres":
			_fires(q)


static func _parish(q: Quarter) -> void:
	Fort.abbey(q, 22.14, 0, -90)
	B.lot(q, B.OAK, 6.99, -10.97, 0)
	B.lot(q, B.OAK, 11.61, 10.02, 0)
	B.lot(q, B.OAK, 13.36, -4.66, 0)
	B.lot(q, B.TENT, -10.33, -0.83, 92)
	B.lot(q, B.TENT, -10.96, -8.67, 87)
	B.cargo(q, B.SUPPLIES, -7.46, 2.67, 93)
	B.cargo(q, B.FIRE, -4.74, -7.73)
	B.lot(q, B.RUIN, -11.54, 9.16, 97)
	B.lot(q, B.OAK, -6.33, 13.99, 0)
	B.lot(q, B.OAK, -7.95, -14.77, 0)
	var cross := Churchyard.parish(q)
	var dead := Aftermath.new(q)
	var wagon := dead.cart(-4.68, 7.08, -6.0, 0)
	var arrival := dead.cart(5.35, 18.19, 186, 1)
	dead.cart(-5.23, -16.85, 193, 2)
	dead.roadside(Aftermath.VETERAN, -4.36, 3.88, 34, wagon, Vector3(1.05, 1.267, -1.39))
	dead.roadside(Aftermath.OUTRIDER, 4.29, -3.42, -139, cross, Vector3(0, 1.39, 0))
	dead.roadside(Aftermath.WATCH, 4.81, 13.26, 38, arrival, Vector3(-1.05, 1.267, 1.37))
	dead.roadside(Aftermath.LEVY, -4.33, 11.34, -112)
	dead.roadside(Aftermath.WATCH, -5.26, -11.88, 137)
	dead.litter(4.44, -7.49, -32)
	dead.litter(6.11, 9.91, 23)
	dead.litter(-7.96, 18.48, 11, Aftermath.VETERAN)
	for s: int in [-1, 1]:
		var north := q.rng.randf() > 0.62
		B.lot(q, B.GUILD if north else B.RUIN, 10.51, 26.41*s, -90)
		if s > 0: # The opposite lot is reserved for the tavern.
			B.lot(q, B.TENEMENT if north else B.RUIN, -11.27, 24.7*s, 90)
		B.lot(q, B.TENEMENT, 12.32, 15.26*s, -90)
		B.cargo(q, B.HEAP, 6.13, s*26.97, 84)
		if s > 0:
			B.cargo(q, B.HEAP, -5.89, s*22.87, 67)
		for j in [-1, 1]:
			var x := 23.61*s + q.rng.randf_range(-0.88, 0.85)
			var model := B.RUIN if q.rng.randf() < 0.64 else B.GUILD
			B.lot(q, model, x, 26.72*j, 0 if j < 0 else 180)
			B.lot(q, B.TENT if j > 0 else B.RUIN, x, 14.38*j, -90*s)
			B.cargo(q, B.HEAP, 18.28*s, j*22.44, 37)
		Fort.brazier(q, q.point(4.09*s, -32.3))
		# Leave a shoulder camera's width on the turn toward the loading bay.
		Fort.brazier(q, q.point(4.38*s, 30.45))
	B.lot(q, B.KILN, -22.68, 6.54, 90)
	B.lot(q, B.RUIN, -22.68, -3.76, 91)
	B.cargo(q, B.HURDLES, -5.83, 29.69, -11)
	B.cargo(q, B.HURDLES, 6.02, -21.4, 117)
	B.cargo(q, B.HEAP, -12.64, 15.21)
	B.cargo(q, B.HEAP, 23.84, 19.65)
	B.cargo(q, B.HEAP, -30, -0.69, 73)
	Care.seat(q, -6.31, 0.006, -93, true)
	Care.seat(q, -6.97, -9.01, -73)
	q.errand(&"limp", [Vector2(-3.13, -22.74), Vector2(-3.13, -6.28)], 0.724, 5.84)
	q.station(&"guard", -3.8, -23.1, -109)
	q.station(&"guard", 5.32, 22.51, 114)
	q.station(&"guard", 12.98, 1.41, 88)
	q.errand(&"patrol", [Vector2(1.86, 34.18),Vector2(1.78,-33.5)], 1.21, 3.91)
	q.errand(&"patrol", [Vector2(-16.88, 18.73),Vector2(-16.74,-20.3)], 0.91)
	q.errand(&"water", [Vector2(-1.99, -18.3),Vector2(-2.01,-1.84),Vector2(-5.41,-1.77),
			Vector2(-2.1, -3.12)], 0.91)
	q.errand(&"porter", [Vector2(27.5, 8.86), Vector2(17.34, 8.91)], 0.84, 3.45)


static func _barricades(q: Quarter) -> void:
	for s: int in [-1, 1]:
		for i in 4:
			B.cargo(q, B.HURDLES, s*(5.32+i*3.86), 2.14+i*1.1, s*162)
		B.lot(q, B.OAK, 4.77*s, -12.4, 0)
		B.cargo(q, B.HEAP, 8.46*s, 8.21, 40*s)
		q.station(&"guard", 3.21*s, 4.78, s*161)
		Fort.brazier(q, q.point(5.2*s, 4.62))
	B.lot(q, B.TENT, 8.51, -5.61, -91)
	B.lot(q, B.RUIN, -11.51, -6.97, 77)
	var dead := Aftermath.new(q)
	var entrance := dead.cart(-6.77, 13.34, 37, 3)
	dead.roadside(Aftermath.LEVY, -4.4, 10.36, 62, entrance, Vector3(1.05, 1.267, -1.39))
	dead.roadside(Aftermath.OUTRIDER, 5.21, 14.16, -71)
	dead.litter(-4.16, -6.54, 6)
	q.errand(&"patrol", [Vector2(-1.84, -15.67),Vector2(-1.87, 18.65)])


static func _field_hospital(q: Quarter) -> void:
	for s: int in [-1, 1]:
		for j in range(-1, 2):
			B.lot(q, B.TENT, s*Quarter.Route.VISITS.infirmary, 7.72*j, -90*s + q.rng.randf_range(-6, 6))
		B.lot(q, B.OAK, s*6.66, 11.56, 0)
		B.cargo(q, B.SUPPLIES, 5.63*s, -5.13, s*95)
	var dead := Aftermath.new(q)
	dead.cart(5.38, -12.72, 196, 4)
	dead.litter(-6.29, -9.54, 26, Aftermath.WATCH)
	dead.litter(-4.33, -10.21, 21)
	dead.litter(6.63, 8.64, -11, Aftermath.VETERAN)
	B.cargo(q, B.FIRE, 5.43, 4.93)
	B.cargo(q, B.FIRE, -5.13, -1.57)
	Care.seat(q, 6.43, 0.82, 103, true)
	Care.seat(q, -7.27, -6.92, -83, true)
	Care.seat(q, -7.81, -0.15, -78)
	Care.seat(q, 7.72, 6.8, 132)
	q.errand(&"limp", [Vector2(-2.27, -11.54), Vector2(-2.28, 12.21)], 0.65, 6.76)
	q.station(&"guard", -5.26, 10.12, -112)
	q.station(&"cook", -5.97, 4.86, -91)
	q.errand(&"water", [Vector2(1.82, -16.5),Vector2(1.85, 11.62)], 0.9)


static func _graveyard(q: Quarter) -> void:
	for s: int in [-1, 1]:
		B.lot(q, B.OAK, 10.59, s*16.36, 0)
		B.lot(q, B.OAK, -6.11, s*12.42, 0)
		B.lot(q, B.OAK, 17.43, s*10.51, 0)
		B.cargo(q, B.HURDLES, 6.3, s*16.79, 0)
	B.lot(q, B.RUIN, -12.37, 5.13, 97)
	var marker := Churchyard.country(q)
	var dead := Aftermath.new(q)
	var cart := dead.cart(-5.42, -4.64, -16, 5)
	dead.roadside(Aftermath.WATCH, 6.18, 0.02, 25, marker, Vector3(0, 1.39, 0))
	dead.roadside(Aftermath.VETERAN, -4.66, 0.87, 186, cart, Vector3(-1.05, 1.267, 1.37))
	dead.litter(-5.23, 8.22, 14)
	dead.litter(-3.87, 8.26, 7)
	B.cargo(q, B.HEAP, -6.6, 4.7, 86)
	q.errand(&"walk", [Vector2(2.17, 15.67),Vector2(2.01, -16.72)], 0.69, 5.66)


static func _fires(q: Quarter) -> void:
	for s: int in [-1, 1]:
		for i in range(-1, 2):
			var x := s*q.rng.randf_range(6.32, 11.33)
			B.cargo(q, B.LOGS, x, i*6.36, q.rng.randf_range(-15, 15))
			Embers.flame(q, q.point(x, i*6.36, 1.17), 2.51)
			Embers.plume(q, q.point(x, i*6.36, 1.73), 3.44, q.rng.randf_range(14.86, 22.61))
			B.lot(q, B.OAK, 18.55*s, 8.17*i, 0)
		B.cargo(q, B.HEAP, 6.72*s, -12.85)
	var dead := Aftermath.new(q)
	var last := dead.cart(-5.57, 14.46, 21, 6)
	dead.roadside(Aftermath.OUTRIDER, -5.09, 19.45, 70, last, Vector3(1.05, 1.267, 1.37))
	for s in [-1, 1]:
		dead.litter(s*10.47, 13.42, 73)
		dead.litter(s*10.18, 15.07, 81)
	q.station(&"guard", 4.26, 13.09, 122)
	q.errand(&"porter", [Vector2(-3.74, 10.08),Vector2(-3.71, -9.83)], 0.83, 4.18)
	# A clear loop around the three pyres on the far side of the funeral road.
	q.procession([Vector2(3.21, -9.61), Vector2(14.47, -9.61),
			Vector2(14.47, 9.59), Vector2(3.21, 9.59)])
