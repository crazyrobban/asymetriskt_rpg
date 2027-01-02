extends Node3D
## Each shoe has a voice so the previous impact can decay during a sprint.

signal stepped(surface: StringName)
signal splashed(point: Vector3)
signal planted(point: Vector3, normal: Vector3, forward: Vector3, surface: StringName, shoe: int)

const Climb := preload("res://player/climbing/motion.gd")
const CLIPS := {
	&"grass": [
		preload("res://assets/audio/footsteps/grass_01.ogg"),
		preload("res://assets/audio/footsteps/grass_02.ogg"),
	],
	&"dirt": [
		preload("res://assets/audio/footsteps/dirt_01.ogg"),
		preload("res://assets/audio/footsteps/dirt_02.ogg"),
		preload("res://assets/audio/footsteps/dirt_03.ogg"),
		preload("res://assets/audio/footsteps/dirt_04.ogg"),
		preload("res://assets/audio/footsteps/dirt_05.ogg"),
		preload("res://assets/audio/footsteps/dirt_06.ogg"),
	],
	&"wood": [
		preload("res://assets/audio/footsteps/wood_01.ogg"),
		preload("res://assets/audio/footsteps/wood_02.ogg"),
		preload("res://assets/audio/footsteps/wood_03.ogg"),
		preload("res://assets/audio/footsteps/wood_04.ogg"),
	],
	&"water": [
		preload("res://assets/audio/footsteps/water_01.ogg"),
		preload("res://assets/audio/footsteps/water_02.ogg"),
		preload("res://assets/audio/footsteps/water_03.ogg"),
		preload("res://assets/audio/footsteps/water_04.ogg"),
		preload("res://assets/audio/footsteps/water_05.ogg"),
		preload("res://assets/audio/footsteps/water_06.ogg"),
		preload("res://assets/audio/footsteps/water_07.ogg"),
	],
	&"stone": [
		preload("res://assets/audio/footsteps/stone_01.ogg"),
		preload("res://assets/audio/footsteps/stone_02.ogg"),
		preload("res://assets/audio/footsteps/stone_03.ogg"),
		preload("res://assets/audio/footsteps/stone_04.ogg"),
		preload("res://assets/audio/footsteps/stone_05.ogg"),
		preload("res://assets/audio/footsteps/stone_06.ogg"),
	],
}

var voices: Array[AudioStreamPlayer3D] = []
var _banks: Dictionary[StringName, AudioStreamRandomizer] = {}
var _excluded: Array[RID] = []
var _climb := Climb.FREE


func _ready() -> void:
	if get_parent() is CollisionObject3D:
		_excluded.append(get_parent().get_rid())
	for surface in CLIPS:
		var bank := AudioStreamRandomizer.new()
		bank.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		bank.random_pitch = 1.045
		bank.random_volume_offset_db = 1.0
		for clip in CLIPS[surface]:
			bank.add_stream(-1, clip)
		_banks[surface] = bank
	for shoe in ["LeftFoot", "RightFoot"]:
		var voice := AudioStreamPlayer3D.new()
		voice.name = shoe
		voice.top_level = true
		voice.bus = &"SFX"
		voice.unit_size = 4.5
		voice.max_db = 0.0
		voice.max_distance = 20.0
		add_child(voice)
		voices.append(voice)


func _ground_at(point: Vector3, depth := 0.48) -> Dictionary:
	var start := Vector3(point.x, global_position.y + 0.48, point.z)
	var query := PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * (0.48 + depth), 1, _excluded)
	return get_world_3d().direct_space_state.intersect_ray(query)


func ground_plane() -> Plane:
	# Remote avatars have no CharacterBody3D from which to read the floor.
	var hit := _ground_at(global_position)
	if hit.is_empty():
		return Plane(Vector3.UP, global_position)
	return Plane(hit.normal, hit.position)


func reset_climb() -> void:
	_climb = Climb.FREE


func sync(model, speed: float, sneaking: bool, grounded: bool) -> void:
	if _climb != model.climb.move:
		# A replica may still be easing down toward the last received position.
		# Give just the landing ray extra reach and play one material-specific step.
		var last := _climb
		_climb = model.climb.move
		if grounded and _climb == Climb.FREE and last in [Climb.DROP, Climb.PULL]:
			var dropped := last == Climb.DROP
			var volume := -12.0 if dropped else -16.0
			plant(int(dropped), global_position, -model.global_basis.z, volume - (4.0 if sneaking else 0.0), 1.15)
			return
	var contact: int = model.stride.touchdown
	if contact < 0 or not grounded or speed < 0.35 or model.gait < 0.1:
		return
	var voice := voices[contact]
	var rig: Skeleton3D = model.human.skeleton
	var foot := rig.to_global(rig.get_bone_global_pose(rig.find_bone(voice.name)).origin)
	var volume := -22.0 if sneaking else lerpf(-15.0, -11.0, smoothstep(3.4, 6.5, speed))
	plant(contact, foot, -model.global_basis.z, volume)


func plant(contact: int, foot: Vector3, forward: Vector3, volume: float, depth := 0.48) -> void:
	var voice := voices[contact]
	var hit := _ground_at(foot, depth)
	if hit.is_empty():
		return
	var surface: Variant = hit.collider.get_meta(&"footstep_surface", &"stone")
	if surface is Callable:
		surface = surface.call(hit.position, hit.normal)
		planted.emit(hit.position, hit.normal, forward, surface, contact)
	voice.global_position = hit.position + Vector3.UP * 0.08
	voice.stream = _banks.get(surface, _banks.stone)
	voice.volume_db = volume
	voice.play()
	if surface == &"water":
		splashed.emit(hit.position)
	stepped.emit(surface)
