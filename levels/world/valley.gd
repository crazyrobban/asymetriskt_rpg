extends "res://levels/world/exploration.gd"

const Terrain := preload("res://levels/world/terrain.gd")
const Village := preload("res://levels/world/settlement.gd")
const Vegetation := preload("res://levels/world/vegetation.gd")

var plan: Layout
var _sails: Node3D


func _build(value: int) -> void:
	plan = Layout.new(value)
	Terrain.build(_land, plan, $RiverReflection, _grass)
	_sails = await Village.new().build(_land, plan)
	await Vegetation.new().build(_land, plan)
	var z := plan.crossings[0].y + 17.0
	spawn.origin = plan.route_point(z) + Vector3.UP * 0.12
	player.orbit.rotation.y = atan2(spawn.origin.x - plan.town.x, 23.0)
	$HUD/Travel.valley(plan.village_name, value)


func _process(delta: float) -> void:
	super(delta)
	_sails.rotate_z(delta * 0.31)
