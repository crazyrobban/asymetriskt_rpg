extends SceneTree
## Use temporary slots for inventory actions, reloads and body shape checks.

const Gear := preload("res://inventory/gear.gd")
const Bundle := preload("res://inventory/bundle.gd")
const Slots := preload("res://characters/slots.gd")
const Model := preload("res://player/class_model.gd")
const Dyes := preload("res://player/armor/livery.gd")
const Footwork := preload("res://player/footwork.gd")

const OUTFIT := Gear.CLOTHES
const REMAINING := (OUTFIT | Gear.ITEMS.Dagger) & ~(Gear.ITEMS.Hat | Gear.ITEMS.Cape)
var saves := DirAccess.create_temp("inventory")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(20.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)
		await process_frame


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check_fit()
	check_bundles()
	check_torch_motion()
	check(Slots.create(0, "Astrid", "Mage", {"height": 205, "gender": "Female"}) == OK, "Slot creation")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	var panel: Node = current_scene.inventory
	await key(KEY_I)
	check(paused and panel.get_node("Screen").visible, "Inventory should pause solo play")
	check(panel.gear.cells.size() == Gear.STARTER_COUNT and panel.gear.worn == 0, "Starter items missing")
	for item in ["Hat", "Cape", "Shirt", "Gloves", "Pants", "Shoes", "Axe", "Greatsword",
			"Greataxe", "Staff", "Sword", "Shield", "RoundShield", "Mace", "Dagger", "SecondDagger"]:
		if panel.gear.stored(item):
			# Put away the previous weapons before choosing another kit.
			for packed in panel.gear.cells.keys():
				if Gear.ITEMS[packed] & Gear.WEAPONS:
					check(panel.gear.transfer(packed), "Store " + packed)
			check(panel.gear.transfer(item), "Withdraw " + item)
			panel._refresh()
		var tile := panel.board.get_node(item) as Control
		tile.activated.emit()
		check(panel.preview.model.human.skeleton.get_node(item).visible, "Preview missing " + item)
		if item == "Dagger" and "--capture-stats" in OS.get_cmdline_user_args():
			panel.board._inspect(item)
			for i in 12:
				await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_png("res://docs/screenshots/item-stats.png")
		if item in ["Mace", "Dagger"] and "--capture" in OS.get_cmdline_user_args():
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/screenshots/" + item.to_lower() + ".png")
	panel.board.get_node("SecondDagger").activated.emit()
	check(panel.player.model.human.equipment == (OUTFIT | Gear.ITEMS.Dagger), "Worn gear missing from player")
	panel.board.get_node("Hat").activated.emit()
	check(not panel.player.model.human.skeleton.get_node("Hat").visible, "Unequip did not remove hat")
	panel.board.get_node("Hat").drop_requested.emit()
	panel.board.get_node("Cape").drop_requested.emit()
	var gear: Gear = panel.gear
	check(gear.worn == REMAINING and gear.ground.size() == 2, "Bag or equipped drop failed")
	var list: Control = panel.get_node("Screen/Kit/Ground")
	var first: String = list._items[list._index]
	check(list.is_visible_in_tree() and list.get_node("Next").visible and first == gear.nearest(panel.player.position),
			"Ground list should start on the item F will collect")
	list.get_node("Next").pressed.emit()
	check(list._items[list._index] != first, "Browse other drops")
	list.get_node("Previous").pressed.emit()
	check(list._items[list._index] == first, "Browse back to nearest drop")
	check(not gear.toggle("Hat") and not gear.drop("Cape", Vector3.ZERO, 0), "Duplicated a drop")
	check(not gear.pickup("Hat", Vector3(3, 0, 3)), "Distant pickup accepted")
	await key(KEY_ESCAPE)
	check(not paused and not current_scene.escape_menu.visible, "Esc should close only inventory")
	await process_frame
	var markers: Array = panel.bundles.get_children().filter(func(drop): return drop.label.text == Bundle.MARKER)
	check(panel.bundles.get_node(first).label.text == Gear.item_name(first) and markers.size() == 1,
			"The F target alone should have a nameplate")
	if markers.size() == 1:
		var label: Label3D = markers[0].label
		check(label.font == Bundle.MARKER_FONT and Bundle.MARKER_FONT.has_char(Bundle.MARKER.unicode_at(0)),
				"Drop markers must have a glyph in the bundled font")
	await key(KEY_F)
	check(gear.ground.size() == 1 and panel.bundles.get_child_count() == 1, "Expected exactly one pickup")
	var remaining: String = gear.ground.keys()[0]
	var picked := "Cape" if remaining == "Hat" else "Hat"
	check(not gear.pickup(picked, Vector3.ZERO), "Same drop collected twice")
	check(Slots.update_appearance(0, {"height": 160, "fit": 0, "fat": 100}) == OK, "Cannot resize")
	reload_current_scene()
	await scene_changed
	panel = current_scene.inventory
	gear = panel.gear
	check(gear.worn == REMAINING and gear.ground.has(remaining) and panel.bundles.get_child_count() == 1,
			"Reload lost or duplicated items")
	check(panel.player.model.appearance.height == 160 and panel.player.model.human.equipment == REMAINING,
			"Resizing should preserve the outfit")
	await key(KEY_F)
	check(gear.ground.is_empty() and panel.bundles.get_child_count() == 0, "Reloaded drop not collectible")
	check(not panel.get_node("Screen/Kit/Ground").visible, "Ground list still shown with no drops")
	check(Slots.create(1, "Paul", "Rogue") == OK, "Second slot")
	var other := Gear.new(Slots.active)
	check(other.worn == 0 and other.ground.is_empty(), "Slot inventories leaked")
	check(other.cells.size() == Gear.STARTER_COUNT, "Wrong starter kit")
	other.relics.assign(Gear.RELIC_ITEMS)
	other.recover_drops()
	var collection := Gear.ITEMS.keys()
	for packed in other.cells.keys():
		check(other.transfer(packed), "Store " + packed)
	for item in collection:
		check(other.transfer(item), "Fetch " + item)
		check(other.drop(item, Vector3(49.8, 0, 49.8), 0), "Drop failed at edge for " + item)
		if not other.ground.has(item):
			quit(1)
			return
		for previous in other.ground:
			if item != previous:
				check(other.ground[item].distance_to(other.ground[previous]) >= .24, "Overlapping drops")
		check(absf(other.ground[item].x) <= Gear.EDGE and absf(other.ground[item].z) <= Gear.EDGE,
				"Lost drop off edge")
	other = Gear.new(Slots.active)
	check(other.ground.size() == collection.size(), "Reload lost pouches at corner")
	for item in collection:
		check(other.pickup(item, Vector3(49.8, 0, 49.8)), "Edge pickup failed")
		check(other.transfer(item), "Could not return edge pickup")
	var broken := Gear.new({"slot": 3})
	check(not broken.toggle("Shirt") and not broken.drop("Hat", Vector3.ZERO, 0)
			and broken.ground.is_empty() and broken.worn == 0, "Failed write changed ownership")
	check(other.ground.is_empty() and Gear.new(Slots.read(0)).worn == REMAINING, "Save isolation failed")
	if not failed:
		print("PASS: wardrobe fit, item ownership, equipment, drop, pickup, slot isolation and reload")
	quit(1 if failed else 0)


func check_bundles() -> void:
	var shapes := {}
	for item in Gear.ITEMS:
		var drop := preload("res://inventory/bundle.gd").new(item)
		var pouch: MeshInstance3D = drop.get_child(0)
		var tier := ""
		var family := Dyes.RANGER if item == "Hat" else Dyes.PLAIN
		if Gear.ARMOR.has(item):
			tier = Gear.ARMOR[item].tier
			family = Dyes.OUTFITS[Gear.ARMOR[item].style]
		check(pouch.material_override.get_shader_parameter("family") == family, "Pouch dye " + item)
		if shapes.has(tier):
			check(shapes[tier] == pouch.mesh, "Unshared pouch " + item)
		else:
			var radius := 0.0
			for p: Vector3 in pouch.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				radius = maxf(radius, Vector2(p.x, p.z).length())
			check(radius * 2.0 < Gear.BUNDLE_GAP, "Pouch can overlap another drop")
			check(not shapes.values().has(pouch.mesh), "Missing tier straps " + tier)
			shapes[tier] = pouch.mesh
		drop.free()


func check_torch_motion() -> void:
	for weapon in [Gear.ITEMS.Sword, Gear.ITEMS.Mace, Gear.ITEMS.Axe, Gear.ITEMS.Dagger]:
		check(Footwork.stance_for(weapon | Gear.ITEMS.Torch) == Footwork.stance_for(weapon),
				"Torch changed the main-hand stance")
	for role in ["Mage", "Rogue"]:
		var actor := Model.new(role)
		root.add_child(actor)
		var rig := actor.human
		rig.wear(Gear.ITEMS.Torch | (Gear.ITEMS.Dagger if role == "Rogue" else 0))
		for progress in [0.2, 0.5, 1.0]:
			actor.animate_motion(3.0, 0.1, false, false, progress)
			var hand := rig.skeleton.find_bone("LeftHand")
			var palm: Vector3 = rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(hand).origin)
			var torch: Node3D = rig.weapons.Torch
			check(torch.visible and torch.global_position.distance_to(palm) < 0.15,
					"Torch left the hand during %s attack or movement" % role)
		actor.free()


func check_fit() -> void:
	for role in Slots.CLASSES:
		for gender in ["Male", "Female"]:
			for size in [0, 100]:
				var actor := Model.new(role, {"gender": gender, "height": 160 if size == 0 else 205,
						"fat": size, "fit": size, "breast_size": size, "hair": "Bun"})
				root.add_child(actor)
				var rig := actor.human
				for item in Gear.ITEMS:
					var bit: int = Gear.ITEMS[item]
					if bit & Gear.PRIMARY:
						rig.wear(bit)
						check_grip(actor)
						rig.wear(OUTFIT | bit)
						check_grip(actor)
						check(rig.weapon == rig.skeleton.get_node(item) and rig.weapon.visible, "Missing " + item)
				for pair in [Gear.ITEMS.Sword | Gear.ITEMS.Shield, Gear.ITEMS.Sword | Gear.ITEMS.RoundShield,
						Gear.ITEMS.Sword | Gear.ITEMS.Staff,
						Gear.ITEMS.Dagger | Gear.ITEMS.SecondDagger]:
					rig.wear(OUTFIT | pair)
					actor.animate_motion(0.0, 0.3, false, false)
					check_support(actor, rig.off_weapon.global_position)
				for item in Gear.ITEMS:
					if not Gear.ITEMS[item] & Gear.CLOTHES:
						continue
					var cloth: MeshInstance3D = rig.skeleton.get_node(item)
					check(cloth.visible and cloth.skin != null, "Missing skinned " + item)
					if item in ["Shirt", "Cape"]:
						var key := cloth.find_blend_shape_by_name("Breast_Size")
						var weight: float = size / 100.0 if gender == "Female" else 0.0
						check(key >= 0 and cloth.get_blend_shape_value(key) == weight,
								item + " did not fit the selected size")
					if Gear.COVERED.has(item):
						check(not rig.skeleton.get_node(Gear.COVERED[item]).visible, "Skin protrusion")
						check_build(cloth, size, gender == "Female")
				actor.animate_motion(5.0, 0.3, false, false)
				check(is_instance_valid(rig.cloak) and rig.cloak.is_visible_in_tree(),
						"Cape fabric did not equip")
				check(not rig.skeleton.get_node("Bun").visible, "Hair through hat")
				rig.wear(0)
				check(not rig.weapon.visible, "Unequipped sword still visible")
				check(not is_instance_valid(rig.cloak), "Unequipped cape still simulating")
				check(rig.skeleton.get_node("Bun").visible, "Hair lost when removing hat")
				for item in Gear.COVERED:
					check(rig.skeleton.get_node(Gear.COVERED[item]).visible, "Missing underlying body")
				actor.free()


func check_build(cloth: MeshInstance3D, size: int, female: bool) -> void:
	var keys := ["Fit", "Fat", "Female"]
	var active := []
	if cloth.name == &"Shoes":
		# The leather boot uses three independent width adjustments.
		if size == 100:
			active.append_array(["Fit", "Fat"])
		if female:
			active.append("Female")
	else:
		keys.append_array(["Soft", "Female_Fit", "Female_Fat", "Female_Soft"])
		if size == 100:
			active.append("Female_Soft" if female else "Soft")
		elif female:
			active.append("Female")
	for key in keys:
		var i := cloth.find_blend_shape_by_name(key)
		check(i >= 0 and cloth.get_blend_shape_value(i) == float(key in active), cloth.name + " missing " + key)


func check_grip(actor: Model) -> void:
	var human := actor.human
	var rig := human.skeleton
	for moving in [false, true]:
		actor.animate_motion(4.0 if moving else 0.0, 0.15, false, moving)
		var palm := rig.get_bone_global_pose(rig.find_bone("RightHand"))
		var sword := human.weapon.global_transform
		var handle := sword * (Vector3.DOWN * human.grip_slide)
		var grip := (rig.global_transform * palm).affine_inverse() * handle
		var offset: float = actor.appearance.fat * 0.000264
		if actor.appearance.gender == "Female":
			offset -= 0.016
		check(grip.distance_to(Vector3(offset, -0.073, -0.024)) < 0.012, "Grip missed the fist")
		check(sword.basis.get_scale().is_equal_approx(Vector3.ONE), "Weapon changed size")
		if human.spacing > 0.0:
			check_support(actor, handle - sword.basis.y * human.spacing)
		var axis := (rig.global_basis * palm.basis * Vector3.FORWARD).normalized()
		if actor.base_class == "Rogue" and human.weapon_id == Gear.ITEMS.Dagger:
			axis = -axis
		check(sword.basis.y.dot(axis) > 0.95, "Handle lost hand alignment")


func check_support(actor: Model, grip: Vector3) -> void:
	var human := actor.human
	var rig := human.skeleton
	var palm := rig.global_transform * rig.get_bone_global_pose(rig.find_bone("LeftHand"))
	check(grip.distance_to(palm * human.grip_offset(-1)) < 0.006, "Left grip missed " + str(human.equipment))
