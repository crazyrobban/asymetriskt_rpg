extends SceneTree
## Inspect the imported mesh, both grips and their matching belt cases.

const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const G := Gear.ITEMS
const Dagger := preload("res://assets/weapons/dagger.glb")
var camera := Camera3D.new()
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func capture(label: String, eye: Vector3, aim: Vector3, angle: float) -> void:
	if DisplayServer.get_name() == "headless" or not OS.has_environment("RPG_CAPTURES"):
		return
	camera.fov = angle
	camera.global_position = eye
	camera.look_at(aim)
	for frame in 5:
		await RenderingServer.frame_post_draw
	var filename := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
	check(root.get_texture().get_image().save_png(filename) == OK, "Could not capture " + label)


func run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("101e2b")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("e4efff")
	sky.ambient_light_energy = 0.53
	camera.environment = sky
	stage.add_child(camera)
	for yaw in [-0.48, 1.53, 2.85]:
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.38, yaw, 0)
		sun.light_energy = 1.62 if yaw < 0 else 0.87
		sun.light_color = Color("ffedce" if yaw < 0 else "bddaff")
		stage.add_child(sun)
	var blade := Dagger.instantiate()
	stage.add_child(blade)
	var mesh: MeshInstance3D = blade.find_children("*","MeshInstance3D",true,false)[0]
	var bounds := mesh.get_aabb()
	check(absf(bounds.end.y - 0.492) < 0.001 and bounds.size.x <= 0.154 and bounds.size.z < 0.05,
			"Blade or guard no longer fits the grip or contact path")
	for surface in mesh.mesh.get_surface_count():
		var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for v in vertices:
			# The quillons curve up to 111 mm on either side of the mouth.
			if v.y > 0.112:
				check(absf(v.x) < 0.024 and absf(v.z) < 0.007, "Blade outside sheath")
	blade.rotation = Vector3(0, 0.32, -1.27)
	await capture("dagger", Vector3(0.165,0.07,0.76), Vector3(0.165,0.07,0), 29)
	blade.free()
	var model := Model.new("Rogue")
	stage.add_child(model)
	for pair in [false, true]:
		var gear: int = G.Dagger | (G.SecondDagger if pair else 0)
		for piece in Gear.SETS.Cutthroat:
			gear |= G[piece]
		model.human.wear(gear)
		for i in 12:
			model.animate_motion(0, 0.12, false, false)
		check(model.human.reverse_grip and model.human.weapon.visible, "Reverse grip lost")
		if not pair:
			await capture("knife-guard", Vector3(1.73,1.21,-1.34), Vector3(0.19,1.02,0), 44)
			continue
		check(model.human.off_weapon.visible, "Missing off-hand dagger")
		for i in 12:
			model.animate_motion(0, 0.08, false, false, 1.0, true)
		await capture("paired-guard", Vector3(-0.14,1.34,-1.74), Vector3(0,1.28,-0.21), 40)
		model.human.sheathed = true
		for i in 12:
			model.animate_motion(0, 0.08, false, false)
		await capture("dagger-cases", Vector3(-1.6,1.04,0.64), Vector3(0,0.84,0.23), 43)
	stage.free()
	if not failed:
		print("PASS: dagger edge and tip, reverse grip, crossed blades and paired sheaths")
	quit(1 if failed else 0)
