extends Node3D
## A short pulse at the point of contact, independent of the five-second timer.


func _ready() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		$Pulse.global_basis = camera.global_basis
	var ring: MeshInstance3D = $Pulse/Ring
	var tween := create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring.mesh.material, "albedo_color:a", 0.0, 0.24).set_delay(0.08)
	tween.tween_interval(maxf($Sparks.lifetime, $Sound.stream.get_length() / $Sound.pitch_scale) + 0.1)
	tween.chain().tween_callback(queue_free)
