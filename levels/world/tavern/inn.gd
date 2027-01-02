extends Node3D
## Local +Z points through the door towards the main road.

const Route := preload("res://levels/world/north_road/route.gd")
const Contact := preload("res://levels/world/tavern/contact.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Signs := preload("res://levels/world/north_road/heraldry.gd")
const Service := preload("res://levels/world/tavern/service.gd")
const Patron := preload("res://levels/world/tavern/patron.gd")
const Keeper := preload("res://levels/world/tavern/keeper.gd")
const Soundscape := preload("res://levels/world/tavern/soundscape.gd")
const Firelight := preload("res://levels/world/tavern/firelight.gd")
const FINISH := preload("res://assets/tavern/finish.tres")
const MUG := preload("res://assets/tavern/stein.res")
const CHAIR := preload("res://assets/tavern/chair.res")
const TABLE := preload("res://assets/tavern/table.res")
const DOOR := preload("res://assets/tavern/door.res")
const CHANDELIER := preload("res://assets/tavern/chandelier.res")
const TABLES := [
	Vector3(-4.01, 0, 2.10), Vector3(4.01, 0, 2.10),
	Vector3(-5.26, 0, -2.27), Vector3(5.26, 0, -2.27),
]
const FIREPLACE := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), Vector3(-7.53, 0, 0))
const INSIDE := 1 << 12
const THRESHOLD := Vector3(0, 0, 4.8)
const BAR := Vector3(0, 0, -2.04)
const KEEPER := Vector3(0, 0, -3.08)

# Local X is reflected with the main street. Keep the two northern inns
# opposite the forge and citadel so both approaches remain on level paving.
const PLOTS := {
	"highhaven": {"site": "market", "offset": Vector2(10.36, 5), "title": "The Amber Hart", "host": "Astrid"},
	"ashwick": {"site": "smithy", "offset": Vector2(-11.0, -29.3), "title": "The Bell and Anvil", "host": "Hilda"},
	"dunmourn": {"site": "citadel", "offset": Vector2(-10.15, -26.75), "title": "The Last Lantern", "host": "Rowan"},
}
var town: String
var title: String
var innkeeper: String
var door_target := 0
var _direction := 1
var _preview := false
var service: Service
var keeper: Keeper
var _company: Node3D
var _house: Node3D
var room: Node3D
var chairs: Array[Transform3D] = []
var firelight: Firelight
var sounds: Soundscape
var contact: Contact
var _leaves: Array[MeshInstance3D] = []
var _opening := 0.0
var _visitor: Node3D
var _enabled_culling := false


# The tab, RPCs and seat coordinates live for the journey, including on a
# host far from Highhaven. Only the local strip owns the physical building.
func _init(plan: Route, location := "highhaven") -> void:
	town = location
	var plot: Dictionary = PLOTS[town]
	title = plot.title
	innkeeper = plot.host
	name = "Inn" if town == "highhaven" else town.capitalize() + "Inn"
	for site in plan.sites:
		if site.kind == plot.site:
			position = plan.route_point(site.point.y) + Vector3(site.side * plot.offset.x, 0.044, plot.offset.y)
			rotation.y = -signf(site.side * plot.offset.x) * PI / 2.0
			break
	_arrange_chairs()


func furnish(parent: Node3D) -> void:
	assert(not _house)
	_house = Node3D.new()
	_house.name = title.trim_prefix("The ").replace(" ", "")
	_house.transform = transform
	parent.add_child(_house)
	_house.tree_exiting.connect(_unload, CONNECT_ONE_SHOT)
	room = Node3D.new()
	firelight = Firelight.new()
	sounds = Soundscape.new()
	contact = Contact.new()
	room.name = "Taproom"
	_house.add_child(room)
	firelight.name = "Firelight"
	room.add_child(firelight)
	sounds.name = "Sounds"
	_house.add_child(sounds)
	_front()
	_opening = float(door_target != 0)
	if door_target:
		_direction = door_target
	_apply_door()
	_furnish()
	_walls()
	contact.name = "ContactShadows"
	contact.bake(self)
	room.add_child(contact)
	firelight.kindle(FIREPLACE)
	for light in firelight.find_children("*", "Light3D", true, false):
		light.layers = INSIDE
	_indoors(room)
	room.hide()
	_visitor = get_tree().get_first_node_in_group("local_player")
	if service:
		service.update_coasters()


func _unload() -> void:
	_release_culling()
	_house = null
	_company = null
	keeper = null
	contact = null
	sounds = null
	firelight = null
	room = null
	_leaves.clear()
	_opening = 0.0


func _indoors(parent: Node3D) -> void:
	for part in parent.find_children("*", "GeometryInstance3D", true, false):
		part.layers = INSIDE
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# The room is sealed when the doors close. Load the five human rigs only on
# approach, well before they are visible. A second radius avoids churn while
# exploring the streets. Network reservations outlive the local visuals.
func _populate(immediate := true) -> void:
	if not _company:
		_company = Node3D.new()
		_company.name = "Residents"
		room.add_child(_company)
		keeper = Keeper.new(innkeeper)
		keeper.position = KEEPER
		_company.add_child(keeper)
		_fit_resident(keeper)
		_indoors(keeper)
		if not immediate:
			return
	# Spread skinning allocations over the approach, except on a direct visit.
	while _company.get_child_count() <= Patron.REGULARS.size():
		var index: int = Patron.REGULARS.keys()[_company.get_child_count() - 1]
		var frame := Node3D.new()
		frame.name = "Regular%d" % index
		frame.transform = chairs[index]
		_company.add_child(frame)
		var guest := Patron.new(index, piece(frame, "Ale", MUG, Vector3.ZERO, 0.2))
		frame.add_child(guest)
		_fit_resident(guest)
		_indoors(frame)
		if not immediate:
			return


# These five residents never change outfits. Avoid allocating skinned vertex
# buffers for every unused hairstyle and suit of armour. Keep the two base
# garments that drive the shared rig's elbow and knee shape corrections.
static func _fit_resident(actor: Node3D) -> void:
	for part in actor.human.skeleton.get_children():
		if part is MeshInstance3D and not part.visible and part.name not in [&"Shirt", &"Pants"]:
			part.mesh = null


func open_for_business(level: Node3D) -> void:
	if room and to_local(level.spawn.origin).length_squared() < 47.0 * 47.0:
		_populate()
	service = Service.new(level)
	add_child(service)


func preview_room(active: bool) -> void:
	# The road can reach the bar on foot from every starting point. Keep
	# service paused while drawing the occupied room and the street beyond.
	_preview = active
	_leaves[0].rotation.y = -2.12 if active else 0.0
	_leaves[1].rotation.y = PI - _leaves[0].rotation.y
	room.visible = active
	if active:
		_populate()
	elif not _visitor or to_local(_visitor.global_position).length_squared() > 74.0 * 74.0:
		_dismiss_residents()


func _dismiss_residents() -> void:
	keeper = null
	_company.queue_free()
	_company = null


func arrival(index: int) -> Vector3:
	var x := 0.0 if index < 0 else (index - 1.5) * 1.14
	return to_global(Vector3(x, 0.0, 10.35 + absf(x) * 0.32))


func at_bar(p: Vector3) -> bool:
	return absf(p.y) < 0.3 and absf(p.x) < 2.43 and p.z > -1.49 and p.z < 0.04


func can_take(p: Vector3, index: int) -> bool:
	return at_bar(p) and absf(p.x - serving_place(index).x) < 1.96


func can_sit(p: Vector3, index: int) -> bool:
	if index < 0 or index >= chairs.size() or Patron.REGULARS.has(index):
		return false
	var offset := chairs[index].inverse() * p
	return absf(offset.y) < 0.3 and offset.z > -0.38 and offset.length_squared() < 1.44 * 1.44


func _front() -> void:
	var facade := piece(_house, "Facade", preload("res://assets/tavern/facade.res"), Vector3.ZERO, 0.18)
	facade.layers = 1
	facade.visibility_range_end = 395
	Signs.inscription(_house, title, Vector3(0, 3.42, 5.25), 2.76, 0.54, 0)
	for s in [-1, 1]:
		var leaf := piece(_house, "Door", DOOR, Vector3(1.384 * s, 0, THRESHOLD.z), 0.3)
		leaf.layers = 1
		leaf.rotation.y = 0.0 if s < 0 else PI
		Craft.solid(leaf, Vector3(0.69, 1.34, 0), Vector3(1.38, 2.68, 0.14), "DoorCollision")
		_leaves.append(leaf)
		for edge in [-1, 1]:
			var p := Vector3(4.545 * s + 0.075 * edge, 2.351, 6.149)
			Signs.inscription(_house, "Tavern", p, 0.965, 0.272, PI * edge / 2)
		var lantern := OmniLight3D.new()
		lantern.name = "Porch"
		lantern.position = Vector3(s * 1.54, 2.43, 5.81)
		lantern.light_color = Color("ffa44d")
		lantern.light_energy = 1.33
		lantern.omni_range = 2.78
		lantern.distance_fade_enabled = true
		lantern.distance_fade_begin = 20
		_house.add_child(lantern, true)


func _furnish() -> void:
	piece(room, "Floor", preload("res://assets/tavern/hall.res"), Vector3.ZERO)
	piece(room, "Beams", preload("res://assets/tavern/rafters.res"), Vector3.ZERO)
	piece(room, "Bar", preload("res://assets/tavern/bar.res"), BAR)
	piece(room, "Taps", preload("res://assets/tavern/shelves.res"), Vector3(0, 0, -4.65))
	piece(room, "Mantel", preload("res://assets/tavern/mantel.res"), Vector3.ZERO).transform = FIREPLACE
	piece(room, "Logs", preload("res://assets/tavern/hearth.res"), Vector3.ZERO).transform = FIREPLACE
	var wheel := Vector3(0, 2.93, 1.03)
	piece(room, "Chandelier", CHANDELIER, wheel)
	firelight.chandelier(wheel)
	for i in TABLES.size():
		var p: Vector3 = TABLES[i]
		var table := piece(room, "Table", TABLE, p, 0.27)
		var food := preload("res://assets/tavern/supper.res")
		var board := preload("res://assets/tavern/game.res")
		var detail := piece(table, "PlaceSetting", food if i % 2 == 0 else board, Vector3.ZERO)
		detail.rotation.y = PI if i > 1 else 0.0
		firelight.table(p)
		Craft.column(_house, p, 0.822, 0.805, "Table")
	for i in chairs.size():
		var chair := chairs[i]
		var base := chair.origin
		piece(room, "Chair%d" % i, CHAIR, base, 0.26).basis = chair.basis
		var seat := Craft.solid(_house, base + Vector3.UP * 0.241, Vector3(0.552, 0.49, 0.544), "Seat")
		seat.basis = chair.basis
		var back := Craft.solid(_house, chair * Vector3(0, 0.747, 0.277), Vector3(0.536, 0.56, 0.133), "Back")
		back.basis = chair.basis


func _arrange_chairs() -> void:
	for i in TABLES.size():
		var p: Vector3 = TABLES[i]
		# Turn the back chairs diagonally to leave a walkable aisle along
		# the bar, even with a full-width character collision capsule.
		var angle := signf(-p.x) * PI / 4.0 if i >= 2 else 0.0
		for j in 4:
			# Give the fireplace and wall barrels another handspan of clearance.
			var corner := (i == 2 and j == 3) or (i == 3 and j == 1)
			var turn := Basis(Vector3.UP, (angle * 1.42 if corner else angle) + j * PI * 0.5)
			var base := p + turn.z * 1.183
			chairs.append(Transform3D(turn, base))


func _wall(center: Vector3, size: Vector3, label: String) -> void:
	Craft.solid(_house, center, size, label)
	# Occlude only the solid core. The opaque leaded windows sit inside the
	# wall, and the gap between the front sections must stay open for guests.
	var core := BoxOccluder3D.new()
	core.size = size - Vector3(0.31, 0.24, 0.31)
	var blocker := OccluderInstance3D.new()
	blocker.name = label + "Core"
	blocker.occluder = core
	blocker.position = center
	_house.add_child(blocker, true)


func _walls() -> void:
	# Player, camera and item rays use the same surfaces. The sloped oak
	# sill bridges the small gap between the paving and the floor.
	var floorboards := Craft.solid(_house, Vector3(0, -0.084, 0), Vector3(15.36, 0.168, 9.56), "Floorboards")
	floorboards.set_meta(&"footstep_surface", &"wood")
	var sill := Craft.solid(_house, Vector3(0, -0.066, 5.11), Vector3(2.84, 0.082, 0.83), "Sill")
	sill.rotation.x = deg_to_rad(4.0)
	sill.set_meta(&"footstep_surface", &"wood")
	_wall(Vector3(0, 3.85, 0), Vector3(15.59, 0.49, 9.78), "Ceiling")
	Craft.roof(_house, Vector3.UP * 3.95, 5.54, 3.92, 16.65, true, 0.26)
	Craft.gable(_house, Vector3.UP * 4.0, 5.17, 3.68, 15.72, true)
	Craft.solid(_house, Vector3(-7.03, 7.69, 0), Vector3(1.52, 2.55, 1.44), "Chimney")
	_wall(Vector3(0, 2.0, -4.75), Vector3(15.58, 4.0, 0.42), "Rear")
	_wall(Vector3(0, 3.49, 4.78), Vector3(2.84, 1.37, 0.52), "Lintel")
	for s in [-1, 1]:
		_wall(Vector3(7.573 * s, 2.0, 0), Vector3(0.58, 4.0, 9.65), "Gable")
		_wall(Vector3(s * 4.562, 2.0, 4.775), Vector3(6.415, 4.0, 0.54), "Front")
		Craft.solid(_house, Vector3(s * 3.03, 0.51, -3.37), Vector3(0.36, 1.03, 2.57), "Return")
		Craft.column(_house, Vector3(6.94, 0, 1.12 * s), 0.36, 0.82, "Barrel")
	# Low rails hold the camera above the work surface. A separate tall
	# volume protects the staff side from jumps and teleport targets.
	Craft.solid(_house, BAR + Vector3.UP * 0.531, Vector3(6.39, 1.062, 1.114), "Counter")
	Craft.solid(_house, Vector3(0, 1.82, -3.583), Vector3(6.18, 3.66, 2.14), "Staff")
	Craft.solid(_house, Vector3(-6.984, 1.83, 0), Vector3(1.262, 3.69, 3.325), "Fireplace")


static func piece(parent: Node3D, label: String, mesh: ArrayMesh, p: Vector3, bias := 0.32) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = FINISH
	part.lod_bias = bias
	part.position = p
	parent.add_child(part, true)
	part.layers = INSIDE
	return part


static func serving_place(index: int) -> Vector3:
	return BAR + Vector3((index - 1.5) * 0.72, 1.049, 0.334)


func shelter(point: Vector3) -> float:
	var p := to_local(point)
	if absf(p.x) > 7.59 or p.z < -4.68 or p.y > 4.05 or p.y < -0.25:
		return 0.0
	return 1.0 - smoothstep(3.95, 5.06, p.z)


func _process(delta: float) -> void:
	if not room:
		return
	if not is_instance_valid(_visitor):
		_visitor = get_tree().get_first_node_in_group("local_player")
		if not _visitor:
			return
	var p := to_local(_visitor.global_position)
	var distance := p.length_squared()
	if distance < 33.0 * 33.0 and not get_viewport().use_occlusion_culling:
		get_viewport().use_occlusion_culling = true
		_enabled_culling = true
	elif _enabled_culling and distance > 47.0 * 47.0:
		_release_culling()
	if distance < 47.0 * 47.0 and (not _company or _company.get_child_count() <= Patron.REGULARS.size()):
		_populate(distance < 15.0 * 15.0)
	elif _company and distance > 74.0 * 74.0:
		_dismiss_residents()
	var indoors := shelter(_visitor.global_position)
	sounds.ambience(delta, p, _opening, indoors)
	if not _preview:
		room.visible = indoors > 0.0 or (_opening > 0.0 and distance < 48.0 * 48.0)


func near_door(p: Vector3) -> bool:
	return absf(p.x) < 1.78 and absf(p.z - THRESHOLD.z) < 2.18 and absf(p.y) < 0.46


func set_door(target: int) -> void:
	if target == door_target:
		return
	door_target = target
	if sounds:
		sounds.opening()


func _physics_process(delta: float) -> void:
	if not room or _preview:
		return
	# Finish closing before reversing the hinges on a quick interaction
	# from the other side. The two colliders are children of the leaves.
	if _opening == 0.0 and door_target:
		_direction = door_target
	var aim := 1.0 if _direction == door_target else 0.0
	if _opening != aim:
		_opening = move_toward(_opening, aim, delta / 1.07)
		_apply_door()


func _apply_door() -> void:
	var angle := smoothstep(0.0, 1.0, _opening) * 2.06 * _direction
	_leaves[0].rotation.y = angle
	_leaves[1].rotation.y = PI - angle


func _release_culling() -> void:
	if _enabled_culling:
		get_viewport().use_occlusion_culling = false
		_enabled_culling = false


func _exit_tree() -> void:
	_release_culling()
