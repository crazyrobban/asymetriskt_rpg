extends SceneTree

const Blade := preload("res://player/one_handed_blade.gd")
const Gear := preload("res://inventory/gear.gd")
var player: CharacterBody3D
var raider: CharacterBody3D
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(30).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func press_skill(code := KEY_E) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	raider = current_scene.raider
	raider.target = null
	raider.rotation.y = PI
	raider.position = Vector3.FORWARD * 1.1
	player.shoulder.rotation.x = -0.3
	player.model.human.wear(Gear.ITEMS.Dagger)
	await frames(24)
	press_skill()
	await frames(3)
	check(player.attack.progress == 1.0, "E attacked a helmet")
	raider.apply_hit(Blade.Move.TRAUMA, 0, Vector3.ZERO, Gear.ITEMS.Dagger, true)
	check(raider.health == 100 and not raider.trauma_active, "Armor did not block Trauma")
	raider.apply_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
	raider.apply_hit(Blade.Move.OVERHEAD, raider.opening(), Vector3.ZERO, Gear.ITEMS.Mace)
	await frames(155)
	raider.apply_hit(Blade.Move.TRAUMA, 0, Vector3.ZERO, Gear.ITEMS.Dagger, false)
	raider.apply_hit(Blade.Move.TRAUMA, 0, Vector3.ZERO, Gear.ITEMS.Sword, true)
	check(raider.health == 95 and not raider.trauma_active, "Body hit or sword applied Trauma")
	check(not current_scene.has_node("TraumaImpact"), "Rejected strike played Trauma feedback")
	# The falling capsule can push the player back a different distance each run.
	player.position = Vector3.ZERO
	player.orbit.rotation.y = PI
	check(player.trauma_move() < 0, "E targeted behind the player")
	player.orbit.rotation.y = 0.0
	await frames(65)
	var prompt: Control = current_scene.inventory.get_node("Prompt")
	check(prompt.text.contains("Trauma Attack") and prompt.text.contains("[Tab]"), "Missing target or Trauma Attack")
	check(prompt.get_rect().end.y <= player.hud.size.y - 32 - player.hud.loadout_height,
			"Stacked prompts obscured equipment")
	press_skill()
	for i in 35:
		await physics_frame
		if raider.trauma_active:
			break
	check(raider.health == 90 and raider.trauma_units == 325, "First hit should add 3.25")
	check(is_equal_approx(raider.trauma_remaining, 5.0), "Wrong initial duration")
	var impact := current_scene.get_node_or_null("TraumaImpact")
	check(impact != null and impact.global_position.distance_to(raider.head_center()) < 0.1,
			"Missing Trauma feedback at the exposed head")
	await frames(9)
	check(impact != null and impact.get_node("Sparks").emitting, "Missing pink particles")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/screenshots/trauma-impact.png")
	await frames(21)
	for i in 2:
		Input.action_press("move_forward")
		Input.action_press("attack")
		await frames(2)
		Input.action_release("move_forward")
		Input.action_release("attack")
		await frames(35)
	check(raider.health == 60 and raider.trauma_units == 2275, "Head strikes did not build Trauma")
	await frames(50)
	check(not is_instance_valid(impact) and not current_scene.has_node("TraumaImpact"),
			"Impact persisted or a normal head strike triggered Trauma feedback")
	var bar := current_scene.get_node("HUD/EnemyHealth")
	check(bar.get_node("Trauma").visible and bar.get_node("Threshold").text.contains("22.75"),
			"Missing pink meter")
	check(raider.get_node("Trauma").visible, "Missing timer")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/screenshots/trauma.png")
	else:
		await frames(145)
		check(raider.trauma_active, "Expired before five seconds")
		await frames(1)
		check(not raider.trauma_active, "Did not expire at five seconds")
		raider.take_damage(5)
		await frames(2)
		check(raider.trauma_units == 2275 and bar.get_node("Trauma").visible, "Expired meter changed")
		check(not raider.get_node("Trauma").visible, "Timer survived expiry")
		# Moving Trauma to Q must also move its prompt and combat input.
		check(player.skill_slots.assign(0, player.skill_slots.TRAUMA), "Could not move Trauma")
		await frames(2)
		check(current_scene.inventory.get_node("Prompt").text.contains("[Q]   Trauma Attack"),
				"Rebound Trauma prompt still refers to E")
		press_skill(KEY_Q)
		await frames(20)
		check(current_scene.has_node("TraumaImpact"), "Reapplication lacked feedback")
		await frames(15)
		check(raider.trauma_active and raider.trauma_units == 2600, "Reapplication lost Trauma")
		# A prone sword stab builds Trauma once. Only its direct hit contributes.
		raider.apply_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
		raider.apply_hit(Blade.Move.STAB, raider.opening(), Vector3.ZERO)
		await frames(65)
		check(raider.health == 38 and raider.trauma_units == 3250, "Bleed built Trauma")
		await frames(180)
		check(raider.health == 0 and not raider.trauma_active, "Bleed failed to trigger Trauma death")
		var feedback := current_scene.get_node_or_null("TraumaDeath")
		check(feedback != null and feedback.text == "TRAUMA DEATH!", "Missing death feedback")
		await check_threshold()
		await check_prone_refresh()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: E head contact, shared damage, five-second expiry, reapplication and Trauma deaths")
	quit(1 if failed else 0)


func check_threshold() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	raider = current_scene.raider
	raider.target = null
	check(raider.helmet_on and raider.trauma_units == 0, "Fresh raider kept Trauma")
	raider.start_trauma()
	raider.take_damage(40)
	await frames(302)
	raider.take_damage(34)
	check(raider.health == 26 and raider.trauma_units == 2600, "Equality should survive")
	raider.take_damage(1)
	check(raider.health == 0, "Inactive Trauma should still kill")


func check_prone_refresh() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	raider = current_scene.raider
	raider.target = null
	raider.rotation.y = PI
	raider.position = Vector3.FORWARD * 1.65
	player.model.human.wear(Gear.ITEMS.Dagger)
	raider.apply_hit(Blade.Move.SWEEP, 0, Vector3.ZERO)
	await frames(24)
	raider.apply_hit(Blade.Move.OVERHEAD, raider.opening(), Vector3.ZERO, Gear.ITEMS.Mace)
	press_skill()
	await frames(45)
	check(raider.trauma_units == 325 and raider.health == 90, "Prone E missed the exposed head")
	await frames(160)
	player.position = raider.position + Vector3.BACK * 1.1
	press_skill()
	await frames(20)
	check(current_scene.has_node("TraumaImpact"), "Active refresh lacked feedback")
	await frames(100)
	check(raider.trauma_active and raider.trauma_units == 650, "Refresh did not renew the timer")
