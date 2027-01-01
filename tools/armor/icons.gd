extends SceneTree
## Render inventory cutouts directly from the equipped pieces. Requires a
## rendering device. Run from the project root after reimporting human.glb.

const Gear := preload("res://inventory/gear.gd")
const Portrait := preload("res://characters/portrait.tscn")
const Finish := preload("res://player/armor/finish.gd")
const Cloth := Gear.Tailoring
const DYE_SIZE := 144
const Wardrobe := preload("res://player/armor/wardrobe.gd")
const OUTPUT := "res://assets/inventory"
const MANNEQUIN := {"height": 180, "fit": 62, "fat": 20}
# Slot, framing height, vertical span, yaw, elevation.
const VIEWS := {
	"Shirt": [1.237, 0.94, -0.24, 0.12],
	"Gloves": [0.91, 0.54, 0.80, 0.16],
	"Pants": [0.59, 1.08, -0.28, 0.09],
	"Shoes": [0.22, 0.63, 0.72, 0.28],
	"Hat": [1.70, 0.62, -0.61, 0.19],
}
const SPECIAL := {
	"CutthroatHood": [1.646, 0.57, -0.46, 0.08],
	"NightjarHood": [1.646, 0.58, -0.48, 0.08],
	"LeatherHelm": [1.70, 0.36, -0.67, 0.21],
	"Hat": [1.64, 0.59, -0.47, 0.10],
	"Robes": [0.87, 1.58, -0.32, 0.13],
	"OrientalHelm": [1.71, 0.76, -0.43, 0.16],
	"CelestialHelm": [1.705, 0.48, -0.57, 0.12],
	"InfernalHelm": [1.72, 0.51, -0.52, 0.14],
	"DeathHelm": [1.69, 0.47, -0.46, 0.09],
}


func _initialize() -> void:
	render.call_deferred()


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run the icon renderer with a display driver")
		quit(1)
		return
	for folder in ["ranger", "armor", "cloaks", "dyes"]:
		DirAccess.make_dir_recursive_absolute(OUTPUT.path_join(folder))
	var styles := OS.get_cmdline_user_args()
	var dyes := styles.has("--dyes")
	if dyes:
		styles.remove_at(styles.find("--dyes"))
	var items: Array[String] = []
	var cloaks: Array[String] = []
	if styles.is_empty() or styles.has("Cape"):
		cloaks.append("")
	for style: String in Gear.SETS.keys() + ["Robes"]:
		if styles.is_empty() or styles.has("Cape") or styles.has(style):
			cloaks.append(style)
		if not styles.is_empty() and not styles.has(style):
			continue
		items.append_array(Gear.SETS.get(style, [style]))
		if style == "Shirt":
			items.append("Hat")
	# Individual piece names let artists re-render a single modified mesh.
	for piece: String in styles:
		if piece not in items and (Gear.ARMOR.has(piece) or piece == "Hat"):
			items.append(piece)
	if dyes:
		cloaks.assign([""] if "" in cloaks else [])
	if items.is_empty() and cloaks.is_empty():
		push_error("Pass an outfit key, piece name or Cape")
		quit(1)
		return
	var studio := Portrait.instantiate()
	root.add_child(studio)
	var stage: SubViewport = studio.get_node("View/Stage")
	stage.get_node("Base").hide()
	stage.get_node("Key").light_energy = 1.9
	stage.get_node("Fill").light_energy = 0.50
	stage.get_node("Edge").light_energy = 1.9
	stage.size = Vector2i(512, 512) if dyes else Vector2i(1024, 1024)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	studio.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	for item: String in items:
		var actor = studio.display("Rook", "Rogue", MANNEQUIN)
		var slot := Gear.slot(item)
		var view: Array = SPECIAL.get(item, VIEWS[slot])
		var bit: int = Gear.ITEMS[item]
		var skeleton: Skeleton3D = actor.human.skeleton
		actor.human.wear(bit)
		skeleton.reset_bone_poses()
		for part in skeleton.get_children():
			var lining: bool = (part.name == slot and slot != "Hat") or (item == "Robes" and part.name == "Pants")
			part.visible = lining or part.name == Wardrobe.LAYERS[bit].node_name
		if slot == "Gloves":
			# Move the two bracers into the same square, clear of the body.
			for s: int in [-1, 1]:
				var arm := skeleton.find_bone("RightArm" if s > 0 else "LeftArm")
				var parent := skeleton.get_bone_parent(arm)
				var offset := Vector3(-s * .157, s * .017, s * .016)
				var delta := skeleton.get_bone_global_rest(parent).basis.inverse() * offset
				skeleton.set_bone_pose_position(arm, skeleton.get_bone_pose_position(arm) + delta)
		var depth := -0.051 if slot == "Shoes" else -0.02
		if dyes:
			if not await _sheet(studio, stage, item, view, depth):
				quit(1)
				return
			continue
		var folder := "ranger" if item == "Hat" or item in Gear.SETS.Shirt else "armor"
		var path := OUTPUT.path_join(folder).path_join(item.to_snake_case() + ".png")
		if not await _capture(stage, studio.camera, view, depth, path):
			quit(1)
			return
	if dyes and "" in cloaks:
		for cut in Cloth.LENGTHS.size():
			var actor = studio.display("Rook", "Rogue", MANNEQUIN)
			actor.rotation.y = PI + 0.22
			actor.human.wear(Gear.ITEMS.Cape, cut << Cloth.LENGTH_SHIFT)
			var skeleton: Skeleton3D = actor.human.skeleton
			skeleton.reset_bone_poses()
			for part in skeleton.get_children():
				part.visible = part.name == "Cape"
			for frame in 55:
				actor.human.cloak.advance(1.0 / 60.0, 0.0, 0.024)
			var name_tag: String = "Cape" + Cloth.LENGTHS[cut]
			var view: Array = [[0.94, 1.48, 0.0, 0.11], [1.12, 1.15, 0.0, 0.11], [0.77, 1.82, 0.0, 0.11]][cut]
			if not await _sheet(studio, stage, name_tag, view, -0.16):
				quit(1)
				return
		cloaks.clear()
	for chest in cloaks:
		# Let the cloth fall against this cuirass before hiding the rest
		# of the figure. The Back tile shows the same crest as the preview.
		var actor = studio.display("Rook", "Rogue", MANNEQUIN)
		actor.rotation.y = PI + 0.22
		actor.human.wear(Gear.ITEMS.Cape | Gear.ITEMS.get(chest, 0))
		var skeleton: Skeleton3D = actor.human.skeleton
		skeleton.reset_bone_poses()
		actor.human.cloak.reset()
		for frame in 60:
			actor.human.cloak.advance(1.0 / 60.0, 0.0, 0.04)
		for part in skeleton.get_children():
			part.visible = part.name == "Cape" or (part.name == "CloakYoke" and not chest.is_empty())
		var view := [0.94, 1.48, 0.0, 0.11]
		var path := OUTPUT.path_join("cape.png")
		if not chest.is_empty():
			path = OUTPUT.path_join("cloaks").path_join(chest.to_snake_case() + ".png")
		if not await _capture(stage, studio.camera, view, -0.16, path):
			quit(1)
			return
	studio.free()
	quit()


func _capture(stage: SubViewport, camera: Camera3D, view: Array, depth: float, path: String) -> bool:
	var icon := await _cutout(stage, camera, view, depth, path, 256)
	if icon == null:
		return false
	if _unchanged(icon, path):
		print("Up to date ", path)
		return true
	if icon.save_png(path) != OK:
		return false
	print("Rendered ", path)
	return true


# Bake each dye from its real materials so bare steel, stitching and buckles
# retain their colors even in the smallest tile. One small atlas per piece.
func _sheet(studio: Control, stage: SubViewport, item: String, view: Array, depth: float) -> bool:
	var image := Image.create_empty(DYE_SIZE * 4, DYE_SIZE * 2, false, Image.FORMAT_RGBA8)
	var human = studio.model.human
	var path := OUTPUT.path_join("dyes").path_join(item.to_snake_case() + ".webp")
	for i in 8:
		for part in human.skeleton.get_children():
			if not part.visible or not part is MeshInstance3D:
				continue
			for surface in part.mesh.get_surface_count():
				var source: ShaderMaterial = part.get_active_material(surface)
				var family: int = source.get_shader_parameter("family")
				var lining: int = source.get_shader_parameter("lining")
				part.set_surface_override_material(surface, Finish.for_family(family, lining, i + 1))
		if human.cloak:
			Wardrobe.Livery.dye(human.cloak.material_override, Wardrobe.Livery.PLAIN, i + 1)
		var icon := await _cutout(stage, studio.camera, view, depth, path, DYE_SIZE)
		if icon == null:
			return false
		icon.convert(Image.FORMAT_RGBA8)
		var at := Vector2i(i % 4, i / 4) * DYE_SIZE + (Vector2i.ONE * DYE_SIZE - icon.get_size()) / 2
		image.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), at)
	print("Rendered ", path)
	return image.save_webp(path, true, 0.93) == OK


func _cutout(stage: SubViewport, camera: Camera3D, view: Array, depth: float, path: String, span: int) -> Image:
	var aim := Vector3(0, view[0], depth)
	camera.size = view[1]
	camera.position = aim + Vector3(sin(view[2]), view[3], -cos(view[2])) * 2.5
	camera.look_at(aim)
	for frame in 2:
		await process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)
	var render_icon := stage.get_texture().get_image()
	var rect := render_icon.get_used_rect().grow(12)
	if not Rect2i(Vector2i.ZERO, stage.size).encloses(rect) or rect.get_area() < 10000:
		push_error("Invalid icon framing for " + path + " " + str(rect))
		return null
	var icon := render_icon.get_region(rect)
	var scale := float(span) / rect.size[rect.size.max_axis_index()]
	icon.fix_alpha_edges()
	icon.resize(roundi(rect.size.x * scale), roundi(rect.size.y * scale), Image.INTERPOLATE_LANCZOS)
	return icon


# Rasterization can round a few channels differently on successive
# renders. Avoid rewriting PNGs and invalidating the import cache for that.
func _unchanged(icon: Image, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var previous := Image.new()
	if previous.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return false
	if previous.get_size() != icon.get_size() or previous.get_format() != icon.get_format():
		return false
	var a := previous.get_data()
	var b := icon.get_data()
	var difference := 0
	for i in a.size():
		var step := absi(a[i] - b[i])
		difference += step
		if step > 1 or difference > 32:
			return false
	return true
