extends "res://enemies/imp_actor.gd"
## Find an open firing lane. The final quarter-second of the aim is committed,
## giving the player a chance to move clear before the physical shot arrives.

signal fired(bolt: MeshInstance3D)

const Bolt := preload("res://enemies/warband/bolt.gd")
const SNAP := preload("res://assets/audio/combat/attack_woosh_in_air_14.ogg")
const COCK := preload("res://assets/audio/havens/ratchet.ogg")
const SHOT_LOCK := 0.26
const KEEP_OUT := 3.65
const RETREAT_TIME := 1.15
const MUZZLE := Vector3(0, 0.42, 0.146)
const NOTCH := -0.015

static var _cord: CylinderMesh
static var _flash: QuadMesh
var _string: Array[MeshInstance3D] = []
var _mount: BoneAttachment3D
var _glint: MeshInstance3D
var _bolt: Bolt
var _aim := Vector3.ZERO
var _retreat_left := RETREAT_TIME
var _side := 1.0


func _init() -> void:
	weapon_type = Ragdoll.Weapon.CROSSBOW
	strike_clip = &"Shoot"


func _ready() -> void:
	super()
	_mount = BoneAttachment3D.new()
	_mount.name = "Bowstring"
	rig.add_child(_mount)
	_mount.bone_idx = rig.find_bone(&"Hatchet")
	if not _flash:
		_flash = QuadMesh.new()
		var spark := ShaderMaterial.new()
		spark.shader = preload("res://enemies/warband/glint.gdshader")
		_flash.material = spark
	_glint = MeshInstance3D.new()
	_glint.mesh = _flash
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.position = MUZZLE + Vector3.UP * 0.08
	_glint.hide()
	_mount.add_child(_glint)
	if not _cord:
		_cord = CylinderMesh.new()
		_cord.radial_segments = 5
		_cord.top_radius = 0.004
		_cord.bottom_radius = 0.004
		_cord.height = 1.0
		var wax := StandardMaterial3D.new()
		wax.albedo_color = Color("edd4a1")
		_cord.material = wax
	for i in 2:
		var half := MeshInstance3D.new()
		half.mesh = _cord
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mount.add_child(half)
		_string.append(half)
	_draw_string(NOTCH)
	_load_bolt()


func combat_hint() -> String:
	if state == State.SWING:
		return "Aim locked" if elapsed >= windup - SHOT_LOCK else "Aiming"
	if state == State.RECOVER:
		return "Reloading"
	return super()


func _draw_string(pinch: float) -> void:
	var center := Vector3(0, pinch, MUZZLE.z)
	for i in 2:
		var tip := Vector3(0.436 if i == 0 else -0.436, 0.115, MUZZLE.z)
		var orientation := Basis(Quaternion(Vector3.UP, center.direction_to(tip)))
		orientation.y *= center.distance_to(tip)
		_string[i].transform = Transform3D(orientation, center.lerp(tip, 0.5))


func _load_bolt() -> void:
	_bolt = Bolt.new()
	_mount.add_child(_bolt)
	_bolt.position = MUZZLE


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	match state:
		State.CHASE:
			var direction := offset.normalized()
			rotation.y = atan2(-offset.x, -offset.z)
			if distance > attack_distance:
				velocity = direction * chase_speed
			elif distance < KEEP_OUT and _retreat_left > 0.0 and _can_retreat(-direction):
				velocity = -direction * chase_speed * 0.78
				_retreat_left -= delta
			elif not _clear_line(global_position + Vector3.UP * 0.88, _chest(), target):
				var side := global_basis.x * _side
				if _can_retreat(side):
					velocity = side * chase_speed
					rotation.y = atan2(-side.x, -side.z)
				else:
					_side *= -1.0
			else:
				state = State.SWING
				elapsed = 0.0
				_aim = _chest()
		State.SWING:
			if elapsed < windup - SHOT_LOCK:
				rotation.y = atan2(-offset.x, -offset.z)
				_aim = _chest()
			if elapsed >= windup - 0.00001:
				_fire()
				state = State.RECOVER
				elapsed = 0.0
				_retreat_left = RETREAT_TIME
		State.RECOVER:
			_draw_string(lerpf(0.268, NOTCH, smoothstep(0.76, 1.24, elapsed)))
			if not _bolt and elapsed >= 1.24:
				_load_bolt()
				$Action.stream = COCK
				$Action.pitch_scale = 1.85
				$Action.play()
			super(delta, offset, distance)
		_:
			super(delta, offset, distance)


func _animate(delta: float) -> void:
	_glint.visible = state == State.SWING and elapsed >= windup - SHOT_LOCK
	if _glint.visible:
		var delay := clampf((windup - elapsed) / SHOT_LOCK, 0.0, 1.0)
		_glint.scale = Vector3.ONE * (0.25 + 0.46 * sin(delay * PI * 0.87))
	if not _bolt and state != State.RECOVER:
		# A sweep or disengagement may have interrupted the reload.
		_draw_string(NOTCH)
		_load_bolt()
	super(delta)


func _die(impulse: Vector3) -> void:
	_glint.hide()
	super(impulse)


func _chest() -> Vector3:
	return target.global_position + Vector3.UP * 1.02


func _fire() -> void:
	var projectile := _bolt
	_bolt = null
	_draw_string(0.268)
	$Action.stream = SNAP
	$Action.pitch_scale = 1.6
	$Action.play()
	projectile.launch(self, weapon_frame() * MUZZLE, _aim)
	projectile.strike.connect(strike.emit)
	fired.emit(projectile)
