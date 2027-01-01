extends SceneTree
## Render a stationary outfit. Each individual change must reach the visible
## surface, even on a steel helmet with only a narrow band of colored trim.

const Gear := preload("res://inventory/gear.gd")
const Cloth := Gear.Tailoring
const Model := preload("res://player/class_model.gd")
const Studio := preload("res://characters/portrait_stage.tscn")
var kit := Gear.new({})
var actor: Model
var stage: SubViewport
var count := 0
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run tests/armor_finishes.gd with a display")
		quit(1)
		return
	stage = Studio.instantiate()
	stage.size = Vector2i(528, 800)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var camera: Camera3D = stage.get_node("Camera")
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.15
	camera.position = Vector3(0, 1.12, -5)
	camera.look_at(Vector3(0, .97, 0))
	actor = Model.new("Rogue", {"height": 180, "gender": "Female", "hair": "Bun"})
	stage.add_child(actor)
	for piece in kit.durability:
		kit.durability[piece] = 60
		kit.dyes[piece] = 1
	for style: String in Gear.SETS:
		await inspect(Gear.SETS[style], Gear.SETS[style])
	await inspect(["Hat", "Robes", "Gloves", "Shoes"], ["Hat", "Robes"])
	for cut in Cloth.LENGTHS.size():
		kit.cape_length = cut
		await inspect(["Cape", "Shirt", "Pants", "Gloves", "Shoes"], ["Cape"], true)
	await light_test()
	stage.free()
	if not failed:
		print("PASS: %d pieces and cuts, eight visible dyes, three conditions and restrained effects" % count)
	quit(1 if failed else 0)


func dress(pieces: Array, turn: float) -> int:
	var mask := 0
	for piece in pieces:
		mask |= Gear.ITEMS[piece]
	actor.rotation.y = turn
	actor.human.wear(mask, kit.tailoring(mask))
	for i in 12:
		actor.animate_motion(0.0, 1.0 / 60.0, false, false)
	return mask


func inspect(outfit: Array, subjects: Array, back := false) -> void:
	var mask := dress(outfit, PI - .31 if back else .48)
	if actor.human.cinders:
		actor.human.cinders.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var normal := await capture()
	for piece: String in subjects:
		var swatches := [normal.get_data()]
		for dye in range(2, Cloth.DYES.size()):
			actor.human.refinish(kit.tailoring(mask, {piece: dye}))
			var variant := await capture()
			var pixels := variant.get_data()
			check(pixels not in swatches and differs(normal, variant), "Missing %s on %s" % [Cloth.DYES[dye], piece])
			swatches.append(pixels)
		for points: int in [12, 100]:
			kit.durability[piece] = points
			actor.human.refinish(kit.tailoring(mask))
			var grade: String = Cloth.CONDITIONS[Cloth.condition(points)]
			check(differs(normal, await capture()), "Missing %s on %s" % [grade, piece])
		kit.durability[piece] = 60
		count += 1


func capture() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := stage.get_texture().get_image()
	frame.resize(264, 400, Image.INTERPOLATE_BILINEAR)
	return frame


func differs(normal: Image, variant: Image) -> bool:
	var changed := 0
	for y in normal.get_height():
		for x in normal.get_width():
			var d := normal.get_pixel(x, y) - variant.get_pixel(x, y)
			if absf(d.r) + absf(d.g) + absf(d.b) > .052:
				changed += 1
				if changed >= 10:
					return true
	return false


func light_test() -> void:
	# Leave no fill, reflections or rim lighting to mistake for emission.
	for node in stage.get_children():
		if node is Light3D:
			node.hide()
	stage.get_node("Camera").environment.ambient_light_energy = 0
	for style in Gear.RELICS:
		dress(Gear.SETS[style], .21)
		var total := 0
		var samples := 12 if style == "Infernal" else 1
		for i in samples:
			await create_timer(.11).timeout
			var dark := await capture()
			for y in dark.get_height():
				for x in dark.get_width():
					var c := dark.get_pixel(x, y)
					if c.a > .1 and c.r + c.g + c.b > .33:
						total += 1
		print("%s lit pixels over %d frame(s): %d" % [style, samples, total])
		check(total == 0 if style == "Death" else total > 0 and total < samples * 600,
				"Unexpected emission on " + style)
