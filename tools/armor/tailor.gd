@tool
extends RefCounted
## A pattern chart for a body part, measured in millimetres on the bind pose.
## X is distance around the form from the front. Y is height, Z is ease.
## Each cell carries the lining's skin weights and *every* requested morph.

const PHYSIQUE := ["Female", "Fit", "Fat", "Soft", "Female_Fit", "Female_Fat", "Female_Soft"]
const ARMS := ["Flex_Left", "Flex_Right", "Reach_Left", "Reach_Right"]
const KNEES := ["Knee_Left", "Knee_Right"]

var keys: Array
var binds := PackedInt32Array()
var width: float
var side: int
var weights: Vector4
var radius: float
var across_shoulder := false
var _center: Callable
var _bottom: int
var _top: int
var _nx: int
var _ny: int
var _stride: int
var _grid := PackedVector3Array()
var _skin := PackedVector4Array()


func _init(skin: Skin, shapes: Array, bones: Array, handedness := 1) -> void:
	keys = shapes
	side = handedness
	for bone in bones:
		var bind := -1
		for i in skin.get_bind_count():
			if skin.get_bind_name(i) == bone:
				bind = i
				break
		assert(bind >= 0, "Missing armor bind " + bone)
		binds.append(bind)
	while binds.size() < 4:
		binds.append(0)
	_stride = 1 + keys.size()


func measure(r: float, bottom: int, top: int, nx: int, ny: int, center: Callable) -> void:
	radius = r
	width = TAU * r
	_nx = nx
	_ny = ny
	_bottom = bottom
	_top = top
	_center = center
	_grid.resize(nx * ny * _stride)
	_skin.resize(nx * ny)


func trace(source: MeshInstance3D, include: Callable, surface := 0) -> void:
	var mesh := source.mesh as ArrayMesh
	var arrays := mesh.surface_get_arrays(surface)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var amounts: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var targets := mesh.surface_get_blend_shape_arrays(surface)
	var shapes: Array[PackedVector3Array] = []
	for key in keys:
		var k := source.find_blend_shape_by_name(key)
		if k >= 0:
			shapes.append(targets[k][Mesh.ARRAY_VERTEX])
		elif source.name == &"Shoes":
			# The original boots use three additive keys. Expand them to
			# complete physiques where a pattern spans boot and trouser.
			var combined := positions.duplicate()
			for name in ["Female", "Fat", "Fit"]:
				if name not in key and not (key.ends_with("Soft") and name != "Female"):
					continue
				var shape: PackedVector3Array = targets[source.find_blend_shape_by_name(name)][Mesh.ARRAY_VERTEX]
				for j in combined.size():
					combined[j] += shape[j] - positions[j]
			shapes.append(combined)
		else:
			shapes.append(positions)

	# Map the triangles of the original lining to cylindrical pattern space.
	# Keep the body's *topology* correspondence as the physique changes.
	var uv := PackedVector2Array()
	var skin := PackedVector4Array()
	uv.resize(positions.size())
	skin.resize(positions.size())
	for i in positions.size():
		var p := positions[i] * 1000.0
		if across_shoulder:
			p = Vector3(p.y * side, -p.x * side, p.z)
		if p.y < _bottom - 55 or p.y > _top + 55:
			continue
		var influences := Vector4.ZERO
		for j in 4:
			var slot := binds.find(ids[4 * i + j])
			if slot >= 0:
				influences[slot] += amounts[4 * i + j]
		if not include.call(p, influences):
			continue
		var c: Vector2 = _center.call(p.y)
		uv[i] = Vector2(atan2(p.x * side - c.x, c.y - p.z) * _nx / TAU,
				inverse_lerp(_bottom, _top, p.y) * (_ny - 1))
		skin[i] = influences / maxf(0.001, influences.dot(Vector4.ONE))

	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, tris.size(), 3):
		var a := tris[i]
		var b := tris[i + 1]
		var c := tris[i + 2]
		if skin[a] == Vector4.ZERO or skin[b] == Vector4.ZERO or skin[c] == Vector4.ZERO:
			continue
		var p := uv[a]
		var u := uv[b] - p
		var v := uv[c] - p
		# Unwrap the join down the back.
		u.x -= roundf(u.x / _nx) * _nx
		v.x -= roundf(v.x / _nx) * _nx
		var det := u.cross(v)
		if absf(det) < 0.00001:
			continue
		var x0 := ceili(p.x + minf(0, minf(u.x, v.x)))
		var x1 := floori(p.x + maxf(0, maxf(u.x, v.x)))
		var y0 := maxi(0, ceili(p.y + minf(0, minf(u.y, v.y))))
		var y1 := mini(_ny - 1, floori(p.y + maxf(0, maxf(u.y, v.y))))
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var t := Vector2(x, y) - p
				var wb := t.cross(v) / det
				var wc := u.cross(t) / det
				var wa := 1.0 - wb - wc
				if minf(wa, minf(wb, wc)) < -0.0001:
					continue
				var index := y * _nx + posmod(x, _nx)
				var j := index * _stride
				var base := (positions[a] * wa + positions[b] * wb + positions[c] * wc)
				var pos := Vector3(base.y * side, -base.x * side, base.z) if across_shoulder else base
				var origin: Vector2 = _center.call(pos.y * 1000.0)
				var r := (Vector2(side * pos.x, pos.z) * 1000.0 - origin).length()
				if r < _grid[j].x:
					continue
				_skin[index] = skin[a] * wa + skin[b] * wb + skin[c] * wc
				_grid[j] = Vector3(r, 0, 0)
				for s in shapes:
					j += 1
					_grid[j] = (s[a] * wa + s[b] * wb + s[c] * wc - base) * 1000.0


func finish(passes := 2) -> void:
	# Bridge openings (armholes, inseams) along the circumference. Smooth
	# creases in the cloth while preserving the joint and physique gradients.
	for row in range(0, _skin.size(), _nx):
		var start := row
		while start < row + _nx and _skin[start] == Vector4.ZERO:
			start += 1
		assert(start < row + _nx, "Empty armor cross section at row " + str(row / _nx))
		var prev := start
		for next in range(start + 1, start + _nx + 1):
			var b := row + next % _nx
			if _skin[b] == Vector4.ZERO:
				continue
			var a := row + prev % _nx
			for i in range(prev + 1, next):
				var j := row + i % _nx
				var t := inverse_lerp(prev, next, i)
				_skin[j] = _skin[a].lerp(_skin[b], t)
				for k in _stride:
					_grid[j * _stride + k] = _grid[a * _stride + k].lerp(_grid[b * _stride + k], t)
			prev = next
	for pass_index in passes:
		var old := _grid.duplicate()
		var skin := _skin.duplicate()
		for i in _skin.size():
			var a := i - 1 if i % _nx else i + _nx - 1
			var b := i + 1 if (i + 1) % _nx else i - _nx + 1
			var c := i - _nx if i >= _nx else i
			var d := i + _nx if i + _nx < _skin.size() else i
			_skin[i] = (skin[a] + skin[b] + skin[c] + skin[d] + skin[i] * 2.0) / 6.0
			for k in _stride:
				var j := i * _stride + k
				_grid[j] = (old[a * _stride + k] + old[b * _stride + k] + old[c * _stride + k]
						+ old[d * _stride + k] + old[j] * 2.0) / 6.0


func at(p: Vector3) -> PackedVector3Array:
	var x := fposmod(p.x / width, 1.0) * _nx
	var y := clampf(inverse_lerp(_bottom, _top, p.y), 0.0, 1.0) * (_ny - 1)
	var row := mini(floori(y), _ny - 2)
	var a := row * _nx + floori(x) % _nx
	var b := row * _nx + (floori(x) + 1) % _nx
	var dx := x - floorf(x)
	var dy := y - row
	weights = _skin[a].lerp(_skin[b], dx).lerp(_skin[a + _nx].lerp(_skin[b + _nx], dx), dy)
	var data := PackedVector3Array()
	data.resize(_stride)
	a *= _stride
	b *= _stride
	var step := _nx * _stride
	for k in _stride:
		data[k] = _grid[a + k].lerp(_grid[b + k], dx).lerp(
				_grid[a + step + k].lerp(_grid[b + step + k], dx), dy)
	var center: Vector2 = _center.call(p.y)
	var angle := p.x / radius
	var r := data[0].x + p.z
	data[0] = Vector3(side * (center.x + sin(angle) * r), p.y, center.y - cos(angle) * r)
	if across_shoulder:
		data[0] = Vector3(-side * p.y, side * data[0].x, data[0].z)
	return data
