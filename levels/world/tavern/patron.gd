extends "res://player/class_model.gd"
## Four regulars. Each reserves a real chair, holds a mug by the handle
## and follows an independent conversation and drinking cycle.

const Pose := preload("res://levels/world/tavern/pose.gd")
const REGULARS := {
	5: ["Leif", "Warrior", "IronChain", {
		"hair": "Bald", "beard": "FullBeard", "hair_color": 5, "skin": 2, "eyes": 4,
		"jaw": 74, "nose": 66, "fat": 56, "scar": "LeftCheek",
	}],
	7: ["Ingrid", "Rogue", "Shirt", {
		"gender": "Female", "hair": "LongBraid", "hair_color": 4, "skin": 1,
		"eyes": 2, "freckles": 68, "height": 171, "cheeks": 58, "nose": 34,
	}],
	10: ["Magnus", "Mage", "Shirt", {
		"hair": "Ponytail", "beard": "Goatee", "hair_color": 0, "skin": 4, "eyes": 1,
		"cheeks": 25, "chin": 78, "face_shape": "Angular", "nose_width": 74,
	}],
	14: ["Runa", "Warrior", "IronScale", {
		"gender": "Female", "hair": "Bob", "hair_color": 1, "skin": 3, "eyes": 5,
		"scar": "NoseBridge", "height": 182, "face_shape": "Round",
	}],
}

var mug: MeshInstance3D
var chair: int
var _clock := 0.0
var _elapsed := 0.0


func _init(index: int, glass: MeshInstance3D) -> void:
	var profile: Array = REGULARS[index]
	super(profile[1], profile[3])
	name = profile[0]
	mug = glass
	chair = index
	_clock = fmod(2.64 * chair, 13.0)


func _ready() -> void:
	super()
	human.wear(Gear.ITEMS[REGULARS[chair][2]] | Gear.ITEMS.Pants | Gear.ITEMS.Shoes)
	_act(0.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_elapsed += delta
	# Stagger distant poses. Always update the same frame as the glass.
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_squared_to(global_position) > 31.0:
		if floori((_clock + _elapsed) * 24.0) == floori(_clock * 24.0):
			return
	_clock += _elapsed
	_act(_elapsed)
	_elapsed = 0.0


func _act(delta: float) -> void:
	var phase := _clock * (1.21 + 0.055 * chair)
	var t := fmod(_clock, 12.5 + 0.44 * chair)
	var sip := Pose.sip_weight(t)
	var speaking := smoothstep(4.0, 5.3, t) * (1.0 - smoothstep(7.7, 9.0, t))
	var nod := speaking * sin(phase * 2.8)
	var point := speaking * (0.62 - 0.32 * cos(phase * 1.77))
	var turn := 0.32 * sin(phase * 0.25)
	if chair == 5 or chair == 7:
		turn += (0.29 if chair == 5 else -0.29) * (1.0 - speaking)
	var lean := (0.23 + 0.46 * speaking + 0.13 * nod) * (1.0 - sip)
	Pose.sit(self, delta, phase, turn * (1.0 - sip), lean, point, sip)
	Pose.hold(self, mug, true, t, true)
	human.set_focus(-0.49 * speaking + 0.15 * nod)
