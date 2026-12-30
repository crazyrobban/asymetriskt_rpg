extends CanvasLayer
## Keep one painted frame visible during generation and the first shader
## draws. The card lives across the menu change and owns no world resources.

const Style := preload("res://interface/style.gd")
const Backdrop := preload("res://assets/menu/citadel.png")

var _card := Control.new()


func depart(tree: SceneTree, destination: String, north: bool) -> void:
	name = "Departure"
	layer = 99
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint.bind(north))
	add_child(_card)
	tree.root.add_child(self)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Selection can run during input or idle. Allow a complete frame before
	# generating the landscape, even on a renderer without frame_post_draw.
	var menu := tree.current_scene
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(menu) or tree.current_scene != menu:
		queue_free()
		return
	if tree.change_scene_to_file(destination) != OK:
		queue_free()
		push_error("Could not load " + destination)
		return
	await tree.scene_changed
	# Hand off to North Road's progress display as soon as it owns the view.
	if north and tree.current_scene.arriving:
		queue_free()
		return
	# The spring arm settles on its first physics tick. Give the HUD one
	# process tick to read the character before showing the new landscape.
	await tree.physics_frame
	await tree.process_frame
	set_process_input(false)
	var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property(_card, "modulate:a", 0.0, 0.25)
	fade.tween_callback(queue_free)


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _paint(north: bool) -> void:
	var title := "The North Road" if north else "The Valley"
	var hint := "Hold M to check the map at a crossroads." if north else "Follow the road across both rivers."
	var scale_factor := maxf(_card.size.x / Backdrop.get_width(), _card.size.y / Backdrop.get_height())
	var extent := Backdrop.get_size() * scale_factor
	_card.draw_texture_rect(Backdrop, Rect2((_card.size - extent) * 0.5, extent), false)
	_card.draw_rect(Rect2(Vector2.ZERO, _card.size), Color("03111d4f"))
	_card.draw_texture_rect(Style.SIGIL, Rect2(270, 166, 100, 100), false)
	Style.text(_card, "TRAVELLING TO", 20, 302, 600, 19, Style.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Style.TITLE)
	Style.text(_card, title, 20, 362, 600, 57, Style.PAPER, HORIZONTAL_ALIGNMENT_CENTER, Style.TITLE)
	Style.rule(_card, 158, 428, 142)
	Style.diamond(_card, Vector2(320, 428), 5.0)
	Style.rule(_card, 340, 428, 142)
	Style.text(_card, hint, 20, 482, 600, 21, Style.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
