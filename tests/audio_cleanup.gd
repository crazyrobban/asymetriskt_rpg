extends RefCounted


static func drain(tree: SceneTree) -> void:
	# Fixed-FPS tests can finish before the real-time audio thread mixes one buffer.
	# Release emitters first, then let Godot retire the stopped playbacks.
	tree.unload_current_scene()
	for i in 3:
		await tree.process_frame
		OS.delay_msec(100)
	await tree.process_frame
