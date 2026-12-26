extends Control
## Screen-space countdown pinned to the fallen enemy.

const PINK := Color("ff78b6")
const GOLD := Color("ffce66")
const INK := Color("151420")
const FONT := preload("res://assets/menu/cinzel.ttf")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var enemy: Node3D = get_parent()
	var camera := get_viewport().get_camera_3d()
	var point := enemy.global_position + Vector3.UP * 2.05
	visible = camera != null and not camera.is_position_behind(point)
	if visible:
		position = camera.unproject_position(point).round()
		queue_redraw()


func _draw() -> void:
	var enemy = get_parent()
	var player = get_tree().get_first_node_in_group("local_player")
	var hint := "W + LMB  Crit    S + LMB  Bleed"
	if player and player.model.human.mace.visible:
		hint = "W + LMB  Knock off helm" if enemy.get("helmet_on") else "W + LMB  Crit"
	elif player and player.model.human.dagger.visible and enemy.get("helmet_on") != null:
		hint = "Helmet protects head" if enemy.helmet_on else "S + LMB  Stab head"
	var fill := clampf(enemy.elapsed / enemy.WINDOW, 0.0, 1.0)
	draw_circle(Vector2.ZERO, 34, INK, true, -1.0, true)
	draw_arc(Vector2.ZERO, 31, 0, TAU, 96, Color("685638"), 2, true)
	draw_arc(Vector2.ZERO, 26, 0, TAU, 96, Color("484354"), 5, true)
	draw_arc(Vector2.ZERO, 26, -PI / 2, -PI / 2 + TAU * fill, 96, GOLD, 5, true)
	# Downward sword, with a crossguard and pommel.
	draw_colored_polygon(PackedVector2Array([Vector2(-4,-5), Vector2(4,-5),
			Vector2(4,9), Vector2(0,16), Vector2(-4,9)]), Color.WHITE)
	draw_line(Vector2(0,-16), Vector2(0,-5), GOLD, 4)
	draw_line(Vector2(-11,-6), Vector2(11,-6), GOLD, 3)
	draw_circle(Vector2(0,-16), 3, GOLD)
	var label := Vector2(-80, -42)
	draw_string_outline(FONT, label, "PRONE", HORIZONTAL_ALIGNMENT_CENTER, 160, 22, 6, INK)
	draw_string(FONT, label, "PRONE", HORIZONTAL_ALIGNMENT_CENTER, 160, 22, GOLD)
	draw_string_outline(ThemeDB.fallback_font, Vector2(-150, 53), hint,
			HORIZONTAL_ALIGNMENT_CENTER, 300, 15, 5, INK)
	draw_string(ThemeDB.fallback_font, Vector2(-150, 53), hint,
			HORIZONTAL_ALIGNMENT_CENTER, 300, 15, Color.WHITE)


static func flash(enemy: Node3D, message := "CRITICAL HIT!", color := GOLD) -> void:
	# Parent independently so a lethal strike cannot hide the feedback.
	var label := Label3D.new()
	enemy.hit_feedback = label
	match message:
		"CRITICAL HIT!": label.name = "CriticalHit"
		"TRAUMA DEATH!": label.name = "TraumaDeath"
		_: label.name = "ArmorFeedback"
	label.text = message
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0016
	label.font_size = 36
	label.modulate = color
	label.outline_modulate = INK
	label.outline_size = 10
	enemy.get_parent().add_child(label)
	# Leave space above normal hit feedback for the countdown or a simultaneous kill.
	var death := message == "TRAUMA DEATH!"
	label.global_position = enemy.global_position + Vector3.UP * (2.65 if death else 2.05)
	# A previous hit can still be rising when a teammate applies Trauma.
	var rise := 0.35 if enemy.get("helmet_on") == false and not death else 0.85
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + rise, 1.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.5)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.5).set_delay(0.5)
	tween.tween_callback(label.queue_free)
