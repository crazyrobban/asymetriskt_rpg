extends SceneTree
## Fight the entire trial through player inputs with each starting kit.
## Never set combatant HP, advance an animation or force an attack.

const Melee := preload("res://player/melee.gd")
const Dodge := preload("res://player/dodge.gd")
const Slots := preload("res://characters/slots.gd")
const King := preload("res://enemies/cinder_king/king.gd")
const MOVES := ["move_forward", "move_right", "move_left", "move_back",
		"move_right", "move_forward", "move_back"]
const INPUTS := ["attack", "sprint", "move_forward", "move_back", "move_right", "move_left"]

var king: King
var player: CharacterBody3D
var role := ""
var last: StringName
var side := 1
var dodged := false
var swings := 0
var press := 0
var direction := ""
var failed := false


func _initialize() -> void:
	run.call_deferred()


func enter_trial() -> void:
	change_scene_to_file("res://levels/cinder_trial/trial.tscn")
	await scene_changed
	while current_scene.arriving:
		await process_frame
	king = current_scene.king
	player = current_scene.player


func run() -> void:
	for job in ["Warrior", "Rogue", "Mage"]:
		await fight(job)
	for strafe in ["move_left", "move_right"]:
		await circle(strafe)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: Warrior, Rogue and Mage each won a boss trial through input alone")
	quit(1 if failed else 0)


func circle(strafe: String) -> void:
	# At this radius the sprint nearly matches the boss's angular speed.
	# He must brace for a strike instead of pivoting forever.
	await enter_trial()
	player.position = king.position + Vector3.BACK * 1.75
	button(strafe, true)
	button("sprint", true)
	var waiting := 0
	var swings_seen := 0
	var pivoted := false
	for tick in 60 * 16:
		await physics_frame
		if king.state == King.State.CHASE:
			waiting += 1
			pivoted = pivoted or king.action in [King.PIVOT_LEFT, King.PIVOT_RIGHT]
		else:
			if waiting > 0 and king.action in King.ORDER:
				swings_seen += 1
			waiting = 0
		if waiting > 60 * 3:
			break
	button(strafe, false)
	button("sprint", false)
	if waiting > 60 * 3 or swings_seen < 3 or not pivoted:
		push_error("Endless turning or missing pivot while circling with " + strafe)
		failed = true


func fight(job: String) -> void:
	role = job
	Slots.active = {"name": "Challenger", "base_class": job}
	await enter_trial()
	for i in 3:
		await physics_frame
	last = &""
	side = 1
	press = 0
	swings = 0
	player.attack_started.connect(func(_weapon, _move, _position, _left): swings += 1)
	var seen := {}
	tap(KEY_ENTER)
	var tick := 0
	while tick < 60 * 420 and player.health > 0 and king.health > 0:
		await physics_frame
		tick += 1
		seen[king.action] = true
		if seen.has(King.WALK) and (king.action != King.WALK or king.elapsed > 0.72):
			act()
	for action in INPUTS:
		Input.action_release(action)
	for i in 278:
		await physics_frame
	print("%s: %d swings, %.1f s, %d HP left, boss %d" % [role, swings, tick / 60.0, player.health, king.health])
	if player.health <= 0 or king.health > 0 or not current_scene.has_node("Spoils") \
			or not seen.has_all(King.ORDER + [King.FURY, King.WALK]):
		push_error("%s did not complete both phases against all three moves" % role)
		failed = true


func act() -> void:
	if last != king.action:
		last = king.action
		dodged = false
		# Step into the incoming edge, away from its follow-through.
		side = -1 if king.action == King.Assault.REAP else 1
	var distance := player.position.distance_to(king.position)
	var range_limit := 1.47 if role == "Rogue" else 1.77
	var advance := distance > range_limit
	var evade := false
	# Leave a dodge in reserve, and allow uninterrupted regeneration
	# between bursts rather than spending every available point.
	var price := Melee.stamina_cost(player.model.human.drawn_id)
	var attack: bool = player.stamina.current >= Dodge.COST + price + 6.0
	var frame := king.elapsed * King.Model.FPS
	if king.action == King.Assault.REAP:
		var strike := 40.0
		var left := (strike - frame) / (King.Model.FPS * king._pace)
		var recovery: float = player.attack.attack_cooldown(player.model.human.drawn_id, role == "Rogue")
		if left < recovery + 0.22 and left > -0.12:
			attack = false
			advance = distance > 2.0
		if left < 0.175 and left > 0.0 and not dodged and not player.dodge.active:
			for i in 2:
				tap(KEY_A if side < 0 else KEY_D)
			dodged = true
	elif king.action == King.Assault.SUNDER:
		# Sidestep the marked lane on foot. Save the roll for Reap.
		var left := (50.0 - frame) / (King.Model.FPS * king._pace)
		if left < player.attack.attack_cooldown(player.model.human.drawn_id, role == "Rogue") + 0.64 and left > -0.07:
			attack = false
		if left < 0.61 and left > -0.07:
			advance = false
			evade = true
	elif king.action == King.Assault.ASHFALL and frame < 109.0:
		# Jog across the falling markers and regain stamina for the next burst.
		advance = frame < 33.0 and advance
		evade = frame > 33.0
		attack = false
	press = maxi(0, press - 1)
	if attack and press == 0 and player.attack.progress == 1.0 and distance < range_limit + 0.19 and not player.dodge.active:
		press = 3
		direction = MOVES[swings % MOVES.size()]
	button("attack", press > 0)
	button("sprint", press == 0 and advance and distance > 3.8 and player.stamina.current > 80.0)
	button("move_forward", direction == "move_forward" if press else advance)
	button("move_back", press > 0 and direction == "move_back")
	button("move_right", direction == "move_right" if press else evade and side > 0)
	button("move_left", direction == "move_left" if press else evade and side < 0)


func button(action: String, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not down and Input.is_action_pressed(action):
		Input.action_release(action)


func tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)
