extends MultiMeshInstance3D
## Ground the furniture, table settings and drinks without a real-time shadow
## pass for each flame. Coordinates use the same local frame as the furniture.

var _positions: Array[Transform3D] = []
var _shades: Array[Color] = []
var _coasters: Array[int] = []


func _patch(p: Vector3, width: float, depth: float, opacity: float, core := 0.1, box := 0.0) -> void:
	_positions.append(Transform3D(Basis.from_scale(Vector3(width, 1.0, depth)), p))
	_shades.append(Color(opacity, core, box, 0.0))


func bake(inn: Node3D) -> void:
	for i in inn.TABLES.size():
		var p: Vector3 = inn.TABLES[i]
		var floorboards := p + Vector3.UP * 0.02
		_patch(floorboards, 1.2, 1.2, 0.59)
		_patch(floorboards, 0.49, 0.49, 0.71, 0.32)
		var top := p + Vector3.UP * 0.791
		_patch(top, 0.31, 0.31, 0.66, 0.41)
		var s := -1.0 if i > 1 else 1.0
		if i % 2:
			_patch(top + Vector3(0, 0, 0.448) * s, 0.35, 0.31, 0.66, 0.38, 0.58)
			_patch(top + Vector3(-0.329, 0, -0.068) * s, 0.11, 0.13, 0.77)
		else:
			_patch(top + Vector3(0.432, 0, 0) * s, 0.24, 0.24, 0.73, 0.24)
			_patch(top + Vector3(-0.41, 0, 0.041) * s, 0.24, 0.29, 0.64, 0.29, 0.57)
	for chair: Transform3D in inn.chairs:
		_patch(chair.origin + Vector3.UP * 0.021, 0.599, 0.599, 0.6)
		for x in [-1, 1]:
			for z in [-1, 1]:
				_patch(chair * Vector3(x * 0.249, 0.022, z * 0.225), 0.15, 0.15, 0.58)
	_patch(inn.BAR + Vector3.UP * 0.02, 3.92, 1.1, 0.8, 0.01, 1.0)
	for x in [-1, 1]:
		_patch(Vector3(2.244 * x, 1.042, -1.96), 0.66, 0.42, 0.61)
	for i in 4:
		var spot: Vector3 = inn.serving_place(i)
		_patch(spot - Vector3.UP * 0.007, 0.185, 0.176, 0.7, 0.52)
		_coasters.append(_positions.size())
		_patch(spot, 0.194, 0.131, 0.0, 0.26)
	var plane := PlaneMesh.new()
	var effect := ShaderMaterial.new()
	effect.shader = preload("res://assets/tavern/contact.gdshader")
	plane.material = effect
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = _positions.size()
	for i in _positions.size():
		multimesh.set_instance_transform(i, _positions[i])
		multimesh.set_instance_custom_data(i, _shades[i])
	_positions.clear()
	_shades.clear()


func served(coaster: int, occupied: bool) -> void:
	multimesh.set_instance_custom_data(_coasters[coaster], Color(0.82 if occupied else 0.0, 0.26, 0.0, 0.0))
