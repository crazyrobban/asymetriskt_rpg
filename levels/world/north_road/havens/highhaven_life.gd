extends RefCounted
## Locations relative to the market square, orchard, well and other seeded
## plots. Keep the centre line and the Amber Hart's threshold unoccupied.

const B := preload("res://levels/world/north_road/havens/buildings.gd")
const Harvest := preload("res://levels/world/north_road/havens/harvest.gd")
const Windlass := preload("res://levels/world/north_road/havens/windlass.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")


static func populate(q: Quarter, site: Dictionary) -> void:
	match q.kind:
		"market":
			# The stalls trade places independently of the inn.
			var stall: Vector3 = q.get_parent().get_node("Provisions").position - q.position
			var lane := signf(stall.x) * q.side
			q.errand(&"basket", [Vector2(1.82*lane, -16.3), Vector2(1.82*lane, 16.3),
					Vector2(2.07*lane, 23.55), Vector2(stall.x*q.side, 23.55),
					Vector2(1.89*lane, 22.42)], 1.31)
			q.errand(&"water", [Vector2(-1.96*lane, 22.41), Vector2(-1.96*lane, -17.58)], 1.18, 2.8)
			q.errand(&"walk", [Vector2(-4.52, 15.43), Vector2(-15.53, 15.43),
					Vector2(-20.26, 13.31), Vector2(-20.26, 23.4), Vector2(-16.98, 15.7)])
			q.errand(&"porter", [Vector2(5.31, 14.37), Vector2(19.34, 14.37)], 1.04)
			q.talk(-10.57, 18.75, -32)
			q.talk(10.73, 21.83, -18)
			q.station(&"sweep", -3.49, 1.45, -41)
			q.station(&"sweep", -4.54*lane, 22.36, 185)
			q.talk(3.91, -6.17, 7)
			q.station(&"cook", 7.13, -16.22, -47)
			q.station(&"sawyer", 18.91, -3.09, 142)
			q.station(&"cobbler", -4.09, -2.67, -90, 1.18)
			var seamstress := q.station(&"mend", 4.09, -2.67, 90, 1.18)
			B.detail(seamstress, preload("res://assets/havens/yarn.res"), "Yarn", Vector3(0.52, 0.56, 0), 0.0, 29)
		"orchard":
			q.errand(&"basket", [Vector2(3.63, -5.38), Vector2(3.63, 5.39)], 1.02)
			q.station(&"sweep", 6.35, 3.17, 25)
		"well":
			var well: Node3D = q.get_parent().get_node("VillageWell")
			var centre := absf(well.position.x - q.position.x)
			# Leave room for the pail and a full step around another traveller.
			var lane := centre - 3.17
			q.errand(&"water", [Vector2(lane, -4.47), Vector2(lane+0.05, -0.54), Vector2(lane-0.12, 4.81)])
			q.talk(11.04, 4.21, -54)
			var post := q.station(&"draw", centre - Windlass.CENTER.x,
					-q.side*Windlass.CENTER.z, 0 if q.side > 0 else 180)
			Windlass.install(post)
		"wheat":
			q.errand(&"walk", [Vector2(1.97, -25), Vector2(1.86, 24.36)])
		"guardhouse":
			q.station(&"guard", 5.54, -3.51, 108)
			q.station(&"sawyer", 6.72, 1.94, 55)
			q.errand(&"patrol", [Vector2(2.05, 24.5), Vector2(2.03, -24.5)], 1.09)

	for i in site.fields.size():
		_reap(q, site.fields[i], site.crops[i], q.kind == "wheat")


static func _reap(q: Quarter, field: Rect2, crop: String, collect: bool) -> void:
	# Fences close only the short ends of a field. Work from its open,
	# road-facing edge and keep both the tools and the sheaves off the lane.
	var far := signf(field.get_center().x-q.position.x)*q.side
	var edge := absf(field.get_center().x-q.position.x) - field.size.x*0.5
	var row := field.size.y*0.5 - 4.1
	var z := q.rng.randf_range(-4.65, 4.65)
	var load := &"flax" if crop == "Flax" else &"sheaf"
	q.station(&"rake" if load == &"flax" else &"reap", (edge - 0.146)*far, z, -124*far)
	if collect:
		q.station(&"rake", (edge-0.09)*far, -row, -57*far)
		q.errand(load, [Vector2((edge-1.84)*far, 1.44-row), Vector2((edge-1.76)*far, row)], 0.93, 5.43)
	for j in 3:
		var stook := B.plot(q, Harvest.TOOLS[load], (edge - 0.58)*far, z+1.93+0.31*j, 30*j, 35)
		stook.position.y = 0.427
		stook.rotation.x = 0.29*(1-j)
		stook.rotation.z = far * 0.21
