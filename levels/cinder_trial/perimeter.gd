extends Node3D
## Static practice scenery. Only the low curb blocks movement. The camera
## and the boss's ground warnings can look over it without hitting a wall.

const Arcade := preload("res://levels/cinder_trial/arcade.gd")
const WEATHER := preload("res://levels/world/weathering.tres")
const ARC := TAU / Arcade.BAYS

var _anger := 0.0
var _fire := ShaderMaterial.new()

@onready var _sky: ShaderMaterial = $"../WorldEnvironment".environment.sky.sky_material


func _ready() -> void:
	# Reuse this solo scene's sky across retries. A per-instance copy
	# makes OpenGL allocate extra radiance maps for every attempt.
	_sky.set_shader_parameter(&"fury", 0.0)
	_curb()
	if DisplayServer.get_name() == "headless":
		return
	var arches: Array[Transform3D] = []
	var ruins: Array[Transform3D] = []
	var bowls: Array[Transform3D] = []
	for i in Arcade.BAYS:
		var side := Basis(Vector3.UP, i * ARC)
		var frame := Transform3D(side, side * Vector3.FORWARD * Arcade.APOTHEM)
		if i in [0, 2, 4, 5, 8, 11]:
			ruins.append(frame)
		else:
			arches.append(frame)
		bowls.append(Transform3D(side.scaled(Vector3.ONE * Arcade.BOWL_SCALE), side * Arcade.BOWL))
	_repeat("Vaults", Arcade.new().build(false), arches)
	_repeat("Ruin", Arcade.new().build(true), ruins)
	_repeat("Braziers", Arcade.new().brazier(), bowls)
	var fire := QuadMesh.new()
	fire.size = Vector2(2.42, 3.15)
	_fire.shader = preload("res://levels/cinder_trial/brazier.gdshader")
	_fire.set_shader_parameter(&"grain", WEATHER)
	fire.material = _fire
	_repeat("Flames", fire, bowls)
	preload("res://levels/cinder_trial/caldera.gd").new().build(self)
	_ash()


func eclipse(furious: bool, delta: float) -> void:
	# The braziers echo the change even when the eclipse is behind the
	# camera. Leave the stone, creature and attack colors untouched.
	var next := move_toward(_anger, 1.0 if furious else 0.0, delta * (0.78 if furious else 0.33))
	if next == _anger:
		return
	_anger = next
	var amount := smoothstep(0.0, 1.0, _anger)
	_sky.set_shader_parameter(&"fury", amount)
	_fire.set_shader_parameter(&"fury", amount)


func _curb() -> void:
	var rail := StaticBody3D.new()
	rail.name = "Rim"
	rail.collision_layer = 8
	add_child(rail)
	var blocks: Array[Transform3D] = []
	var width := 2.0 * Arcade.LEDGE * tan(PI / 36.0)
	var barrier := BoxShape3D.new()
	barrier.size = Vector3(width + 0.1, 4.0, Arcade.CURB_WIDTH)
	for i in 36:
		var heading := Basis(Vector3.UP, TAU * i / 36.0)
		var solid := CollisionShape3D.new()
		solid.shape = barrier
		solid.transform = Transform3D(heading, heading * Vector3(0, 1.8, -Arcade.LEDGE))
		rail.add_child(solid)
		blocks.append(Transform3D(heading, Vector3.ZERO))
	if DisplayServer.get_name() != "headless":
		_repeat("Stones", Arcade.new().edge(), blocks)


func _repeat(label: String, mesh: Mesh, poses: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
	var prop := MultiMeshInstance3D.new()
	prop.name = label
	prop.multimesh = batch
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(prop)


func _ash() -> void:
	var drift := CPUParticles3D.new()
	drift.name = "RisingAsh"
	drift.amount = 350
	drift.position.y = -0.5
	drift.lifetime = 7.5
	drift.preprocess = 7.5
	drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(16, 0.35, 16)
	drift.direction = Vector3.UP
	drift.spread = 36.0
	drift.gravity = Vector3(0.13, 0.18, 0.26)
	drift.initial_velocity_min = 0.52
	drift.initial_velocity_max = 1.65
	drift.scale_amount_min = 0.35
	drift.scale_amount_max = 1.35
	drift.angular_velocity_min = -145.0
	drift.angular_velocity_max = 145.0
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2.ZERO)
	scale_curve.add_point(Vector2(0.32, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.0))
	drift.scale_amount_curve = scale_curve
	drift.mesh = preload("res://enemies/cinder_king/eruption.gd").fleck(0.013, 0.037, Color(1.52, 0.43, 0.05))
	add_child(drift)
