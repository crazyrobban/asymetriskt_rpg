extends SceneTree
## Render inventory cutouts directly from the equipped pieces. Requires a
## rendering device. Run from the project root after reimporting human.glb.

const Gear := preload("res://inventory/gear.gd")
const Portrait := preload("res://characters/portrait.tscn")
const Wardrobe := preload("res://player/armor/wardrobe.gd")
const OUTPUT := "res://assets/inventory/ranger"
# Item, framing height, vertical span, yaw, elevation.
const VIEWS := [
	["Shirt", 1.237, 0.94, -0.24, 0.12],
	["Gloves", 0.91, 0.54, 0.8, 0.16],
	["Pants", 0.59, 1.08, -0.28, 0.09],
	["Shoes", 0.22, 0.63, 0.72, 0.28],
	["LeatherHelm", 1.70, 0.36, -0.67, 0.21],
	["Hat", 1.64, 0.59, -0.47, 0.10],
]


func _initialize() -> void:
	render.call_deferred()


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run the icon renderer with a display driver")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var studio := Portrait.instantiate()
	root.add_child(studio)
	var stage: SubViewport = studio.get_node("View/Stage")
	stage.get_node("Base").hide()
	stage.get_node("Key").light_energy = 1.9
	stage.get_node("Fill").light_energy = 0.50
	stage.get_node("Edge").light_energy = 1.9
	stage.size = Vector2i(1024, 1024)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camera: Camera3D = studio.camera
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	for view in VIEWS:
		var actor = studio.display("Rook", "Rogue", {"height": 180, "fit": 62, "fat": 20})
		var item: String = view[0]
		var bit: int = Gear.ITEMS[item]
		var skeleton: Skeleton3D = actor.human.skeleton
		actor.human.wear(bit)
		skeleton.reset_bone_poses()
		for part in skeleton.get_children():
			part.visible = part.name == item or part.name == Wardrobe.LAYERS[bit][0]
		if item == "Gloves":
			# Move the two bracers into the same square, clear of the body.
			for s: int in [-1, 1]:
				var arm := skeleton.find_bone("RightArm" if s > 0 else "LeftArm")
				var parent := skeleton.get_bone_parent(arm)
				var offset := Vector3(-s * .157, s * .017, s * .016)
				var delta := skeleton.get_bone_global_rest(parent).basis.inverse() * offset
				skeleton.set_bone_pose_position(arm, skeleton.get_bone_pose_position(arm) + delta)
		var aim := Vector3(0, view[1], -0.02 if item != "Shoes" else -0.051)
		camera.size = view[2]
		camera.position = aim + Vector3(sin(view[3]), view[4], -cos(view[3])) * 2.5
		camera.look_at(aim)
		for frame in 2:
			await process_frame
			RenderingServer.force_draw(false, 1.0 / 60.0)
		var render_icon := stage.get_texture().get_image()
		var rect := render_icon.get_used_rect().grow(12)
		if not Rect2i(Vector2i.ZERO, stage.size).encloses(rect) or rect.get_area() < 10000:
			push_error("Invalid icon framing for " + item + " " + str(rect))
			quit(1)
			return
		var icon := render_icon.get_region(rect)
		var scale := 256.0 / rect.size[rect.size.max_axis_index()]
		icon.fix_alpha_edges()
		icon.resize(roundi(rect.size.x * scale), roundi(rect.size.y * scale), Image.INTERPOLATE_LANCZOS)
		var path := OUTPUT.path_join(item.to_snake_case() + ".png")
		if icon.save_png(path) != OK:
			quit(1)
			return
		print("Rendered ", path)
	studio.free()
	quit()
