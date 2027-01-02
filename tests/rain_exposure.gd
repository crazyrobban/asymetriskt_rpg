extends "res://tests/dimension_door.gd"
## Drive one wearer's exposure through an entire storm. The same kit is used
## by local characters and companions, with a different material per wearer.

const Gear := preload("res://inventory/gear.gd")
const Staff := preload("res://spells/firebolt_staff.gd")
const Human := preload("res://player/human.gd")


func run() -> void:
	await start("Mage")
	var wearer: Human = player.model.human
	var bag: Node = current_scene.inventory
	bag._toggle("Cape")
	bag._toggle("Hat")
	wearer.rainfall(1.0, 5.0)
	check(wearer._skin_film == Vector2(1, 0), "A raised hood should keep the face dry")
	bag._toggle("Hat")
	wearer.rainfall(1.0, 2.0)
	check(wearer._skin_film == Vector2(1, 0.5), "A cape alone should leave the face exposed")
	wearer.rainfall(1.0, 3.0)
	check(wearer._skin_film == Vector2.ONE, "The face stayed dry while gear was saturated")
	if DisplayServer.get_name() != "headless":
		check(wearer._complexion.get_shader_parameter("rain_film") == Vector2.ONE, "Skin missed shader update")
	bag._toggle("Hat")
	wearer.rainfall(1.0, 2.0)
	check(wearer._skin_film.y > 0.0 and wearer._skin_film.y < 0.99, "Hood did not dry face gradually")
	bag._hide_helmet(true)
	wearer.rainfall(1.0, 3.0)
	check(wearer._skin_film == Vector2.ONE, "An invisible hood kept the rain off")
	wearer.rainfall(0.0, 13.0)
	check(wearer._skin_film == Vector2.ZERO, "Skin did not dry under shelter")
	bag._toggle("Staff")
	wearer.rainfall(1.0, 5.0)
	check(not wearer._steam, "Cold crystal released steam")
	bag._toggle("FireboltStaff")
	await frames(32)
	check(wearer.drawn_id == Gear.ITEMS.FireboltStaff, "Firebolt Staff missing")
	wearer.rainfall(0.0, 5.0)
	check(not wearer._steam, "Dry air triggered steam")
	wearer.rainfall(1.0, 2.0)
	var puff := wearer._steam
	check(puff != null, "Rain did not reach the exposed fire crystal")
	if puff:
		check(puff.emitting and puff.one_shot and not puff.local_coords and puff.lifetime < 1.0, "Steam should dissipate in world space")
		check(puff.global_position.distance_to(wearer.weapon.to_global(Staff.TIP)) < 0.095, "Steam detached from crystal")
		var delay := puff._remaining
		check(delay > 1.0 and delay < 5.0, "Missing pause between steam puffs")
		wearer.rainfall(0.0, 6.0)
		check(delay == puff._remaining, "The sheltered crystal kept steaming")
		wearer.sheathed = true
		wearer.rainfall(1.0, 6.0)
		check(delay == puff._remaining, "Stowed staff kept steaming")
		wearer.sheathed = false
		wearer.rainfall(0.5, 1.0)
		check(is_equal_approx(puff._remaining, delay - 0.5), "Light rain did not slow the steam")
		wearer.rainfall(1.0, delay)
		check(wearer._steam == puff and puff._remaining >= 1.45, "Emitter was replaced or failed to restart")
	await frames(4)
	current_scene.queue_free()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: skin sheen, hood coverage, drying, hidden hood, hot crystal, exposure and stowage")
	quit(1 if failed else 0)
