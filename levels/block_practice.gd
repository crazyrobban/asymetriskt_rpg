extends "res://levels/test_level.gd"

const Skills := preload("res://characters/skill_slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Imp := preload("res://enemies/demon_imp.tscn")
const Enemy := preload("res://enemies/melee_enemy.gd")
const Demon := preload("res://enemies/demon_imp.gd")
const Archer := preload("res://enemies/warband/crossbow.gd")
const Shaman := preload("res://enemies/warband/shaman.gd")
const CrossbowImp := preload("res://enemies/warband/crossbow.tscn")
const ImpShaman := preload("res://enemies/warband/shaman.tscn")
const ImpAxeman := preload("res://enemies/warband/axeman.tscn")
# Stagger approach times and leave separate lanes to the player.
const PACK := [Vector3(0.8, 0, -4.95), Vector3(-4.8, 0, -4.55), Vector3(6.9, 0, -4.16)]
const WARBAND := [Vector3(0.7, 0, -5.3), Vector3(-3.4, 0, -6.8), Vector3(3.3, 0, -6.4)]
const PACK_LIMIT := 6

@onready var raider := $Raider
@onready var result: Label = $HUD/Result
@onready var imp_timer: Timer = $ImpTimer


func _ready() -> void:
	super()
	var prefs := get_node("/root/Preferences")
	for panel in [$HUD/Guide, $HUD/Cooldown, $HUD/Controls, $HUD/NextImp]:
		prefs.fit_window(panel, Vector2.ZERO)
	prefs.fit_window($HUD/EnemyHP, Vector2(1280, 0))
	for panel in [$HUD/Hint, $HUD/Result]:
		prefs.fit_window(panel, Vector2(640, 0))
	_prepare_materials()
	inventory.offer_relics()
	inventory.place_debug_chest(self, Vector3(-2.39, 0, 0.18), 1.12)
	_track_enemy(raider)
	imp_timer.timeout.connect(_spawn_imp)
	$ClearResult.timeout.connect(result.hide)


func _prepare_materials() -> void:
	# Prewarm the imp and spell shaders before players call the first pack.
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	var preview := SubViewport.new()
	preview.own_world_3d = true
	preview.size = Vector2i(4, 4)
	preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	var camera := Camera3D.new()
	camera.position.z = 1.0
	preview.add_child(camera)
	# Compatibility specializes the same material for light, shadows and fog.
	# Match this arena so the first impact can reuse the compiled shader.
	var sky := WorldEnvironment.new()
	sky.environment = $WorldEnvironment.environment
	preview.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = $Sun.shadow_enabled
	sun.directional_shadow_mode = $Sun.directional_shadow_mode
	sun.rotation = $Sun.rotation
	preview.add_child(sun)
	# Skinning and vertex colors use different shader variants from a quad.
	# Only render the imported model here, with no enemy controller or AI.
	var model := preload("res://enemies/warband/crossbow.glb").instantiate()
	model.position.y = -0.63
	model.get_node("ImpRig/Skeleton3D/Cinder").material_override = Archer.FINISH
	preview.add_child(model)
	preview.add_child(Archer.Bolt.new())
	var materials: Array[Material] = [
		preload("res://enemies/warband/ribbon.gd").shared_material(),
	]
	var shaders: Array[Shader] = [
		preload("res://enemies/warband/rite.gdshader"),
		preload("res://enemies/warband/glint.gdshader"),
	]
	if get_node("/root/Preferences").values.gore:
		shaders.append_array([preload("res://enemies/gore/wound.gdshader"),
				preload("res://enemies/gore/splatter.gdshader"), preload("res://enemies/gore/blade.gdshader")])
	for shader in shaders:
		var material := ShaderMaterial.new()
		material.shader = shader
		materials.append(material)
	var quad := QuadMesh.new()
	for material in materials:
		var sample := MeshInstance3D.new()
		sample.mesh = quad
		sample.material_override = material
		preview.add_child(sample)
	add_child(preview)
	var sparks := preload("res://enemies/impact.tscn").instantiate()
	preview.add_child(sparks)
	sparks.restart()
	RenderingServer.frame_post_draw.connect(preview.queue_free, CONNECT_ONE_SHOT)


func _track_enemy(enemy: Enemy) -> void:
	if enemy is Archer:
		# A bolt in flight can finish the fight after its shooter dies.
		enemy.fired.connect(func(bolt): bolt.strike.connect(_on_strike))
	else:
		enemy.strike.connect(_on_strike)
	if enemy is Shaman:
		enemy.restored.connect(_track_enemy)
	if enemy is Demon:
		enemy.weapon_deflected.connect(player.attack.deflect)
	if enemy.xp_reward > 0:
		enemy.defeated.connect(inventory.combat_reward.bind(enemy.xp_reward, enemy), CONNECT_ONE_SHOT)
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


func _spawn_pack(scenes := [Imp, Imp, Imp]) -> void:
	if player.health <= 0 or get_tree().paused:
		return
	var room := PACK_LIMIT - $Imps.get_child_count()
	if room <= 0:
		_show_result("Defeat an imp to call more")
		return
	# Bring a second pack in from the opposite side to avoid the same lanes.
	var facing := -1.0 if room <= PACK.size() else 1.0
	var lanes := PACK if scenes[0] == Imp else WARBAND
	for i in mini(room, scenes.size()):
		_spawn_imp(lanes[i] * facing, i == 1, scenes[i])


func _spawn_imp(start := Vector3(4, 0, -5.2), dodge_first := false, scene := Imp) -> void:
	if player.health <= 0:
		return
	# Prefer the open side of the shoulder camera. Rotate around the player
	# when the edge of the practice plane or another enemy is in the way.
	var offset: Vector3 = player.orbit.global_basis * start
	for i in 12:
		var point := player.global_position + offset.rotated(Vector3.UP, i * TAU / 12)
		point.y = 0.0
		if absf(point.x) > 49.0 or absf(point.z) > 49.0:
			continue
		var other := _nearest_enemy(point)
		if other and point.distance_to(other.global_position) < 1.0:
			continue
		var imp := scene.instantiate()
		if imp is Demon:
			imp.dodge_next = dodge_first
		imp.target = player
		imp.position = to_local(point)
		imp.rotation.y = atan2(point.x - player.position.x, point.z - player.position.z)
		$Imps.add_child(imp)
		_track_enemy(imp)
		break


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_G:
			_spawn_pack()
		KEY_T:
			_spawn_pack([ImpAxeman, CrossbowImp, ImpShaman])
		KEY_4:
			_spawn_pack([CrossbowImp])
		KEY_5:
			_spawn_pack([ImpShaman])
		KEY_6:
			_spawn_pack([ImpAxeman])
		KEY_7:
			# This is a separate, authored encounter. Keep the king out of
			# the timed spawner and the warband's replacement pool.
			if not get_tree().paused and not inventory.screen.visible:
				get_tree().change_scene_to_file("res://levels/cinder_trial/trial.tscn")
		KEY_8:
			if not get_tree().paused and not inventory.screen.visible:
				get_tree().change_scene_to_file("res://levels/road_practice/road.tscn")
		KEY_9:
			if not get_tree().paused and not inventory.screen.visible:
				if player.model.base_class == "Rogue" or player.character.is_empty():
					get_tree().change_scene_to_file("res://levels/rooftops/practice.tscn")
				else:
					_show_result("Choose a Rogue for rooftop practice")
		KEY_R:
			get_tree().reload_current_scene()


func _process(_delta: float) -> void:
	var enemy: Enemy = player.target_lock.target
	if player.stasis and is_instance_valid(player.stasis.target):
		enemy = player.stasis.target
	if not enemy or enemy.health <= 0:
		enemy = _nearest_enemy(player.global_position)
	$HUD/Hint.visible = not player.target_lock.target and enemy == raider and raider.state == raider.State.IDLE \
			and player.position.distance_to(raider.position) > 3.0 and not result.visible
	$HUD/EnemyHealth.display(enemy, $HUD/EnemyHP, player)
	$HUD/NextImp.text = "Imp in %d s" % ceili(imp_timer.time_left)
	$HUD/Controls.text = _controls(enemy)
	$HUD/Cooldown.visible = player.attack.progress < 1.0 and player.health > 0
	$HUD/Cooldown.value = player.attack.progress


func _controls(enemy: Enemy) -> String:
	if player.stasis and player.stasis.channeling:
		return "Release left mouse to end Stasis"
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
