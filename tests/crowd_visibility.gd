extends SceneTree
## Hold the projected size fixed while the street camera moves toward a resident.
## Alpha counts include tools, hats and hair so nothing hangs in mid-air.

const Shift := preload("res://levels/world/north_road/havens/shift.gd")
var stage := SubViewport.new()
var eye := Camera3D.new()
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func coverage(person: Shift, distance: float) -> int:
	eye.position = Vector3(0, 1.15, -distance)
	eye.look_at(Vector3.UP * 1.15)
	person.step(0.0, 0.21, eye.position, true)
	if DisplayServer.get_name() == "headless":
		return 0
	await RenderingServer.frame_post_draw
	var frame := stage.get_texture().get_image()
	var total := 0
	for y in frame.get_height():
		for x in frame.get_width():
			if frame.get_pixel(x, y).a > 0.5:
				total += 1
	return total


func run() -> void:
	stage.size = Vector2i(154, 290)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 2.64
	eye.far = 150.0
	stage.add_child(eye)
	var rng := RandomNumberGenerator.new()
	rng.seed = 681
	for job: StringName in [&"walk", &"guard", &"basket", &"mourner", &"smith", &"sweep", &"limp", &"wounded"]:
		var person := Shift.new(job, rng, 0)
		stage.add_child(person)
		await coverage(person, 135)
		check(not person.actor, "Resident too far away to allocate")
		var hidden := await coverage(person, 105)
		var original := person.actor
		check(is_instance_valid(original), "Skeleton missing at start of fade")
		var edge := await coverage(person, 98)
		var midway := await coverage(person, 92)
		var close := await coverage(person, 86)
		var full := await coverage(person, 74)
		if DisplayServer.get_name() != "headless":
			print(job, " coverage ", [hidden, edge, midway, close, full])
			check(hidden < 4 and full > 1200, "Partial silhouette beyond the fade or missing at 74 m")
			check(edge > 0 and edge < full * 0.28 and midway > full * 0.33 and
					midway < full * 0.67 and close > full * 0.72 and close < full, "Uneven fade")
		await coverage(person, 8)
		await coverage(person, 115)
		await coverage(person, 74)
		check(person.actor == original, "Rebuilt resident during short retreat")
		await coverage(person, 130)
		check(not person.actor, "Distant skeleton still active")
		person.queue_free()
		await process_frame
	stage.queue_free()
	await process_frame
	await process_frame
	if not failed:
		print("PASS: resident approach, fade, visibility and return")
	quit(1 if failed else 0)
