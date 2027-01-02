extends "res://player/class_model.gd"
## Highhaven's residents share the human rig and faces, with civilian clothes
## cut to these two builds. Trading and interaction belong to the Vendor marker.

const FINISH := preload("res://assets/market/market.tres")
const DOUBLET := preload("res://assets/market/tailor.res")
const KIRTLE := preload("res://assets/market/grocer.res")
const TAILOR := {
	"hair_color": 5, "eyes": 0, "beard": "FullBeard", "skin": 3,
	"fit": 68, "fat": 54, "nose": 74, "jaw": 74, "scar": "LeftCheek",
}
const GROCER := {
	"gender": "Female", "hair": "Bun", "hair_color": 2, "skin": 1, "eyes": 2,
	"cheeks": 72, "freckles": 75, "nose": 34, "brow_height": 52,
}

var visitor: Node3D
var _tailor: bool
var _phase := 0.0
var _look := 0.0
var _greeted := false
var _greeting := 2.0
var _elapsed := 0.0
var _clock := 0.0


func _init(outfit: bool) -> void:
	_tailor = outfit
	super("Warrior" if outfit else "Rogue", TAILOR if outfit else GROCER)
	name = "Tailor" if outfit else "Grocer"
	rotation.y = PI


func _ready() -> void:
	super()
	# Leave equipment empty. Keep the original head, neck and hands and
	# bind a single mesh including sleeves, shoes and accessories.
	var skeleton := human.skeleton
	for body_part in ["Body", "Legs", "Feet"]:
		skeleton.get_node(body_part).hide()
	if _tailor:
		skeleton.get_node("Crop").hide()
	var garment := MeshInstance3D.new()
	garment.name = "TailorDoublet" if _tailor else "GrocerDress"
	garment.mesh = DOUBLET if _tailor else KIRTLE
	garment.skin = skeleton.get_node("Shirt").skin
	garment.skeleton = NodePath("..")
	garment.lod_bias = 0.42
	garment.material_override = FINISH
	skeleton.add_child(garment)
	human.rain_layers.append(garment)
	human.add_to_group(&"weather_residents")
	# Keep the base garments for pose corrections, skip unused skinned meshes.
	for part in skeleton.get_children():
		if part is MeshInstance3D and not part.visible and part.name not in [&"Shirt", &"Pants"]:
			part.mesh = null
	_gesture(0.0)
	human.apply_pose()
	# Grip the bobbin handle or cradle the apple. The waving hand stays open.
	var hands := skeleton.get_node("Hands") as MeshInstance3D
	var pose := &"Relax_Right" if _tailor else &"Relax_Left"
	hands.set_blend_shape_value(hands.find_blend_shape_by_name(pose), 0.0 if _tailor else 0.74)


func _process(delta: float) -> void:
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("local_player")
		if not visitor:
			return
	_clock += delta
	var offset := to_local(visitor.global_position)
	var distance := offset.length()
	if distance > 28.0:
		_greeted = false
		_elapsed = 0.0
		if _greeting >= 2.0:
			return
		# Complete an interrupted greeting before suspending a distant actor.
		_greeting = 2.0
	# Stagger the two skeletons at a distance. Greet at full frame rate.
	_elapsed += delta
	if distance >= 5.5 and distance <= 28.0:
		var rate := 24.0 if distance < 12.0 else 10.0
		var tick := _clock * rate + (0.5 if _tailor else 0.0)
		if floori(tick) == floori(tick - delta * rate):
			return
	delta = _elapsed
	_elapsed = 0.0
	_phase += delta * (1.55 if _tailor else 1.84)
	var facing := smoothstep(0.25, 1.8, -offset.z)
	var interest := facing * (1.0 - smoothstep(5.5, 10.0, distance))
	if not _greeted and distance < 4.7 and facing > 0.78:
		_greeted = true
		_greeting = 0.0
	elif distance > 8:
		_greeted = false
	_greeting = minf(2.0, _greeting + delta)
	var yaw := clampf(atan2(-offset.x, -offset.z), -0.91, 0.91)
	# Inspect the bobbin or apple between customers. Follow the item as it rises.
	var glance := (1.0 - interest) * smoothstep(0.58, 0.97, sin(0.36 * _phase - 1.15))
	var aim := lerpf(sin(_phase * 0.54) * 0.17, yaw, interest)
	aim = lerpf(aim, -0.61 if _tailor else 0.58, glance)
	_look = lerpf(_look, aim, 1.0 - exp(-5.4 * delta))
	var sway := sin(0.43 * _phase)
	var nod := smoothstep(0.0, 0.35, _greeting) * (1.0 - smoothstep(0.39, 0.90, _greeting))
	var smile := smoothstep(0.04, 0.54, _greeting) * (1.0 - smoothstep(1.33, 2.0, _greeting))
	torso.rotation = Vector3(-0.027 * nod - 0.038 * glance, 0.27 * _look, 0.019 * sway)
	head.rotation.y = 0.73 * _look
	head.rotation.x = -0.16 * nod + 0.024 * sin(_phase) - 0.40 * glance
	head.rotation.z = -0.029 * sway + (-0.041 if _tailor else 0.06) * smile
	human.set_focus(-0.09 * interest - (0.50 if _tailor else 0.62) * smile)
	_gesture(glance)
	human.blink(delta)
	human.apply_pose(0.007 * sin(_phase))


func _gesture(inspect: float) -> void:
	# The tailor offers the cloth. The grocer waves across the fruit baskets.
	var lift := smoothstep(0.12, 0.69, _greeting) * (1.0 - smoothstep(1.13, 1.91, _greeting))
	# Draw the elbow back while the free hand clears the counter lip.
	# Compensate at the elbow to preserve the angle of the palm.
	var tuck := 1.72 * lift * (1.0 - lift)
	var wave := sin(13.0 * (_greeting - 0.64))
	var sway := sin(0.81 * _phase)
	if _tailor:
		left_arm.rotation = Vector3(0.06 + 0.17 * lift - tuck, 0.0, -0.07 - 0.20 * lift)
		left_forearm.rotation = Vector3(0.16 + 1.16 * lift + tuck, -0.17 * lift, 0.04 * lift)
		left_hand.rotation = Vector3(0.18 * lift, 1.30 * lift, -0.16 * lift)
		right_arm.rotation = Vector3(0.06 + 0.11 * inspect, 0.23 + 0.18 * inspect, 0.05)
		right_forearm.rotation = Vector3(1.43 + 0.52 * inspect + 0.034 * sway, 0, 0.04)
		right_hand.rotation = Vector3(-0.15 - 0.21 * inspect, 0.09 + 0.2 * inspect * sway, 0.08)
	else:
		right_arm.rotation = Vector3(0.06 + 0.23 * lift - tuck, 0.0, 0.08 + 0.39 * lift)
		right_forearm.rotation = Vector3(0.16 + 2.32 * lift + tuck, 0.0, (0.15 + 0.19 * wave) * lift)
		right_hand.rotation = Vector3(0.38 * lift, 0.34 * lift, (0.32 + 0.10 * wave) * lift)
		left_arm.rotation = Vector3(0.08 + 0.08 * inspect, -0.25 - 0.16 * inspect, -0.05)
		left_forearm.rotation = Vector3(1.49 + 0.50 * inspect - 0.025 * sway, 0, -0.035)
		left_hand.rotation = Vector3(-0.07 - 0.26 * inspect, 1.94 + 0.20 * inspect * sway, -0.12)
