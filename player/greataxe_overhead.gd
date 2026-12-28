extends RefCounted
## Sample the authored control rig on the same pose clock as weapon collision.
## Godot fits the two hands and legs after sampling to accommodate body sliders.
const LIBRARY := preload("res://player/greataxe_overhead.glb")
var clip: Animation
var pelvis: int
var chest: int
var palms: int
var shaft: int
var lead: int


func _init(library: AnimationLibrary = LIBRARY) -> void:
	clip = library.get_animation(&"Scene")
	pelvis = clip.find_track(^"Body", Animation.TYPE_POSITION_3D)
	chest = clip.find_track(^"Body", Animation.TYPE_ROTATION_3D)
	palms = clip.find_track(^"Haft", Animation.TYPE_POSITION_3D)
	shaft = clip.find_track(^"Haft", Animation.TYPE_ROTATION_3D)
	lead = clip.find_track(^"LeadFoot", Animation.TYPE_POSITION_3D)


func apply(model, pose: float) -> Vector3:
	var human = model.human
	var blend := smoothstep(0.0, 0.07, pose) * (1.0 - smoothstep(0.82, 0.92, pose))
	var body := clip.position_track_interpolate(pelvis, pose)
	var rotation := clip.rotation_track_interpolate(chest, pose)
	model.torso.quaternion = model.torso.quaternion.slerp(rotation, blend)
	model.head.rotation = model.head.rotation.lerp(-model.torso.rotation * 0.72, blend)
	human.position.x = body.x * human.scale.x
	human.position.z = body.z * human.scale.z
	var grip := Transform3D(Basis(clip.rotation_track_interpolate(shaft, pose)),
			clip.position_track_interpolate(palms, pose))
	human.main_target = human.main_target.interpolate_with(grip, blend)
	# Pull the upper hand down the haft as the head accelerates.
	human.spacing -= 0.095 * smoothstep(0.26, 0.43, pose) * (1.0 - smoothstep(0.63, 0.86, pose))
	var pull := smoothstep(0.44, 0.57, pose) * (1.0 - smoothstep(0.69, 0.82, pose))
	human.grip_slide = (0.035 + 0.06 * pull) * blend
	var foot := clip.position_track_interpolate(lead, pose)
	return Vector3(-body.y, foot.y, foot.z)
