extends SceneTree
## Render the real eyelids from above, below and both sides. Needs a graphics driver.
## godot --path . --disable-render-loop --audio-driver Dummy --script tests/eyelids.gd

const Portrait := preload("res://characters/portrait.tscn")
const Appearance := preload("res://characters/appearance.gd")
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
				rig._blink_in = 0.0
				rig.blink(0.073)
				for angle in [0.0, -0.77, 0.77, -1.23, 1.23]:
					for pitch in [-0.35, 0.0, 0.33]:
						var exposed := await visible_pixels(portrait, stage, angle, pitch)
						if exposed != Vector2i.ZERO:
							push_error("%s %s at %s, %s left %s pixels visible" % [role, eyes, angle, pitch, exposed])
							quit(1)
							return
						views += 1
				# A missing eye insert or an empty viewport must not pass.
				rig.blink(0.15)
				var open := await visible_pixels(portrait, stage, 0.0, 0.0)
				if mini(open.x, open.y) < 500:
					push_error("%s %s did not reopen both eyes" % [role, eyes])
					quit(1)
					return
	portrait.free()
	print("PASS: ", views, " closed-eye views and all open-eye controls")
	quit()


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
