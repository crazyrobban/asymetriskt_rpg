extends "res://tests/eyelids.gd"
## Check both hand-sculpted portraits with the same eye inserts and
## viewpoints as the player. Keep the existing tavern test entry point.

const Model := preload("res://player/class_model.gd")
const Resident := preload("res://levels/world/north_road/havens/resident.gd")
const Bartender := preload("res://levels/world/tavern/keeper.gd")


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The portrait check needs a graphics driver. Omit --headless.")
		quit(1)
		return
	if not await _eyes(Bartender.new(), "Astrid", [-0.73, -0.33, -0.15, 0.13]):
		quit(1)
		return
	if not await _eyes(Resident.new(&"mourner", 88, 2), "Maren", [-0.61, -0.56, -0.49, -0.44]):
		quit(1)
		return
	print("PASS: Astrid and Maren, ", views, " closed-eye views and eight open-eye controls")
	quit()


func _eyes(actor: Model, label: String, expressions: Array) -> bool:
	var portrait := Portrait.instantiate()
	root.add_child(portrait)
	var stage := portrait.get_node("View/Stage") as SubViewport
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.size = Vector2i(516, 196)
	portrait.camera.fov = 3.8
	portrait.model = actor
	var counter := Node3D.new()
	stage.add_child(counter)
	counter.add_child(actor)
	actor.set_process(false)
	actor.torso.rotation = Vector3.ZERO
	actor.head.rotation = Vector3.ZERO
	actor.human.apply_pose()
	var marker := StandardMaterial3D.new()
	marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.albedo_color = Color.GREEN
	actor.human._sclera.material_override = marker
	for expression in expressions:
		actor.human.set_focus(expression)
		if not await check_blink(portrait, stage, "%s focus %s" % [label, expression],
				[0.0, -0.26, 0.26, -0.77, 0.77, -1.23, 1.23], [-0.49, -0.35, 0.0, 0.33]):
			portrait.free()
			return false
	portrait.free()
	return true
