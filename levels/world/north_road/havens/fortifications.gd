extends RefCounted
## Two open portals straddle a continuous 70 by 76 m enclosure. The
## carriageway and its camera corridor stay clear on either street plan.

const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const B := preload("res://levels/world/north_road/havens/buildings.gd")
const Nave := preload("res://levels/world/north_road/nave.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const Roosts := preload("res://levels/world/north_road/havens/roosts.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const CURTAIN := preload("res://assets/havens/rampart.res")
const KEEP := preload("res://assets/havens/barbican.res")
const TOWER := preload("res://assets/havens/bastion.res")
const GATE := preload("res://assets/havens/portcullis.res")
const IRON := preload("res://assets/havens/brazier.res")
const PLATE := preload("res://assets/havens/crest.res")
const PRIORY := preload("res://assets/havens/priory.res")
const HUE := Color("791d28")
const RUN := 12.64
const REACH := 35.1
const END := RUN*3.0
const OUTER := REACH - RUN*2.0


static func banner(parent: Node3D, p: Vector3, yaw: float, width: float, dye: Color, damage := 1.0) -> void:
	var flag := PlaneMesh.new()
	flag.orientation = PlaneMesh.FACE_Z
	flag.size = Vector2(width, width*2.15)
	flag.subdivide_width = 16
	flag.subdivide_depth = 10
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://assets/havens/standard.gdshader")
	ink.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	ink.set_shader_parameter("dye", dye)
	ink.set_shader_parameter("phase", fposmod(2.73*p.x + p.z + yaw, 12.2))
	ink.set_shader_parameter("torn", damage)
	flag.material = ink
	var cloth := MeshInstance3D.new()
	cloth.name = "Standard"
	cloth.position = p - Vector3.UP*width*1.075
	cloth.rotation.y = deg_to_rad(yaw)
	cloth.extra_cull_margin = 0.6
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.visibility_range_end = 144
	cloth.mesh = flag
	parent.add_child(cloth, true)
	var hardware := Craft.new()
	var frame := Basis(Vector3.UP, cloth.rotation.y)
	hardware.box(p, Vector3(width + 0.37, 0.091, 0.09), Craft.OAK, frame)
	for s: int in [-1, 1]:
		var end := p + frame.x*(width*0.5+0.12)*s
		hardware.beam(end, end - frame.z*0.74, 0.073, Craft.IRON)
		hardware.crown(end, Vector3.ONE*0.102, Craft.BRASS, false)
	var rod := hardware.place(parent, "Flagstaff")
	rod.visibility_range_end = 144


static func abbey(q: Quarter, x: float, z: float, yaw: float) -> void:
	var church := B.plot(q, PRIORY, x, z, yaw, 342)
	q.belfry(church)
	var hue := HUE if q.hardship == 2 else Color("315253")
	Nave.new().build(church, hue)
	Craft.roof(church, Vector3.UP * 8.28, 4.84, 4.34, 13.21)
	Craft.gable(church, Vector3.UP * 8.18, 4.65, 4.18, 13.17)
	Craft.column(church, Vector3(0, 8.2, -3.071), 2.52, 6.6, "Belfry")
	for s: int in [-1, 1]:
		for i in range(-1, 3):
			Craft.column(church, Vector3(4.81*s, 0, (i-0.5)*3.69), 0.78, 7.69, "Buttress")
		Craft.column(church, Vector3(s*3.69, 0, 6.78), 0.659, 7.69, "Pillar")
		banner(church, Vector3(s*2.47, 7.96, 6.88), 0, 1.56, hue, 0.47*q.hardship)
	for i in 3:
		Roosts.perch(church, Vector3(0, 12.65, 5.97 - i*0.839), 0.0, q.rng, i)


static func brazier(parent: Node3D, p: Vector3) -> void:
	var bowl := B.detail(parent, IRON, "Brazier", p)
	Craft.column(bowl, Vector3.ZERO, 0.31, 1.64, "Tripod")
	Embers.flame(bowl, Vector3.UP*1.56, 0.75)


static func enclose(q: Quarter) -> void:
	for s: int in [-1, 1]:
		_portal(q, s)
		for j in 6:
			B.plot(q, CURTAIN, REACH*s, (j-2.5)*RUN, 90*s, 279)
		Craft.solid(q, q.point(REACH*s, 0, 3.84), Vector3(4.13, 7.68, 2.0*END), "SideWall")
		for t: int in [-1, 1]:
			for j in 2:
				B.plot(q, CURTAIN, s*(OUTER+RUN*(j+0.5)), END*t, 0 if t>0 else 180, 279)
			Craft.solid(q, q.point(s*(OUTER+RUN), END*t, 3.84), Vector3(2*RUN, 7.68, 4.13), "EndWall")
			_tower(q, REACH*s, END*t, false)
		_tower(q, REACH*s, 0, q.rng.randf() > 0.51)
		for z in [-22.3, 22.3]:
			banner(q, q.point(32.71*s, z, 7.13), -90*s*q.side, 1.7, HUE)
	# Corresponding merlons on the inward face of each gatehouse.
	for x in [-1.616, 1.616]:
		Roosts.cross(q, q.point(x, END-2.49, 13.01), q.point(x, 2.49-END, 13.01), q.rng)


static func _tower(q: Quarter, x: float, z: float, high: bool) -> MeshInstance3D:
	var tower := B.plot(q, KEEP if high else TOWER, x, z, 0, 343.0)
	Craft.column(tower, Vector3.ZERO, 3.49, 15.0 if high else 12.0, "Watchtower")
	if not high:
		Embers.flame(tower, Vector3.UP*11.54, 2.71)
		Embers.plume(tower, Vector3.UP*12.77, 2.04, 8.86)
	return tower


static func _portal(q: Quarter, direction: int) -> void:
	var front := direction > 0
	var gate := B.plot(q, GATE, 0, END * direction, 0 if front else 180, 281)
	Craft.solid(gate, Vector3(0, 9.02, 0), Vector3(12.45, 6.05, 4.27), "Arch")
	for s: int in [-1, 1]:
		Craft.solid(gate, Vector3(5.41*s, 3.12, 0), Vector3(2.34, 6.41, 4.81), "Jamb")
		var tower := _tower(q, s*7.99, direction*(END+1.23), true)
		banner(tower, Vector3(0, 9.11, 3.83*direction), 0 if front else 180, 2.4, HUE)
		banner(tower, Vector3(0, 9.11,-3.83*direction), 180 if front else 0, 2.4, HUE)
		brazier(gate, Vector3(5.13*s, 0, 4.56))
		q.station(&"guard", s*3.46, direction*(END+3.06), (167 if front else 13)*s)
	B.detail(gate, PLATE, "Nameplate", Vector3(0, 10.34, 2.29), 0, 123)
	Heraldry.inscription(gate, "Dunmourn", Vector3(0, 10.34, 2.427), 4.03, 1.02, 0)
	Roosts.perch(gate, Vector3(1.614, 13.01, 2.41), -1.04, q.rng)
