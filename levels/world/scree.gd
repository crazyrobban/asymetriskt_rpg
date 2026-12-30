extends "res://levels/world/geometry.gd"
## Rocks keep one draw per batch, including the snow line and wet banks.


func build() -> ArrayMesh:
	_slab(Vector3.ZERO, Vector3(1.01, 0.81, 0.89), 10, Color("7f8284"))
	_slab(Vector3(0.69, -0.17, 0.24), Vector3(0.62, 0.56, 0.77), 6, Color("827b70"))
	_slab(Vector3(-0.49, 0.02, -0.42), Vector3(0.71, 0.67, 0.73), 7, Color("767271"))
	begin_proxy(0.071)
	crown(Vector3.ZERO, Vector3(1.22, 0.81, 1.07), Color("797878"), false, 8)
	var result := mesh(true)
	result.surface_get_material(0).set_shader_parameter("rock", true)
	result.surface_get_material(0).set_shader_parameter("crag_map", preload("res://assets/world/crag.png"))
	return result


# Irregular ledges and an inclined cap catch light along the split edges.
# Only the main mass remains beyond the nearby scree.
func _slab(p: Vector3, size: Vector3, sides: int, color: Color) -> void:
	var start := vertex_count()
	var axis := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
	var low: Array[Vector3] = []
	var belt: Array[Vector3] = []
	var shoulder: Array[Vector3] = []
	var cap: Array[Vector3] = []
	for i in sides:
		var dir := axis.rotated(Vector3.UP, -(i + _rng.randf_range(-0.2, 0.2)) * TAU / sides)
		var rib := dir * _rng.randf_range(0.88, 1.13)
		var lift := 0.16 * dir.dot(axis) + _rng.randf_range(-0.077, 0.076)
		low.append(p + size * (rib * 0.88 + axis * 0.12 + Vector3.DOWN * 1.13))
		belt.append(p + size * (rib + Vector3.UP * lift))
		shoulder.append(p + size * (rib * 0.82 + axis * 0.18 + Vector3.UP * (0.51 + lift)))
		cap.append(p + size * (rib * 0.52 + axis * 0.21 + Vector3.UP * (0.86 + lift)))
	var top := p + size * (axis * 0.26 + Vector3.UP * 0.94)
	for i in sides:
		var j := (i + 1) % sides
		var shade := color.darkened(_rng.randf_range(0.0, 0.085))
		quad(low[j], low[i], belt[i], belt[j], shade.darkened(0.16))
		quad(belt[j], belt[i], shoulder[i], shoulder[j], shade)
		quad(shoulder[j], shoulder[i], cap[i], cap[j], shade.lightened(0.05))
		triangle(cap[j], cap[i], top, shade.lightened(0.09))
		triangle(low[i], low[j], p - Vector3.UP * size.y * 1.14, shade.darkened(0.29))
	# Keep planar facets along the split edges but let the snow and
	# mineral bands wrap continuously across the shoulder of each rock.
	round_since(start, p, 0.63)
