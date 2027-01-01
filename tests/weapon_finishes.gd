extends SceneTree
## Exercise the same one-frame render target as the journal. Distinguish all
## three finishes on opaque pixels and check the cuts even in a fresh import.

const View := preload("res://inventory/weapon_view.gd")
const Tile := preload("res://inventory/item_tile.gd")
const Gear := preload("res://inventory/gear.gd")
const Cloth := Gear.Tailoring
const Contact := preload("res://enemies/gore/contact.gd")
var failed := false
var view: View


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run tests/weapon_finishes.gd with a display")
		quit(1)
		return
	view = View.new()
	view.size = Vector2(716, 188)
	root.add_child(view)
	for item: String in Tile.WEAPON_ICONS:
		var shots: Array[Image] = []
		var icons: Array[Image] = []
		for grade: int in [Cloth.PRISTINE, Cloth.NORMAL, Cloth.DAMAGED]:
			var image := await capture(item, grade)
			var rect := image.get_used_rect()
			check(rect.size.x > 200 and rect.size.y > 55
					and Rect2i(Vector2i.ZERO, image.get_size()).encloses(rect.grow(5)), "Framing " + item)
			var icon := Tile.weapon_icon(item, grade).get_image()
			check(icon.get_size() == Vector2i(256, 256) and icon.get_used_rect().size.y > 180, "Icon " + item)
			for other in shots:
				check(differs(other, image), "Indistinguishable mesh finish " + item)
			for other in icons:
				check(differs(other, icon), "Indistinguishable tile finish " + item)
			shots.append(image)
			icons.append(icon)
		check_mesh(item, view.art.get_child(0).mesh)
		if item == "Sword":
			var piece: MeshInstance3D = view.art.get_child(0)
			for i in 6:
				Contact.stain(view.art, Gear.ITEMS.Sword)
			var overlay := piece.material_overlay
			var stained := await capture(item, Cloth.PRISTINE)
			check(piece.material_overlay == overlay and differs(shots[0], stained),
					"Refinishing hid or removed blade stains")
	view.free()
	if not failed:
		print("PASS: nine meshes, 27 rendered finishes, matching icons, intact edges and independent blood overlay")
	quit(1 if failed else 0)


func capture(item: String, grade: int) -> Image:
	view.display(item, grade)
	await process_frame
	await RenderingServer.frame_post_draw
	return view.stage.get_texture().get_image()


func differs(a: Image, b: Image) -> bool:
	var changed := 0
	var total := 0
	for y in range(0, a.get_height(), 3):
		for x in range(0, a.get_width(), 3):
			var first := a.get_pixel(x, y)
			var other := b.get_pixel(x, y)
			if minf(first.a, other.a) < 0.9:
				continue
			total += 1
			var diff := first - other
			if absf(diff.r) + absf(diff.g) + absf(diff.b) > 0.12:
				changed += 1
	return total > 100 and changed > total * 0.12


func check_mesh(item: String, mesh: ArrayMesh) -> void:
	check(mesh.get_surface_count() == 1 and mesh.get_blend_shape_count() == 1
			and mesh.get_blend_shape_name(0) == "Wear", "Missing imported finish " + item)
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var cuts: PackedVector3Array = mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
	var worst := 0.0
	var seams := {}
	for i in points.size():
		var vertex := points[i].snapped(Vector3.ONE * 0.00001)
		worst = maxf(worst, cuts[i].distance_to(points[i]))
		if seams.has(vertex) and cuts[i].distance_to(seams[vertex]) > 0.00025:
			check(false, "Split edge on " + item)
			return
		seams[vertex] = cuts[i]
	check(worst > 0.003 and worst < 0.025, "Missing or excessive chips on " + item)
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i + 1]
		var c := indices[i + 2]
		var before := (points[b] - points[a]).cross(points[c] - points[a])
		var after := (cuts[b] - cuts[a]).cross(cuts[c] - cuts[a])
		if after.length() < 1e-11 or before.dot(after) <= 0.0:
			check(false, "Collapsed or flipped facet on " + item)
			return
