extends MultiMeshInstance3D
## A whole field shares one draw, one nearby light and one quiet crackle.
## Refresh the burning positions at 10 Hz. The shader handles motion.

const Fuel := preload("res://levels/world/fire/fuel.gd")
const CAPACITY := 2048
var _count := 0
var _clumps := {}
var _light := OmniLight3D.new()
var _audio := AudioStreamPlayer3D.new()


func _ready() -> void:
	var heat := ShaderMaterial.new()
	heat.shader = preload("res://assets/havens/coals.gdshader")
	heat.set_shader_parameter("wild", true)
	heat.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	var sprite := QuadMesh.new()
	sprite.material = heat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = sprite
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 9.0
	_light.light_color = Color("ff8932")
	_light.light_specular = 0.3
	_light.omni_range = 5.3
	_light.hide()
	add_child(_light)
	_audio.stream = preload("res://assets/audio/tavern/hearth.ogg")
	_audio.bus = &"SFX"
	_audio.volume_db = -16.0
	_audio.unit_size = 3.2
	_audio.max_distance = 23.0
	add_child(_audio)
	hide()


func _add(point: Vector3, size: float, seed: float, type: float, density := 1.0) -> void:
	if _count == CAPACITY:
		return
	multimesh.set_instance_transform(_count, Transform3D(Basis.from_scale(Vector3.ONE * size), point))
	multimesh.set_instance_custom_data(_count, Color(fposmod(seed, 1.0), fposmod(seed * 3.1, 1.0), type, density))
	_count += 1


func _crop(plant: Fuel.Plant, scale: float, seed: float, distance: float) -> void:
	# The nearest stalks have their own flame and embers. Combine distant
	# stalks in world-space clumps so one field cannot swallow the budget.
	var p := plant.point
	var size := 0.81
	if distance > 64.0:
		var step := 1.22 if distance < 576.0 else 2.0
		var cell := Vector3i(floori(p.x / step), floori(p.z / step), int(step))
		if _clumps.has(cell):
			return
		_clumps[cell] = true
		size = 1.02 + (step - 1.0) * 0.74
	var scatter := fposmod(seed, 1.0)
	var base := p + Vector3.UP * 0.12
	_add(base, scale * size, seed, 0.0)
	if distance < 64.0 or scatter < 0.29:
		_add(base, scale * size, seed + 0.07, 1.0)
	if scatter > (0.82 if distance < 64.0 else 0.49):
		_add(base, scale * size * 1.72, seed + 0.29, 2.0)


func _blaze(plant: Fuel.Plant, age: float, distance: float) -> void:
	var seed := plant.point.dot(Vector3(0.512, 0.321, 0.799))
	var life: float = Fuel.LIFETIME[plant.kind]
	var scale := plant.scale * (0.25 + 0.75 * smoothstep(0.0, 0.63, age)) * (1.0 - smoothstep(0.76, 1.0, age / life))
	if plant.kind == Fuel.Kind.TREE and age > 0.82 * life:
		_smoke(plant, plant.start + age, smoothstep(0.82, 1.0, age / life))
	if scale < 0.035:
		return
	if plant.kind == Fuel.Kind.CROP:
		_crop(plant, scale, seed, distance)
		return
	var tree := plant.kind == Fuel.Kind.TREE
	var n := 21 if tree else 7
	var rise := 0.82 * plant.height * smoothstep(1.0, 12.0, age) if tree else plant.height * 0.33
	for i in n:
		var u := float(i) / n
		var reach := 0.32 + (1.69 * sin(2.42 * u) * u if tree else 0.15 * u)
		var point := plant.point + Vector3.RIGHT.rotated(Vector3.UP, seed + i * 2.4) * reach * plant.scale
		point.y += u * rise + 0.05
		var size := scale * (1.9 if tree else 0.96)
		_add(point, size, seed + i * 0.38, 0.0)
		_add(point, size, seed + i * 0.29, 1.0)
		if i % 2 == 0:
			_add(point, size * 1.62, seed + i * 0.39, 2.0)


func _smoke(plant: Fuel.Plant, now: float, onset := 1.0) -> void:
	# Several wisps start among the bare limbs, staggered so the whole
	# plume never disappears between cycles. Fade only after two minutes.
	var seed := plant.point.dot(Vector3(0.512, 0.321, 0.799))
	var age := now - plant.stop
	var cooling := 1.0 - 0.26 * smoothstep(0.0, 100.0, age)
	var density := onset * cooling * (1.0 - smoothstep(120.0, Fuel.SMOKE_SECONDS, age))
	for i in 4:
		var t := float(i) / 3.0
		var point := plant.point + Vector3.UP * plant.height * (0.08 + 0.63 * t)
		point += Vector3.RIGHT.rotated(Vector3.UP, seed + 2.4 * i) * (0.22 + t * 0.41) * plant.scale
		for j in 6:
			_add(point, plant.scale * (1.21 + t * 0.46), seed + i * 0.618 + j / 6.0, 3.0, density)


func refresh(active: Dictionary, eye: Vector3, now: float, smoking := {}) -> void:
	_count = 0
	_clumps.clear()
	var nearest := INF
	var hot := Vector3.ZERO
	var strength := 0.0
	for plant: Fuel.Plant in active.values():
		var age := now - plant.start
		var distance := eye.distance_squared_to(plant.point)
		if age < 0.0 or distance > 105.0 * 105.0:
			continue
		if _count < CAPACITY:
			_blaze(plant, age, distance)
		if distance < nearest:
			hot = plant.point + Vector3.UP * 0.87
			nearest = distance
			strength = 1.0 - smoothstep(0.78, 1.0, age / Fuel.LIFETIME[plant.kind])
	for plant: Fuel.Plant in smoking.values():
		if _count < CAPACITY and eye.distance_squared_to(plant.point) < 105.0 * 105.0:
			_smoke(plant, now)
	multimesh.visible_instance_count = _count
	visible = _count > 0
	_light.visible = nearest < 28.0 * 28.0
	if _light.visible:
		_light.position = hot if _light.position.distance_to(hot) > 5.0 else _light.position.lerp(hot, 0.43)
		_light.light_energy = (1.61 + 0.26 * sin(now * 12.3)) * strength
	if nearest < _audio.max_distance * _audio.max_distance:
		_audio.position = hot
		if not _audio.playing:
			_audio.play()
	elif _audio.playing:
		_audio.stop()
