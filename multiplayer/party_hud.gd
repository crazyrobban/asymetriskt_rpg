extends Control
## Reuse the lobby portraits and poses already received from the other players.

const Style := preload("res://interface/style.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const Companion := preload("res://multiplayer/companion.gd")
const Nameplates := preload("res://multiplayer/nameplates.gd")
const Face := preload("res://interface/face_icon.gd")

var _player: CharacterBody3D
var _members: Dictionary[int, Dictionary] = {}
var _companions: Dictionary[int, Companion] = {}
var _faces: Dictionary[int, Face] = {}
var _time := 0.0


func _init() -> void:
	name = "Party"
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(20, 20)


func follow(lobby: Node) -> void:
	_player = lobby.level.player
	_members = lobby.session.players
	_companions = lobby.companions
	var labels := Nameplates.new(_members, _companions)
	labels.position = -position
	add_child(labels)
	for id in _members:
		_faces[id] = lobby.seat(id).face
	queue_redraw()


func remap(ids: Dictionary) -> void:
	var old := _faces.duplicate()
	_faces.clear()
	for id: int in ids:
		_faces[ids[id]] = old[id]
	$Nameplates.measure()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time -= delta
	if _time <= 0.0:
		_time = 0.08
		queue_redraw()


func _draw() -> void:
	if not _player or _companions.is_empty():
		return
	Style.panel(self, Rect2(0, 0, 292, 55 + 57 * _companions.size()))
	Style.mark(self, Style.Mark.FIRE, Vector2(29, 22), 25)
	Style.text(self, "Party", 51, 22, 126, 19, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "%d online" % _members.size(), 166, 22, 108, 15, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.rule(self, 17, 43, 258)
	var y := 73
	for id in _companions:
		if id in _members:
			_teammate(id, y)
			y += 57


func _teammate(id: int, y: int) -> void:
	var hero := _members[id]
	var peer := _companions[id]
	var offset := peer.global_position - _player.global_position
	var distance := offset.length()
	var direction := offset.rotated(Vector3.UP, -_player.orbit.rotation.y)
	var color: Color = Style.ROLE.get(hero.base_class, Style.GOLD)
	_faces[id].paint(self, Vector2(37, y), 21)
	if id == 1:
		Style.mark(self, Style.Mark.CROWN, Vector2(52, y + 15), 18)
	Style.nameplate(self, hero.name, 69, y - 10, 131, 16)
	var label: String = hero.base_class
	if peer.model.casting_stasis:
		label += "  ·  Stasis"
	elif peer.door and peer.door.channeling:
		label += "  ·  Channeling"
	elif peer.dodge.active:
		label += "  ·  Dodging"
	elif peer.attack.progress < 1:
		label += "  ·  Attacking"
	elif peer.is_blocking:
		label += "  ·  Blocking"
	elif peer.sneaking:
		label += "  ·  Sneaking"
	else:
		label = Subclasses.label(hero.base_class, hero.get("subclass", ""))
	Style.text(self, label, 69, y + 11, 177, 14, color)
	Style.text(self, "%.0f m" % distance, 201, y - 8, 49, 14, Style.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.direction(self, Vector2(267, y - 6), direction, 10, color)
