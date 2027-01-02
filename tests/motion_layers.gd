extends "res://tests/armor_collection.gd"
## Follow points on the skinned heel and outsole through the actual cloth grid.

const G := Gear.ITEMS
const Cloth := Gear.Tailoring


func run() -> void:
	var long_cut := Cloth.LONG << Cloth.LENGTH_SHIFT
	var carrier := Node3D.new()
	root.add_child(carrier)
	for build in [["Female", 160, 0, 0, 0, 30], ["Male", 205, 100, 100, G.SteelPlate | G.SteelBoots, 120],
			["Female", 177, 24, 58, G.Cutthroat | G.CutthroatBoots, 60], ["Male", 175, 21, 86, G.Shirt | G.Shoes, 60]]:
		var model := Model.new("Rogue", {"gender": build[0], "height": build[1],
				"fat": build[2], "fit": build[3], "hair": "Ponytail"})
		carrier.add_child(model)
		model.human.wear(build[4] | G.Cape | G.Pants, long_cut)
		var shoe := model.human.outer_mesh("Shoes")
		cache_surface(shoe)
		var probes := {}
		for side in [-1, 1]:
			for point in [Vector3(112, 38, -24), Vector3(133, 34, -22), Vector3(108, 78, -21)]:
				point.x *= side
				var distance := extent(shoe.name, point, Vector3.BACK, "", 0)
				check(distance > 0.0, "Missing heel on " + shoe.name)
				if distance > 0.0:
					probes[point] = shoe
		var sole := shoe if not build[4] else model.human.skeleton.get_node("Shoes") as MeshInstance3D
		# The stacked outsole is a separate surface from the gaiter.
		cache_surface(sole, 3 if build[4] else 0)
		for point in [Vector3(-112, 16, -24), Vector3(112, 16, -24)]:
			if extent(sole.name, point, Vector3.BACK, "", 0) > 0:
				probes[point] = sole
		check(probes.size() == 8, "Sole missing on " + sole.name)
		var dt: float = 1.0 / build[5]
		var margin := INF
		var longest := 0.0
		var cloth := model.human.cloak
		for gait in [[0, 38], [1.35, 101], [3.4, 87], [6.5, 76], [8.58, 46], [0, 29], [0, 46], [0, 37]]:
			var speed: float = gait[0]
			var jump: bool = gait[1] == 46
			for i in roundi(gait[1] / (dt * 60.0)):
				var v := Vector3.FORWARD * speed
				if jump:
					v.y = 6.6 - 17.08 * i * dt
				carrier.position += v * dt
				model.animate_motion(speed, dt, jump, false, 1.0, false, 0, v)
				var pose := skin_pose(model)
				for origin in probes:
					var heel := sample(probes[origin], origin, Vector3.BACK, pose)[0]
					var gap := hem_clearance(cloth.points, heel)
					if is_finite(gap):
						margin = minf(margin, gap)
						measurements += 1
				for n in range(Cloak.COLS, Cloak.COUNT):
					var drop := cloth.points[n].distance_to(cloth.points[n - Cloak.COLS])
					longest = maxf(longest, drop)
		print(shoe.name, " ", build[0], " gap ", margin, ", longest edge ", longest)
		check(is_finite(margin) and margin > 0.004, "Heel crossed the cloak on " + shoe.name)
		check(longest < 0.23, "A lifted boot overstretched the hem")
		model.free()
	carrier.free()
	if not failed:
		print("PASS: %d skinned heel samples through walking, running, jumps and landings" % measurements)
	quit(1 if failed else 0)
