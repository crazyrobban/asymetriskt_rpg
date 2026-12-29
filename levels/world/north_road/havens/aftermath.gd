extends Node3D
## Static casualties use one material per district. Dressing the scene does
## not spawn combat encounters or register any pickups or network entities.

const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const Crow := preload("res://levels/world/north_road/havens/crow.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const VIGIL := preload("res://assets/havens/vigil.res")
const B := preload("res://levels/world/north_road/havens/buildings.gd")
const VETERAN := preload("res://assets/havens/veteran.res")
const WATCH := preload("res://assets/havens/watchman.res")
const LEVY := preload("res://assets/havens/levy.res")
const OUTRIDER := preload("res://assets/havens/outrider.res")
const SHROUD := preload("res://assets/havens/shroud.res")
const BIER := preload("res://assets/havens/bier.res")
const FALLEN := preload("res://assets/havens/fallen.tres")
# Samples on the outer fabric at beak height in each posed mesh. The mark
# travels with its owner on both street plans. A second perch is the actual
# rail, stake or gravestone the crow lands on if a player approaches.
const CONTACTS := {
	VETERAN: Vector2(-0.219, 0.608), WATCH: Vector2(0.354, 0.39),
	LEVY: Vector2(-0.193, -0.27), OUTRIDER: Vector2(0.246, 0.39),
}

var q: Quarter
var bodies: Array[MeshInstance3D] = []
var birds: Array[Crow] = []
var _cloth := FALLEN.duplicate() as ShaderMaterial
var _contact := ShaderMaterial.new()


func _init(site: Quarter) -> void:
	name = "Aftermath"
	q = site
	_contact.shader = preload("res://assets/havens/ground_contact.gdshader")
	_contact.set_shader_parameter("patina", preload("res://levels/world/weathering.tres"))
	q.add_child(self)


func _ready() -> void:
	get_node("/root/Preferences").applied.connect(_settings)
	_settings()


func _settings() -> void:
	var visible_blood: bool = get_node("/root/Preferences").values.gore
	_cloth.set_shader_parameter("stains", visible_blood)
	_contact.set_shader_parameter("stains", visible_blood)


func _body(parent: Node3D, model: ArrayMesh, p: Vector3, yaw := 0.0) -> MeshInstance3D:
	var figure := B.detail(parent, model, "Shroud" if model == SHROUD else "Fallen", p, yaw, 56.0)
	if model != SHROUD:
		figure.material_override = _cloth
	figure.lod_bias = 0.37
	bodies.append(figure)
	return figure


func cart(x: float, z: float, yaw: float, load_id: int) -> MeshInstance3D:
	var wagon := B.cart(q, x, z, yaw)
	# Bolt a watch light to the end rail, clear of the two outer perches.
	var post := B.detail(wagon, VIGIL, "Vigil", Vector3.ZERO, 180.0 if load_id%2 else 0.0, 62.0)
	Embers.lamp(post, Vector3(0, 1.599, -1.134), 4.65, 1.27, Color("ffc483"))
	# Body below the rails and two linen bundles support the top layer.
	# Leave the head at the low end in clear view.
	var bottom := SHROUD
	_body(wagon, SHROUD, Vector3(-0.58, 0.728, -0.31), 178.0)
	_body(wagon, SHROUD, Vector3(0.58, 0.728, 0.3), -2.0)
	_body(wagon, bottom, Vector3(0, 0.733, 0.052))
	var top := VETERAN if load_id%3 == 0 else WATCH
	_body(wagon, top, Vector3(-0.371, 0.998, -0.408), 179.0)
	var other := SHROUD if load_id%2 else VETERAN
	_body(wagon, other, Vector3(0.446, 1.031, 0.401), 1.0)
	return wagon


func litter(x: float, z: float, yaw: float, model := SHROUD) -> MeshInstance3D:
	var bier := B.plot(q, BIER, x, z, yaw, 62.0)
	_body(bier, model, Vector3.UP*0.285)
	return bier


func roadside(model: ArrayMesh, x: float, z: float, yaw: float,
		lookout: Node3D = null, landing := Vector3.ZERO) -> MeshInstance3D:
	var figure := _body(self, model, q.point(x, z, 0.003), yaw*q.side)
	var patch := MeshInstance3D.new()
	patch.name = "Shadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.43, 2.71)
	patch.mesh = plane
	patch.material_override = _contact
	patch.position.y = 0.013
	patch.visibility_range_end = 48
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.add_child(patch)
	if lookout:
		var spot: Vector2 = CONTACTS[model]
		var beak := Vector3(spot.x, Crow.low_point().y, spot.y)
		var orientation := Basis(Vector3.UP, -signf(spot.x)*PI/2)
		var feet := Transform3D(orientation, beak - orientation*Crow.low_point())
		# Construction can run while the terrain is still detached.
		var target := figure.transform.affine_inverse() * (lookout.transform * landing)
		var bird := Crow.new(q.rng.randf_range(0, 75.0), feet.affine_inverse()*target)
		bird.transform = feet
		figure.add_child(bird)
		birds.append(bird)
	return figure
