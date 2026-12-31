extends "res://tests/dimension_door.gd"
## Same input helpers and real physics world as the other Mage channel.

const Raider := preload("res://enemies/raider.tscn")
const Imp := preload("res://enemies/demon_imp.tscn")
const King := preload("res://enemies/cinder_king/king.tscn")
const Enemy := preload("res://enemies/melee_enemy.gd")


func spawn(scene: PackedScene, z: float) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.position = Vector3(0, 0, z)
	enemy.target = player
	current_scene.add_child(enemy)
	return enemy


func run() -> void:
	await check_windup()
	for role in ["Warrior", "Rogue"]:
		await start(role)
		key(KEY_2)
		await frames()
		check(not player.stasis and not player.spell_ready, role + " prepared Stasis")
		key(KEY_B)
		await frames()
		check(not current_scene.get_node("Inventory").screen.spell_book.get_node("ReadyStasis").visible,
				role + " received a Stasis button")
		key(KEY_B)
		await frames()
	await start("Mage")
	var spell = player.stasis
	key(KEY_B)
	await frames()
	var book = current_scene.get_node("Inventory").screen.spell_book
	book.get_node("ReadyStasis").pressed.emit()
	await frames(6)
	check(spell.armed and not player.focusing and not paused, "Ready from book")
	click(MOUSE_BUTTON_LEFT)
	await frames()
	check(not spell.channeling and player.mana == 100, "Empty cast charged mana")
	click(MOUSE_BUTTON_LEFT, false)
	var raider := spawn(Raider, -6.0)
	var barrier := wall(Vector3(0, 1, -3), Vector3(4, 3, 0.3))
	await frames()
	check(not spell.target, "Targeted through a solid wall")
	barrier.queue_free()
	await frames(8)
	check(spell.target == raider, "Aim did not find approaching humanoid")
	click(MOUSE_BUTTON_LEFT)
	await frames(1)
	var start_point := player.position
	var fixed := raider.transform
	var pose: Transform3D = raider.model.torso.transform
	var elapsed := raider.elapsed
	check(raider.in_stasis and player.focusing and not player.door.armed, "Hold failed")
	Input.action_press("move_forward")
	key(KEY_C)
	key(KEY_SPACE)
	await frames(59)
	Input.action_release("move_forward")
	check(raider.transform == fixed and raider.elapsed == elapsed and raider.model.torso.transform == pose,
			"Humanoid moved or changed pose")
	check(player.position == start_point and not player.sneaking and not player.jumping and player.mana == 80,
			"Mage control lock or one-second mana drain")
	raider._start_bleed(2, 0.98)
	await frames(4)
	check(raider.health == raider.max_health - 2 and raider.in_stasis, "Stasis prevented Bleed")
	click(MOUSE_BUTTON_LEFT, false)
	await frames(8)
	check(not raider.in_stasis and raider.transform != fixed and not player.spell_ready, "Release did not resume")
	raider.queue_free()
	await frames()
	var imp := spawn(Imp, -5.0)
	await frames(15)
	key(KEY_TAB)
	key(KEY_2)
	click(MOUSE_BUTTON_LEFT)
	await frames(2)
	var time: float = imp.animation.current_animation_position
	var bone: Transform3D = imp.rig.get_bone_global_pose(3)
	await frames(40)
	check(imp.in_stasis and imp.animation.current_animation_position == time
			and imp.rig.get_bone_global_pose(3) == bone, "Skeletal animation advanced")
	key(KEY_1)
	await frames()
	check(not imp.in_stasis and player.door.armed and not spell.armed
			and imp.animation.current_animation_position != time, "Switching spells left a frozen imp")
	key(KEY_2)
	player.mana = 1
	await frames()
	click(MOUSE_BUTTON_LEFT)
	await frames(5)
	check(not player.spell_ready and player.mana == 0 and not imp.in_stasis, "Exhaustion did not release")
	click(MOUSE_BUTTON_LEFT, false)
	player.mana = 100
	key(KEY_2)
	click(MOUSE_BUTTON_LEFT)
	await frames()
	check(imp.in_stasis, "Failed to recast")
	root.focus_exited.emit()
	check(not player.spell_ready and not imp.in_stasis, "Focus loss left a hold")
	root.focus_entered.emit()
	click(MOUSE_BUTTON_LEFT, false)
	key(KEY_2)
	click(MOUSE_BUTTON_LEFT)
	await frames()
	imp.take_damage(999)
	await frames()
	check(not player.focusing and not player.spell_ready, "Target death left the Mage rooted")
	click(MOUSE_BUTTON_LEFT, false)
	var boss := spawn(King, -12.0)
	await frames()
	key(KEY_2)
	click(MOUSE_BUTTON_LEFT)
	await frames()
	check(not boss.can_be_held() and not boss.in_stasis and not player.focusing, "Boss was held")
	click(MOUSE_BUTTON_LEFT, false)
	boss.queue_free()
	var far := spawn(Raider, -16.0)
	await frames()
	check(not spell.target, "Out-of-range target")
	far.position.z = -5.0
	await frames()
	click(MOUSE_BUTTON_LEFT)
	await frames()
	check(far.in_stasis, "Second humanoid did not freeze")
	player.take_damage(999)
	check(not player.focusing and not far.in_stasis, "Caster death left a frozen target")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: Mage Stasis, targeting, frozen poses, mana, immunity and interruptions")
	quit(1 if failed else 0)


func check_windup() -> void:
	await start("Mage")
	var foe := spawn(Raider, -1.2)
	await frames(19)
	check(foe.state == Enemy.State.SWING, "Expected an incoming mace swing")
	key(KEY_TAB)
	key(KEY_2)
	click(MOUSE_BUTTON_LEFT)
	await frames(1)
	var arm: Transform3D = foe.model.right_arm.transform
	await frames(298)
	check(player.health == player.MAX_HEALTH and player.mana == 1 and foe.in_stasis,
			"Hit during Stasis or wrong channel duration")
	check(foe.model.right_arm.transform == arm, "Mace continued through windup")
	await frames(1)
	check(not foe.in_stasis and not player.focusing and player.mana == 0, "Full bar must last five seconds")
	click(MOUSE_BUTTON_LEFT, false)
	await frames(44)
	check(player.health < player.MAX_HEALTH and foe.model.right_arm.transform != arm,
			"Frozen attack did not resume")
	foe.queue_free()
	await frames(138)
	check(player.mana == 5, "Mana did not recover after the two-second delay")
