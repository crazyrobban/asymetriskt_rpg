extends Node3D
## Low candlelight follows the physical wicks, with one batched glow and flame pass.

const FLAME := preload("res://assets/tavern/flame.gdshader")

var _wicks: Array[Vector4] = []
var _lights: Array[OmniLight3D] = []
var _power: Array[float] = []
var _clock := 0.0


func _wick(p: Vector3, size := 1.0) -> void:
	_wicks.append(Vector4(p.x, p.y + size * 0.037, p.z, size * 0.42))


func _lamp(p: Vector3, color: String, energy: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = "Glow"
	lamp.position = p
	lamp.light_color = Color(color)
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.32
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 20
	lamp.distance_fade_length = 9
	add_child(lamp, true)
	_lights.append(lamp)
	_power.append(energy)


func table(p: Vector3) -> void:
	_wick(p + Vector3(0, 1.108, -0.047))
	_wick(p + Vector3(-0.091, 0.933, 0.044), 0.96)
	_wick(p + Vector3(0.068, 0.877, 0.076), 0.82)
	_lamp(p + Vector3.UP * 1.205, "ffa455", 1.36, 3.74)


func chandelier(p: Vector3) -> void:
	for i in 8:
		_wick(p + Vector3(0, 0.212, 0.632).rotated(Vector3.UP, PI * i / 4.0), 1.35)
	_lamp(p + Vector3.DOWN * 0.14, "ffb768", 1.07, 4.48)


func kindle(fireplace: Transform3D) -> void:
	for s in [-1, 1]:
		_wick(Vector3(2.13 * s, 1.484, -1.914), 1.24)
		_wick(Vector3(2.33 * s, 1.201, -1.803), 1.06)
		_lamp(Vector3(2.13 * s, 1.66, -1.92), "ff9b4e", 1.76, 3.8)
		for x in [0.734, 2.827]:
			_wick(Vector3(x * s, 2.479, -4.097), 1.33)
		_lamp(Vector3(s * 1.34, 2.51, -3.49), "ff9048", 1.18, 2.52)
		_wick(Vector3(7.217, 2.293, 1.12 * s), 1.42)
		_wick(fireplace * Vector3(1.22 * s, 2.162, 0.721), 1.33)
		_wick(fireplace * Vector3(1.054 * s, 2.1, 0.911), 1.26)
		_wick(fireplace * Vector3(0.878 * s, 2.279, 0.904), 1.4)
	_lamp(Vector3(-0.24, 2.18, -1.85), "ffcd94", 1.32, 3.26)
	_lamp(Vector3(6.76, 2.28, 0), "fb8c47", 1.06, 3.11)
	_lamp(fireplace * Vector3(0, 0.88, 1.06), "ff782c", 2.98, 4.73)
	var quad := QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = FLAME
	quad.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = quad
	var flames := 13
	batch.instance_count = _wicks.size() + flames + 21
	for i in batch.instance_count:
		var j := i - _wicks.size()
		var fire := 0
		var point: Vector3
		var size: float
		if j < 0:
			var wick := _wicks[i]
			point = Vector3(wick.x, wick.y, wick.z)
			size = wick.w
		else:
			var spark := j >= flames
			fire = 2 if spark else 1
			var x := sin(4.5 * i) * 0.65 if spark else (j - 6) * 0.111
			point = fireplace * Vector3(x, 0.57 + 0.06 * sin(i), 0.673 + 0.17 * cos(i * 5.3))
			size = 0.058 if spark else 2.35 + 0.64 * cos(i * 4.7) - absf(x) * 1.22
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), point))
		batch.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fire, 0.54 + 0.44 * sin(i), 1))
	var lights := MultiMeshInstance3D.new()
	lights.name = "Flames"
	lights.multimesh = batch
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights.extra_cull_margin = 1.0
	add_child(lights)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	for i in _lights.size():
		var a := i * 4.28
		var flame := sin(_clock * 8.63 + a) + 0.78 * sin(_clock * 5.77 - a) + 0.56 * sin(_clock * 17.4 + a)
		var pulse := 0.067 if i == _lights.size() - 1 else 0.028
		_lights[i].light_energy = _power[i] * (1.0 + flame * pulse)
