extends "res://tests/eyelids.gd"
## Verify the baked portrait with the same eye inserts and views as the
## player. Include the greeting, conversation, resting and serving expressions.

const Bartender := preload("res://levels/world/tavern/keeper.gd")


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Astrid's eyelid check needs a graphics driver. Omit --headless.")
		quit(1)
		return
	var portrait := Portrait.instantiate()
	root.add_child(portrait)
	var stage := portrait.get_node("View/Stage") as SubViewport
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.size = Vector2i(516, 196)
	portrait.camera.fov = 3.8
	var actor := Bartender.new()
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
	for expression in [-0.73, -0.33, -0.15, 0.13]:
		actor.human.set_focus(expression)
		actor.human._blink_in = 0.0
		actor.human.blink(0.073)
		for angle in [0.0, -0.77, 0.77, -1.23, 1.23]:
			for pitch in [-0.35, 0.0, 0.33]:
				var exposed := await visible_pixels(portrait, stage, angle, pitch)
				if exposed != Vector2i.ZERO:
					push_error("Astrid %s at %s, %s left %s pixels visible" % [expression, angle, pitch, exposed])
					quit(1)
					return
				views += 1
		actor.human.blink(0.15)
		var open := await visible_pixels(portrait, stage, 0.0, 0.0)
		if mini(open.x, open.y) < 500:
			push_error("Astrid did not reopen both eyes at %s (%s)" % [expression, open])
			quit(1)
			return
	portrait.free()
	print("PASS: Astrid, ", views, " closed-eye views and four open-eye controls")
	quit()
