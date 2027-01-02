extends SceneTree
## Inspect the sampled buffers directly, including on the headless renderer.

const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Route := Landscape.Route


func _initialize() -> void:
	for value in [681, 329244]:
		var plan := Route.new(value)
		for zone in [0, 1, 2, 3]:
			var land := Landscape.new(plan, zone)
			land._ground()
			land._outskirts()
			var tufts := Vector2i.ZERO
			var bushes := Vector2i.ZERO
			for tile in land._tiles:
				for pose in tile.poses:
					var p := pose.origin
					var offset := p.x - plan.road_x(p.z)
					if absf(offset) >= 70:
						tufts[int(offset > 0)] += 1
					if plan.reserved(p.x, p.z, 0.3) or plan.paving(p.x, p.z) > 0.08 \
							or plan.bank_distance(p.x, p.z) < 6.5 or plan.trail_distance(p.x, p.z) < 3.2:
						push_error("Grass inside a landmark, water or path at %s" % p)
						quit(1)
						return
			for bush: Vector4 in land._props.Shrub:
				var offset := bush.x - plan.road_x(bush.z)
				if absf(offset) >= 70 and not plan.reserved(bush.x, bush.z, 1.5):
					bushes[int(offset > 0)] += 1
			print("Outer tufts and shrubs ", zone, " ", tufts, " ", bushes)
			if mini(tufts.x, tufts.y) < 3000 or mini(bushes.x, bushes.y) < 25:
				push_error("Thin pasture in zone %d" % zone)
				quit(1)
				return
	print("PASS: outer farm vegetation on both banks across four areas and two seeds")
	quit()
