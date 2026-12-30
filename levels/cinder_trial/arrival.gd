extends "res://interface/journey.gd"
## Give the renderer the actual skin, shadow, fire, impact and loot passes
## before the first swing. Nothing here advances the encounter or plays audio.

const King := preload("res://enemies/cinder_king/king.gd")
const Chest := preload("res://loot/loot_chest.tscn")
const Impact := preload("res://enemies/impact.tscn")


func prepare(trial: Node3D) -> void:
	hold(trial)
	_art = preload("res://levels/cinder_trial/threshold.webp")
	_title = "Cinder Trial"
	_practice = true
	advance(5)
	await next_frame()
	# A fresh GL cache can spend several seconds linking the first set
	# of materials. Split that work over a few draws so progress is visible.
	var parts: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in trial.player.model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh and mesh.is_visible_in_tree():
			parts.append(mesh)
	for mesh in parts:
		mesh.hide()
	trial.king.hide()
	trial.get_node("Perimeter").hide()
	show_world()
	await next_frame()
	advance(16)
	trial.get_node("Perimeter").show()
	await next_frame()
	advance(25)
	trial.king.show()
	await next_frame()
	advance(34)
	for i in parts.size():
		parts[i].show()
		if (i + 1) % 3 == 0 or i == parts.size() - 1:
			advance(34 + 30 * (i + 1) / parts.size())
			await next_frame()
	advance(68)
	var props := _effects(trial)
	await next_frame()
	advance(78)
	# At melee distance the furnace also lights the player's armour.
	var light := OmniLight3D.new()
	light.position.y = 2.8
	light.omni_range = 6.4
	props.add_child(light)
	await next_frame()
	advance(91)
	var reward: StaticBody3D = Chest.instantiate()
	reward.collision_layer = 0
	reward.collision_mask = 0
	props.add_child(reward)
	await next_frame()
	props.queue_free()
	await next_frame()
	advance(100)
	release(true)


func _effects(trial: Node3D) -> Node3D:
	var props := Node3D.new()
	props.process_mode = PROCESS_MODE_ALWAYS
	trial.add_child(props)
	var point: Vector3 = trial.player.global_position + Vector3.FORWARD * 2.8
	props.global_position = point
	var burst := King.Eruption.new(1.0, 1.8, true)
	burst.position = point
	props.add_child(burst)
	var coal := King.Assault.Meteor.new(point + Vector3.UP, point, 0, 0)
	props.add_child(coal)
	coal.advance(8.0)
	var sparks: CPUParticles3D = Impact.instantiate()
	sparks.position.y = 1.0
	props.add_child(sparks)
	sparks.restart()
	var smoke := King.Cinders.new(trial.king.model.rig)
	props.add_child(smoke)
	smoke.emitting = true
	return props
