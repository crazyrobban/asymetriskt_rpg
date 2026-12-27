extends "res://levels/world/exploration.gd"

const Route := preload("res://levels/world/north_road/route.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Landmarks := preload("res://levels/world/north_road/landmarks.gd")

var plan: Route
var current_zone := -1
var _sails: Array[Node3D] = []


func _build(value: int) -> void:
	# The distant landscape is already hidden in the valley fog.
	$Player/Orbit/Shoulder/Camera3D.far = 640
	$RiverReflection/Camera3D.far = 640
	plan = Route.new(value)
	_sails.clear()
	for index in Route.ZONES.size():
		var zone := Node3D.new()
		zone.name = Route.ZONES[index].id
		_land.add_child(zone)
		Landscape.new().build(zone, plan, index, $RiverReflection.get_texture())
		var landmarks := Landmarks.new()
		landmarks.build(zone, plan, index)
		_sails.append_array(landmarks.sails)
	# Optional playtest start. All zones still exist, including the road behind us.
	var start := 0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--zone="):
			start = clampi(argument.trim_prefix("--zone=").to_int() - 1, 0, Route.ZONES.size() - 1)
	var z := -Route.START - start * Route.LENGTH
	spawn.origin = plan.route_point(z) + Vector3.UP * 0.12
	player.orbit.rotation.y = atan2(spawn.origin.x - plan.road_x(z - 3), 3)
	current_zone = -1


func _process(delta: float) -> void:
	super(delta)
	for sail in _sails:
		sail.rotate_z(delta * 0.31)
	var index := Route.zone_at(player.position.z)
	if index != current_zone:
		current_zone = index
		var zone: Dictionary = Route.ZONES[index]
		$HUD/Name.text = "%02d   %s" % [index + 1, zone.name]
		var status: String = "Safe" if Route.is_safe(player.position.z) else zone.danger + " danger"
		$HUD/Seed.text = "%s   ·   %s   ·   Seed %d   ·   R   New route" % [zone.type, status, world_seed]
