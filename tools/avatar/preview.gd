extends SceneTree
## Render the game's real preset meshes and materials outside the editor.
## Run with a graphics driver. See tools/avatar/README.md.

const Portrait := preload("res://characters/portrait.gd")
const Scene := preload("res://characters/portrait.tscn")
const FACES := preload("res://characters/customizer.gd").FACES
const OUTPUT := "res://build/portraits/"
const FACE_SIZE := Vector2i(1290, 1290)
const BODY_SIZE := Vector2i(1050, 1440)
const PORTRAIT_SIZE := Vector2i(960, 960)
const LIP_SIZE := Vector2i(640, 396)
const TURN_SIZE := Vector2i(426, 906)
const CONTOUR_SIZE := Vector2i(320, 428)
const CONTOURS := ["Oval", "Heart", "Angular", "Round"]
const SHOTS := {
	"Veteran": ["Warrior", {"fat": 15}, 0.59, 1.641, 1.129],
	"Ranger": ["Rogue", {"gender": "Female", "skin": 1}, -0.65, 1.661, 1.158],
	"Courtier": ["Mage", {"skin": 3}, 0.24, 1.683, 1.25],
	"Scout": ["Rogue", {"gender": "Female", "skin": 1}, 0.0, 1.649, 1.18],
	"Warden": ["Warrior", {"gender": "Female", "skin": 2}, 0.59, 1.645, 1.24],
	"Herbalist": ["Rogue", {"gender": "Female", "skin": 4}, -0.42, 1.638, 1.26],
	"Seer": ["Mage", {"gender": "Female", "skin": 3}, 0.53, 1.637, 1.24],
	"Skald": ["Warrior", {"gender": "Female", "skin": 1}, -0.57, 1.646, 1.26],
}


func _initialize() -> void:
	render.call_deferred()


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Portrait rendering needs a graphics driver. Omit --headless.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) != OK:
		push_error("Cannot create " + OUTPUT)
		quit(1)
		return
	var portrait := Scene.instantiate() as Portrait
	portrait.allow_zoom = true
	root.add_child(portrait)
	var stage := portrait.get_node("View/Stage") as SubViewport
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var backdrop := background(FACE_SIZE * 2)
	for title in SHOTS:
		var shot: Array = SHOTS[title]
		var actor := portrait.display(title, shot[0], FACES[title].merged(shot[1], true))
		if title in ["Veteran", "Scout"]:
			var body := await capture(stage, background(BODY_SIZE * 2))
			if not save_image(body, title.to_lower() + "-body"):
				quit(1)
				return
		frame_face(portrait, shot)
		var face := await capture(stage, backdrop)
		if not save_image(face, String(title).to_lower()):
			quit(1)
			return
	if not await scout_views(portrait, stage):
		quit(1)
		return
	# Keep the lighting and framing identical. Only the contour changes.
	var strip := Image.create_empty(CONTOUR_SIZE.x * CONTOURS.size(), CONTOUR_SIZE.y, false, Image.FORMAT_RGBA8)
	var scout: Array = SHOTS.Scout
	var draft: Dictionary = FACES.Scout.merged(scout[1], true)
	backdrop = background(CONTOUR_SIZE * 2)
	for i in CONTOURS.size():
		draft.face_shape = CONTOURS[i]
		portrait.display("Scout", scout[0], draft)
		frame_face(portrait, scout)
		var image := await capture(stage, backdrop)
		strip.blit_rect(image, Rect2i(Vector2i.ZERO, CONTOUR_SIZE), Vector2i(i * CONTOUR_SIZE.x, 0))
	portrait.free()
	quit(0 if save_image(strip, "face-shapes") else 1)


# Use the selectable Scout with the same lighting and lens on both sides.
# The shared pose gives a direct check on the jaw, eyelids and hair silhouette.
func scout_views(portrait: Portrait, stage: SubViewport) -> bool:
	var shot: Array = SHOTS.Scout
	var actor := portrait.display("Scout", shot[0], FACES.Scout.merged(shot[1], true))
	var pair := Image.create_empty(PORTRAIT_SIZE.x * 2, PORTRAIT_SIZE.y, false, Image.FORMAT_RGBA8)
	var backdrop := background(PORTRAIT_SIZE * 2)
	portrait.camera.fov = 15.8
	portrait.camera.position = Vector3(0, 1.654, -1.473)
	portrait.camera.look_at(Vector3(0, 1.645, 0))
	for i in 2:
		actor.rotation_degrees.y = -53.0 * i
		var view := await capture(stage, backdrop)
		pair.blit_rect(view, Rect2i(Vector2i.ZERO, PORTRAIT_SIZE), Vector2i(i * PORTRAIT_SIZE.x, 0))
	if not save_image(pair, "scout-portrait"):
		return false
	if not await scout_lips(portrait, stage):
		return false

	var strip := Image.create_empty(TURN_SIZE.x * 3, TURN_SIZE.y, false, Image.FORMAT_RGBA8)
	backdrop = background(TURN_SIZE * 2)
	portrait.frame(false, actor.appearance.height)
	portrait.camera.fov = 26.0
	for i in 3:
		actor.rotation_degrees.y = 90.0 * i
		var view := await capture(stage, backdrop)
		strip.blit_rect(view, Rect2i(Vector2i.ZERO, TURN_SIZE), Vector2i(i * TURN_SIZE.x, 0))
	return save_image(strip, "female-turnaround")


# Follow the mouth as the head turns so the close-ups share a scale.
func scout_lips(portrait: Portrait, stage: SubViewport) -> bool:
	var actor := portrait.model
	var strip := Image.create_empty(LIP_SIZE.x * 3, LIP_SIZE.y, false, Image.FORMAT_RGBA8)
	var backdrop := background(LIP_SIZE * 2)
	portrait.camera.fov = 2.85
	for i in 3:
		actor.rotation_degrees.y = -53.0 if i == 1 else 0.0
		actor.human.set_focus(-0.73 if i == 2 else 0.0)
		var center := actor.to_global(Vector3(0, 1.619, -0.109))
		portrait.camera.position = center + Vector3(0, 0.035, -1.446)
		portrait.camera.look_at(center)
		var view := await capture(stage, backdrop)
		strip.blit_rect(view, Rect2i(Vector2i.ZERO, LIP_SIZE), Vector2i(i * LIP_SIZE.x, 0))
	actor.human.set_focus(0.0)
	return save_image(strip, "scout-lips")


func frame_face(portrait: Portrait, shot: Array) -> void:
	portrait.model.rotation.y = shot[2]
	var scale: float = portrait.model.appearance.height / 180.0
	var center := Vector3(-0.013 * signf(shot[2]), shot[3], 0) * scale
	portrait.camera.fov = 20.0
	portrait.camera.position = center + Vector3(0, -0.006, -shot[4]) * scale
	portrait.camera.look_at(center)


func capture(stage: SubViewport, backdrop: Image) -> Image:
	stage.size = backdrop.get_size()
	for frame in 2:
		await process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)
	var image := backdrop.duplicate() as Image
	image.blend_rect(stage.get_texture().get_image(), Rect2i(Vector2i.ZERO, stage.size), Vector2i.ZERO)
	var size := stage.size / 2
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return image


func save_image(image: Image, title: String) -> bool:
	var path := OUTPUT + title + ".png"
	if image.save_png(path) != OK:
		push_error("Cannot save " + path)
		return false
	print("Saved ", path)
	return true


func background(size: Vector2i) -> Image:
	var texture := GradientTexture2D.new()
	texture.width = size.x
	texture.height = size.y
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.52, 0.46)
	texture.fill_to = Vector2(1.14, 0.46)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	texture.gradient.colors = PackedColorArray([Color("526575"), Color("273849"), Color("080f17")])
	var image := texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image
