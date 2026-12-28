extends Node3D
## A repeatable 60 Hz preview. No gameplay damage, input map or AI changes.
const Model := preload("res://player/class_model.gd")
const Loaded := preload("res://tools/combat_lab/loaded_swing.gd")
const Guard := preload("res://tools/combat_lab/parry_pose.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const G := preload("res://inventory/gear.gd").ITEMS
const ParryPanel := preload("res://tools/combat_lab/parry_panel.gd")
const STEP := 1.0 / 60.0
const ARRIVAL := 70
const START := ARRIVAL - 16
const TOTAL := 142
const STAGGER_FRAMES := 30
const KICK_OPEN := 6
const KICK_CLOSE := 16
const AXE_PATH := [[0, 0.0], [15, 0.0], [38, 0.17], [54, 0.29], [64, 0.389],
	[70, 0.439], [76, 0.489], [88, 0.556], [119, 0.84], [138, 0.915], [142, 0.915]]
const SWORD_PATH := [[0, 0.0], [18, 0.0], [46, 0.17], [55, 0.23], [64, 0.323],
	[70, 0.395], [78, 0.495], [89, 0.59], [118, 0.84], [138, 0.96], [142, 0.96]]
const Slash := preload("res://tools/combat_lab/braced_slash.gd")
@onready var camera: Camera3D = $Camera
var defender := Model.new("Warrior")
var attacker := Model.new("Warrior")
var guard := Guard.new()
var panel := ParryPanel.new()
var sword := false
var automatic := true
var playing := true
var tick := 0
var input_tick := -1
var contact := -1
var kick_at := -1
var _queued := false
var _origin_z: float
var separation := INF
var marker := MeshInstance3D.new()
var _yaw := -1.18
var _pitch := 0.18
var _range := 6.65
var _credit := 0.0
var _stop := 0
var _shaft_point: Vector3
var _blade_point: Vector3
var _caught_grip: Transform3D
var _caught_spacing: float
var _caught_slide: float
var _chest: Quaternion
var _head: Quaternion
var _hips: Quaternion
var _shift: Vector3
var _drop: float
var _stride: float
var _lead: float


func _ready() -> void:
	get_window().title = "Combat Lab | Great axe | Front kick"
	defender.overhead = guard
	add_child(defender)
	defender.human.wear(G.Greataxe | G.Shirt | G.Pants | G.Shoes | G.Gloves)
	attacker.rotation.y = PI
	attacker.overhead = Loaded.new(preload("res://tools/combat_lab/offset.glb"))
	attacker.overhead.style = Loaded.Style.END_GRIP
	add_child(attacker)
	var dot := SphereMesh.new()
	dot.radius = 0.037
	dot.height = 0.074
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffce79")
	dot.material = glow
	marker.mesh = dot
	add_child(marker)
	add_child(panel)
	panel.setup(self)
	_camera()
	select(false)


func select(use_sword: bool) -> void:
	sword = use_sword
	var weapon: int = G.Greatsword if sword else G.Greataxe
	attacker.human.wear(weapon | G.IronChain | G.ChainHelm | G.ChainPants | G.ChainBoots | G.ChainGloves)
	_origin_z = -2.32 if sword else -2.18
	attacker.position.z = _origin_z
	attacker.human.fixed_grip_roll = Vector2.ZERO
	_swing(0.0)
	var rig: Skeleton3D = attacker.human.skeleton
	_lead = rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin.z + attacker.human.position.z / attacker.human.scale.z
	# Sample the actual blade on the mounted rig once. The defender
	# never chases the weapon or switches angle after committing.
	var before := _sample(ARRIVAL - 1)
	var point := _sample(ARRIVAL)
	var after := _sample(ARRIVAL + 1)
	guard.aim(before, point, after)
	restart()


func _progress(frame: int) -> float:
	return maxf(0.0, Slash._sample(SWORD_PATH if sword else AXE_PATH, frame * 0.01))


func _sample(frame: int) -> Vector3:
	_swing(_progress(frame))
	var edge := Vector3(0, 1.10, 0) if sword else Vector3(0.317, 0.91, 0)
	return attacker.human.weapon.global_transform * edge


func _swing(progress: float, delta := 0.0) -> void:
	attacker.animate_motion(0, delta, false, false, progress, false,
			Blade.Move.LEFT if sword else Blade.Move.OVERHEAD)


func duration() -> int:
	return TOTAL + 22 if guard.style == Guard.Style.KICK else TOTAL


func queue_kick() -> void:
	if guard.style == Guard.Style.KICK and input_tick >= 0 and tick < ARRIVAL + KICK_CLOSE:
		_queued = true


func restart() -> void:
	kick_at = -1
	_queued = false
	guard.kick.reset(-_origin_z)
	defender.position = Vector3.ZERO
	attacker.position.z = _origin_z
	tick = 0
	contact = -1
	input_tick = -1
	separation = INF
	_stop = 0
	_credit = 0.0
	marker.hide()
	attacker._breath_phase = 0.0
	defender._breath_phase = 0.0
	_swing(0.0)
	_defend(0.0)
	panel.refresh(self)


func in_window(frame: int) -> bool:
	return frame >= ARRIVAL - Guard.END and frame <= ARRIVAL - Guard.ACTIVE


func parry() -> void:
	if input_tick < 0 and tick <= ARRIVAL + 1:
		input_tick = tick
		guard.arrival = clampi(ARRIVAL - tick, Guard.ACTIVE, Guard.END)


func _defend(delta: float) -> void:
	guard.clock = mini(tick, duration() - tick)
	defender.position.x = 0.0
	defender.position.z = 0.0
	guard.age = tick - input_tick if input_tick >= 0 else -1
	guard.recoil = tick - contact if contact >= 0 else -1
	defender.animate_motion(0, delta, false, false, 0.0, false, Blade.Move.OVERHEAD)
	guard.plant_right(defender.human.skeleton)
	if guard.kick.frame >= 0:
		guard.kick.step_in(defender)


func advance() -> void:
	if tick >= duration():
		restart()
		return
	tick += 1
	if automatic and tick == START:
		parry()
	if guard.style == Guard.Style.KICK and contact >= 0 and tick - contact >= KICK_OPEN:
		if kick_at < 0 and (automatic or _queued):
			kick_at = tick
		if kick_at >= 0:
			guard.kick.frame = tick - kick_at
	attacker.position.z = _origin_z
	var old_bar := defender.human.weapon.global_transform
	var old_blade := attacker.human.weapon.global_transform
	_defend(STEP)
	if contact >= 0:
		_deflect(tick - contact)
		marker.visible = tick - contact <= _guide_frames()
		if guard.kick.frame > 2:
			guard.kick.clear_weapon(attacker)
		if guard.kick.touches(defender, attacker):
			guard.kick.impact = tick
			_stop = 2
		if guard.kick.impact >= 0:
			guard.kick.push_back(attacker, tick - guard.kick.impact)
		if guard.style == Guard.Style.KICK and not sword:
			guard.kick.steady_arms(attacker.human.skeleton)
	else:
		_swing(_progress(tick), STEP)
		if in_window(input_tick) and guard.age >= Guard.ACTIVE and guard.age <= Guard.END:
			_intercept(old_bar, old_blade)
	panel.refresh(self)


# Check the clear shaft between the fists against the moving blade.
# Subdivide the sweep so even a fast edge cannot skip over the shaft.
func _intercept(previous: Transform3D, incoming: Transform3D) -> void:
	var bar := defender.human.weapon.global_transform
	var blade := attacker.human.weapon.global_transform
	var tip := Vector3.UP * 1.57
	var count := maxi(1, ceili(((incoming * tip).distance_to(blade * tip)
			+ previous.origin.distance_to(bar.origin)) / 0.018))
	for i in count:
		var t := float(i + 1) / count
		var haft := previous.interpolate_with(bar, t)
		var edge := incoming.interpolate_with(blade, t)
		var a := haft * (Vector3.UP * (Guard.CENTRE - 0.24))
		var b := haft * (Vector3.UP * (Guard.CENTRE + 0.24))
		var c := edge * (Vector3.UP * 0.18 if sword else Vector3(-0.317, 0.91, 0))
		var d := edge * (tip if sword else Vector3(0.317, 0.91, 0))
		var pair := Geometry3D.get_closest_points_between_segments(a, b, c, d)
		var gap := pair[0].distance_to(pair[1])
		separation = minf(separation, gap)
		if gap <= 0.054:
			contact = tick
			var caught_pose := lerpf(_progress(tick - 1), _progress(tick), t)
			_swing(caught_pose)
			_capture()
			_shaft_point = bar.affine_inverse() * pair[0]
			_blade_point = attacker.human.weapon.global_transform.affine_inverse() * pair[1]
			marker.global_position = pair[0].lerp(pair[1], 0.5)
			marker.show()
			_stop = 1 if guard.sweeping else 4
			return


func _capture() -> void:
	var human := attacker.human
	var rig: Skeleton3D = human.skeleton
	_caught_grip = human.main_target
	_caught_spacing = human.spacing
	_caught_slide = human.grip_slide
	_chest = attacker.torso.quaternion
	_head = attacker.head.quaternion
	_hips = human.get_node("Hips").quaternion
	_shift = human.position
	_drop = -attacker.position.y / human.scale.y
	_stride = rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin.z + _shift.z / human.scale.z - _lead


func stagger_remaining() -> int:
	if not guard.simple or contact < 0:
		return 0
	return maxi(0, STAGGER_FRAMES - (tick - contact))


func _deflect(age: int) -> void:
	# Leave the attacker's feet committed. Carry the blade out to the
	# defender's left, then let the attacker pull it back into guard.
	var human := attacker.human
	var hips: Node3D = human.get_node("Hips")
	var beat := 1.0 - pow(1.0 - minf(1.0, age / 13.0), 2)
	if guard.sweeping:
		var guide := 0.19 if sword else 0.32
		beat = guide * smoothstep(0, 7, age) + (1.0 - guide) * smoothstep(4, 16, age)
	var recover := smoothstep(19 if guard.downward else 13, 48, age)
	if guard.simple:
		recover = smoothstep(15, STAGGER_FRAMES + 9, age)
	_swing(0.0, STEP)
	if recover >= 1.0:
		return
	var target := _caught_grip
	var deflection := Vector3(0.21, -0.60, 0.09)
	var shift := Vector3(0.16, 0.10, 0.09)
	if guard.downward:
		deflection = Vector3(-0.20, -0.33, 0.04) if sword else Vector3(-0.84, -0.58, 0.18)
		shift = Vector3(0.18, -0.14, 0.08)
	elif guard.simple:
		deflection = Vector3(0.13, -0.53, 0.04)
		shift = Vector3(0.11, 0.05, 0.06)
	target.basis = Basis.from_euler(deflection * beat) * target.basis
	target.origin += shift * beat
	human.main_target = target.interpolate_with(human.main_target, recover)
	human.spacing = lerpf(_caught_spacing, human.spacing, recover)
	human.grip_slide = lerpf(_caught_slide, human.grip_slide, recover)
	var turn := Quaternion.from_euler(Vector3(-0.23 if guard.downward else 0.18, -0.32, 0.0) * beat)
	attacker.torso.quaternion = (turn * _chest).slerp(attacker.torso.quaternion, recover)
	attacker.head.quaternion = _head.slerp(attacker.head.quaternion, recover)
	hips.quaternion = _hips.slerp(hips.quaternion, recover)
	human.position = _shift.lerp(human.position, recover)
	var drop := lerpf(_drop, -attacker.position.y / human.scale.y, recover)
	var gather := smoothstep(18, 38, age)
	if guard.simple:
		# The weapon goes first. The shoulders recoil, then the knees
		# take the weight as the attacker pulls the lead foot back.
		var recoil := smoothstep(3, 12, age) * (1.0 - smoothstep(13, 26, age))
		var catch := smoothstep(5, 17, age) * (1.0 - smoothstep(18, STAGGER_FRAMES, age))
		human.position += Vector3(0.05, 0.0, 0.14) * catch
		drop += (0.085 if sword else 0.045) * catch
		hips.rotate_y(-0.14 * catch)
		attacker.torso.quaternion = Quaternion.from_euler(Vector3(0.20, -0.08, -0.17) * recoil) * attacker.torso.quaternion
		attacker.head.rotate_x(-0.14 * recoil)
		gather = smoothstep(9, 25, age)
	human.apply_pose()
	var stance := Guard.Footwork.stance_for(human.equipment)
	var foot_step := Vector3(drop - stance.z, absf(_stride) * 0.42 * sin(PI * gather), _stride * (1.0 - gather))
	attacker.position.y = human.plant_feet(1.0, 1.0, 0.0, foot_step)
	human.shape_knees()
	human.fit_weapon()
	if guard.sweeping and age < (17 if guard.downward else 10):
		_guide_blade(age)


func _guide_frames() -> int:
	if guard.downward:
		return 8
	return 5 if guard.sweeping else 2


func _guide_blade(age: int) -> void:
	# Keep the edge riding the moving shaft before it slips free. Move
	# the grip target and re-solve the arms so neither hand leaves the hilt.
	var human := attacker.human
	var haft := defender.human.weapon.global_transform
	var point := haft * _shaft_point
	if guard.downward:
		point += haft.basis.y * (0.12 if sword else 0.09) * smoothstep(3, 12, age)
	var blade := human.weapon.global_transform
	var edge := blade * _blade_point
	# The sword can slide along its length. Carry the axe at its edge.
	if sword:
		edge = Geometry3D.get_closest_point_to_segment(point, blade * Vector3(0, 0.18, 0), blade * Vector3(0, 1.57, 0))
	var normal := Vector3(-cos(guard.angle), sin(guard.angle), 0.0)
	var release := smoothstep(6, 17, age) if guard.downward else smoothstep(5, 10, age)
	var offset := 0.035
	if guard.downward and not sword:
		# The extended grip reaches its limit as the shaft moves away.
		offset *= 1.0 - smoothstep(0, 8, age)
	var correction := (point + normal * offset - edge) * (1.0 - release)
	var basis := human.skeleton.global_basis
	if sword or guard.downward:
		# With extended arms, redirect the tip by turning the hilt.
		var lever := edge - blade.origin
		var rotation := Quaternion(lever.normalized(), (lever + correction).normalized())
		if guard.downward:
			human.main_target.origin += basis.inverse() * (lever + correction - rotation * lever)
		var axes := basis.orthonormalized()
		human.main_target.basis = axes.inverse() * Basis(rotation) * axes * human.main_target.basis
	else:
		human.main_target.origin += basis.inverse() * correction
	Guard.Grip.fit(human, human.main_target, false, human.spacing)
	human.fit_weapon()
	marker.global_position = point


func _camera() -> void:
	var centre := Vector3(0, 1.064, -1.02)
	camera.position = centre + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _range
	camera.look_at(centre)


func _physics_process(delta: float) -> void:
	if not playing:
		return
	_credit += delta * panel.speed.value
	while _credit + 0.000001 >= STEP:
		_credit -= STEP
		if _stop > 0:
			_stop -= 1
		else:
			advance()


func toggle_sweep() -> void:
	guard.style = (guard.style + 1) % Guard.Style.size()
	restart()


func toggle_mode() -> void:
	automatic = not automatic
	restart()


func manual() -> void:
	if automatic:
		automatic = false
		if input_tick >= 0:
			restart()
			return
	parry()
	panel.refresh(self)


func toggle() -> void:
	playing = not playing
	panel.refresh(self)


func step() -> void:
	playing = false
	_stop = 0
	advance()


func leave() -> void:
	get_tree().change_scene_to_file("res://tools/combat_lab/preview_stage.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw -= event.relative.x * 0.008
		_pitch = clampf(_pitch + event.relative.y * 0.006, 0.03, 1.35)
		_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT and Input.is_key_pressed(KEY_D):
			manual()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_range = clampf(_range + (-0.35 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.35), 3.2, 10.0)
			_camera()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if Input.is_action_pressed("move_right"):
					manual()
				else:
					toggle()
			KEY_RIGHT: step()
			KEY_1: select(false)
			KEY_2: select(true)
			KEY_M: toggle_mode()
			KEY_C: toggle_sweep()
			KEY_F: manual()
			KEY_Q: queue_kick()
			KEY_R: restart()
			KEY_Y: leave()
