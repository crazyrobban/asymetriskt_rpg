extends RefCounted
## Fade between sunlight, forge haze and siege weather over the mountain
## saddles. This affects the 3D world only. UI inks retain their real colours.

const Route := preload("res://levels/world/north_road/route.gd")

var sky: ShaderMaterial
var _sun: DirectionalLight3D
var _world: Environment
var _sun_energy: float
var _sun_color: Color
var _fill_energy: float
var _fill: Color
var _fog: Color
var _density: float
var _last := -1.0
var _storm := -1.0


func _init(world: Environment, light: DirectionalLight3D) -> void:
	sky = world.sky.sky_material
	_sun = light
	_world = world
	_fill_energy = world.ambient_light_energy
	_density = world.fog_density


# Exploration has applied the new seed. Keep its outdoor palette for
# the return journey from the northern towns, tavern or cave.
func sunrise() -> void:
	_sun_energy = _sun.light_energy
	_sun_color = _sun.light_color
	_fill = _world.ambient_light_color
	_fog = _world.fog_light_color
	_last = -1.0
	_storm = -1.0


static func weather(z: float) -> float:
	var distance := -z - Route.BYWAY_START * Route.LENGTH
	return smoothstep(-34, 34, distance) + smoothstep(-40, 40, distance - Route.LENGTH)


func illuminate(z: float, indoors: float, darkness: float, clouds := 0.0, rain := 0.0) -> void:
	var storm := 0.56 * clouds + 0.44 * rain
	var grade := weather(z)
	var dust := minf(1.0, grade)
	var siege := maxf(0.0, grade - 1.0)
	if grade != _last or storm != _storm:
		_world.adjustment_enabled = grade > 0.0
		_world.adjustment_saturation = 1.0 - 0.38 * dust - 0.33 * siege
		_world.adjustment_contrast = 1.0 + 0.075 * dust + 0.031 * siege
		_world.ambient_light_color = _fill.lerp(Color("bdc1c6"), dust).lerp(Color("a2b9cb"), siege)
		_world.fog_light_color = _fog.lerp(Color("c4b197"), dust).lerp(Color("829aaa"), siege)
		_world.ambient_light_color = _world.ambient_light_color.lerp(Color("9eafbf"), storm * 0.66)
		_world.fog_light_color = _world.fog_light_color.lerp(Color("7f94a4"), storm)
		_world.fog_sky_affect = lerpf(0.33 * dust + 0.16 * siege, 0.46, storm)
		_sun.light_color = _sun_color.lerp(Color("ffd8a4"), dust).lerp(Color("cedffc"), siege)
		# Radiance updates are expensive. Quantize only the distant clouds.
		if roundi(grade * 16) != roundi(_last * 16):
			sky.set_shader_parameter("overcast", roundf(grade * 16) / 16.0)
		if roundi(storm * 24) != roundi(_storm * 24):
			sky.set_shader_parameter("squall", roundf(storm * 24) / 24.0)
		_storm = storm
		_last = grade
	var fill := _fill_energy + dust * 0.054 + siege * 0.097
	var daylight := _sun_energy * (1.0 - 0.25 * dust - 0.15 * siege)
	fill *= 1.0 + 0.18 * clouds - 0.12 * rain
	daylight *= 1.0 - 0.47 * clouds - 0.36 * rain
	var outdoors := 1.0 - maxf(indoors, darkness)
	_world.ambient_light_energy = lerpf(lerpf(fill, 0.115, indoors), 0.003, darkness)
	_world.fog_density = _density * (1.0 + dust * 0.64 + siege * 1.04 + clouds * 0.26 + rain * 1.15) * outdoors
	_sun.light_energy = daylight * outdoors
	# Even a zero-energy light renders its four outdoor shadow maps.
	_sun.visible = indoors < 1.0
