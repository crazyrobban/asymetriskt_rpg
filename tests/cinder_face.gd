extends SceneTree
## Exercise the imported rig, the handoff to Gaze and per-instance uniforms.

const Boss := preload("res://enemies/cinder_king/king.tscn")
const Model := preload("res://enemies/cinder_king/model.gd")

var failed := false
var model: Model
var rig: Skeleton3D
var closed: Dictionary[int, Vector3] = {}
var open: Dictionary[int, Vector3] = {}
var blink := Vector2.ZERO
var weapon: Transform3D


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func advance(seconds: float) -> void:
	# The modifier runs at render cadence, even with a paused AnimationPlayer.
	var elapsed := 0.0
	while elapsed + 0.00001 < seconds:
		await process_frame
		elapsed += root.get_process_delta_time()


func run() -> void:
	var king := Boss.instantiate()
	var other := Boss.instantiate()
	for actor in [king, other]:
		root.add_child(actor)
		actor.set_physics_process(false)
	model = king.model
	rig = model.rig
	var body: MeshInstance3D = rig.get_node("Cinder")
	var material: ShaderMaterial = body.material_override
	var second: ShaderMaterial = other.model.rig.get_node("Cinder").material_override
	check(body.mesh.get_surface_count() == 1, "The face split the main skinned draw")
	check(material != second, "Two actors share the same eye state")
	var map: Texture2D = material.get_shader_parameter(&"basalt")
	check(map != null and map.get_width() > 0, "Missing facial relief")
	check_expressions()
	check_warnings()
	await check_tracking(material, second)
	await check_flinch()
	king.queue_free()
	other.queue_free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("Cinder King face checks passed")
	quit(1 if failed else 0)


func position(name: String) -> Vector3:
	return rig.get_bone_pose_position(rig.find_bone(name))


func opening(index: int) -> float:
	var p := rig.get_bone_pose_position(index)
	return p.distance_to(closed[index]) / maxf(0.001, open[index].distance_to(closed[index]))


func check_expressions() -> void:
	var head := rig.find_bone("Head")
	var jaw := rig.find_bone("Mandible")
	check(rig.get_bone_parent(jaw) == head, "Jaw no longer follows head")
	for i in 3:
		for lid: String in ["Upper", "Lower"]:
			for side: String in ["L", "R"]:
				var name := "Lid%d%s.%s" % [i, lid, side]
				var index := rig.find_bone(name)
				check(index >= 0 and rig.get_bone_parent(index) == head, "Detached " + name)
				closed[index] = position(name)
	var brow := position("Brow.R")
	var lip := position("Snarl.L")
	model.play(&"Wake", 0.0)
	model.player.seek(44.0 / Model.FPS, true)
	check(position("Brow.R").distance_to(brow) > 0.003, "Brow did not rise during the roar")
	check(position("Snarl.L").distance_to(lip) > 0.004, "Upper lip did not curl")
	for index in closed:
		open[index] = rig.get_bone_pose_position(index)
		check(open[index].distance_to(closed[index]) > 0.01, "Immobile eyelid")
	for i in 3:
		model.player.seek([11.0, 15.0, 18.0][i] / Model.FPS, true)
		for index in open:
			var bank := int(rig.get_bone_name(index).substr(3, 1))
			check(opening(index) > 0.95 if bank <= i else opening(index) < 0.55,
					"Lost the stagger between the three pairs of eyes")
	model.player.seek(30.0 / Model.FPS, true)
	check(opening(rig.find_bone("Lid0Upper.L")) < 0.8, "Missing warning squint")
	model.play(&"Fall", 0.0)
	model.player.seek(99.0 / Model.FPS, true)
	for index in closed:
		check(opening(index) < 0.04, "Eye remained open during the last breath")


func check_warnings() -> void:
	var primary := rig.find_bone("Lid0Upper.L")
	var warning := {&"Reap": 27, &"Sunder": 35, &"Ashfall": 13, &"Fury": 19}
	for clip: StringName in warning:
		model.play(clip, 0.0)
		var frame: int = warning[clip]
		model.player.seek(frame / Model.FPS, true)
		check(opening(primary) < 0.85, "Missing anticipation in " + clip)
	model.play(&"Idle", 0.0)
	for i in [1, 2]:
		model.player.seek((33.0 if i == 1 else 69.0) / Model.FPS, true)
		check(opening(primary) > 0.85 and opening(rig.find_bone("Lid%dUpper.L" % i)) < 0.05,
				"Auxiliary blink closed the main eyes")


func check_tracking(material: ShaderMaterial, second: ShaderMaterial) -> void:
	model.play(&"Idle", 0.0)
	var head := rig.get_bone_global_pose(rig.find_bone("Head")).origin
	for sign_x: float in [-1.0, 1.0]:
		model.gaze.focus = rig.to_global(head + Vector3(sign_x * 1.7, -0.65, -1.0))
		await advance(0.52)
		var aim: Vector2 = material.get_shader_parameter(&"fixation")
		check(aim.is_finite() and aim.x * sign_x > 0.32 and absf(aim.x) < 0.65,
				"Eyes lost the flanking opponent")
		check(second.get_shader_parameter(&"fixation") == Vector2.ZERO, "Tracking affected another actor")
	for sign_y: float in [-1.0, 1.0]:
		model.gaze.focus = rig.to_global(head + Vector3(0, sign_y * 2.0, -0.5))
		await advance(0.52)
		var aim: Vector2 = material.get_shader_parameter(&"fixation")
		check(aim.y * sign_y < -0.12 and absf(aim.y) < 0.25, "Pupils left their sockets")
	model.gaze.focus = rig.to_global(head + Vector3.BACK)
	await advance(0.58)
	var released: Vector2 = material.get_shader_parameter(&"fixation")
	check(released.length() < 0.02, "Gaze snapped to a target directly behind the head")
	model.gaze.focus = Vector3.INF
	await advance(1.0)


func sample_reaction() -> void:
	# SkeletonModifier3D restores the original pose after this signal.
	blink.x = opening(rig.find_bone("Lid0Upper.L"))
	blink.y = opening(rig.find_bone("Lid0Upper.R"))
	check(model.weapon_frame().is_equal_approx(weapon), "A facial reaction moved the sword")


func check_flinch() -> void:
	# Start at the relaxed part of Idle. Once the hit effect clears the
	# modifier must restore that exact expression, including a partial blink.
	model.player.seek(45.0 / Model.FPS, true)
	weapon = model.weapon_frame()
	sample_reaction()
	var relaxed := blink
	model.gaze.modification_processed.connect(sample_reaction)
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
		model.gaze.flinch(dir, true)
		await advance(0.06)
		check((blink.y - blink.x) * dir.x > 0.32, "Hit reaction on the wrong side")
		await advance(0.4)
		check(blink.is_equal_approx(relaxed), "Lids did not recover from the hit")
	model.gaze.flinch(Vector3.RIGHT, false)
	await advance(0.06)
	check(blink.x > 0.36 and blink.x < 0.74 and blink.y > blink.x, "Armored flinch lost its restraint")
	model.gaze.modification_processed.disconnect(sample_reaction)
