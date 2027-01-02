extends "res://player/class_model.gd"
## Astrid, keeper of the Amber Hart. The host chooses the order and coaster.
## All the motion here is local, including the slide along the counter.

const FINISH := preload("res://assets/tavern/finish.tres")
const DRESS := preload("res://assets/tavern/bartender.res")
const GRIP := Vector3(0.144, 0.107, 0.0)
const SLIDE := 1.15
const SERVED := 1.58
const LOOK := preload("res://levels/world/tavern/astrid.gd").LOOK
const PORTRAIT := preload("res://assets/tavern/astrid.res")

var lift := Vector2.ZERO
var sway := Vector2.ZERO
var visitor: Node3D
var talking := false:
	set(value):
		if value and not talking and _hello > 1.65:
			_hello = 0.0
		talking = value
var _cloth: ShaderMaterial = FINISH.duplicate()
var _anchor := Vector3.ZERO
var _last_speed := Vector3.ZERO
var _lift_v := Vector2.ZERO
var _sway_v := Vector2.ZERO
var _phase := 0.0
var _hello := 3.0
var _look := 0.0
var _welcomed := false
var _service := 4.0
var _from := 0.0
var _place := Vector3.ZERO
var _tankard: MeshInstance3D
var _hands: MeshInstance3D


func _init(host := "Astrid") -> void:
	var profile := LOOK.duplicate()
	if host == "Hilda":
		profile.merge({"hair_color": 4, "skin": 2, "eyes": 1, "jaw": 62, "nose": 45, "freckles": 14}, true)
	elif host == "Rowan":
		profile.merge({"hair_color": 0, "eyes": 0, "cheeks": 42, "eye_tilt": 38, "mouth": 42}, true)
	super("Rogue", profile)
	# Astrid alone wears the portrait sculpt.
	if host == "Astrid":
		human.get_node("Rig/Skeleton3D/Face").mesh = PORTRAIT
	name = host
	rotation.y = PI


func _ready() -> void:
	super()
	var skeleton := human.skeleton
	for part in ["Body", "Legs", "Feet"]:
		skeleton.get_node(part).hide()
	var dress := MeshInstance3D.new()
	dress.name = "Kirtle"
	dress.mesh = DRESS
	dress.skin = skeleton.get_node("Shirt").skin
	dress.skeleton = NodePath("..")
	dress.lod_bias = 0.45
	dress.material_override = _cloth
	skeleton.add_child(dress)
	_hands = skeleton.get_node("Hands")
	_tankard = MeshInstance3D.new()
	_tankard.name = "FreshAle"
	_tankard.mesh = preload("res://assets/tavern/stein.res")
	_tankard.material_override = FINISH
	_tankard.hide()
	add_child(_tankard)
	_pose(0.0)


func serve(place: Vector3) -> void:
	_from = position.x
	_place = place
	_service = 0.0


func cancel_service() -> void:
	_service = SERVED
	_tankard.hide()


func _process(delta: float) -> void:
	_service += delta
	if not is_visible_in_tree():
		_tankard.hide()
		_anchor = Vector3.ZERO
		return
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("local_player")
	if not visitor:
		return
	_phase = fmod(_phase + 1.76 * delta, TAU * 20.0)
	_hello = minf(3.0, _hello + delta)
	var offset := to_local(visitor.global_position)
	var distance := offset.length()
	if (distance < 4.6 or talking) and not _welcomed:
		_hello = 0.0
		_welcomed = true
	elif distance > 7.3:
		_welcomed = false
	var yaw := clampf(atan2(-offset.x, -offset.z), -1.02, 1.02)
	if talking:
		var camera := to_local(get_viewport().get_camera_3d().global_position)
		yaw = clampf(atan2(-camera.x, -camera.z), -0.75, 0.75)
	elif distance > 5.2:
		yaw = 0.4 * sin(_phase * 0.5)
	_look = lerpf(_look, yaw, 1.0 - exp(-4.8 * delta))
	_pose(delta)


func _pose(delta: float) -> void:
	var t := _service
	var reach := smoothstep(0.34, 1.18, t) * (1.0 - smoothstep(1.23, 1.81, t))
	var take := smoothstep(0.05, 0.33, t) * (1.0 - smoothstep(1.16, 1.62, t))
	var step := smoothstep(0.02, 0.78, t)
	var walking := sin(step * PI)
	var dip := sin(step * TAU + 0.2) * walking
	var bow := smoothstep(0.05, 0.43, _hello) * (1.0 - smoothstep(0.43, 0.93, _hello))
	var smile := smoothstep(0.07, 0.51, _hello) * (1.0 - smoothstep(1.34, 2.8, _hello))
	var lean := -0.02 - 0.31 * reach - 0.08 * bow
	var swing := sin(0.4 * _phase)
	var turn := lerpf(_look, 0.17, take)
	position.x = lerpf(_from, _place.x - 0.18, step) * (1.0 - smoothstep(2.18, 3.56, t))
	position.y = 0.017 * dip - 0.025 * bow - 0.019 * reach
	torso.rotation = Vector3(lean, 0.22 * turn + 0.13 * dip, swing * 0.024 - 0.049 * reach)
	head.rotation = Vector3(0.017 * sin(_phase) - 0.14 * bow - 0.28 * take - lean,
			0.78 * turn, -0.036 * swing - 0.058 * smile)
	right_arm.rotation = Vector3(0.22 + 0.045 * swing, 0.21, 0.15 - 0.14 * reach)
	right_forearm.rotation = Vector3(1.31 + 0.24 * reach, 0.14, 0.06)
	right_hand.rotation = Vector3(0.06, 1.25, 0.0)
	left_arm.rotation = Vector3(0.10, -0.14, -0.13)
	left_forearm.rotation = Vector3(0.63 + 0.08 * swing, 0.0, 0.0)
	human.set_focus(-0.15 - 0.40 * smile - (0.18 if talking else 0.0) + 0.28 * take)
	human.blink(delta)
	human.apply_pose(0.008 * sin(_phase))
	_brace(bow, take)
	_offer(t, take)
	_spring(delta)


func _brace(bow: float, take: float) -> void:
	# Brace the open hand against the oak, lifting it in welcome. A fixed
	# countertop height keeps the fingertips clear even through the bow.
	var gesture := bow * (1.0 - take)
	var spot := Vector3(position.x - 0.306 - 0.092 * take, 1.072 + 0.146 * gesture, -2.547 - 0.071 * gesture)
	var axis := Vector3.LEFT.rotated(Vector3.FORWARD, 0.64 - 1.15 * gesture).rotated(Vector3.UP, -0.2)
	var point := human.skeleton.to_local(get_parent().to_global(spot))
	Human.Grip.fit(human, Human.Grip.frame(point, axis, Vector3.FORWARD), false, 0.0)


func _offer(t: float, take: float) -> void:
	_tankard.visible = t >= 0.29 and t < SERVED
	_hands.set_blend_shape_value(_hands.find_blend_shape_by_name("Relax_Left"), 1.0 - take)
	_hands.set_blend_shape_value(_hands.find_blend_shape_by_name("Clench_Left"), take * 0.75)
	if take == 0.0 and not _tankard.visible:
		return
	# Lift from below the back edge, set down, give a push and let go.
	var base := Vector3(position.x + 0.18, 0.8, -2.812)
	base.y += 0.359 * smoothstep(0.27, 0.69, t) - 0.110 * smoothstep(0.71, 0.92, t)
	base.z += 0.334 * smoothstep(0.59, 0.96, t) + 0.087 * smoothstep(0.93, SLIDE, t)
	if take > 0.0:
		var hand := human.skeleton.find_bone("LeftHand")
		var hold := human.skeleton.get_bone_global_pose(hand) * human.grip_offset(-1.0)
		var point := human.skeleton.to_local(get_parent().to_global(base + GRIP))
		var goal := Human.Grip.frame(hold.lerp(point, take), Vector3.UP, Vector3.FORWARD)
		Human.Grip.fit(human, goal, true, 0.0)
	var u := clampf((t - SLIDE) / (SERVED - SLIDE), 0.0, 1.0)
	base = base.lerp(_place, 1.0 - (1.0 - u) * (1.0 - u))
	_tankard.transform = transform.affine_inverse() * Transform3D(Basis.IDENTITY, base)


func _spring(delta: float) -> void:
	# Two damped masses in chest space. A change in the attachment velocity
	# supplies the impulse. Substeps keep the constrained linen stable at low FPS.
	var bone := human.skeleton.get_bone_global_pose(human.skeleton.find_bone("Torso"))
	var anchor := transform * (bone * Vector3(0.0, 0.36, -0.19))
	if _anchor.is_zero_approx() or delta <= 0.0 or delta > 0.12:
		_last_speed = Vector3.ZERO
		_anchor = anchor
		return
	var speed := (anchor - _anchor) / delta
	var impulse := basis.inverse() * (_last_speed - speed)
	_anchor = anchor
	_last_speed = speed
	_lift_v += Vector2(0.90, 0.84) * (impulse.y - 0.34 * impulse.z)
	_sway_v += Vector2(0.46, 0.52) * impulse.x
	var steps := ceili(delta * 180.0)
	var h := delta / float(steps)
	for i in steps:
		_lift_v -= (lift * Vector2(488, 519) + _lift_v * 10.1) * h
		_sway_v -= (sway * Vector2(442, 469) + _sway_v * 12.3) * h
		lift = (lift + _lift_v * h).clampf(-0.027, 0.027)
		sway = (sway + _sway_v * h).clampf(-0.016, 0.016)
	_cloth.set_shader_parameter("lift", lift)
	_cloth.set_shader_parameter("sway", sway)
