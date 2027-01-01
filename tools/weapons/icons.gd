extends SceneTree
## Render all 27 transparent cutouts with the same meshes, lighting and
## materials as the inspection panel. Run after importing the weapon models.

const Gear := preload("res://inventory/gear.gd")
const Tile := preload("res://inventory/item_tile.gd")
const View := preload("res://inventory/weapon_view.gd")
const CELL := 256
const SIZES := {"Sword": 1.42, "Greatsword": 1.3, "Dagger": 1.21, "Staff": 1.7, "Mace": 1.24}
var view := View.new()


func _initialize() -> void:
	render.call_deferred()


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Icon rendering needs a display.")
		quit(1)
		return
	view.size = Vector2(512, 512 + View.CAPTION)
	root.add_child(view)
	var atlas := Image.create_empty(CELL * Tile.WEAPON_ICONS.size(), CELL * 3, false, Image.FORMAT_RGBA8)
	for i in Tile.WEAPON_ICONS.size():
		var item: String = Tile.WEAPON_ICONS[i]
		var crop := Rect2i()
		for grade in [Gear.Tailoring.PRISTINE, Gear.Tailoring.NORMAL, Gear.Tailoring.DAMAGED]:
			view.display(item, grade)
			var art := view.art
			var box: AABB = art.get_child(0).get_aabb()
			if Gear.is_weapon(item):
				# Thicken narrow silhouettes so they read even on a two-cell tile.
				art.basis = Basis(Vector3.BACK, -0.61) * Basis(Vector3.UP, 0.24)
				art.basis = art.basis.scaled_local(Vector3(SIZES.get(item, 1.0), 1.0, 1.0))
				art.position = -(art.basis * box.get_center())
				view.camera.size = box.size.y * 1.2
			view.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			for frame in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var shot := view.stage.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			if not crop.has_area():
				crop = shot.get_used_rect().grow(20)
				if not Rect2i(Vector2i.ZERO, shot.get_size()).encloses(crop) or crop.size.y < 300:
					push_error("Clipped or missing icon for " + item)
					quit(1)
					return
			var cutout := shot.get_region(crop)
			cutout.fix_alpha_edges()
			var scale := float(CELL) / maxi(crop.size.x, crop.size.y)
			cutout.resize(roundi(crop.size.x * scale), roundi(crop.size.y * scale), Image.INTERPOLATE_LANCZOS)
			var corner := Vector2i(i, grade) * CELL + (Vector2i(CELL, CELL) - cutout.get_size()) / 2
			atlas.blit_rect(cutout, Rect2i(Vector2i.ZERO, cutout.get_size()), corner)
	var args := OS.get_cmdline_user_args()
	var folder := args[0] if args else "res://assets/inventory"
	var result := atlas.save_webp(folder.path_join("weapons.webp"), true, 0.97)
	print("Weapon icons   ", error_string(result))
	quit(0 if result == OK else 1)
