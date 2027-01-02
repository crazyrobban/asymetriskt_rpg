extends SceneTree
## Exercise real click input, movement lock and damage with a stationary practice target.
const G := preload("res://inventory/gear.gd").ITEMS
const Imp := preload("res://enemies/demon_imp.tscn")
const Blade := preload("res://player/one_handed_blade.gd")
const RANGE := {
	G.Sword: 1.30, G.Axe: 1.18, G.Mace: 1.25, G.Dagger: 0.99,
	G.Sword | G.Shield: 1.30, G.Axe | G.Shield: 1.18, G.Mace | G.Shield: 1.25,
	G.Sword | G.RoundShield: 1.30, G.Axe | G.RoundShield: 1.18, G.Mace | G.RoundShield: 1.25,
	G.Greatsword: 1.60, G.Greataxe: 1.62,
	G.Staff: 1.52, G.Dagger | G.SecondDagger: 0.99, G.Sword | G.Staff: 1.40,
}
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(80).timeout.connect(func(): quit(1))


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	current_scene.imp_timer.stop()
	current_scene.raider.set_physics_process(false)
	var player: CharacterBody3D = current_scene.player
	var target := Imp.instantiate()
	target.position = Vector3.FORWARD * 1.18
	current_scene.get_node("Imps").add_child(target)
	target.set_physics_process(false)
	var count := 0
	for kit in RANGE:
		player.model.human.wear(kit)
		target.position = Vector3.FORWARD * RANGE[kit]
		for i in 6:
			await physics_frame
		for action in ["move_left", "move_right", "move_forward", "move_back"]:
			var paired: bool = kit in [G.Dagger | G.SecondDagger, G.Sword | G.Staff]
			for hand in (2 if paired else 1):
				# Isolate each contact from the previous loadout's stamina cost.
				player.stamina.current = player.stamina.MAXIMUM
				target.health = target.max_health
				Input.action_press(action)
				Input.action_press("attack")
				await player.attack_started
				var stop := player.position
				Input.action_release(action)
				Input.action_release("attack")
				while player.attack.progress < 1:
					await physics_frame
				var damage := Blade.base_damage(player.attack.weapon_id)
				if player.attack.use_left != bool(hand) or target.health != target.max_health - damage \
						or not stop.is_equal_approx(player.position):
					push_error("Kit %d %s hand %d, HP %d" % [kit, action, hand, target.health])
					failed = true
				count += 1
	if not failed:
		print("PASS: %d directional attacks, movement lock, active hand and single hit damage" % count)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
