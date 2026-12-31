extends Camera3D
## Opt-in close-up in the practice room. The player retains control and
## the first gameplay input returns the camera, even during the first shot.

const King := preload("res://enemies/cinder_king/king.gd")
const LEAD := 1.15
const WIDE := 1.54

var playing := false
var clock := -LEAD
var _pending := false
var _watching := false
var _pan := 0.0

@onready var king: King = $"../CinderKing"
@onready var hero: CharacterBody3D = $"../Player"
@onready var shoulder: Camera3D = $"../Player/Orbit/Shoulder/Camera3D"


func _ready() -> void:
	king.action_started.connect(_on_action)


func _on_action(clip: StringName) -> void:
	# Only carry on tracking a target that the player was following.
	# The regular lock clears immediately when the killing blow lands.
	if clip == King.FALL and hero.target_lock.target == king and hero.hud.visible:
		_watching = true


func begin() -> void:
	if playing or _pending or king.action != King.SLEEP or not hero.hud.visible or hero.health <= 0:
		return
	clock = -LEAD
	_pending = true
	playing = true
	king.sound.play(King.Sound.RING, king.model.weapon_frame().origin, -9.0, 0.6)
	hero.show_game_hud(false)
	_frame()
	make_current()


func _finish() -> void:
	playing = false
	hero.show_game_hud(hero.health > 0)
	shoulder.make_current()


func _input(event: InputEvent) -> void:
	if _watching and (event.is_pressed() or (event is InputEventMouseMotion and event.relative.length() > 0.5)):
		_watching = false
	if not playing or not event.is_pressed() or event.is_echo():
		return
	# Don't swallow an attack, inventory key or pause used to skip the shot.
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		if event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
		_finish()


func _physics_process(delta: float) -> void:
	if _watching or _pan > 0.0:
		_aftermath(delta)
		return
	if _pending:
		clock += delta
		king.model.summon(minf(1.0, 1.0 + clock / LEAD))
		if clock >= 0.0 or not playing or king.action != King.SLEEP:
			_pending = false
			king.awaken()
	if not playing:
		return
	if hero.velocity.length_squared() > 0.16 or (not _pending and king.action != King.INTRO):
		_finish()
		return
	if not _pending:
		clock = king.elapsed
	_frame()


func _aftermath(delta: float) -> void:
	# Ease to the side so the defeated king and chest stay clear of the
	# player's silhouette. Never hold movement or wait for a skip key.
	if hero.velocity.length_squared() > 0.16 or not hero.hud.visible:
		_watching = false
	_pan = smoothstep(0.0, 3.8, king.elapsed) if _watching else move_toward(_pan, 0.0, delta * 3.5)
	hero.hud.modulate.a = 1.0 - smoothstep(0.0, 0.35, _pan)
	if _pan <= 0.0:
		shoulder.make_current()
		return
	var offset: Vector3 = hero.global_position - king.global_position
	var forward := offset.normalized().rotated(Vector3.UP, 1.06)
	var height := lerpf(2.1, 1.18, smoothstep(3.14, 4.20, king.elapsed))
	var focus := king.global_position + offset * 0.32 + Vector3.UP * height
	var distance := 7.24 + offset.length() * 0.53
	var eye := focus + forward * distance + Vector3.UP * 1.67
	var side := Transform3D(Basis.looking_at(focus - eye), eye)
	global_transform = shoulder.get_camera_transform().interpolate_with(side, _pan)
	fov = lerpf(shoulder.fov, 52.0, _pan)
	if not current:
		make_current()


func _frame() -> void:
	# All three shots use the actor's current orientation. The jaw is a
	# moving subject, the blade and the silhouette use fixed landmarks.
	var eye: Vector3
	var focus: Vector3
	if clock < 0:
		var t := 1.0 + clock / LEAD
		eye = Vector3(-1.09, 0.29, -5.75).lerp(Vector3(-0.94, 1.02, -3.86), t)
		focus = Vector3(0.61, 0.34, -4.18).lerp(Vector3(0.14, 1.98, -1.65), t)
		fov = 39.0
	elif clock < WIDE:
		# Hold the longer fangs inside the letterbox until the wings unfold.
		var t := smoothstep(0.0, WIDE, clock)
		var rise := smoothstep(1.0, WIDE, clock)
		eye = Vector3(-1.36 + t * 1.14, 2.43 + 0.39 * t + 2.02 * rise, -4.59 + 0.26 * t + 0.44 * rise)
		focus = king.to_local(king.model.mouth()) + Vector3.UP * (0.355 - 0.14 * rise)
		fov = 33.25 + 0.75 * rise
	else:
		var t := (clock - WIDE) / (2.9 - WIDE)
		eye = Vector3(2.57, 1.34, -10.38).lerp(Vector3(-0.88, 1.74, -12.02), t)
		focus = Vector3(0, 3.28, 0)
		fov = 43.0
	look_at_from_position(king.to_global(eye), king.to_global(focus))
