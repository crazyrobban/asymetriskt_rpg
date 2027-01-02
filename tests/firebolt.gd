extends "res://tests/dimension_door.gd"
## Real attack input, animated weapon tip and physics contacts. The test target
## has no pursuit AI, matching the shared practice raider.

const Gear := preload("res://inventory/gear.gd")
const Staff := preload("res://spells/firebolt_staff.gd")
const Raider := preload("res://enemies/raider.tscn")


func draw_staff() -> void:
	current_scene.inventory._toggle("FireboltStaff")
	await frames(9)
	var human = player.model.human
	check(human.drawn_id == Gear.ITEMS.FireboltStaff and human.weapon.name == "FireboltStaff",
			"Could not equip Firebolt Staff")
	check(player.hud._reticle == (player.door != null), "Free aim reticle for wrong class")
	var ember := human.weapon.get_node("staff") as MeshInstance3D
	var blue := human.weapons.Staff.get_node("staff") as MeshInstance3D
	check(ember.get_active_material(6) is ShaderMaterial and blue.get_active_material(6) is StandardMaterial3D,
			"Fire crystal changed the original staff")


func attack() -> void:
	click(MOUSE_BUTTON_LEFT)
	await frames(2)
	click(MOUSE_BUTTON_LEFT, false)


func run() -> void:
	for role in ["Warrior", "Rogue"]:
		await start(role)
		await draw_staff()
		await attack()
		await frames(24)
		check(player.mana == 100 and not player.attack.casting and player.attack.progress < 1.0
				and player.firebolts.get_child_count() == 0, "Invalid caster " + role)
	await start("Mage")
	await draw_staff()
	var dummy := Raider.instantiate()
	dummy.position.z = -9.0
	current_scene.add_child(dummy)
	await frames(3)
	key(KEY_TAB)
	await frames(8)
	check(player.target_lock.target == dummy and not player.hud._reticle, "Lock lost or two sights")
	var start_health: int = dummy.health
	await attack()
	await frames(18)
	var bolt := get_first_node_in_group("firebolts") as Node3D
	check(bolt != null and dummy.health == start_health, "No flight time")
	check(player.mana == 100 - Staff.COST and player.hud.values.z == player.mana, "Wrong cost")
	await attack()
	await frames(42)
	check(player.mana == 100 - Staff.COST and dummy.health == start_health - Staff.DAMAGE,
			"Cooldown, cost or single-hit damage")
	for distance in [-4.25, -0.65]:
		var shield := wall(Vector3(0, 1.6, distance), Vector3(6, 4, 0.02))
		await frames()
		await attack()
		await frames(56)
		check(dummy.health == start_health - Staff.DAMAGE, "Shot crossed thin cover or spawned beyond wall")
		shield.free()
	check(player.mana == 100 - Staff.COST * 3, "Missed shots not charged")
	player.mana = Staff.COST - 1
	await attack()
	await frames(22)
	check(player.attack.progress == 1.0 and player.mana == Staff.COST - 1, "Cast without mana")
	player.mana = Staff.COST
	await attack()
	await frames(57)
	check(player.mana == 0 and dummy.health == start_health - Staff.DAMAGE * 2, "Exact cost blocked")
	await frames(143)
	check(player.mana == 5, "Shot did not restart delayed recovery")
	key(KEY_H)
	await frames(24)
	player.mana = 100
	await attack()
	await frames(50)
	check(player.model.human.sheathed and player.mana == 100 and not player.attack.casting, "Stowed cast")
	key(KEY_H)
	await frames(35)
	await attack()
	await frames(4)
	current_scene.inventory._toggle("Staff")
	await frames(60)
	check(player.mana == 100 and player.model.human.drawn_id == Gear.ITEMS.Staff, "Swapped staff released bolt")
	await attack()
	await frames(52)
	check(player.mana == 100 and player.firebolts.get_child_count() == 0, "Ordinary staff cast a spell")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: class, crystal, cooldown, mana, locked target, cover, stowage and cancellation")
	quit(1 if failed else 0)
