extends RefCounted
## Bake one channel of soft ground contact when a zone is built. No per-frame
## work, decal nodes or extra passes. The source shapes stay in world metres.

const Budget := preload("res://levels/world/build_budget.gd")
const PIXELS := 1.0
const RADII := {
	"Spruce": 2.67, "Fir": 2.7, "Oak": 2.49, "Birch": 1.9, "Blossom": 2.31,
	"Apple": 1.9, "Boulder": 1.89, "Shrub": 1.28,
}

var _map: Image
var _brushes := {}
var _origin: Vector2


func bake(root: Node3D, bounds: Rect2, batches: Dictionary, budget: Budget,
		reusable: Array[ImageTexture]) -> void:
	_origin = bounds.position
	var size := Vector2i(bounds.size * PIXELS)
	_map = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	_map.fill(Color.WHITE)
	for kind in RADII:
		if not batches.has(kind):
			continue
		for tile in batches[kind].values():
			await budget.pause()
			for pose: Transform3D in tile:
				var p := Vector2(pose.origin.x, pose.origin.z)
				_stamp(p, float(RADII[kind]) * pose.basis.y.length())
	var ground: MeshInstance3D = root.get_node("Terrain")
	await _foundations(root, ground.get_node("Hills").get_child(0).shape, bounds, budget)
	await budget.pause()
	_map.convert(Image.FORMAT_R8)
	_map.generate_mipmaps()
	await budget.pause()
	var material := ground.material_override as ShaderMaterial
	var shade_map: ImageTexture
	if reusable.is_empty():
		shade_map = ImageTexture.create_from_image(_map)
	else:
		shade_map = reusable.pop_back()
		shade_map.update(_map)
	ground.tree_exited.connect(func(): reusable.append(shade_map), CONNECT_ONE_SHOT)
	material.set_shader_parameter("shade_map", shade_map)
	material.set_shader_parameter("bounds", Vector4(_origin.x, _origin.y, bounds.size.x, bounds.size.y))


func _stamp(point: Vector2, width: float) -> void:
	var r := maxi(1, roundi(width * PIXELS))
	if not _brushes.has(r):
		var brush := Image.create_empty(2 * r + 1, 2 * r + 1, false, Image.FORMAT_RGBA8)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var t := Vector2(x, y).length() / (r + 0.4)
				brush.set_pixel(r + x, r + y, Color(0, 0, 0, 0.52 * (1.0 - smoothstep(0.0, 1.0, t))))
		_brushes[r] = brush
	var source: Image = _brushes[r]
	var start := Vector2i(((point - _origin) * PIXELS).floor()) - Vector2i(r, r)
	_map.blend_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), start)


func _foundations(root: Node3D, map: HeightMapShape3D, bounds: Rect2, budget: Budget) -> void:
	var heights := map.map_data
	var step := bounds.size.x / (map.map_width - 1)
	var local := root.global_transform.affine_inverse()
	for part: CollisionShape3D in root.find_children("*", "CollisionShape3D", true, false):
		var shape := part.shape as BoxShape3D
		if not shape or shape.size.y < 0.28:
			continue
		await budget.pause()
		var box := local * part.global_transform * AABB(-0.5 * shape.size, shape.size)
		var center := Vector2(box.get_center().x, box.get_center().z)
		if not bounds.has_point(center):
			continue
		var cell := Vector2i(((center - _origin) / step).round())
		var y := heights[cell.x + cell.y * map.map_width] * step
		if box.position.y > y + 0.47:
			continue # Leave clear space beneath roofs and arches.
		var area := Vector2(box.size.x, box.size.z)
		var corners := Rect2(center - area * 0.5, area)
		var perimeter := (corners.grow(1.34).position - _origin) * PIXELS
		var stop := (corners.grow(1.34).end - _origin) * PIXELS
		for row in range(maxi(0, floori(perimeter.y)), mini(_map.get_height(), ceili(stop.y))):
			for col in range(maxi(0, floori(perimeter.x)), mini(_map.get_width(), ceili(stop.x))):
				var p := _origin + Vector2(col + 0.5, row + 0.5) / PIXELS
				var d := p.distance_to(p.clamp(corners.position, corners.end))
				var light := 0.47 + 0.53 * smoothstep(0.0, 1.34, d)
				_map.set_pixel(col, row, Color(minf(light, _map.get_pixel(col, row).r), 0, 0))
