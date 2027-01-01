extends "res://tests/cloak.gd"
## Compare cuts on the same tall and short rigs. Include the same gust,
## the actual ground plane and the stowed blade envelope.

const Cloth := Gear.Tailoring


func run() -> void:
	for gender in ["Female", "Male"]:
		for v in [0, 100]:
			var actor := Model.new("Rogue", {"height": 160 if v == 0 else 205,
					"gender": gender, "fat": v, "fit": v})
			root.add_child(actor)
			var sway := []
			for cut in 3:
				sway.append(measure(actor, cut))
			print(gender, " ", actor.appearance.height, " cm, hem shifts ", sway)
			check(sway[Cloth.LONG] < 0.008, "Train too light in the wind")
			for cut in [Cloth.SHORT, Cloth.MEDIUM]:
				check(sway[cut] > 0.006 and sway[cut] < 0.13 and sway[cut] > 1.7 * sway[Cloth.LONG],
						"Shorter cape too stiff or too light")
			for cut in [Cloth.SHORT, Cloth.LONG]:
				for weapon in [G.Greatsword, G.Greataxe]:
					check_carry(actor, weapon, cut << Cloth.LENGTH_SHIFT)
			actor.free()
	if not failed:
		print("PASS: three proportional cuts, trailing hem, wind response, sloping ground and heavy weapons")
	quit(1 if failed else 0)


func measure(actor: Model, cut: int) -> float:
	var human := actor.human
	human.wear(Gear.CLOTHES, cut << Cloth.LENGTH_SHIFT)
	var cloth := human.cloak
	var rig := human.skeleton
	for tick in 155:
		actor.animate_motion(0, STEP, false, false)
	var hem := cloth.points[HEM]
	var ground := rig.to_global(hem).y
	match cut:
		Cloth.SHORT:
			check(hem.y > 0.61 and hem.y < 0.78, "Short hem missed the thighs")
		Cloth.MEDIUM:
			check(hem.y > 0.24 and hem.y < 0.41, "Medium hem missed the calves")
		Cloth.LONG:
			check(ground > 0.005 and ground < 0.035 and hem.z > 0.37, "Train above or through floor")
	var air := Vector3.RIGHT * cloth.wind_response
	var wind := 0.0
	for tick in 114:
		cloth._step(cloth._contact.torso, Transform3D.IDENTITY, air, ground / human.scale.y if cut == Cloth.LONG else 0.04)
		wind = maxf(wind, absf(cloth.points[HEM].x - hem.x))
	cloth.reset()
	for tick in 90:
		var normal := Vector3(0, 1, 0.24 * sin(tick * 0.09)).normalized()
		actor.animate_motion(3.0, STEP, false, tick > 67, 1.0, false, 0, Vector3.ZERO, null, normal)
		for index in range(Cloak.COLS, Cloak.COUNT):
			var point := cloth.points[index]
			check(point.is_finite() and point.distance_to(cloth.points[index - Cloak.COLS]) < 0.23,
					"Overstretched cloak on slope")
			check(normal.dot(rig.to_global(point)) > 0.004, "Cloak through hillside")
	return wind
