extends SceneTree
## Render the real eyelids from above, below and both sides. Needs a graphics driver.
## godot --path . --disable-render-loop --audio-driver Dummy --script tests/eyelids.gd

const Portrait := preload("res://characters/portrait.tscn")
const Appearance := preload("res://characters/appearance.gd")
const Keeper := preload("res://levels/world/north_road/shopkeeper.gd")
const PRESETS := preload("res://characters/customizer.gd").FACES
# Aperture, tilt and spacing. Include neutral, all corners and two wide-set variants.
const SETTINGS := [
	Vector3i(46, 48, 42), Vector3i(100, 48, 100), Vector3i(46, 0, 100),
	Vector3i(0, 0, 0), Vector3i(0, 0, 100), Vector3i(0, 100, 0), Vector3i(0, 100, 100),
	Vector3i(100, 0, 0), Vector3i(100, 0, 100), Vector3i(100, 100, 0), Vector3i(100, 100, 100),
]
var views := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Eyelid coverage needs a graphics driver. Omit --headless.")
		quit(1)
		return
	var portrait := Portrait.instantiate()
	root.add_child(portrait)
	var stage := portrait.get_node("View/Stage") as SubViewport
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.size = Vector2i(516, 196)
	portrait.camera.fov = 3.8
	var marker := StandardMaterial3D.new()
	marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.albedo_color = Color.GREEN
	for role in Appearance.BUILDS:
		var actor = portrait.display("Test", role, {"gender": "Female", "hair": "Bald"})
		var rig = actor.human
		rig._sclera.material_override = marker
		for i in SETTINGS.size():
			var eyes: Vector3i = SETTINGS[i]
			var look: Dictionary = actor.appearance.duplicate()
			look.eye_size = eyes.x
			look.eye_tilt = eyes.y
			look.eye_spacing = eyes.z
			look.cheeks = 100 * (i % 2)
			look.brow_height = 100 - look.cheeks
			look.face_shape = Appearance.OPTIONS.face_shape[i % Appearance.OPTIONS.face_shape.size()]
			rig.apply(role, look)
			for attack in [0.0, 0.31]:
				rig.pose_details(attack, 0.0)
				if not await check_blink(portrait, stage, "%s %s" % [role, eyes],
						[0.0, -0.77, 0.77, -1.23, 1.23], [-0.35, 0.0, 0.33]):
					quit(1)
					return
	# The base lids are shared. Look up under the outer corner on the
	# narrowest spacing, where a downward tilt can leave a small gap.
	for size in [0, 100]:
		var actor = portrait.display("Test", "Warrior", {
			"gender": "Male", "height": 160, "fit": size, "fat": 100 - size,
			"eye_size": size, "eye_tilt": 0, "eye_spacing": 0, "cheeks": size,
			"brow_height": 100, "brow_angle": 100 - size, "nose": 100 - size,
		})
		actor.human._sclera.material_override = marker
		if not await check_blink(portrait, stage, "Narrow spacing, size %s" % size,
				[0.0, -0.26, 0.26, -0.82, 0.82], [-0.49, -0.35, 0.0]):
			quit(1)
			return
	# The shopkeepers use the opposite end of the focus morph to smile.
	# Check the inner corners from below as well as a normal standing view.
	for role: String in ["Warrior", "Rogue"]:
		var tailor := role == "Warrior"
		var actor = portrait.display("Test", role, Keeper.TAILOR if tailor else Keeper.GROCER)
		actor.human._sclera.material_override = marker
		for smile in [0.09, 0.52, 0.59 if tailor else 0.71]:
			actor.human.set_focus(-smile)
			if not await check_blink(portrait, stage, "%s smile %s" % [role, smile],
					[0.0, -0.26, 0.26, -0.82, 0.82], [-0.49, 0.0, 0.33]):
				quit(1)
				return
	# A preset can combine a contour, sliders and hairstyle. Exercise the
	# complete look with the same eyelid animation used by the editor.
	for title: String in PRESETS:
		var look: Dictionary = PRESETS[title].merged({"gender": "Female"}, true)
		var actor = portrait.display(title, "Rogue", look)
		actor.human._sclera.material_override = marker
		if not await check_blink(portrait, stage, title,
				[0.0, -0.5, 0.5, -0.93, 0.93], [-0.31, 0.0, 0.28]):
			quit(1)
			return
	var framed := await check_framing(portrait, stage)
	portrait.free()
	if not framed:
		quit(1)
		return
	print("PASS: ", views, " closed-eye views and all open-eye controls")
	quit()


# Catch cropped crowns with the normal Face tab lens. Exercise both ends
# of the height slider as the portrait turns from the front to the back.
func check_framing(portrait: Control, stage: SubViewport) -> bool:
	portrait.allow_zoom = true
	stage.size = Vector2i(320, 400)
	var frames := 0
	for height: int in Appearance.LIMITS.height:
		for hair: String in Appearance.OPTIONS.hair:
			var actor = portrait.display("Test", "Rogue", {"gender": "Female", "hair": hair, "height": height})
			portrait.frame(true, height)
			for angle in [0, -53, 90, 180]:
				actor.rotation_degrees.y = angle
				await process_frame
				RenderingServer.force_draw(false, 1.0 / 60.0)
				var bounds := stage.get_texture().get_image().get_used_rect()
				if bounds.position.y < 3 or bounds.size.y < stage.size.y * 0.7:
					push_error("Face tab framing at %s cm, %s, yaw %s: %s" % [height, hair, angle, bounds])
					return false
				frames += 1
	print("PASS: ", frames, " framed editor portraits")
	return true


func check_blink(portrait: Control, stage: SubViewport, label: String, angles: Array, pitches: Array) -> bool:
	var rig = portrait.model.human
	rig._blink_in = 0.0
	rig.blink(0.073)
	for angle in angles:
		for pitch in pitches:
			var exposed := await visible_pixels(portrait, stage, angle, pitch)
			if exposed != Vector2i.ZERO:
				push_error("%s at %s, %s left %s pixels visible" % [label, angle, pitch, exposed])
				return false
			views += 1
	# A missing eye insert or an empty viewport must not pass.
	rig.blink(0.15)
	var open := await visible_pixels(portrait, stage, 0.0, 0.0)
	if mini(open.x, open.y) < 500:
		push_error("%s did not reopen both eyes" % label)
		return false
	return true


func visible_pixels(portrait: Control, stage: SubViewport, angle: float, pitch: float) -> Vector2i:
	portrait.model.rotation.y = angle
	var scale: float = portrait.model.appearance.height / 180.0
	var aim := Vector3(-0.092 * sin(angle), 1.685, -0.097 * cos(angle))
	portrait.camera.position = (aim + Vector3(0, pitch, -1.03)) * scale
	portrait.camera.look_at(aim * scale)
	await process_frame
	RenderingServer.force_draw(false, 1.0 / 60.0)
	var image := stage.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var pixels := image.get_data()
	var count := Vector2i.ZERO
	var half_row := image.get_width() * 2
	for i in range(0, pixels.size(), 4):
		if pixels[i + 1] > 180 and pixels[i] < 100 and pixels[i + 2] < 100:
			count[(i / half_row) % 2] += 1
	return count
