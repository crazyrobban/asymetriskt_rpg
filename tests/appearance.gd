extends SceneTree
## Exercise the same picker, rig and on-disk files as the game, in temporary slots.

const Slots := preload("res://characters/slots.gd")
const Appearance := preload("res://characters/appearance.gd")
const Gear := preload("res://inventory/gear.gd")
const Model := preload("res://player/class_model.gd")

var saves := DirAccess.create_temp("appearance")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check_rig()
	check_legacy()
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	var picker := current_scene.get_node("Picker")
	current_scene.get_node("Actions/Characters").pressed.emit()
	picker.get_node("Cards").get_child(0).pressed.emit()
	picker.get_node("Name").text = "Astrid"
	picker.get_node("Cards").get_child(0).pressed.emit()
	picker.get_node("Continue").pressed.emit()
	var view := picker.get_node("Preview")
	view.get_node("Fields/gender/Female").pressed.emit()
	view.get_node("Fields/height/Slider").value = 205
	view.get_node("Fields/fit/Slider").value = 0
	view.get_node("Fields/fat/Slider").value = 100
	view.get_node("Fields/skin/4").pressed.emit()
	view.get_node("Tabs/Face").pressed.emit()
	view.get_node("Fields/nose/Slider").value = 66
	view.get_node("Fields/jaw/Slider").value = 89
	view.get_node("Fields/chin/Slider").value = 78
	view.get_node("Fields/nose_width/Slider").value = 54
	view.get_node("Fields/cheeks/Slider").value = 61
	view.get_node("Fields/ears/Slider").value = 11
	view.get_node("Tabs/Eyes").pressed.emit()
	view.get_node("Fields/eyes/1").pressed.emit()
	view.get_node("Fields/eye_size/Slider").value = 85
	view.get_node("Fields/eye_spacing/Slider").value = 12
	view.get_node("Fields/eye_tilt/Slider").value = 38
	view.get_node("Fields/brow_height/Slider").value = 24
	view.get_node("Fields/brow_angle/Slider").value = 56
	view.get_node("Tabs/Details").pressed.emit()
	view.get_node("Fields/mouth/Slider").value = 77
	view.get_node("Fields/lips/Slider").value = 58
	view.get_node("Fields/lip_tint/Slider").value = 61
	view.get_node("Fields/freckles/Slider").value = 87
	view.get_node("Fields/flush/Slider").value = 71
	view.get_node("Fields/scar/Style").item_selected.emit(2)
	await process_frame
	await process_frame
	check(view.get_node("Fields/scar").get_global_rect().end.y < picker.get_node("Message").position.y,
			"Last detail overlaps the save prompt")
	view.get_node("Tabs/Hair").pressed.emit()
	check(not view.has_node("Fields/beard"), "Female character offered a beard")
	view.get_node("Fields/hair/Style").item_selected.emit(5)
	view.get_node("Fields/hair_color/0").pressed.emit()
	var expected := {"gender": "Female", "hair": "Ponytail", "beard": "None", "height": 205,
			"fit": 0, "fat": 100, "jaw": 89, "nose": 66, "skin": 4, "eyes": 1, "hair_color": 0,
			"chin": 78, "cheeks": 61, "nose_width": 54, "ears": 11, "eye_size": 85,
			"eye_spacing": 12, "eye_tilt": 38, "brow_height": 24, "brow_angle": 56,
			"mouth": 77, "lips": 58, "lip_tint": 61, "freckles": 87, "flush": 71, "scar": "RightCheek"}
	check(view.options == expected, "Controls did not update draft")
	var rig = view.model.human
	for key in ["Chin", "Cheeks", "Nose_Width", "Ears", "Eye_Size", "Eye_Spacing", "Eye_Tilt",
			"Brow_Height", "Brow_Angle", "Mouth", "Lips"]:
		var shape: int = rig._face.find_blend_shape_by_name(key)
		check(shape >= 0 and is_equal_approx(rig._face.get_blend_shape_value(shape),
				expected[key.to_lower()] / 100.0), key + " morph did not follow its slider")
	check(rig._complexion.get_shader_parameter("scar") == 2 and
			is_equal_approx(rig._complexion.get_shader_parameter("freckles"), 0.87), "Missing surface detail")
	picker.go_back()
	picker.get_node("Continue").pressed.emit()
	check(view.options == expected and Slots.read(0).is_empty(), "Back should preserve draft only")
	picker.get_node("Continue").pressed.emit()
	check(Slots.read(0).appearance == expected, "New character did not save its appearance")
	current_scene.get_node("Actions/Characters").pressed.emit()
	await process_frame
	await process_frame
	var customize := picker.get_node("Cards").get_child(0).get_node("Customize")
	check(root.gui_get_focus_owner() == customize.get_parent(), "Current slot should be focused")
	customize.pressed.emit()
	view.get_node("Reset").pressed.emit()
	check(view.options == Appearance.normalize("Warrior"), "Reset should restore class preset")
	picker.go_back()
	check(Slots.read(0).appearance == expected, "Cancel overwrote appearance")
	picker.get_node("Cards").get_child(0).get_node("Customize").pressed.emit()
	view.get_node("Fields/gender/Male").pressed.emit()
	view.get_node("Tabs/Hair").pressed.emit()
	view.get_node("Fields/beard/Style").item_selected.emit(2)
	picker.get_node("Continue").pressed.emit()
	expected.merge({"gender": "Male", "beard": "Goatee"}, true)
	check(Slots.active.appearance == expected and Slots.read(0).appearance == expected,
			"Saved changes must update the active selection and persist")
	check(Slots.active.name == "Astrid" and Slots.active.base_class == "Warrior", "Identity changed")
	if not failed:
		print("PASS: body, face morphs, skin, blink, fingers, clothing, legacy saves and appearance edits")
	quit(1 if failed else 0)


func check_rig() -> void:
	var male := Model.new("Mage")
	root.add_child(male)
	check_morphs(male.human._face.mesh)
	check_hands(male)
	male.animate_motion(0, 0.1, false, false, 0.36)
	check(male.human._face.get_blend_shape_value(male.human._focus) == 1, "Missing combat expression")
	male.animate_motion(0, 0.2, false, false)
	check(male.human._face.get_blend_shape_value(male.human._focus) == 0, "Combat expression stuck")
	male.human._blink_in = 0.0
	male.human.blink(0.073)
	check(male.human._face.get_blend_shape_value(male.human._blink) == 1, "Blink never closed")
	male.human.blink(0.15)
	check(male.human._face.get_blend_shape_value(male.human._blink) == 0 and
			is_equal_approx(male.human._face.get_blend_shape_value(male.human._eye_size),
			male.appearance.eye_size / 100.0), "Blink changed the user's eye shape")
	for role in Slots.CLASSES:
		var actor := Model.new(role, {"gender": "Female", "hair": "Bob", "fit": 100})
		root.add_child(actor)
		var rig := actor.human
		var cloth := Color(Appearance.COLORS[role])
		check(rig._materials.Cloth.albedo_color == cloth and rig._materials.Bra.albedo_color == cloth,
				"Class colors missing on " + role)
		check(rig.skeleton.get_node("Bob").visible and not rig.skeleton.get_node("FullBeard").visible,
				"Hair visibility mismatch")
		var body := rig.skeleton.get_node("Body") as MeshInstance3D
		for shape in ["Female", "Fit"]:
			check(body.get_blend_shape_value(body.find_blend_shape_by_name(shape)) == 1, shape + " missing")
		actor.animate_motion(4.0, 0.1, false, false)
		var pose := rig.skeleton.get_bone_pose_rotation(rig.skeleton.find_bone("LeftThigh"))
		check(not pose.is_equal_approx(Quaternion.IDENTITY), "Walking did not animate the skeleton")
		actor.animate_motion(0.0, 0.25, false, true)
		var foot := rig.skeleton.find_bone("LeftFoot")
		var ankle := rig.skeleton.get_bone_global_pose(foot)
		var sole := ankle.origin.y - rig.skeleton.get_bone_global_rest(foot).origin.y
		check(absf(actor.position.y + sole * rig.scale.y) < 0.001, "Crouch lifted feet off floor")
		actor.free()
	check(male.human._materials.Bra.albedo_color == male.human._materials.Skin.albedo_color
			and male.human.skeleton.get_node("FullBeard").visible, "Appearance leaked across instances")
	male.free()


func check_hands(actor: Model) -> void:
	var human := actor.human
	for garment in [0, Gear.ITEMS.Gloves]:
		var hand := human._gloves if garment else human._hands
		var right := hand.find_blend_shape_by_name("Relax_Right")
		var left := hand.find_blend_shape_by_name("Relax_Left")
		human.wear(garment | Gear.ITEMS.Sword)
		actor.animate_motion(0, 0.1, false, false)
		check(hand.get_blend_shape_value(right) == 0 and hand.get_blend_shape_value(left) > 0.3,
				"Single weapon needs one free hand")
		human.wear(garment | Gear.ITEMS.Greatsword)
		actor.animate_motion(0, 0.1, false, false)
		check(hand.get_blend_shape_value(right) == 0 and hand.get_blend_shape_value(left) == 0,
				"Two handed grip is open")
		human.sheathed = true
		actor.animate_motion(0, 0.5, false, false)
		check(hand.get_blend_shape_value(right) == 1 and hand.get_blend_shape_value(left) == 1,
				"Fingers did not release a stowed grip")


func check_morphs(mesh: ArrayMesh) -> void:
	# A mixed Blender shape can accidentally inherit every preceding delta.
	# Combine all positive and negative displacements to bound every slider mix.
	for surface in mesh.get_surface_count():
		var base: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var shapes := mesh.surface_get_blend_shape_arrays(surface)
		for index in base.size():
			var low := base[index]
			var high := low
			for shape in shapes:
				var change: Vector3 = shape[Mesh.ARRAY_VERTEX][index] - base[index]
				low += change.min(Vector3.ZERO)
				high += change.max(Vector3.ZERO)
			if low.x < -0.14 or high.x > 0.14 or low.y < 1.52 or high.y > 1.82 \
					or low.z < -0.16 or high.z > 0.13 or not low.is_finite() or not high.is_finite():
				check(false, "Combined facial morphs left the head")
				return


func check_legacy() -> void:
	var folder := Slots.directory.path_join("slot_4")
	DirAccess.make_dir_absolute(folder)
	var identity := folder.path_join("character.json")
	var record := '{"name":"Paul","base_class":"Rogue"}'
	var file := FileAccess.open(identity, FileAccess.WRITE)
	file.store_string(record)
	file.close()
	var defaults := Appearance.normalize("Rogue")
	check(Slots.read(3).appearance == defaults, "Old character needs class defaults")
	file = FileAccess.open(folder.path_join("appearance.json"), FileAccess.WRITE)
	file.store_string("{")
	file.close()
	check(Slots.read(3).appearance == defaults, "Damaged cosmetics blocked a valid character")
	Slots.update_appearance(3, {"skin": 1, "jaw": 72, "nose": 14})
	var old := Slots.read(3).appearance as Dictionary
	check(old.skin == 1 and old.jaw == 72 and old.nose == 14 and old.chin == defaults.chin
			and old.scar == "None", "Legacy facial sliders or defaults lost")
	Slots.update_appearance(3, {"height": 900, "skin": -100, "nose": NAN, "hair": "../bad", "scar": "../bad", "eye_size": INF,
			"gender": "Female", "beard": "FullBeard", "base_class": "Mage"})
	defaults.merge({"height": 205, "skin": 0, "gender": "Female"}, true)
	check(Slots.read(3).appearance == defaults, "Unexpected fields were accepted")
	check(FileAccess.get_file_as_string(identity) == record, "Permanent record was modified")
