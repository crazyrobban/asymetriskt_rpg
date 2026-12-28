extends "res://levels/test_level.gd"

const Skills := preload("res://characters/skill_slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Imp := preload("res://enemies/demon_imp.tscn")
const Enemy := preload("res://enemies/melee_enemy.gd")

@onready var raider := $Raider
@onready var result: Label = $HUD/Result
@onready var imp_timer: Timer = $ImpTimer


func _ready() -> void:
	super()
	_track_enemy(raider)
	imp_timer.timeout.connect(_spawn_imp)
	$ClearResult.timeout.connect(result.hide)


func _track_enemy(enemy: Enemy) -> void:
	enemy.strike.connect(_on_strike)
	enemy.defeated.connect(player.gain_xp.bind(enemy.xp_reward), CONNECT_ONE_SHOT)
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
	var enemy: Enemy = player.target_lock.target
	if not enemy or enemy.health <= 0:
		enemy = _nearest_enemy(player.global_position)
	$HUD/Hint.visible = not player.target_lock.target and enemy == raider and raider.state == raider.State.IDLE \
			and player.position.distance_to(raider.position) > 3.0 and not result.visible
	$HUD/EnemyHealth.display(enemy, $HUD/EnemyHP, player)
	$HUD/NextImp.text = "Next imp in %d s" % ceili(imp_timer.time_left)
	$HUD/Controls.text = _controls(enemy)
	$HUD/Cooldown.visible = player.attack.progress < 1.0 and player.health > 0
	$HUD/Cooldown.value = player.attack.progress


func _controls(enemy: Enemy) -> String:
	if player.focusing:
		return "Release left mouse to close the doors"
	if player.spell_ready:
		return "Right mouse to cancel aiming and return to combat"
	var weapon: int = player.model.human.drawn_id
	if not weapon:
		var action := "H  Draw weapon" if player.model.human.weapon_id else "I  Equip a weapon"
		return "Left mouse  Punch      ·      " + action
	var sweep: String = player.skill_slots.key_for(Skills.SWEEP)
	var trauma: String = player.skill_slots.key_for(Skills.TRAUMA)
	if weapon == Gear.ITEMS.Dagger and enemy and enemy.get("helmet_on") == false:
		if not trauma:
			return "K  Assign Trauma Attack to Q or E"
		return trauma + "  Trauma Attack     ·     Face the exposed head"
	if not sweep:
		return "K  Assign Sweep to Q or E     ·     Left mouse  Attack"
	if weapon == Gear.ITEMS.Mace and enemy and enemy.get("helmet_on") == true:
		return sweep + "  Sweep, then W + left mouse to knock off the helm"
	return sweep + "  Sweep    ·    W + click  Overhead    ·    S + click  Stab"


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
