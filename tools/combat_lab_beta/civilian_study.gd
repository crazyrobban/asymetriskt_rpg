extends Node3D
## A small section of each NPC's usual environment. Feed the original routines
## the arena visitor and clock. No hostile or damage behaviour is added.
const Shift := preload("res://levels/world/north_road/havens/shift.gd")
const Windlass := preload("res://levels/world/north_road/havens/windlass.gd")
const Crow := preload("res://levels/world/north_road/havens/crow.gd")
const Tavern := preload("res://levels/world/tavern/inn.gd")
const WALKERS := ["walk", "limp", "patrol", "porter", "basket", "water", "sheaf"]
var subject
var visitor: Node3D
var clock := 0.0
var routine := ""
var id: String


func prepare(key: String, player: Node3D, moving: bool) -> void:
	id = key
	visitor = player
	var dice := RandomNumberGenerator.new()
	dice.seed = 132
	if id == "crow":
		subject = Crow.new(0.0, Vector3(1.7, 1.8, -1.6))
		var post := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.19
		mesh.bottom_radius = 0.21
		mesh.height = 1.8
		post.mesh = mesh
		post.position = Vector3(1.7, 0.9, -1.6)
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("755341")
		post.material_override = ink
		add_child(post)
	elif id == "astrid":
		subject = Tavern.Keeper.new()
		subject.visitor = visitor
	elif id.begins_with("patron_"):
		rotation.y = PI
		for seat in Tavern.Patron.REGULARS:
			if "patron_" + Tavern.Patron.REGULARS[seat][0].to_lower() == id:
				subject = Tavern.Patron.new(seat, Tavern.piece(self, "Ale", Tavern.MUG, Vector3.ZERO))
		Tavern.piece(self, "Chair", Tavern.CHAIR, Vector3.ZERO)
	else:
		subject = Shift.new(id, dice, 0)
		subject.place(Vector3.ZERO, PI)
		if id == "draw": Windlass.install(subject)
		if moving and id in WALKERS:
			subject.follow(PackedVector2Array([Vector2.ZERO, Vector2(0, 3.2), Vector2(-2, 3.2), Vector2(-2, 0)]), 1.1, 1.2, 0)
	add_child(subject)
	subject.set_process(false)
	advance(0.0)


func advance(delta: float) -> void:
	clock += delta
	if subject is Crow:
		subject.advance(clock, delta, visitor.global_position, PackedVector3Array())
		if subject.is_flying():
			routine = "Flying away" if subject._away else "Returning"
		else:
			routine = "Perched" if subject._away else "Feeding"
	elif subject is Tavern.Keeper:
		subject._process(delta)
		routine = "At the bar"
		if subject._welcomed:
			routine = "Greeting" if subject._hello < 1.65 else "Watching visitor"
	elif subject is Tavern.Patron:
		subject._process(delta)
		var t := fmod(subject._clock, 12.5 + 0.44 * subject.chair)
		routine = "Drinking" if Tavern.Patron.Pose.sip_weight(t) > 0 else "Seated"
	elif subject is Shift:
		subject.step(clock, delta, visitor.global_position - global_position, true)
		var resident = subject.actor
		routine = "At work"
		if subject.rounds: routine = "Walking" if subject.rounds.speed > 0 else "Waiting"
		if id in ["guard", "patrol"] and not subject.rounds: routine = "On watch"
		if id == "mourner": routine = "Mourning"
		if id == "wounded": routine = "Resting"
		if id == "talk": routine = "In conversation"
		if resident.greeting and resident.greeting._elapsed <= 1.64: routine = "Greeting"


func point() -> Vector3:
	return subject._bird.global_position if subject is Crow else subject.global_position


func guide() -> String:
	if subject is Crow: return "Come within 2.55 m of the feeding spot. Back away beyond 4.7 m and wait for the crow to return."
	if subject is Tavern.Keeper: return "Approach within 4.6 m for a greeting. Back away beyond 7.3 m to try again."
	if subject is Tavern.Patron: return "Watch the seated routine and drinking cycle. Tavern regulars have no attack response."
	if subject.actor.greeting: return "Approach from the front within 4.7 m. Back away beyond 7.6 m between greetings."
	return "Watch the work routine up close. Try a swing to check contact. This NPC has no damage response."
