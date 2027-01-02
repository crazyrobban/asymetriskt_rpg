extends RefCounted

const Geometry := preload("res://levels/world/geometry.gd")
const Reflection := preload("res://levels/world/river_reflection.gd")
const Forecast := preload("res://levels/world/weather/forecast.gd")
const Cover := preload("res://levels/world/weather/rain_cover.gd")
const GROUND := &"weather_ground"

var cover: Cover
var drops: MeshInstance3D
var patter := AudioStreamPlayer.new()
var _gain := 0.0
var _dry := true
var _material := ShaderMaterial.new()


func _init(camera: Camera3D, player: CharacterBody3D) -> void:
	var mesh := Geometry.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9327
	for i in 3900:
		var data := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		mesh.quad(Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0), data)
		mesh.map_quad(Vector2.ZERO, Vector2.ONE)
	drops = mesh.place(camera, "Shower")
	_material.shader = preload("res://levels/world/weather/shower.gdshader")
	drops.material_override = _material
	cover = Cover.new(_material, player)
	drops.extra_cull_margin = 18.0
	drops.layers = Reflection.DETAIL_MASK
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.hide()
	patter.name = "Rain"
	patter.bus = &"SFX"
	patter.stream = preload("res://assets/audio/road/rain.ogg")
	camera.add_child(patter)


func apply(forecast: Forecast, enclosed: bool) -> void:
	# A roof over a character only shelters that part of the street.
	# Fully enclosed interiors and caves have their own presentation.
	drops.visible = forecast.rain > Forecast.THRESHOLD and not enclosed
	if not enclosed and (drops.visible or forecast.wetness > 0.0):
		var camera := drops.get_viewport().get_camera_3d()
		if camera:
			cover.update(camera, _material)
	if drops.visible:
		_material.set_shader_parameter("strength", forecast.rain)
	# Smooth the threshold at doorways and stop the mixer when dry.
	var level := forecast.rain * (0.12 if enclosed else 0.58 if forecast.sheltered else 1.0)
	_gain = move_toward(_gain, level, drops.get_process_delta_time() * 1.6)
	if _gain > 0.001:
		patter.volume_linear = _gain * 0.24
		if not patter.playing:
			patter.play()
	elif patter.playing:
		patter.stop()
	if _dry and forecast.rain == 0.0 and forecast.wetness == 0.0:
		return
	_dry = forecast.rain == 0.0 and forecast.wetness == 0.0
	# One mesh per resident strip registers its shared ground material.
	# Streaming can replace those materials even at constant intensity.
	for ground: MeshInstance3D in drops.get_tree().get_nodes_in_group(GROUND):
		if ground.get_world_3d() != drops.get_world_3d():
			continue
		var shader := ground.material_override as ShaderMaterial
		cover.apply_ground(shader)
		if shader.get_shader_parameter("rain") != forecast.rain:
			shader.set_shader_parameter("rain", forecast.rain)
		if shader.get_shader_parameter("wetness") != forecast.wetness:
			shader.set_shader_parameter("wetness", forecast.wetness)
