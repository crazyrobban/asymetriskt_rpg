extends Node3D
## A perch is the origin of the feet. Carrion birds retreat when approached.
## Roof birds can cross the street between two ridges on the same clock as
## the people below. Flight and peck both run in the first perch's space.

const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const FINISH := preload("res://assets/tavern/finish.tres")
const ANKLE := Vector3(0, 0.095, -0.029)
const NECK := Vector3(0, 0.294, 0.105)
const TIP := Vector3(0, -0.034, 0.158)
const FLIGHT := 1.64

var body: MeshInstance3D
var head: MeshInstance3D
var feet: MeshInstance3D
var wings: Array[MeshInstance3D] = []
var belfry := -1
var feeding := false
var crossing := false
var refuge := Vector3.ZERO
var peck := 0.0
var _bird := Node3D.new()
var _time := 0.0
var _phase := 0.0
var _span := 0.0
var _flight := FLIGHT
var _perched := 0.0
var _delay := 0.0
var _travel := 0.0
var _away := false
var _wait := 0.0
var _calling := -5.0
var _frequency := 1.0


func _init(phase: float, roost := Vector3.ZERO, between_roofs := false, steeple := -1) -> void:
	_time = phase
	_phase = phase
	_frequency = 0.94 + fposmod(phase * 2.71, 0.13)
	feeding = not between_roofs and not roost.is_zero_approx()
	crossing = between_roofs
	belfry = steeple
	refuge = roost
	name = "FeedingCrow" if feeding else "PerchedCrow"
	if crossing:
		name = "RovingCrow"
		_span = 15.0 + fposmod(phase * 2.45, 13.0)
		_flight = 0.54 + refuge.length() / 8.95
	if belfry >= 0:
		name = "BelfryCrow"
		_bird.rotation.y = -PI/2 if belfry == 0 else PI/2
	_bird.name = "Crow"
	add_child(_bird)
	feet = _part(_bird, "Talons", preload("res://assets/havens/crow_feet.res"))
	body = _part(_bird, "Feathers", preload("res://assets/havens/crow_body.res"))
	head = _part(body, "Head", preload("res://assets/havens/crow_face.res"))
	head.position = NECK
	if feeding or crossing or belfry >= 0:
		for side in [-1, 1]:
			var wing := _part(body, "Wing", preload("res://assets/havens/crow_wing.res"))
			wing.position = Vector3(0.059 * side, 0.23, 0.042)
			wing.scale.x = side
			wing.hide()
			wings.append(wing)
	_rest()


func _part(parent: Node3D, label: String, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = FINISH
	part.visibility_range_end = 72.0
	part.lod_bias = 0.43
	if label == "Talons" or (not feeding and label != "Feathers"):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part, true)
	return part


func _ready() -> void:
	add_to_group("sanctuary_crows")


func advance(now: float, delta: float, local: Vector3, guests: PackedVector3Array) -> void:
	var distance := global_position.distance_squared_to(local)
	if distance > 102.0 * 102.0:
		return
	var before := _time
	_time = _phase + now * _frequency
	if not feeding and distance < 35.0*35.0 and _time - before < 0.35 \
			and floori(before/79.0) < floori(_time/79.0):
		Sounds.cue(_bird, Sounds.CROW, Vector3.UP*0.31, -12.0, 36, _frequency)
		_calling = _time
	_delay -= delta
	if _delay > 0.0 and not is_flying():
		return
	_delay = 0.0 if distance < 225.0 else (0.05 if distance < 900.0 else 0.16)
	var taking_off := not is_flying()
	if feeding:
		for guest in guests:
			distance = minf(distance, global_position.distance_squared_to(guest))
		_retreat(distance, delta)
	elif crossing:
		_cross()
	elif belfry >= 0:
		# The knell startles a little flock, one bird after another.
		var since := fposmod(now-Sounds.FIRST, Sounds.TOLL)
		_travel = clampf((since - 0.14 - belfry*0.367) / (7.4 + belfry*0.64), 0.0, 1.0)
	if is_flying():
		if taking_off and distance < 20.0*20.0:
			Sounds.cue(_bird, Sounds.WINGS, ANKLE, -12.0, 16.0, _frequency)
		_fly()
		return
	if feeding or crossing or belfry >= 0:
		_bird.position = refuge * _travel
		_bird.rotation = Vector3.ZERO
		var face := PI * _travel
		if crossing:
			# Settle on both feet before turning to look back across the road.
			face = lerp_angle(PI - face, face, smoothstep(0.66, 1.18, _perched))
		if belfry >= 0:
			face = -PI/2 if belfry == 0 else PI/2
		_bird.rotation.y = face
		feet.transform = Transform3D.IDENTITY
		for wing in wings:
			wing.hide()
	_rest()


func _retreat(distance: float, delta: float) -> void:
	# A visitor staying near a body holds the crow on its lookout.
	if distance < 2.55 * 2.55:
		_away = true
		_wait = _time + 3.75
	elif _time > _wait and distance > 4.7 * 4.7:
		_away = false
	_travel = move_toward(_travel, 1.0 if _away else 0.0, delta / FLIGHT)


func _cross() -> void:
	var time := fposmod(_time, 2.0 * _span)
	_away = time < _span
	var leg := fposmod(time, _span)
	_perched = leg - _flight
	var progress := minf(leg / _flight, 1.0)
	# A short acceleration from rest, then glide and flare over the ridge.
	var along := lerpf(progress, smoothstep(0.0, 1.0, progress), 0.49)
	_travel = along if _away else 1.0 - along


func is_flying() -> bool:
	return _travel > 0.0 and _travel < 1.0


func _fly() -> void:
	peck = 0.0
	var t := _travel
	var bank := sin(PI * t)
	var offset := Vector3(refuge.z, 0, -refuge.x).normalized() * 0.36
	var height := clampf(refuge.length()*0.22, 3.65, 8.32) if crossing else 1.85
	_bird.position = refuge * t + (Vector3.UP * height + offset) * bank
	var yaw := atan2(refuge.x, refuge.z) + (0.0 if _away else PI)
	var lift := sin(_time * 27.0)
	var course := smoothstep(0.0, 0.19, t) * (1.0 - smoothstep(0.82, 1.0, t))
	if belfry >= 0:
		_circle(t, course)
		lift = lerpf(lift, 0.12, smoothstep(0.25, 0.56, sin(TAU*t*2.0)) * course)
	elif crossing:
		lift = lerpf(lift, 0.06, smoothstep(0.21, 0.38, t)*(1.0 - smoothstep(0.58, 0.73, t)))
		_bird.rotation.y = yaw
	else:
		_bird.rotation.y = lerp_angle(0.0 if t < 0.5 else PI, yaw, course)
	# Draw the talons up and back about the hock, keeping the leg attached.
	var tuck := smoothstep(0.0, 0.75, bank)
	feet.basis = Basis(Vector3.RIGHT, 1.34*tuck) * Basis.from_scale(Vector3(1, 1.0-0.24*tuck, 1))
	feet.position = ANKLE - feet.basis * ANKLE
	var slope := -0.29 * cos(PI*t) * (1 if _away else -1) if crossing else 0.0
	body.rotation = Vector3(bank * (0.39 + slope + 0.1 * lift), 0.0, 0.17 * bank)
	body.position = ANKLE - body.basis * ANKLE
	head.rotation = Vector3(-body.rotation.x - 0.12, 0, 0)
	for i in 2:
		var s := -1 if i == 0 else 1
		var wing := wings[i]
		wing.show()
		wing.basis = Basis(Vector3.UP, s * (1.34 - 1.2 * course)) \
				* Basis(Vector3.BACK, s * (0.16 + 0.99 * lift)) * Basis.from_scale(Vector3(s, 1, 1))


func _rest() -> void:
	var t := _time
	var scan := tanh(sin(t * 2.18 - 0.6) * 5.2) * 0.67 + 0.43 * sin(1.37*t)
	var tilt := 0.17 * sin(t * 3.36)
	if t - _calling < 1.72:
		tilt -= 0.3*maxf(0.0, sin((t - _calling)*10.33))
	peck = 0.0
	if feeding and _travel == 0.0:
		# Two quick jabs and a slower tug followed by a wary look up.
		var part := fmod(t, 4.35)
		for hit: float in [0.36, 0.99, 2.03]:
			var pull := 0.49 if hit > 2.0 else 0.22
			peck = maxf(peck, smoothstep(hit - 0.17, hit, part) * (1.0 - smoothstep(hit + 0.048, hit + pull, part)))
	var idle := 1.0 - peck
	var dip := 0.048 + sin(t*2.14)*0.021
	body.rotation = Vector3(lerpf(dip, 0.365, peck), 0.07*scan*idle, 0.016*sin(t*3.13)*idle)
	body.position = ANKLE - body.basis * ANKLE
	head.rotation = Vector3(lerpf(tilt, 0.72, peck), scan * idle, 0.18 * sin(1.7*t) * idle)


func _circle(t: float, course: float) -> void:
	# Leave tangent to the ridge. Climb, wheel over the street and return
	# to the same foothold without crossing the spire behind the birds.
	var sign_value := -1 if belfry == 0 else 1
	var angle := TAU*lerpf(t, smoothstep(0.0, 1.0, t), 0.43)
	var radius := 8.91 + 1.53*belfry
	var rise := 3.31 + belfry*1.27
	_bird.position = Vector3(sign_value*radius*sin(angle), rise*sin(PI*t), radius*(1.0-cos(angle)))
	_bird.rotation = Vector3(-0.24*cos(t*PI)*course, sign_value*(PI/2-angle), sign_value*0.54*course)


static func low_point() -> Vector3:
	var dip := Basis(Vector3.RIGHT, 0.365)
	var nod := Basis(Vector3.RIGHT, 0.72)
	return ANKLE + dip*(NECK - ANKLE + nod*TIP)
