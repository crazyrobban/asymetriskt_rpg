extends RefCounted
## Low fragments collect along the wall line. Single batched meshes, no
## rigid objects or additional contact points to catch feet or the camera.

const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const Debris := preload("res://levels/world/geometry.gd")
const Plots := preload("res://levels/world/north_road/havens/plots.gd")
const RUBBLE := [Color("834030"), Color("563d33"), Color("9b8374"), Color("51473f")]


static func scatter(q: Quarter) -> void:
	var central := q.kind in Plots.CENTERS
	var extent := Plots.extent(q.kind)
	var n := 59 if central else 18
	var r := q.rng
	var mass := Debris.new()
	for i in n:
		var s := -1 if i%2 else 1
		var point := q.point(r.randf_range(3.41, 7.15)*s, r.randf_range(-extent.y, extent.y)*0.77)
		var wreck := i % 4 == 0
		if wreck:
			mass.box(point + Vector3.UP*0.016, Vector3(0.103, 0.049, r.randf_range(0.71, 1.47)),
					Color("482f24"), Basis(Vector3.UP, r.randf_range(-1.27, 1.27)))
		for j in (9 if wreck else 6):
			var p := point + Vector3(r.randf_range(-1.13, 1.13), 0.007, r.randf_range(-1.25, 1.25))
			var span := r.randf_range(0.021, 0.13) * (1.25 if wreck else 0.61)
			var tint: Color = RUBBLE[r.randi()%4].darkened(r.randf_range(0.0, 0.37))
			var basis := Basis(Vector3.UP, r.randf_range(-PI, PI)) * Basis(Vector3.RIGHT, r.randf_range(-0.2, 0.2))
			mass.box(p, Vector3(1.7, 0.741, 0.84) * span, tint, basis)
	var rocks := mass.place(q, "Chips")
	rocks.visibility_range_end = 48.0
	rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.use_custom_data = true
	var sprite := QuadMesh.new()
	var ash := ShaderMaterial.new()
	ash.shader = preload("res://assets/havens/ash.gdshader")
	sprite.material = ash
	flakes.mesh = sprite
	flakes.instance_count = n * (24 if q.hardship == 2 else 14)
	for i in flakes.instance_count:
		var p := q.point(r.randf_range(-19.1, 21.3), r.randf_range(-extent.y, extent.y)*0.89)
		p += Vector3(-6, 0, 3.2)
		flakes.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		flakes.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), 0.0))
	var drift := MultiMeshInstance3D.new()
	drift.name = "Cinders"
	drift.multimesh = flakes
	drift.visibility_range_end = 86.0
	drift.extra_cull_margin = 15
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.add_child(drift)
