extends SceneTree
## Photograph the actual North Road market. Use a graphics driver and --fixed-fps 60.

const Road := preload("res://levels/world/north_road/north_road.tscn")
const Slots := preload("res://characters/slots.gd")
const OUTPUT := "res://build/highhaven/market/"
const SIZE := Vector2i(2560, 1440)
const PORTRAIT := Vector2i(1280, 1440)

var view := SubViewport.new()
var camera := Camera3D.new()
var failed := false


func _initialize() -> void:
	render.call_deferred()


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Market photography needs a graphics driver. Omit --headless.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) != OK:
		push_error("Cannot create " + OUTPUT)
		quit(1)
		return
	# Keep generated images out of Godot's asset import and release exports.
	var ignore := OUTPUT + ".gdignore"
	if not FileAccess.file_exists(ignore):
		var marker := FileAccess.open(ignore, FileAccess.WRITE)
		if not marker:
			push_error("Cannot create " + ignore)
			quit(1)
			return
		marker.close()
	var saves := DirAccess.create_temp("market")
	Slots.directory = saves.get_current_dir()
	if Slots.create(0, "Wren", "Warrior") != OK or not Slots.select(0):
		quit(1)
		return
	var level := Road.instantiate()
	level.sanctuary = "highhaven"
	root.add_child(level)
	current_scene = level
	while current_scene.arriving:
		await process_frame
	for i in 6:
		await process_frame
	var player: CharacterBody3D = current_scene.player
	player.set_physics_process(false)
	player.hide()
	current_scene.set_process(false)
	view.world_3d = root.world_3d
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = root.msaa_3d
	root.add_child(view)
	view.add_child(camera)
	camera.far = 640
	camera.make_current()
	var market := current_scene.get_node("Valley/highhaven")
	var provisions: Vector3 = market.get_node("Provisions/Vendor").global_position
	var outfitter: Vector3 = market.get_node("Outfitter/Vendor").global_position
	var center := (provisions + outfitter) * 0.5
	player.global_position = center + Vector3.BACK * 12
	for i in 28:
		await process_frame
	save(await shot(center, Vector3(0, 1.66, 17.65), Vector3.UP * 2.35, 36), "market")
	var pair := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	# Visit each stall in turn. Let its own greeting run before taking its portrait.
	for i in 2:
		var shop := "outfitter" if i else "provisions"
		var p := outfitter if i else provisions
		var side := signf(center.x - p.x)
		player.global_position = p + Vector3(0, 0.02, 2.26)
		for frame in 48:
			await process_frame
		var h := 1.46 if i else 1.40
		var photo := await shot(p, Vector3(0.03 * side, h + 0.06, 2.38), Vector3.UP * h, 32, PORTRAIT)
		pair.blit_rect(photo, Rect2i(Vector2i.ZERO, PORTRAIT), Vector2i(i * PORTRAIT.x, 0))
		save(await shot(p, Vector3(0.3 * side, 1.6, 5.79), Vector3.UP * 1.53, 43), shop)
		save(await shot(p, Vector3(0.37, 1.52, 1.81), Vector3(0.06, 1.10, 1.06), 36), shop + "-goods")
	pair.fill_rect(Rect2i(PORTRAIT.x - 2, 0, 4, SIZE.y), Color("171111"))
	save(pair, "shopkeepers")
	view.free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func shot(p: Vector3, offset: Vector3, target: Vector3, angle: float, size := SIZE) -> Image:
	view.size = size
	camera.fov = angle
	camera.global_position = p + offset
	camera.look_at(p + target)
	# Let the new camera transform reach the renderer before the one-shot
	# draw. Otherwise the first photo can still show the previous pose.
	await process_frame
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


func save(photo: Image, label: String) -> void:
	var path := OUTPUT + label + ".png"
	if photo.save_png(path) != OK:
		push_error("Could not save " + path)
		failed = true
	else:
		print("Saved ", path)
