extends SceneTree
## Exercise real sweep/stab inputs at 60 physics ticks per second.

const Slots := preload("res://characters/slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Blood := preload("res://enemies/gore/blood.gd")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(45.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func stab() -> void:
	Input.action_press("move_back")
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	Input.action_release("move_back")


func run() -> void:
	root.get_node("Preferences").values.gore = true
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var player: CharacterBody3D = current_scene.player
	var enemy: CharacterBody3D = current_scene.raider
	player.model.human.wear(Gear.ITEMS.Sword)
	player.shoulder.rotation.x = -0.32
	enemy.target = null
	enemy.position = Vector3.FORWARD * 1.3
	enemy.rotation.y = PI
	await frames(5)
	Input.action_press("skill_q")
	await frames(3)
	Input.action_release("skill_q")
	await frames(55)
	check(enemy.opening() > 0, "Sweep did not land")
	await stab()
	for i in 45:
		if enemy.health < 100:
			break
		await physics_frame
	check(enemy.health == 90 and enemy.bleed_ticks == 6 and enemy.opening() > 0,
			"Stab must deal 10 and apply Bleed without consuming the overhead")
	var drops := enemy.get_node_or_null("Bleeding/Drops")
	check(drops != null and drops.emitting, "Missing bleed particles")
	for frame in range(1, 421):
		await physics_frame
		var ticks := mini(6, floori(frame / 60.0))
		if enemy.health != 90 - ticks * 2 or enemy.bleed_ticks != 6 - ticks:
			check(false, "Unexpected bleed at frame %d, health %d" % [frame, enemy.health])
			break
		if frame == 55:
			var pool := get_first_node_in_group("bleed_pools")
			check(pool != null and pool._pool != null and pool._pool.scale.x > 0.4,
					"Prone stab left no growing blood pool")
		if frame == 200:
			enemy.position.x += 0.67
		if frame == 255:
			check(get_nodes_in_group("bleed_pools").size() == 2, "Bleed failed to follow moving enemy")
			enemy.position.x -= 0.67
		if frame == 24 and "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/screenshots/prone-stab.png")
		if frame == 110 and "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/screenshots/bleeding.png")
	check(not is_instance_valid(drops), "Particles outlived Bleed")
	await stab()
	await frames(60)
	check(enemy.health == 68 and enemy.bleed_ticks == 0, "Standing stab applied Bleed")
	# Reapplication refreshes one timer. Bleed must stop on lethal damage.
	root.get_node("Preferences").values.gore = false
	root.get_node("Preferences").applied.emit()
	await frames(2)
	check(not get_first_node_in_group("bleed_pools"), "Disabling gore left pools behind")
	enemy.health = 100
	enemy.receive_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
	enemy.receive_hit(Blade.Move.STAB, 0, Vector3.ZERO)
	var effect := enemy.get_node("Bleeding")
	check(not effect.get_node("Drops").emitting and effect.get_node("Status").visible,
			"Disabling gore should hide only the particles")
	await frames(36)
	enemy.receive_hit(Blade.Move.STAB, 0, Vector3.ZERO)
	await frames(40)
	check(enemy.health == 80 and enemy.get_node("Bleeding") == effect, "Bleed stacked")
	await frames(25)
	check(enemy.health == 78 and enemy.bleed_ticks == 5, "Refresh did not reset the timer")
	check(not get_first_node_in_group("bleed_pools"), "Gore off still left pools")
	enemy.health = 2
	await frames(65)
	check(enemy.health == 0 and not is_instance_valid(effect) and enemy.bleed_ticks == 0,
			"Lethal tick left Bleed active")
	await check_imp_stabs()
	await check_hillside()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: prone stab, particles, six 2 HP ticks, recovery, standing stab and imp hits at both height limits")
	quit(1 if failed else 0)


func check_hillside() -> void:
	root.get_node("Preferences").values.gore = true
	var scene := Node3D.new()
	root.add_child(scene)
	var bank := StaticBody3D.new()
	scene.add_child(bank)
	bank.position.y = 40.0
	bank.rotation.z = 0.28
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10, 0.2, 60)
	shape.shape = box
	shape.position.y = -0.1
	bank.add_child(shape)
	var actor := CharacterBody3D.new()
	scene.add_child(actor)
	await frames(2)
	# Deliver an entire batch in a single frame, as on a busy peer.
	for i in Blood.POOL_LIMIT + 5:
		actor.position = bank.to_global(Vector3(1, 0, i - 18))
		Blood.bleed(actor)
	await frames(4)
	var traces := get_nodes_in_group(Blood.POOLS)
	check(traces.size() == Blood.POOL_LIMIT, "Simultaneous ticks exceeded the pool budget")
	for trace in traces:
		check(trace._pool and trace._pool.global_basis.y.dot(bank.global_basis.y) > 0.999,
				"Blood pool did not follow the hillside")
	scene.queue_free()
	await process_frame


func check_imp_stabs() -> void:
	var saves := DirAccess.create_temp("bleeding")
	Slots.directory = saves.get_current_dir()
	for i in Slots.CLASSES.size():
		var role: String = Slots.CLASSES[i]
		check(Slots.create(i, role, role) == OK, "Slot creation")
		for height in [160, 205]:
			Slots.update_appearance(i, {"height": height})
			change_scene_to_file("res://levels/block_practice.tscn")
			await scene_changed
			current_scene.player.model.human.wear(Gear.ITEMS.Sword)
			var imp := preload("res://enemies/demon_imp.tscn").instantiate()
			imp.position = Vector3.FORWARD * 1.15
			imp.rotation.y = PI
			current_scene.get_node("Imps").add_child(imp)
			imp.health = 14
			imp.receive_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
			await frames(24)
			await stab()
			await frames(45)
			check(imp.health == 4 and imp.bleed_ticks == 6, "%s %d missed prone imp" % [role, height])
			await frames(110)
			check(not is_instance_valid(imp), "%s %d imp survived Bleed" % [role, height])
