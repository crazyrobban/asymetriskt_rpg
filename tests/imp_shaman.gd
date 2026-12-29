extends SceneTree
## The shaman must restore the fallen rig and its loose weapon, including
## after a prone finisher, dismemberment or a competing resurrection.

const Actor := preload("res://enemies/imp_actor.gd")
const Shaman := preload("res://enemies/warband/shaman.gd")
const Ragdoll := preload("res://enemies/imp_ragdoll.gd")
const State := Actor.State
const Blade := Actor.Blade
const Hatchet := preload("res://enemies/demon_imp.tscn")
const Bow := preload("res://enemies/warband/crossbow.tscn")
const Staff := preload("res://enemies/warband/shaman.tscn")
const Axe := preload("res://enemies/warband/axeman.tscn")

var player: CharacterBody3D
var imps: Node3D
var failed := false
var returned: Array[Actor] = []


func _initialize() -> void:
	run.call_deferred()
	create_timer(135.0, true).timeout.connect(func():
		push_error("Shaman encounter timed out")
		quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	seed(136)
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	current_scene.raider.target = null
	current_scene.raider.health = 1
	current_scene.imp_timer.stop()
	imps = current_scene.get_node("Imps")
	var prefs := root.get_node("Preferences")
	var was_enabled: bool = prefs.values.gore
	prefs.values.gore = true
	await frames(5)
	await mending()
	await cancelled_channels()
	for scene in [Hatchet, Bow, Staff, Axe]:
		await recover(scene)
	await interrupted_raise()
	prefs.values.gore = was_enabled
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: healing, interrupts, contested resurrection, same weapon, half HP, combat and one XP reward")
	quit(1 if failed else 0)


func spawn(scene: PackedScene, at: Vector3, awake := true) -> Actor:
	current_scene._spawn_imp(at, false, scene)
	var actor := imps.get_child(-1) as Actor
	if not awake:
		actor.target = null
	if actor is Shaman:
		actor.restored.connect(func(ally): returned.append(ally))
	return actor


func reset() -> void:
	for actor in imps.get_children():
		actor.queue_free()
	for node in current_scene.get_children():
		if node is Ragdoll:
			node.queue_free()
	returned.clear()
	player.health = 100
	await frames(5)


func wait_for_cast(healer: Shaman, limit := 165) -> bool:
	for i in limit:
		if healer.state == State.CAST:
			return true
		await physics_frame
	check(false, "Shaman did not start a cast")
	return false


func mending() -> void:
	var near := spawn(Axe, Vector3(1, 0, -4.8), false)
	var urgent := spawn(Bow, Vector3(-2, 0, -4.5), false)
	var healer := spawn(Staff, Vector3(0, 0, -6.5)) as Shaman
	near.take_damage(7)
	urgent.take_damage(24)
	player.health = 61
	if not await wait_for_cast(healer):
		return
	await frames(16)
	var time := healer.elapsed
	check(urgent.healer == healer and not near.healer and healer.animation.current_animation == "Mend",
			"Expected a telegraph on the ally with least health left")
	paused = true
	await frames(30)
	check(healer.elapsed == time and urgent.health == 6, "Mend advanced during pause")
	paused = false
	healer.take_damage(1)
	await frames(82)
	check(not urgent.healer and urgent.health == 6 and not current_scene.has_node("Mend"),
			"Interrupted spell still healed or left its reservation")
	if not await wait_for_cast(healer):
		return
	await frames(68)
	check(urgent.health == 24 and near.health == 73 and player.health == 61
			and current_scene.raider.health == 1, "Mend amount or faction check failed")
	urgent.health = urgent.max_health
	await frames(190)
	check(near.health == 73 and healer.state != State.CAST, "Mending ignored its cooldown")
	if not await wait_for_cast(healer, 230):
		return
	await frames(67)
	check(near.health == near.max_health, "Mend exceeded the health cap")
	await reset()


func cancelled_channels() -> void:
	var ally := spawn(Bow, Vector3(0, 0, -3.2), false)
	var caster := spawn(Staff, Vector3(0, 0, -6.5)) as Shaman
	ally.take_damage(10)
	if not await wait_for_cast(caster):
		return
	var wall := StaticBody3D.new()
	var panel := CollisionShape3D.new()
	panel.shape = BoxShape3D.new()
	panel.shape.size = Vector3(2.5, 2.4, 0.1)
	wall.add_child(panel)
	wall.position = Vector3(0, 1.2, -4.7)
	current_scene.add_child(wall)
	await frames(80)
	check(ally.health == 20 and not ally.healer and not current_scene.has_node("Mend"),
			"Shaman healed through cover")
	wall.queue_free()
	if not await wait_for_cast(caster):
		return
	ally.take_damage(100)
	var body := ally.remains
	await frames(6)
	check(caster.state != State.CAST and not current_scene.has_node("Mend"), "Mend followed a dead patient")
	if not await wait_for_cast(caster, 550):
		return
	check(body.claimed_by == caster and current_scene.has_node("Raise"), "Failed to target the new corpse")
	body.queue_free()
	await frames(6)
	check(caster.state != State.CAST and not current_scene.has_node("Raise") and returned.is_empty(),
			"Removing the corpse left an active spell")
	caster.take_damage(20)
	await frames(135)
	check(caster.health == 36 and caster.state != State.CAST, "A lone shaman healed itself")
	await reset()


func wait_for_rest(body: Ragdoll) -> bool:
	for i in 650:
		if not is_instance_valid(body):
			break
		if body.is_in_group("fallen_imps"):
			check(not body.is_physics_processing(), "Moving corpse became eligible")
			return true
		await physics_frame
	check(false, "Corpse or weapon never settled")
	return false


func kit(rig: Skeleton3D) -> Array:
	var result := []
	for part in rig.get_children():
		if part is MeshInstance3D and part.visible:
			result.append(part.name)
	return result


func recover(scene: PackedScene) -> void:
	var original := spawn(scene, Vector3(-1, 0, -4.2), false)
	var rig := original.rig
	var worn := kit(rig)
	var mesh: Mesh = rig.get_node("Cinder").mesh
	var maximum := original.max_health
	var xp: int = player.progression.total_xp + original.xp_reward
	await frames(4)
	if scene == Hatchet:
		var frame := rig.global_transform * rig.get_bone_global_pose(rig.find_bone("Shin.L"))
		original.health = 1
		original.receive_hit(Blade.Move.RIGHT, 0, Vector3.LEFT * 5.0, Actor.Gear.ITEMS.Sword,
				false, frame * Vector3(0, 0.14, 0), Vector3.UP)
		check(original.severed == "Shin.L", "Missing dismembered test case")
	else:
		if scene == Axe:
			original.receive_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
			await frames(22)
			check(original.state == State.PRONE, "Missing prone finisher")
		original.take_damage(maximum, Vector3(-9, 1, -3), 5.0)
	var body := original.remains
	if not await wait_for_rest(body):
		await reset()
		return
	check(not is_instance_valid(original) and player.progression.total_xp == xp, "Original defeat failed")
	var grip := body.bone_world(&"Hatchet")
	var healer := spawn(Staff, Vector3(1.7, 0, -5.3)) as Shaman
	if not await wait_for_cast(healer):
		await reset()
		return
	await frames(142)
	check(body.claimed_by == healer and returned.is_empty() and healer.animation.current_animation == "Raise",
			"Raised before the staff came down")
	await frames(11)
	healer.target = null
	if returned.size() != 1:
		check(false, "Expected exactly one revived imp")
		await reset()
		return
	var ally := returned[0]
	check(ally.rig == rig and ally.scene_file_path == scene.resource_path and kit(rig) == worn,
			"Replaced the original model, weapon or armor")
	check(ally.health == maximum / 2 and ally.xp_reward == 0 and ally.target == player
			and ally.is_in_group("enemies") and ally.state == State.RECLAIM,
			"Wrong initial health, XP or targeting after resurrection")
	check(not is_instance_valid(body) and get_nodes_in_group("fallen_imps").is_empty(), "Duplicate remains")
	var start := ally.position
	paused = true
	await frames(25)
	check(ally.position == start and ally.weapon_frame().origin.distance_to(grip.origin) < 0.003,
			"Pickup advanced during pause")
	paused = false
	# Block the direct approach for one role and stand on the weapon for
	# another. Both should get a hand to the grip before lifting it.
	var home := player.position
	if scene == Bow or scene == Axe:
		player.position = start.lerp(grip.origin, 0.54 if scene == Bow else 1.0)
		player.position.y = 0.0
	var picked := false
	var stationary := 0
	for i in 360:
		if not ally.reclaim:
			break
		var weapon := ally.weapon_frame()
		if not ally.reclaim.holding:
			stationary += 1
			check(weapon.origin.distance_to(grip.origin) < 0.003
					and weapon.basis.y.distance_to(grip.basis.y) < 0.003, "Weapon followed the rising hand")
		elif not picked:
			picked = true
			var hand := rig.global_transform * rig.get_bone_global_pose(rig.find_bone("Hand.R"))
			var palm := hand * (Vector3.UP * 0.061)
			check(stationary < 265 and palm.distance_to(grip.origin) < 0.04, "Pickup stalled or missed the grip")
		await physics_frame
	player.position = home
	check(picked and stationary > 75 and not ally.reclaim and ally.weapon_frame().origin.y > 0.4,
			"Waiting for a genuine rise, reach and lift")
	check(ally.health == maximum / 2 and ally.mend_delay > 0.0, "Imp did not return at half health")
	check(rig.get_node("Cinder").mesh == mesh and not rig.has_node("Cinder/Wounds"), "Old wounds persisted")
	var before: int = player.health
	for i in 350:
		if player.health < before:
			break
		await physics_frame
	check(player.health < before, "Revived " + ally.display_name + " did not attack")
	ally.take_damage(maximum)
	await frames(2)
	check(player.progression.total_xp == xp, "Second defeat duplicated XP")
	await reset()


func interrupted_raise() -> void:
	var victim := spawn(Hatchet, Vector3(0, 0, -4), false)
	victim.take_damage(100)
	var body := victim.remains
	if not await wait_for_rest(body):
		return
	var first := spawn(Staff, Vector3(1.9, 0, -5.3)) as Shaman
	var second := spawn(Staff, Vector3(-1.9, 0, -5.3)) as Shaman
	await frames(18)
	var channel := body.claimed_by as Shaman
	if not channel:
		check(false, "Neither caster reserved the body")
		return
	var other := second if channel == first else first
	check(other.state != State.CAST, "Two shamans reserved one body")
	channel.receive_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
	check(not body.claimed_by and channel.state == State.PRONE, "Sweep did not cancel the rite")
	if not await wait_for_cast(other):
		return
	check(body.claimed_by == other, "Second caster could not take over a cancelled spell")
	await frames(195)
	check(returned.size() == 1 and not is_instance_valid(body), "A corpse produced duplicate revivals")
	if returned.size() == 1:
		var rising := returned[0]
		var grip := rising.weapon_frame()
		check(rising.reclaim and not rising.reclaim.holding, "Expected to catch an unarmed imp")
		rising.take_damage(100, Vector3.RIGHT * 18.0)
		var second_fall := rising.remains
		await frames(4)
		check(not is_instance_valid(returned[0]), "A rising imp was invulnerable")
		if await wait_for_rest(second_fall):
			var settled := second_fall.bone_world(&"Hatchet")
			check(grip.is_equal_approx(settled), "Killing an unarmed imp moved its grounded weapon")
	await reset()
