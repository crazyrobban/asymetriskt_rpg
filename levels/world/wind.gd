extends RefCounted
## CPU sample of the same travelling front as wind.gdshaderinc. Only
## actors in the valley's World3D feel it, never portraits or test rooms.

const GROUP := &"valley_wind"


static func at(body: Node3D) -> Vector3:
	var terrain := body.get_tree().get_first_node_in_group(GROUP) as Node3D
	if terrain == null or terrain.get_world_3d() != body.get_world_3d():
		return Vector3.ZERO
	var p := body.global_position
	var t := Time.get_ticks_msec() * 0.001
	var front := p.x * 0.37 + p.z * 0.19 - t * 1.65
	var gust := sin(front + 0.7 * sin(p.z * 0.51 - t * 0.81))
	var ripple := sin(-0.57 * p.x + 0.89 * p.z + t * 3.2)
	return Vector3(0.90, 0, 0.43) * (0.32 + 0.54 * gust + 0.19 * ripple) \
			+ Vector3(-0.43, 0, 0.90) * (0.19 * sin(t * 1.92) + 0.08 * ripple)


# Pack the fixed drift samples into a single draw. The shader wraps the
# volume around the player and fades the far side before each wrap.
static func airborne(camera: Camera3D) -> MeshInstance3D:
	var samples := preload("res://levels/world/geometry.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 257
	for i in 512:
		var sample := Color(rng.randf(), rng.randf(), rng.randf(), 0.0 if i < 144 else 1.0)
		samples.quad(Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0), sample)
		samples.map_quad(Vector2.ZERO, Vector2.ONE)
	var air := samples.place(camera, "Airborne")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://levels/world/drift.gdshader")
	air.material_override = mat
	air.layers = preload("res://levels/world/river_reflection.gd").DETAIL_MASK
	air.extra_cull_margin = 10.0
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return air
