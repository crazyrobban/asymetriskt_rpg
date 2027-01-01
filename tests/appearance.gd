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
	check(not view.has_node("Fields/breast_size"), "Male preset showed the breast size control")
	view.get_node("Fields/gender/Female").pressed.emit()
	check(view.options.hair == "LongBraid", "A fresh Warrior did not receive her starting braid")
	view.get_node("Fields/gender/Male").pressed.emit()
	check(view.options.hair == "Crop", "Switching back did not restore the starting style")
	var faces: PopupMenu = view.get_node("Presets").get_popup()
	faces.index_pressed.emit(0)
	check(not view.has_node("Fields/face_shape"), "Male preset showed the female contour control")
	check(view.options.scar == "NoseBridge" and view.options.beard == "Goatee" and
			view.model.human.skeleton.get_node("Goatee").visible, "Veteran portrait was not applied")
	faces.index_pressed.emit(faces.item_count - 1)
	check(view.options == Appearance.normalize("Warrior"), "Restore did not reset the draft face")
	view.get_node("Tabs/Body").pressed.emit()
	view.get_node("Fields/gender/Female").pressed.emit()
	var preview := view.get_node("Portrait")
	var full: Transform3D = preview.camera.transform
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	preview.get_node("View").gui_input.emit(wheel)
	var closer: Transform3D = preview.camera.transform
	check(closer.origin.z > full.origin.z, "Could not zoom in on the body")
	view.get_node("Fields/breast_size/Slider").value = 83
	check(preview.camera.transform.is_equal_approx(closer), "Moving the slider reset the camera")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	preview.get_node("View").gui_input.emit(wheel)
	check(preview.camera.transform.is_equal_approx(full), "Could not zoom back out")
	check_chest(view.model.human, 0.83)
	for i in view.FACES.size():
		faces.index_pressed.emit(i)
		check(view.options.gender == "Female" and view.options.beard == "None" and
				view.options.breast_size == 83, "Face preset replaced body settings")
		check_chest(view.model.human, 0.83)
	faces.index_pressed.emit(view.FACES.keys().find("Scout"))
	check(view.options.hair == "Ponytail" and view.options.face_shape == "Oval" and view.options.eyes == 3,
			"Scout should restore the tied hair, neutral contour and teal eyes")
	faces.index_pressed.emit(faces.item_count - 1)
	view.get_node("Tabs/Body").pressed.emit()
	view.get_node("Fields/height/Slider").value = 205
	view.get_node("Fields/fit/Slider").value = 0
	view.get_node("Fields/fat/Slider").value = 100
	view.get_node("Fields/skin/4").pressed.emit()
	view.get_node("Tabs/Face").pressed.emit()
	await process_frame
	await process_frame
	check(view.get_node("Fields/ears").get_global_rect().end.y < picker.get_node("Message").position.y,
			"Face controls overlap the save prompt")
	var picker_shape := view.get_node("Fields/face_shape/Style") as OptionButton
	for choice in ["Angular", "Round", "Oval", "Heart"]:
		picker_shape.item_selected.emit(Appearance.OPTIONS.face_shape.find(choice))
		for key in ["Heart", "Angular", "Round"]:
			check(shape(view.model.human._face, "Contour_" + key) == float(key == choice),
					"Contour " + key + " did not follow " + choice)
	view.get_node("Fields/cheeks/Slider").value = 0
	view.get_node("Fields/jaw/Slider").value = 0
	check(is_equal_approx(shape(view.model.human._face, "Cheek_Pad"), -0.4) and
			is_equal_approx(shape(view.model.human._face, "Jaw_Line"), -0.35),
			"Narrow cheek and jaw adjustments were clamped to neutral")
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
	check(view.model.human.skeleton.get_node("Ponytail").visible, "Existing hair options reordered")
	var hair_camera: Transform3D = preview.camera.transform
	view.get_node("Fields/hair/Style").item_selected.emit(Appearance.OPTIONS.hair.find("TwinBraids"))
	view.get_node("Fields/hair_color/0").pressed.emit()
	check(preview.camera.transform.is_equal_approx(hair_camera), "Changing hair reset the preview zoom")
	check(view.model.human.skeleton.get_node("TwinBraids").visible, "Selected braids missing in preview")
	var expected := {"gender": "Female", "hair": "TwinBraids", "beard": "None", "height": 205,
			"face_shape": "Heart",
			"fit": 0, "fat": 100, "breast_size": 83, "jaw": 89, "nose": 66, "skin": 4, "eyes": 1, "hair_color": 0,
			"chin": 78, "cheeks": 61, "nose_width": 54, "ears": 11, "eye_size": 85,
			"eye_spacing": 12, "eye_tilt": 38, "brow_height": 24, "brow_angle": 56,
			"mouth": 77, "lips": 58, "lip_tint": 61, "freckles": 87, "flush": 71, "scar": "RightCheek"}
	check(view.options == expected, "Controls did not update draft")
	var rig = view.model.human
	for key in ["Jaw", "Chin", "Cheeks", "Nose", "Nose_Width", "Ears", "Eye_Size", "Eye_Spacing", "Eye_Tilt",
			"Brow_Height", "Brow_Angle", "Mouth", "Lips"]:
		var shape: int = rig._face.find_blend_shape_by_name(key)
		check(shape >= 0 and is_equal_approx(rig._face.get_blend_shape_value(shape),
				(expected[key.to_lower()] - Appearance.FACE_REST[key.to_lower()]) / 100.0),
				key + " morph did not follow its slider")
	check(is_equal_approx(shape(rig._face, "Cheek_Pad"), 0.21) and
			is_equal_approx(shape(rig._face, "Jaw_Line"), 0.54), "Wide cheek or jaw correction missing")
	var lid_shape: Vector2 = rig._eyes.get_shader_parameter("lid_shape")
	check(lid_shape.is_equal_approx(Vector2(0.39, -0.1)), "Eye shadow ignored size or tilt")
	rig._blink_in = 0.0
	rig.blink(0.073)
	check_eyes(rig, 1.0, 0.46)
	rig.blink(0.15)
	check_eyes(rig, 0.0, 0.85)
	check(rig._complexion.get_shader_parameter("scar") == 2 and
			is_equal_approx(rig._complexion.get_shader_parameter("freckles"), 0.87), "Missing surface detail")
	preview.walk.button_pressed = true
	for i in 45:
		view._process(1.0 / 60.0)
	check(view.model.gait == 1.0 and view.options == expected, "Walk preview failed or changed the draft")
	preview.walk.button_pressed = false
	for i in 30:
		view._process(1.0 / 60.0)
	check(view.model.gait == 0.0, "Walk preview failed to stop")
	preview.walk.button_pressed = true
	picker.go_back()
	picker.get_node("Continue").pressed.emit()
	check(not preview.walk.button_pressed, "Walk preview persisted across sessions")
	check(view.options == expected and Slots.read(0).is_empty(), "Back should preserve draft only")
	picker.get_node("Continue").pressed.emit()
	check(Slots.read(0).appearance == expected, "New character did not save its appearance")
	current_scene.get_node("Actions/Characters").pressed.emit()
	await process_frame
	await process_frame
	var customize := picker.get_node("Cards").get_child(0).get_node("Customize")
	check(root.gui_get_focus_owner() == customize.get_parent(), "Current slot should be focused")
	customize.pressed.emit()
	faces.index_pressed.emit(0)
	check(view.options.skin == expected.skin and view.options.height == 205 and
			view.options.fit == 0 and view.options.fat == 100, "Preset changed saved body proportions")
	faces.index_pressed.emit(faces.item_count - 1)
	check(view.options == expected, "Restore ignored the original slot appearance")
	view.get_node("Reset").pressed.emit()
	check(view.options == Appearance.normalize("Warrior"), "Reset should restore class preset")
	picker.go_back()
	check(Slots.read(0).appearance == expected, "Cancel overwrote appearance")
	picker.get_node("Cards").get_child(0).get_node("Customize").pressed.emit()
	check(view.get_node("Fields/breast_size/Slider").value == 83, "Lost the saved size")
	view.get_node("Fields/gender/Male").pressed.emit()
	check(not view.has_node("Fields/breast_size"), "Gender change left the size control visible")
	check_chest(view.model.human, 0.0)
	for key in ["Contour_Heart", "Cheek_Pad", "Jaw_Line", "Lid_Seal"]:
		check(shape(view.model.human._face, key) == 0.0, key + " affected the male face")
	view.get_node("Tabs/Hair").pressed.emit()
	view.get_node("Fields/beard/Style").item_selected.emit(2)
	picker.get_node("Continue").pressed.emit()
	expected.merge({"gender": "Male", "beard": "Goatee"}, true)
	check(Slots.active.appearance == expected and Slots.read(0).appearance == expected,
			"Saved changes must update the active selection and persist")
	check(Slots.active.name == "Astrid" and Slots.active.base_class == "Warrior", "Identity changed")
	if not failed:
		print("PASS: body, face, preview zoom, skin, blink, arms, fingers, clothing, legacy saves and appearance edits")
	quit(1 if failed else 0)


func check_chest(rig: Node3D, expected: float) -> void:
	for name in ["Body", "Shirt", "Cape"]:
		var part := rig.get_node("Rig/Skeleton3D/" + name) as MeshInstance3D
		var index := part.find_blend_shape_by_name("Breast_Size")
		check(index >= 0 and is_equal_approx(part.get_blend_shape_value(index), expected),
				name + " did not follow breast size or gender")


func check_volume(rig: Node3D) -> void:
	# A named but empty shape would pass a weight check while the preview stayed still.
	var forward := {}
	for name in ["Body", "Shirt"]:
		var part := rig.get_node("Rig/Skeleton3D/" + name) as MeshInstance3D
		check(part.get_active_material(0) == rig._complexion, name + " ignored the instance material")
		var index := part.find_blend_shape_by_name("Breast_Size")
		var base: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var target: PackedVector3Array = part.mesh.surface_get_blend_shape_arrays(0)[index][Mesh.ARRAY_VERTEX]
		var depth := 0.0
		for i in base.size():
			var delta := target[i] - base[i]
			if not delta.is_finite() or delta.length() > 0.10 or (
					(base[i].y < 1.10 or base[i].y > 1.48) and delta.length() > 0.001):
				check(false, name + " size distorted another body region")
				return
			depth = maxf(depth, -delta.z)
		forward[name] = depth
	check(forward.Body > 0.01 and absf(forward.Body - forward.Shirt) < 0.001,
			"Changing size must move the body and fitted shirt together")


func check_rig() -> void:
	var male := Model.new("Mage", {"eye_size": 100})
	root.add_child(male)
	check_morphs(male.human._face.mesh)
	check_lip_profile()
	check_face_controls(male)
	check_volume(male.human)
	check_arm_motion()
	check_moving_garments()
	check_hands(male)
	male.animate_motion(0, 0.1, false, false, 0.36)
	check(male.human._face.get_blend_shape_value(male.human._focus) == 1, "Missing combat expression")
	male.animate_motion(0, 0.2, false, false)
	check(male.human._face.get_blend_shape_value(male.human._focus) == 0, "Combat expression stuck")
	male.human._blink_in = 0.0
	male.human.blink(0.073)
	check_eyes(male.human, 1.0, 0.46)
	male.human.blink(0.15)
	check_eyes(male.human, 0.0, 1.0)
	for role in Slots.CLASSES:
		var actor := Model.new(role, {"gender": "Female", "hair": "Bob", "fit": 100, "breast_size": 100})
		root.add_child(actor)
		var rig := actor.human
		check_chest(rig, 1.0)
		var cloth := Color(Appearance.COLORS[role])
		check(rig._complexion.get_shader_parameter("cloth") == cloth and
				rig._complexion.get_shader_parameter("female"),
				"Class colors missing on " + role)
		check(rig.skeleton.get_node("Bob").visible and not rig.skeleton.get_node("FullBeard").visible,
				"Hair visibility mismatch")
		var body := rig.skeleton.get_node("Body") as MeshInstance3D
		var fat: float = actor.appearance.fat / 100.0
		check(is_equal_approx(shape(body, "Female_Fit"), 1.0 - fat)
				and is_equal_approx(shape(body, "Female_Soft"), fat), "Full fitness lost on " + role)
		for key in ["Fit", "Fat", "Soft", "Female", "Female_Fat"]:
			check(shape(body, key) == 0.0, "Double application of " + key)
		actor.animate_motion(4.0, 0.1, false, false)
		var pose := rig.skeleton.get_bone_pose_rotation(rig.skeleton.find_bone("LeftThigh"))
		check(not pose.is_equal_approx(Quaternion.IDENTITY), "Walking did not animate the skeleton")
		actor.animate_motion(0.0, 0.25, false, true)
		var foot := rig.skeleton.find_bone("LeftFoot")
		var ankle := rig.skeleton.get_bone_global_pose(foot)
		var sole := ankle.origin.y - rig.skeleton.get_bone_global_rest(foot).origin.y
		check(absf(actor.position.y + sole * rig.scale.y) < 0.001, "Crouch lifted feet off floor")
		actor.free()
	check(not male.human._complexion.get_shader_parameter("female")
			and male.human.skeleton.get_node("FullBeard").visible, "Appearance leaked across instances")
	male.free()


func check_eyes(rig: Node3D, closed: float, aperture: float) -> void:
	var seal := closed if rig._eyes.get_shader_parameter("female") else 0.0
	check(is_equal_approx(rig._eyes.get_shader_parameter("closed"), seal), "Eye shadow missed the blink")
	for part: MeshInstance3D in [rig._face, rig._lids]:
		check(is_equal_approx(shape(part, "Lid_Seal"), seal), str(part.name) + " missed the lid correction")
	for part: MeshInstance3D in [rig._face, rig._lids, rig._sclera]:
		var blink := part.find_blend_shape_by_name("Blink")
		var size := part.find_blend_shape_by_name("Eye_Size")
		check(blink >= 0 and is_equal_approx(part.get_blend_shape_value(blink), closed),
				str(part.name) + " fell out of sync during a blink")
		check(size >= 0 and is_equal_approx(part.get_blend_shape_value(size), aperture - 0.46),
				str(part.name) + " has the wrong aperture")


func check_arm_motion() -> void:
	var actor := Model.new("Warrior", {"fit": 100, "fat": 4})
	root.add_child(actor)
	for outfit in [0, Gear.ITEMS.Shirt]:
		actor.human.wear(outfit)
		var part := actor.human._shirt if outfit else actor.human._body
		var bend := part.find_blend_shape_by_name("Flex_Right")
		var reach := part.find_blend_shape_by_name("Reach_Right")
		var other := part.find_blend_shape_by_name("Flex_Left")
		actor.animate_motion(0, 0.4, false, false, 1.0, true)
		check(part.get_blend_shape_value(bend) > 0.65 and part.get_blend_shape_value(other) > 0.65,
				"Guard should bend both elbows on " + part.name)
		actor.animate_motion(0, 0.4, false, false, 0.35)
		check(part.get_blend_shape_value(reach) > 0.6 and part.get_blend_shape_value(bend) < 0.3 and
				part.get_blend_shape_value(other) > 0.6, "Punch should extend only the striking arm")
		actor.animate_motion(0, 0.4, false, false)
		check(part.get_blend_shape_value(reach) < 0.1 and part.get_blend_shape_value(other) < 0.1,
				"Arm shape stuck after a punch")
	actor.free()


func shape(part: MeshInstance3D, key: String) -> float:
	var index := part.find_blend_shape_by_name(key)
	check(index >= 0, "Missing " + key + " on " + part.name)
	return part.get_blend_shape_value(index) if index >= 0 else 0.0


func check_moving_garments() -> void:
	var actor := Model.new("Warrior")
	root.add_child(actor)
	var human := actor.human
	for kit in [0, Gear.ITEMS.Shirt, Gear.ITEMS.Gloves, Gear.CLOTHES]:
		human.wear(kit)
		var hand := human._gloves if human._gloves.visible else human._hands
		var sleeve := human._shirt if human._shirt.visible else human._body
		var legs := human._pants if human._pants.visible else human._legs
		var difference := 0.0
		for i in 45:
			actor.animate_motion(1.65, 1.0 / 60.0, false, true)
			for key in ["Relax_Left", "Relax_Right"]:
				check(is_equal_approx(shape(hand, key), shape(sleeve, key)), "Wrist split at the cuff")
			difference = maxf(difference, absf(shape(legs, "Knee_Left") - shape(legs, "Knee_Right")))
		check(difference > 0.25, legs.name + " knees did not bend independently")
		actor.animate_motion(0.0, 0.4, false, false)
		check(shape(legs, "Knee_Left") == 0.0 and shape(legs, "Knee_Right") == 0.0, "Stuck knee shape")
	actor.free()


func check_hands(actor: Model) -> void:
	var human := actor.human
	for garment in [0, Gear.ITEMS.Gloves]:
		var hand := human._gloves if garment else human._hands
		var right := hand.find_blend_shape_by_name("Relax_Right")
		var left := hand.find_blend_shape_by_name("Relax_Left")
		var closed := hand.find_blend_shape_by_name("Clench_Right")
		var closed_left := hand.find_blend_shape_by_name("Clench_Left")
		human.wear(garment)
		actor.animate_motion(0, 0.3, false, false, 0.36)
		check(hand.get_blend_shape_value(closed) == 1 and hand.get_blend_shape_value(closed_left) == 1,
				"Punch left an open fist")
		actor.animate_motion(0, 0.3, false, false, 1.0, true)
		check(hand.get_blend_shape_value(closed) == 1 and hand.get_blend_shape_value(closed_left) == 1,
				"Unarmed guard left an open fist")
		human.wear(garment | Gear.ITEMS.Sword)
		actor.animate_motion(0, 0.3, false, false)
		check(hand.get_blend_shape_value(right) == 0 and hand.get_blend_shape_value(left) > 0.3,
				"Single weapon needs one free hand")
		human.wear(garment | Gear.ITEMS.Greatsword)
		actor.animate_motion(0, 0.1, false, false)
		check(hand.get_blend_shape_value(right) == 0 and hand.get_blend_shape_value(left) == 0 and
				hand.get_blend_shape_value(closed) == 0 and hand.get_blend_shape_value(closed_left) == 0,
				"Two-handed grip should hold the handle")
		human.sheathed = true
		actor.animate_motion(0, 0.5, false, false)
		check(hand.get_blend_shape_value(right) == 1 and hand.get_blend_shape_value(left) == 1,
				"Fingers did not release a stowed grip")


func check_face_controls(actor: Model) -> void:
	var rig := actor.human
	for gender in ["Female", "Male"]:
		for value in [0, 100, -1]:
			var look := Appearance.normalize("Mage", {"gender": gender})
			if value >= 0:
				for key in Appearance.FACE_REST:
					look[key] = value
			rig.apply("Mage", look)
			for part in rig.skeleton.get_children():
				if not part is MeshInstance3D:
					continue
				for index in part.get_blend_shape_count():
					var key := String(part.mesh.get_blend_shape_name(index)).to_lower()
					if key in ["cheek_pad", "jaw_line"]:
						if gender == "Male":
							check(is_zero_approx(part.get_blend_shape_value(index)), key + " leaked onto a male")
							continue
						key = "cheeks" if key == "cheek_pad" else "jaw"
					if key in Appearance.FACE_REST:
						var expected: float = (look[key] - Appearance.FACE_REST[key]) / 100.0
						check(is_equal_approx(part.get_blend_shape_value(index), expected),
								"%s %s lost slider %s at %s" % [gender, part.name, key, look[key]])
	rig.apply("Mage", actor.appearance)


# Use the same rest coordinates as lip_surface to track both edges of the
# mouth while the live rig combines a saved appearance with each expression.
func check_lip_profile() -> void:
	var actor := Model.new("Rogue", {"gender": "Female"})
	root.add_child(actor)
	var face := actor.human._face as MeshInstance3D
	var arrays := face.mesh.surface_get_arrays(0)
	var base: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var rest: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var center := PackedInt32Array()
	for i in rest.size():
		if absf(rest[i].x - 0.5) <= 0.002 and absf(rest[i].y - 1.610) <= 0.010 and base[i].z < -0.10:
			center.append(i)
	for fullness in [0, Appearance.FACE_REST.lips, 100]:
		actor.appearance.lips = fullness
		actor.human.apply("Rogue", actor.appearance)
		for expression: float in [-0.73, 0.0, 1.0]:
			actor.human.set_focus(expression)
			var mesh := face.bake_mesh_from_current_blend_shape_mix()
			var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var upper_edge := INF
			var lower_edge := -INF
			var upper_depth := 0.0
			var lower_depth := 0.0
			for i in center:
				if rest[i].y > 1.610:
					upper_edge = minf(upper_edge, points[i].y)
					upper_depth = maxf(upper_depth, -points[i].z)
				else:
					lower_edge = maxf(lower_edge, points[i].y)
					lower_depth = maxf(lower_depth, -points[i].z)
			var label := " at fullness %s and focus %s" % [fullness, expression]
			check(upper_edge <= lower_edge, "Gap at the lip seam" + label)
			check(upper_depth > lower_depth, "Lower lip projected past the upper lip" + label)
	actor.free()


func check_morphs(mesh: ArrayMesh) -> void:
	var contours := {"Contour_Heart": 0.0, "Contour_Round": 0.0, "Contour_Angular": 0.0}
	# A mixed Blender shape can accidentally inherit every preceding delta.
	# Combine all positive and negative displacements to bound every slider mix.
	for surface in mesh.get_surface_count():
		var base: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var shapes := mesh.surface_get_blend_shape_arrays(surface)
		var rest := PackedFloat32Array()
		for i in shapes.size():
			var key := String(mesh.get_blend_shape_name(i))
			var slider: String = {"Cheek_Pad": "cheeks", "Jaw_Line": "jaw"}.get(key, key.to_lower())
			rest.append(float(Appearance.FACE_REST.get(slider, 0)) / 100.0)
			if not contours.has(key):
				continue
			var vertices: PackedVector3Array = shapes[i][Mesh.ARRAY_VERTEX]
			for j in vertices.size():
				var movement := vertices[j].distance_to(base[j])
				contours[key] = maxf(contours[key], movement)
				if base[j].y > 1.74 and movement > 0.0005:
					check(false, key + " distorted the scalp under the hair")
					return
		for index in base.size():
			var low := base[index]
			var high := low
			for i in shapes.size():
				var change: Vector3 = shapes[i][Mesh.ARRAY_VERTEX][index] - base[index]
				# At slider 0 and 100 the weights are -rest and 1-rest.
				low += change.min(Vector3.ZERO) - change * rest[i]
				high += change.max(Vector3.ZERO) - change * rest[i]
			if low.x < -0.14 or high.x > 0.14 or low.y < 1.52 or high.y > 1.82 \
					or low.z < -0.16 or high.z > 0.13 or not low.is_finite() or not high.is_finite():
				check(false, "Combined facial morphs left the head")
				return
	for key in contours:
		check(contours[key] > 0.002, key + " did not reshape the face")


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
	file = FileAccess.open(folder.path_join("appearance.json"), FileAccess.WRITE)
	file.store_string('{"gender":"Female","hair":"Ponytail","chin":57,"breast_size":63}')
	file.close()
	var saved: Dictionary = Slots.read(3).appearance
	check(saved.face_shape == "Oval" and saved.hair == "Ponytail" and saved.chin == 57
			and saved.breast_size == 63, "Existing female slot lost its look when adding contours")
	Slots.update_appearance(3, {"skin": 1, "jaw": 72, "nose": 14})
	var old := Slots.read(3).appearance as Dictionary
	check(old.breast_size == 40 and old.face_shape == "Oval", "Missing default for legacy appearance")
	check(old.skin == 1 and old.jaw == 72 and old.nose == 14 and old.chin == defaults.chin
			and old.scar == "None", "Legacy facial sliders or defaults lost")
	Slots.update_appearance(3, {"height": 900, "skin": -100, "nose": NAN, "hair": "../bad", "scar": "../bad", "eye_size": INF,
			"gender": "Female", "beard": "FullBeard", "breast_size": 400, "base_class": "Mage",
			"face_shape": "../bad"})
	defaults.merge({"height": 205, "skin": 0, "breast_size": 100, "gender": "Female"}, true)
	check(Slots.read(3).appearance == defaults, "Unexpected fields were accepted")
	check(FileAccess.get_file_as_string(identity) == record, "Permanent record was modified")
