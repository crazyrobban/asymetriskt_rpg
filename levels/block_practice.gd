extends "res://levels/test_level.gd"

const Imp := preload("res://enemies/demon_imp.tscn")
const Enemy := preload("res://enemies/melee_enemy.gd")

@onready var raider := $Raider
@onready var result: Label = $HUD/Result
@onready var imp_timer: Timer = $ImpTimer


func _ready() -> void:
	super()
	# Only the floor interacts with fallen imps and their hatchets.
	$Ground.set_collision_layer_value(2, true)
	_track_enemy(raider)
	imp_timer.timeout.connect(_spawn_imp)
	$ClearResult.timeout.connect(result.hide)


func _track_enemy(enemy: Enemy) -> void:
	enemy.strike.connect(_on_strike)
	enemy.defeated.connect(_show_result.bind(enemy.display_name + " defeated"))


func _nearest_enemy(point: Vector3) -> Enemy:
	var nearest: Enemy
	var best := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var distance := point.distance_squared_to(enemy.global_position)
		if enemy.health > 0 and distance < best:
			best = distance
			nearest = enemy
	return nearest


func _spawn_imp() -> void:
	if player.health <= 0:
		return
	# Prefer the open side of the shoulder camera. Rotate around the player
	# when the edge of the practice plane or another enemy is in the way.
	var offset: Vector3 = player.orbit.global_basis * Vector3(4, 0, -5.2)
	for i in 12:
		var point := player.global_position + offset.rotated(Vector3.UP, i * TAU / 12)
		point.y = 0.0
		if absf(point.x) > 49.0 or absf(point.z) > 49.0:
			continue
		var other := _nearest_enemy(point)
		if other and point.distance_to(other.global_position) < 1.0:
			continue
		var imp: Enemy = Imp.instantiate()
		imp.target = player
		imp.position = to_local(point)
		imp.rotation.y = atan2(point.x - player.position.x, point.z - player.position.z)
		$Imps.add_child(imp)
		_track_enemy(imp)
		break


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()


func _process(_delta: float) -> void:
	var enemy := _nearest_enemy(player.global_position)
	$HUD/Hint.visible = enemy == raider and raider.state == raider.State.IDLE \
			and player.position.distance_to(raider.position) > 3.0 and not result.visible
	$HUD/EnemyHealth.visible = enemy != null
	$HUD/EnemyHP.visible = enemy != null
	if enemy:
		$HUD/EnemyHealth.max_value = enemy.max_health
		$HUD/EnemyHealth.value = enemy.health
		$HUD/EnemyHP.text = "%s   ·   %d / %d" % [enemy.display_name, enemy.health, enemy.max_health]
	$HUD/NextImp.text = "Next imp in %d s" % ceili(imp_timer.time_left)
	var controls := "Left click to punch"
	if player.model.human.weapon.visible:
		controls = "Q  sweep    ·    Left click + W  overhead / A or D  swing / S  stab"
	if player.model.human.mace.visible:
		controls = "Q  sweep    ·    W + left click  overhead / knock off helm"
	elif player.model.human.dagger.visible:
		controls = "W + left click  head strike    ·    S + left click  stab"
	$HUD/Controls.text = controls + "    ·    Hold right mouse to block    ·    R to reset"
	$HUD/Cooldown.visible = player.attack.progress < 1.0 and player.health > 0
	$HUD/Cooldown.value = player.attack.progress
	$HUD/Health.value = player.health
	$HUD/HP.text = "%d / 100" % player.health


func _show_result(outcome: String) -> void:
	result.text = outcome
	result.modulate = Color("ffc5ab") if outcome.begins_with("-") else Color("fff0b0")
	result.show()
	$ClearResult.start()


func _on_strike(outcome: String) -> void:
	_show_result(outcome)
	if player.health == 0:
		imp_timer.stop()
		$HUD/NextImp.hide()
		$ClearResult.stop()
		player.set_physics_process(false)
		player.shield.hide()
		player.set_process(false)
		result.text = "Defeated   ·   R to retry"
