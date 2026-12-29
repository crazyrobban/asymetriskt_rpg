extends SkeletonModifier3D
## Add the Blender hit pose to the current walk, idle or swing without
## interrupting the hatchet's contact timing or moving the feet.

var _clip: Animation
var _bones: Dictionary[int, int] = {}
var _time := 0.0


func _init(rig: Skeleton3D, clip: Animation, two_handed := false) -> void:
	active = false
	_clip = clip
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D or clip.track_get_key_count(track) < 2:
			continue
		var key := clip.track_get_path(track).get_subname(0)
		# Let the spine carry both arms together on a rigid two-handed grip.
		if two_handed and key in [&"Arm.R", &"Arm.L", &"Elbow.R", &"Elbow.L"]:
			continue
		var bone := rig.find_bone(key)
		if bone >= 0:
			_bones[track] = bone


func play() -> void:
	_time = 0.0
	active = true


func _process_modification_with_delta(delta: float) -> void:
	_time += delta
	if _time >= _clip.length:
		active = false
		return
	var rig := get_skeleton()
	for track in _bones:
		var bone := _bones[track]
		var rest := rig.get_bone_rest(bone).basis.get_rotation_quaternion()
		var offset := rest.inverse() * _clip.rotation_track_interpolate(track, _time)
		rig.set_bone_pose_rotation(bone, rig.get_bone_pose_rotation(bone) * offset)
