extends SceneTree
## Exercise the imp through real player input and weapon traces in Combat Practice.

const Imp := preload("res://enemies/demon_imp.tscn")
const Demon := preload("res://enemies/demon_imp.gd")
const State := preload("res://enemies/melee_enemy.gd").State
const Gear := preload("res://inventory/gear.gd")
const G := Gear.ITEMS
const Blade := preload("res://player/one_handed_blade.gd")

var failed := false
var player: CharacterBody3D
var imps: Node3D
var blocks := 0


func _initialize() -> void:
	run.call_deferred()
	create_timer(70.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	imps = current_scene.get_node("Imps")
	current_scene.raider.target = null
	await packs()
	current_scene.imp_timer.stop()
	await counters()
	await weapons()
	await obstacles()
	await surprise()
	if not failed:
		print("PASS: pack pursuit, shared mesh, guard, cooldown, physical dodge, great weapons, obstacles and flanking")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func call_pack(echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_G
	event.pressed = true
	event.echo = echo
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func packs() -> void:
	await frames(5)
	var timer := current_scene.get_node("ImpTimer") as Timer
	paused = true
	call_pack()
	await frames(2)
	paused = false
	call_pack(true)
	check(imps.get_child_count() == 0, "Pause or key repeat called a pack")
	var before := timer.time_left
	call_pack()
	check(imps.get_child_count() == 3, "G should call three imps")
	if imps.get_child_count() != 3:
		return
	var first: Demon = imps.get_child(0)
	var start := first.position
	var body := first.rig.get_node("Cinder") as MeshInstance3D
	var bounds := body.mesh.get_aabb()
	check(bounds.size.x <= 0.901 and bounds.end.y <= 1.441 and bounds.size.z <= 1.43, "Imp grew")
	check(body.mesh.get_surface_count() == 1 and body.mesh.surface_get_array_len(0) < 9000,
			"Keep the pack on one compact surface")
	var capsule: CapsuleShape3D = first.get_node("Collision").shape
	check(capsule.height == 1.25 and capsule.radius == 0.25, "Changed imp hitbox")
	call_pack()
	call_pack()
	check(imps.get_child_count() == 6, "Pack hotkey should stop adding enemies at six")
	for imp in imps.get_children():
		var other: MeshInstance3D = imp.rig.get_node("Cinder")
		check(other.mesh == body.mesh and other.material_override == body.material_override,
				"Pack should share one mesh and finish")
	await frames(25)
	check(timer.time_left < before and start.distance_to(first.position) > 1.28,
			"Calling a pack reset the timer or pursuit stayed slow")
	await frames(125)
	for imp in imps.get_children():
		check(imp.state in [State.SWING, State.RECOVER], "An imp failed to reach the player")
		imp.queue_free()
	await frames(3)
	player.position = Vector3(48, 0, -48)
	call_pack()
	check(imps.get_child_count() == 3, "Missing pack at corner")
	for imp in imps.get_children():
		check(absf(imp.position.x) <= 49 and absf(imp.position.z) <= 49, "Off-plane pack")
		imp.queue_free()
	player.position = Vector3.ZERO
	player.health = player.MAX_HEALTH
	await frames(3)


func prepare(kit: int, distance: float, dodge := false) -> Demon:
	while player.attack.progress < 1:
		await physics_frame
	player.model.human.wear(kit)
	blocks = 0
	# Let the previous case leave before the arena checks the spawn lane.
	await physics_frame
	current_scene._spawn_imp(Vector3.FORWARD * distance, dodge)
	var imp: Demon = imps.get_child(-1)
	imp.strike.connect(func(message):
		if message == "Imp blocked":
			blocks += 1)
	return imp


func swing(action := "attack") -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)


func counters() -> void:
	var imp := await prepare(G.Sword, 2.35)
	var points: int = player.gear.durability.Sword
	await frames(19)
	await swing()
	check(imp.state == State.GUARD and imp.animation.current_animation == "Guard", "No visible guard")
	await frames(25)
	check(blocks == 1 and imp.health == 40 and not imp.recoil.active and imp.hit_sound.stream == imp.CLANG,
			"First cut should clang off the hatchet")
	check(player.gear.durability.Sword == points, "A deflection spent weapon durability")
	check(imp.animation.current_animation == "Deflect", "Missing hatchet deflection at contact")
	var clock: float = player.attack.progress
	var pose: float = player.attack.pose_progress(true)
	await frames(5)
	check(player.attack.progress > clock and player.attack.locks_movement()
			and player.attack.pose_progress(true) < pose, "Stopped blade must recoil without skipping cooldown")
	while player.attack.progress < 1:
		await physics_frame
	check(player.attack.pose_progress(true) == 1.0, "Deflected weapon never returned to ready")
	await swing()
	await frames(26)
	check(player.attack.pose_progress(true) == player.attack.progress, "Recoil leaked into the next strike")
	check(imp.health == 30 and imp.hit_sound.stream == imp.FLESH, "Cooldown should let a follow-up land")
	check(player.gear.durability.Sword == points - 1, "Follow-up did not spend one durability")
	while imp.state != State.RECOVER:
		await physics_frame
	while imp.state == State.RECOVER:
		await physics_frame
	var start := imp.global_position
	await swing()
	check(imp.state == State.BACKSTEP and imp.animation.current_animation == "Backstep", "Expected dodge")
	await frames(7)
	var mid := start.z - imp.global_position.z
	check(mid > 0.1 and mid < 1.2, "Backstep should travel over time")
	await frames(18)
	check(is_equal_approx(start.z - imp.global_position.z, 1.35) and imp.health == 30 and blocks == 1,
			"Backstep must physically clear the following swing")
	check(player.gear.durability.Sword == points - 1, "Dodged swing damaged the sword")
	imp.queue_free()


func weapons() -> void:
	var ranges := {G.Mace: 1.25, G.Dagger: 0.99, G.Axe: 1.18, G.Staff: 1.52, G.Sword | G.Shield: 1.3}
	for kit in ranges:
		var imp := await prepare(kit, ranges[kit] + 1.05)
		await frames(19)
		await swing()
		await frames(31)
		check(imp.health == 40 and blocks == 1, "Failed to guard against kit %d" % kit)
		imp.queue_free()
	for weapon in [G.Greatsword, G.Greataxe]:
		# A second attack can hit an already raised guard.
		var imp := await prepare(G.Sword, 2.35)
		await frames(19)
		await swing()
		await frames(12)
		check(imp.state == State.GUARD, "Guard not raised")
		imp.receive_hit(Blade.Move.LEFT, 0, Vector3.RIGHT, weapon)
		check(imp.health == 40 - Blade.base_damage(weapon) and imp.state != State.GUARD and blocks == 0,
				"Guard absorbed a great weapon")
		imp.queue_free()
		# At point-blank range even a full retreat cannot outrun the weapon tip.
		imp = await prepare(weapon, 0.85)
		await frames(13)
		await swing()
		check(imp.state == State.BACKSTEP, "Great weapon caused an attempted block")
		await frames(38)
		check(imp.health == 40 - Blade.base_damage(weapon) and blocks == 0, "Dodge granted immunity")
		imp.queue_free()


func obstacles() -> void:
	player.position.z = -48.0
	var imp := await prepare(G.Sword, 1.0, true)
	await frames(13)
	await swing()
	await frames(26)
	check(imp.position.z >= -49.01 and blocks == 1, "Backstep fell off the platform")
	imp.queue_free()
	player.position = Vector3.ZERO
	imp = await prepare(G.Greatsword, 1.0)
	var rear := Imp.instantiate()
	rear.position = Vector3.FORWARD * 1.83
	imps.add_child(rear)
	await frames(13)
	await swing()
	check(imp.state == State.SWING, "Dodged through another imp or guarded a greatsword")
	await frames(35)
	check(imp.health == 30, "Trapped imp evaded a greatsword")
	imp.queue_free()
	rear.queue_free()


func surprise() -> void:
	var imp := await prepare(G.Sword, 1.04)
	await frames(13)
	player.orbit.rotation.y = PI
	await swing()
	check(imp.state == State.SWING, "Imp reacted to an attack aimed away")
	player.orbit.rotation.y = 0.0
	imp.queue_free()
	imp = await prepare(G.Sword, 1.04)
	await frames(13)
	imp.rotation.y = 0.0
	await swing()
	await frames(26)
	check(imp.health == 30 and blocks == 0, "Imp guarded a rear attack")
	imp.queue_free()
	imp = await prepare(G.Sword, 1.04)
	await frames(13)
	await swing("skill_q")
	await frames(31)
	check(imp.state == State.PRONE, "Sweep should get under the guard")
	imp.queue_free()
