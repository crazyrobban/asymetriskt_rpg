extends "res://levels/test_level.gd"

const Layout := preload("res://levels/world/valley_layout.gd")
const Terrain := preload("res://levels/world/terrain.gd")
const Village := preload("res://levels/world/settlement.gd")
const Vegetation := preload("res://levels/world/vegetation.gd")

@export var world_seed := 0
var plan: Layout
var _sails: Node3D
var _land: Node3D


func _ready() -> void:
	super()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			world_seed = argument.trim_prefix("--seed=").to_int()
	generate(world_seed if world_seed != 0 else randi_range(1, 999999))


func generate(value: int) -> void:
	if _land:
		_land.free()
		inventory.reset_travel_drops()
	_land = Node3D.new()
	_land.name = "Valley"
	add_child(_land)
	plan = Layout.new(value)
	Terrain.build(_land, plan, $RiverReflection.get_texture())
	_sails = Village.new().build(_land, plan)
	Vegetation.new().build(_land, plan)
	var z := plan.crossings[0].y + 17.0
	spawn.origin = plan.route_point(z) + Vector3.UP * 0.12
	player.transform = spawn
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = atan2(spawn.origin.x - plan.town.x, 23.0)
	player.shoulder.rotation.x = -0.125
	player.model.rotation.y = player.orbit.rotation.y
	player.reset_physics_interpolation()
	$HUD / Name.text = plan.village_name + " Valley"
	$HUD / Seed.text = "Seed %d    ·    R   New valley" % value
	inventory.gear.place_drop = _drop_point


func _drop_point(p: Vector3) -> Vector3:
	# Reject roofs, river beds and the far side of solid scenery.
	var origin := player.position + Vector3.UP
	var start := Vector3(p.x, origin.y, p.z)
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(origin, start, 1, [player.get_rid()])
	if not space.intersect_ray(ray).is_empty():
		return Vector3.INF
	ray.from = start
	ray.to = start + Vector3.DOWN * 1.85
	var ground := space.intersect_ray(ray)
	if ground.is_empty() or ground.position.y < Layout.WATER_LEVEL:
		return Vector3.INF
	return ground.position


func _process(delta: float) -> void:
	_sails.rotate_z(delta * 0.31)
	$HUD.visible = not escape_menu.visible and not inventory.get_node("Screen").visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		generate(1 + (plan.seed_value + randi_range(0, 999997)) % 999999)
