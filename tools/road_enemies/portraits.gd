extends SceneTree
## Capture the five Bestiary icons from the shipped meshes and materials.
## Run with a graphics driver. The optional argument after -- is an output directory.

const SURFACE := preload("res://enemies/road/skin.tres")
# Width of view, camera yaw, rise and displacement toward the nose from Head.
const PORTRAITS := {
	"goblin": [0.665, 17.0, 0.091, 0.04],
	"dire_wolf": [0.725, 24.0, 0.028, 0.183],
	"bandit": [0.535, 14.0, 0.079, 0.04],
	"bandit_archer": [0.482, -18.0, 0.091, 0.04],
	"giant_rat": [0.586, 27.0, 0.034, 0.123],
}


func _initialize() -> void:
	_render.call_deferred()


func _light(pitch: float, yaw: float, color: Color, power: float, shadow := false) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(pitch, yaw, 0)
	light.light_energy = power
	light.light_color = color
	light.shadow_enabled = shadow
	light.directional_shadow_max_distance = 6.0
	light.shadow_bias = 0.02
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	current_scene.add_child(light)


func _render() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0] if args else "res://enemies/road/portraits"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await process_frame
	root.borderless = true
	root.size = Vector2i(640, 640)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var studio := Node3D.new()
	root.add_child(studio)
	current_scene = studio
	var background := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("233140")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("adc6ed")
	environment.ambient_light_energy = 0.34
	background.environment = environment
	studio.add_child(background)
	_light(-35.0, 148.0, Color("ffe7bd"), 1.24, true)
	_light(-14.0, -98.0, Color("afdffe"), 0.76)
	_light(-22.0, 35.0, Color("ffce91"), 0.96)
	_light(5.0, -162.0, Color("ffb28e"), 0.21)
	var lens := Camera3D.new()
	lens.fov = 28.0
	studio.add_child(lens)
	for key: String in PORTRAITS:
		var model: Node3D = load("res://enemies/road/%s.glb" % key).instantiate()
		studio.add_child(model)
		var rig: Skeleton3D = model.get_node("Rig/Skeleton3D")
		var mesh: MeshInstance3D = rig.get_node("Skin")
		mesh.material_override = SURFACE
		mesh.lod_bias = 10.0
		var anim: AnimationPlayer = model.get_node("AnimationPlayer")
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		anim.play(&"Idle")
		anim.advance(0.0)
		var framing: Array = PORTRAITS[key]
		var at := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
		at += Vector3(0, framing[2], -framing[3])
		var eye := Vector3(0, 0.035, -1.0).rotated(Vector3.DOWN, deg_to_rad(framing[1]))
		lens.look_at_from_position(at + eye * (0.5 * framing[0] / tan(deg_to_rad(14.0))), at)
		for frame in 4:
			await RenderingServer.frame_post_draw
		var err := root.get_texture().get_image().save_jpg(folder.path_join(key + ".jpg"), 0.95)
		if err != OK:
			push_error("Portrait export failed for %s" % key)
			quit(1)
			return
		model.free()
	quit()
