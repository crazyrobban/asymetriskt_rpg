extends "res://levels/world/geometry.gd"
## Opaque architectural parts share one material and one draw per building.
## Vertex alpha selects light (0), masonry (.2), tile (.4), timber (.6) or
## plain painted surfaces (1). The material never enables transparency.

const Finish := preload("res://levels/world/architecture.tres")
const ASHLAR := Color("958b7e", 0.2)
const SLATE := Color("394657", 0.4)
const OAK := Color("553323", 0.6)
const PINE := Color("a3693e", 0.6)
const LIGHT := Color("ffbf5b", 0.0)
const IRON := Color("302f32")
const BRASS := Color("c48c39")
const TRIM := Color("cabda2")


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
	taper(p - Vector3.UP * r, r, r, 2.0 * r, LIGHT, 6)
	for i in 6:
		var side := Vector3.BACK.rotated(Vector3.UP, TAU * (i - 0.5) / 6) * r
		box(p + side, Vector3(0.14, 2.1, 0.14) * r, IRON)
	taper(p + Vector3.UP * r, r * 1.42, r * 0.36, r, IRON, 6)
	taper(p - Vector3.UP * 1.43 * r, r * 0.68, r * 1.17, 0.45 * r, IRON, 6)
	taper(p + Vector3.UP * 1.87 * r, r * 0.34, r * 0.37, r * 0.4, BRASS, 6)


func finial(p: Vector3, size: float) -> void:
	taper(p, size, size * 0.35, 1.15 * size, BRASS, 8)
	taper(p + Vector3.UP * 1.12 * size, size * 0.45, 0, size * 3.4, BRASS, 8)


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
