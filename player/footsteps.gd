extends Node3D
## Each shoe has a voice so the previous impact can decay during a sprint.

signal stepped(surface: StringName)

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
var _left := false
var _excluded: Array[RID] = []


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


func sync(model, speed: float, sneaking: bool, grounded: bool) -> void:
	# The leading shin straightens at each extremum of the animated stride.
	var left := cos(model.phase) < 0.0
	if _left == left:
		return
	_left = left
	if not grounded or speed < 0.35 or model.gait < 0.1:
		return
	var voice := voices[0 if left else 1]
	var rig: Skeleton3D = model.human.skeleton
	var foot := rig.to_global(rig.get_bone_global_pose(rig.find_bone(voice.name)).origin)
	var start := Vector3(foot.x, global_position.y + 0.48, foot.z)
	var query := PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * 0.96, 1, _excluded)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var surface: Variant = hit.collider.get_meta(&"footstep_surface", &"stone")
	if surface is Callable:
		surface = surface.call(hit.position, hit.normal)
	voice.global_position = hit.position + Vector3.UP * 0.08
	voice.stream = _banks.get(surface, _banks.stone)
	voice.volume_db = -16.0 if sneaking else lerpf(-7.0, -3.0, smoothstep(3.4, 6.5, speed))
	voice.play()
	stepped.emit(surface)
