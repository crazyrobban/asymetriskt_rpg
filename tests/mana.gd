extends "res://tests/dimension_door.gd"

const Mana := preload("res://spells/mana.gd")


func run() -> void:
	for fps in [20, 30, 60, 120, 144]:
		var magic := Mana.new()
		check(magic.spend(100) and not magic.spend(1), "Empty pool at %d" % fps)
		for frame in fps * 2:
			magic.recover(1.0 / fps)
		check(magic.current == 0, "Early mana at %d" % fps)
		for frame in fps:
			magic.recover(1.0 / fps)
		check(magic.current == 5, "Incorrect recharge at %d" % fps)
		magic.recover(0.19)
		check(magic.spend(5), "Exact cost blocked")
		magic.recover(2.1)
		check(magic.current == 0, "Credited partial recovery from before the last cast")
		check(not magic.spend(1) and not magic.spend(-1), "Invalid cost accepted")
		magic.recover(0.1)
		check(magic.current == 1, "Failed attempt delayed recovery")
		magic.recover(35)
		check(magic.current == 100, "Overfilled bar")
		magic.channel(0.125, 4)
		check(magic.spend(10), "Cannot interrupt channel")
		magic.channel(0.025, 20)
		check(magic.current == 89, "Spell swaps erased fractional costs")
	await start("Mage")
	for cast in 4:
		check(player.magic.spend(20), "Rapid cast failed")
		await frames(61)
		check(player.mana == 80 - cast * 20, "Regenerated during repeated use")
	await frames(120)
	check(player.mana == 25 and player.hud.values.z == player.mana, "Idle recovery or HUD delayed")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: delayed regeneration, fractional casts, 20–144 Hz, exhaustion, repeated shots and HUD")
	quit(1 if failed else 0)
