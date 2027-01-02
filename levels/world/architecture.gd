extends "res://levels/world/geometry.gd"
## Opaque architectural parts share one material and one draw per building.
## Vertex alpha tags light (0), masonry (.2), tile (.4), straw (.48), boarding (.55),
## timber (.6/.64), end grain (.68), metal (.72), glass (.82), foliage (.92), fruit (.97) and paint (1).

const Finish := preload("res://levels/world/architecture.tres")
const ASHLAR := Color("958b7e", 0.2)
const SLATE := Color("394657", 0.4)
const OAK := Color("553323", 0.6)
const PINE := Color("a3693e", 0.6)
const LIGHT := Color("ffbf5b", 0.0)
const IRON := Color("423f42", 0.72)
const BRASS := Color("cd9342", 0.72)
const AMBER := Color("eda858")
const GLASS := Color("446074")
const TRIM := Color("cabda2")


func box(p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	if is_equal_approx(tint.a, 0.6) and size.y < maxf(size.x, size.z):
		tint.a = 0.64 # Grain follows the length of horizontal timbers.
	super(p, size, tint, basis)


func pane(p: Vector3, size: Vector2, facing: Basis, tint: Color) -> void:
	var u := facing.x * size.x * 0.5
	var v := facing.y * size.y * 0.5
	quad(p - u - v, p + u - v, p + u + v, p - u + v, Color(tint, 0.82))
	map_quad(Vector2.ZERO, Vector2.ONE)


func mesh(at_waterline := false) -> ArrayMesh:
	var result := super(at_waterline)
	if not at_waterline:
		result.surface_set_material(0, Finish)
	return result


# A ring with independently sized lower and upper edges. Start half a side
# before the front so the first face points straight down the street.
func taper(base: Vector3, lower: float, upper: float, h: float, color: Color, sides := 10) -> void:
	var top := base + Vector3.UP * h
	for i in sides:
		var a := Vector3.BACK.rotated(Vector3.UP, (i - 0.5) * TAU / sides)
		var b := Vector3.BACK.rotated(Vector3.UP, (i + 0.5) * TAU / sides)
		var tint := color.darkened(_rng.randf_range(0, 0.075))
		var low := base + a * lower
		var next := base + b * lower
		if upper == 0:
			triangle(low, next, top, tint)
		else:
			quad(low, next, top + b * upper, top + a * upper, tint)
			triangle(top, top + a * upper, top + b * upper, color)
		triangle(base, next, low, color)


# Extrude the four corners of a counterclockwise face along the Z axis.
func slab(a: Vector3, b: Vector3, c: Vector3, d: Vector3, depth: float, tint: Color) -> void:
	var h := Vector3.BACK * depth * 0.5
	quad(a + h, b + h, c + h, d + h, tint)
	quad(d - h, c - h, b - h, a - h, tint)
	var points := [a, b, c, d]
	for i in 4:
		var p: Vector3 = points[i]
		var q: Vector3 = points[(i + 1) % 4]
		quad(p + h, p - h, q - h, q + h, tint.darkened(0.08))


func arch(spring: Vector3, radius: float, thickness: float, depth: float,
		tint: Color, blocks := 17, fill_height := 0.0) -> void:
	for i in blocks:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, PI * (i + 0.008) / blocks)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, PI * (i + 0.992) / blocks)
		var key := i * 2 == blocks - 1
		var outer := radius + thickness
		var outside := outer + (thickness * 0.23 if key else 0.0)
		var inside := radius - (thickness * 0.21 if key else 0.0)
		var color := TRIM if key else tint.darkened(_rng.randf_range(0.0, 0.16))
		slab(spring + a * inside, spring + a * outside, spring + b * outside,
				spring + b * inside, depth + (0.12 if key else 0.0), color)
		if fill_height > 0:
			var top := spring + Vector3.UP * fill_height
			slab(spring + a * outer, top + Vector3.RIGHT * a.x * outer,
					top + Vector3.RIGHT * b.x * outer, spring + b * outer, depth - 0.22, ASHLAR)


func lantern(p: Vector3, scale := 1.0) -> void:
	var r := 0.205 * scale
	for i in 6:
		var side := Vector3.BACK.rotated(Vector3.UP, TAU * (i - 0.5) / 6) * r
		var other := side.rotated(Vector3.UP, TAU / 6)
		var up := Vector3.UP * r
		quad(p + side - up, p + other - up, p + other + up, p + side + up, LIGHT)
		map_quad(Vector2.ZERO, Vector2.ONE)
		box(p + side, Vector3(0.14, 2.1, 0.14) * r, IRON)
		beam(p + side - up * 0.54, p + other - up * 0.54, 0.067 * r, BRASS)
	taper(p + Vector3.UP * r, r * 1.42, r * 0.36, r, IRON, 6)
	taper(p - Vector3.UP * 1.43 * r, r * 0.68, r * 1.17, 0.45 * r, IRON, 6)
	taper(p + Vector3.UP * 1.87 * r, r * 0.34, r * 0.37, r * 0.4, BRASS, 6)


# Give the short logs irregular lengths and cross sections. Only the exposed
# ends need radial coordinates. Bark along the shaft uses the beam material.
func firewood(p: Vector3, depth: float) -> void:
	var end := p + Vector3.BACK * (depth * 0.5 + _rng.randf_range(-0.09, 0.09))
	var start := p + Vector3.FORWARD * depth * 0.5
	var tint := Color("bd8c57", 0.68).lightened(_rng.randf_range(0.0, 0.14))
	var r := _rng.randf_range(0.237, 0.251)
	var phase := _rng.randf() * TAU
	for i in 10:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, phase + TAU / 10 * i)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, phase + TAU / 10 * (i + 1))
		quad(start + a * r, start + b * r, end + b * r, end + a * r, Color("4a3123", 0.64))
		triangle(start, start + b * r, start + a * r, OAK)
		triangle(end, end + a * r, end + b * r, tint)
		_uv.resize(_vertices.size() - 3)
		_uv.append_array(PackedVector2Array([Vector2.ZERO, Vector2(a.x, a.y), Vector2(b.x, b.y)]))


# Leaves and blooms share the wall surface. Discard only the close leaf
# tips and petals from the distant index set, retaining the mass beneath.
func shrub(center: Vector3, r: float, foliage: Color, petals := Color.TRANSPARENT) -> void:
	var distant := keep_at_distance
	var green := Color(foliage, 0.92)
	crown(center, Vector3(0.91, 0.95, 0.91) * r, green.darkened(0.09), false, 6)
	var phase := _rng.randf_range(0, TAU)
	keep_at_distance = false
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.UP, phase + i * 2.4)
		var b := a.cross(Vector3.UP)
		var up := Vector3.UP * _rng.randf_range(-0.2, 0.61)
		var point := center + (a + up) * r
		var bud := point - (a * 0.4 + Vector3.UP * 0.32) * r
		var length := a * _rng.randf_range(0.15, 0.31)
		var toned := green.lightened(_rng.randf_range(0.0, 0.15))
		var tip := point + (length + Vector3.UP * _rng.randf_range(-0.23, 0.21)) * r
		var half := (b * 0.26 + Vector3.UP * _rng.randf_range(-0.13, 0.13)) * r
		quad(bud, point + half, tip, point - half, toned)
		quad(bud, point - half, tip, point + half, toned.darkened(0.16))
	if petals.a > 0.0:
		for i in 3:
			var a := Vector3.RIGHT.rotated(Vector3.UP, phase + i * TAU / 3)
			var n := (a + Vector3.UP * _rng.randf_range(0.6, 1.7)).normalized()
			var bud := center + (a * 0.59 + Vector3.UP * _rng.randf_range(0.56, 0.84)) * r
			var size := minf(0.108, r * 0.39) * _rng.randf_range(0.76, 1.04)
			_bloom(bud, n, size, petals.lightened(i * 0.069))
	keep_at_distance = distant


func _bloom(p: Vector3, n: Vector3, size: float, tint: Color) -> void:
	var rim := n.cross(Vector3.UP).normalized() * size
	var heart := p + n * size * 0.13
	for i in 6:
		var a := rim.rotated(n, i * TAU / 6)
		var b := rim.rotated(n, (i + 1) * TAU / 6)
		var petal := p + (a + b) * 0.62 + n * size * 0.39
		var left := p + a * 0.73
		var right := p + b * 0.73
		quad(heart, left, petal, right, tint)
		triangle(heart, right, left, tint.darkened(0.14))
		triangle(left, right, petal, tint)
		triangle(heart + n * size * 0.12, heart + a * 0.31, heart + b * 0.31, Color("f5bd46"))


# Small cast hardware. The front and inner faces take the highlights.
func ring(p: Vector3, basis: Basis, radius: float, thickness: float, tint: Color, sides := 12) -> void:
	for i in sides:
		var a := basis * Vector3.RIGHT.rotated(Vector3.BACK, i * TAU / sides)
		var b := basis * Vector3.RIGHT.rotated(Vector3.BACK, (i + 1) * TAU / sides)
		var near := p + basis.z * thickness
		var far := p - basis.z * thickness
		var inner := radius - thickness
		quad(near + a * radius, near + b * radius, near + b * inner, near + a * inner, tint)
		quad(far + a * radius, far + b * radius, near + b * radius, near + a * radius, tint)
		quad(near + a * inner, near + b * inner, far + b * inner, far + a * inner, tint)


func finial(p: Vector3, size: float) -> void:
	taper(p, size, size * 0.35, 1.15 * size, BRASS, 8)
	taper(p + Vector3.UP * 1.12 * size, size * 0.45, 0, size * 3.4, BRASS, 8)


# Collision follows both planes of a pitched roof. Keep the space underneath
# free for doorways, tent interiors and an open barn's hayloft.
static func roof(parent: Node3D, eaves: Vector3, half_width: float, rise: float,
		length: float, across_z := false, thickness := 0.18) -> void:
	var pitch := atan2(rise, half_width)
	var slope := Vector2(half_width, rise).length()
	for side: int in [-1, 1]:
		var tilt := Basis(Vector3.BACK, -side * pitch)
		var center := Vector3(side * half_width * 0.5, rise * 0.5, 0.0)
		if across_z:
			var turn := Basis(Vector3.UP, PI * 0.5)
			tilt = turn * tilt
			center = turn * center
		center -= tilt.y * (0.5 * thickness)
		var panel := solid(parent, eaves + center, Vector3(slope + thickness, thickness, length), "Roof")
		panel.basis = tilt
		panel.add_to_group(&"survey_roofs")
		panel.set_meta(&"footstep_surface", &"wood")


# Close the triangular space below a ridge. Use the building depth for a
# sealed attic, or just the wall thickness for each end of an open loft.
static func gable(parent: Node3D, base: Vector3, half_width: float, rise: float,
		depth: float, across_z := false) -> void:
	var points := PackedVector3Array()
	for z: float in [-depth * 0.5, depth * 0.5]:
		points.append(Vector3(-half_width, 0, z))
		points.append(Vector3(half_width, 0, z))
		points.append(Vector3(0, rise, z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var blocker := CollisionShape3D.new()
	blocker.shape = shape
	var body := StaticBody3D.new()
	body.name = "Gable"
	body.add_child(blocker)
	body.position = base
	body.rotation.y = PI * 0.5 if across_z else 0.0
	parent.add_child(body, true)


static func column(parent: Node3D, p: Vector3, radius: float, height: float, label: String) -> void:
	var body := StaticBody3D.new()
	body.name = label
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)
	body.position = p + Vector3.UP * height * 0.5
	parent.add_child(body, true)
