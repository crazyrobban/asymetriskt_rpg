extends RefCounted
## A guard-only transfer. The upper hand carries the axe while the lower
## hand opens, passes on the outside and closes above it.
const Light := preload("res://tools/combat_lab/light_attack.gd")
const TICKS := 56
const HALF := Light.SPACING * 0.5
const CENTRE := Light.LOWER - HALF

var left := false
var frame := 0
var queued := false
var _release := 0.0
var _support := 0.0


func reset() -> void:
	left = false
	frame = 0
	queued = false


func advance() -> void:
	if frame > 0:
		frame += 1
		if frame >= TICKS:
			frame = 0
			left = not left


func pose(model, step: Vector3) -> Vector3:
	if not left and frame == 0:
		return step
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var side := -1.0 if left else 1.0
	var lead := side * (1.0 - 2.0 * smoothstep(0, 49, frame))
	var turn := side * (1.0 - 2.0 * smoothstep(2, 53, frame))
	var swing := smoothstep(4, TICKS, frame)
	var centre := sin(PI * swing)
	var chest: Vector3 = (hips.basis * model.torso.basis).get_euler()
	chest.y *= turn
	chest.z *= turn
	hips.rotation.y *= lead
	var body := Basis.from_euler(chest)
	model.torso.basis = hips.basis.inverse() * body
	model.head.quaternion = Quaternion.IDENTITY.slerp(body.get_rotation_quaternion().inverse(), 0.83)
	human.position.x *= lead
	step.x += 0.027 * centre

	# Keep the edge facing forward as the shaft passes upright. Reflect
	# both hand rolls when the new leading hand takes over.
	var grip: Transform3D = human.main_target
	var other := Basis(grip.basis.x.bounce(Vector3.RIGHT), grip.basis.y.bounce(Vector3.RIGHT),
			-grip.basis.z.bounce(Vector3.RIGHT))
	var weight := 1.0 - swing if left else swing
	var shaft := grip.basis.slerp(other, weight)
	grip.origin.x *= turn
	grip.origin += Vector3(0, 0.055, -0.07) * centre / human.scale
	var roll: Vector2 = human.fixed_grip_roll
	human.fixed_grip_roll = roll.lerp(Vector2(-roll.y, -roll.x), weight)
	var slide := smoothstep(6, 51, frame)
	var carry := HALF * (1.0 - 2.0 * slide)
	var pass_hand := HALF * (2.0 * smoothstep(17, 39, frame) - 1.0)
	_release = smoothstep(10, 19, frame) * (1.0 - smoothstep(37, 46, frame))
	var clear := smoothstep(14, 26, frame) * (1.0 - smoothstep(30, 42, frame))
	var arc := Vector3(-0.19 * side, 0, -0.035) * clear
	# Roll the open palm toward the handle as it clears the other fist.
	var reach := smoothstep(9, 24, frame) * (1.0 - smoothstep(32, 47, frame))
	var brace := smoothstep(2, 20, frame) * (1.0 - smoothstep(26, 46, frame))
	var twist := Vector2(-deg_to_rad(42) * reach, deg_to_rad(38) * brace)
	human.fixed_grip_roll += Vector2(-twist.y, -twist.x) if left else twist
	var support := Transform3D(shaft, grip.origin + shaft.y * carry / human.scale)
	var free := Transform3D(shaft, grip.origin + (shaft.y * pass_hand + arc) / human.scale)
	_support = CENTRE - carry
	human.spacing = 0.0
	human.main_target = free if left else support
	human.left_target = support if left else free
	human.grip_slide = CENTRE - (pass_hand if left else carry)
	return step


func finish(human) -> void:
	if not left and frame == 0:
		return
	# The normal mount follows the right fist. During a left-supported
	# transfer the right hand must be free to leave the handle.
	if left:
		var grip: Transform3D = human._hold(true, human.left_target)
		human.weapon.global_transform = grip.translated_local(Vector3.UP * _support)
	var hand = human._gloves if human._gloves.visible else human._hands
	var sleeve = human._shirt if human._shirt.visible else human._body
	var open_hand := &"Relax_Right" if left else &"Relax_Left"
	for name in [&"Relax_Left", &"Relax_Right"]:
		var amount := _release if name == open_hand else 0.0
		human._wardrobe.pose(hand, name, amount)
		sleeve.set_blend_shape_value(sleeve.find_blend_shape_by_name(name), amount)
