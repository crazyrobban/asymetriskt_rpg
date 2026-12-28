extends SceneTree
## Photograph any complete set on the same bodies in the inventory studio.
## Run with a display, e.g. godot --path . --script tools/armor/preview.gd -- IronScale

const Gear := preload("res://inventory/gear.gd")
const Portrait := preload("res://characters/portrait.tscn")
const FONT := preload("res://assets/menu/cinzel.ttf")
const CELL := Vector2i(468, 790)
# Role, gender, height in cm, fitness, body fat and chest size.
const PROFILES := [
	["Mage", "Female", 160, 0, 0, 0],
	["Warrior", "Female", 205, 100, 100, 100],
	["Rogue", "Male", 160, 0, 100, 0],
	["Warrior", "Male", 205, 100, 0, 0],
]
# Test the silhouette of the matching outfit from different angles.
const ACTIONS := ["Sneak", "Walk", "Guard", "Sprint"]
const ANGLES := [-1.23, 2.71, 0.69, -2.02]
const SPEEDS := [1.45, 1.91, 0.0, 5.7]


func _initialize() -> void:
	render.call_deferred()


func render() -> void:
	var args := OS.get_cmdline_user_args()
	var style := args[0] if not args.is_empty() else "Shirt"
	if (not Gear.SETS.has(style) and style != "Robes") or DisplayServer.get_name() == "headless":
		push_error("Use a display and one of these sets: " + str(Gear.SETS.keys() + ["Robes"]))
		quit(1)
		return
	var cloak := args.has("--cape")
	var mask := Gear.ITEMS.Cape if cloak else 0
	for item: String in Gear.SETS.get(style, [style]):
		mask |= Gear.ITEMS[item]
	var studio := Portrait.instantiate()
	root.add_child(studio)
	var stage: SubViewport = studio.get_node("View/Stage")
	stage.size = CELL * 2
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var caption := Label.new()
	caption.add_theme_font_override("font", FONT)
	caption.add_theme_font_size_override("font_size", 42)
	caption.add_theme_color_override("font_color", Color("f5d399"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.size = Vector2(stage.size.x, 70)
	caption.position.y = stage.size.y - 101
	stage.add_child(caption)
	var bg := GradientTexture2D.new()
	bg.width = stage.size.x
	bg.height = stage.size.y
	bg.fill = GradientTexture2D.FILL_RADIAL
	bg.fill_from = Vector2(0.5, 0.44)
	bg.fill_to = Vector2(1.15, 0.44)
	bg.gradient = Gradient.new()
	bg.gradient.colors = PackedColorArray([Color("344650"), Color("07131f")])
	var sheet := Image.create_empty(CELL.x * PROFILES.size(), CELL.y * 2, false, Image.FORMAT_RGBA8)
	for row in 2:
		for col in PROFILES.size():
			var p: Array = PROFILES[col]
			var actor = studio.display("Fit", p[0], {"gender": p[1], "height": p[2],
					"fit": p[3], "fat": p[4], "breast_size": p[5]})
			actor.human.wear(mask)
			actor.rotation.y = ANGLES[col] if row else (0.13 - PI if cloak else 0.13)
			caption.text = ACTIONS[col] if row else "%s %s  ·  %d cm" % [p[1], p[0], p[2]]
			for i in (29 if row == 1 and col == 3 else 41):
				actor.animate_motion(SPEEDS[col] if row else 0.0, 1.0 / 60.0, false,
						row == 1 and col == 0, 1.0, row == 1 and col == 2)
			# A fixed camera preserves differences between heights and classes.
			var camera: Camera3D = studio.camera
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = 2.71
			camera.position = Vector3(0, 1.41, -4.8)
			camera.look_at(Vector3(0, 0.92, 0))
			for i in 2:
				await process_frame
				RenderingServer.force_draw(false, 1.0 / 60.0)
			var view := bg.get_image()
			view.convert(Image.FORMAT_RGBA8)
			view.blend_rect(stage.get_texture().get_image(), Rect2i(Vector2i.ZERO, stage.size), Vector2i.ZERO)
			view.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(view, Rect2i(Vector2i.ZERO, CELL), CELL * Vector2i(col, row))
	studio.free()
	var path := "res://build/armor-%s%s.jpg" % [style.to_snake_case(), "-cloak" if cloak else ""]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if sheet.save_jpg(path, 0.95) != OK:
		push_error("Could not save " + path)
		quit(1)
		return
	print("Saved ", ProjectSettings.globalize_path(path))
	quit()
