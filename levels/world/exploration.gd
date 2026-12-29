extends "res://levels/test_level.gd"

const Layout := preload("res://levels/world/valley_layout.gd")

@export var world_seed := 0
var party_seed := 0
var _land: Node3D


func _ready() -> void:
	super()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			world_seed = argument.trim_prefix("--seed=").to_int()
	if party_seed:
		world_seed = party_seed
	await generate(world_seed if world_seed != 0 else randi_range(1, 999999))


func generate(value: int) -> void:
	if player.door:
		player.door.cancel()
	if _land:
		_land.free()
		inventory.reset_travel_drops()
	_land = Node3D.new()
	_land.name = "Valley"
	add_child(_land)
	world_seed = value
	await _build(value)
	player.transform = spawn
	player.velocity = Vector3.ZERO
	player.shoulder.rotation.x = -0.125
	player.model.rotation.y = player.orbit.rotation.y
	player.reset_physics_interpolation()
	inventory.gear.place_drop = _drop_point


func _build(_value: int) -> void:
	pass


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
	if ground.is_empty():
		return Vector3.INF
	if ground.position.y < Layout.WATER_LEVEL and not ground.collider.get_meta(&"dry_underground", false):
		return Vector3.INF
	return ground.position


func _process(_delta: float) -> void:
	$HUD.visible = not escape_menu.visible and not inventory.screen.visible
	if $HUD.visible:
		$HUD/Travel.face(player.orbit.rotation.y)


func _unhandled_input(event: InputEvent) -> void:
	if not party_seed and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		generate(1 + (world_seed + randi_range(0, 999997)) % 999999)
