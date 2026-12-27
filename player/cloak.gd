extends MeshInstance3D
## A tailored wool sheet simulated locally on each observer. Pin the
## shoulder seam to the final animated torso, then fit the weapon carrier.

const Sling := preload("res://player/armor/back_sling.gd")
const Weave := preload("res://player/armor/cloth_weave.gd")
const Contact := preload("res://player/armor/cloth_contact.gd")
const Livery := preload("res://player/armor/livery.gd")
const Gear := preload("res://inventory/gear.gd")
const Wind := preload("res://levels/world/wind.gd")
const FABRIC := preload("res://player/cloak.gdshader")
const COLS := Weave.COLS
const ROWS := Weave.ROWS
const COUNT := Weave.COUNT
const HEM := COUNT - 1 - COLS / 2
const STEP := 1.0 / 60.0

var points := PackedVector3Array()
var _velocity := PackedVector3Array()
var _start := PackedVector3Array()
var _normal := PackedVector3Array()
var _curve := PackedVector3Array()
var _last_frame: Transform3D
var _sim_frame: Transform3D
var _solved := PackedVector3Array()
var _pending := 0.0
var _rig: Skeleton3D
var _weave: Weave
var _contact: Contact
var _fabric := ShaderMaterial.new()
var _time := 0.0
var _gravity := Vector3.DOWN * 9.81
var _backed := false
var _roll := 0.0
var _floor := Plane(Vector3.UP, 0.04)
var _sling: Sling


func _init(rig: Skeleton3D, look: Dictionary) -> void:
	name = "Drape"
	_rig = rig
	var fit: float = look.fit / 100.0
	var fat: float = look.fat / 100.0
	var female: bool = look.gender == "Female"
	_weave = Weave.new(fit, fat, female)
	_contact = Contact.new(rig, fit, fat, female)
	points.resize(COUNT)
	_velocity.resize(COUNT)
	_start.resize(COUNT)
	_normal.resize(COUNT)
	_curve.resize(ROWS)
	var panel := PlaneMesh.new()
	panel.subdivide_width = (COLS - 1) * 6 - 1
	panel.subdivide_depth = (ROWS - 1) * 3 - 1
	mesh = panel
	custom_aabb = AABB(Vector3(-1.3, -0.2, -0.7), Vector3(2.6, 2.2, 2.4))
	_fabric.shader = FABRIC
	_fabric.set_shader_parameter("relief", preload("res://player/skin/relief.png"))
	material_override = _fabric
	cast_shadow = SHADOW_CASTING_SETTING_DOUBLE_SIDED
	Livery.dye(_fabric, Livery.PLAIN)
	reset()


func tailor(family: int, gear: int) -> void:
	if _sling:
		_sling.hide()
	_contact.hip_gear(Vector3.ZERO, Vector3.ZERO, 0.0)
	_backed = bool(gear & (Gear.HEAVY | Gear.ITEMS.Staff | Gear.SHIELDS))
	_contact.shield = bool(gear & Gear.SHIELDS)
	if not _backed:
		_contact.tension = 0.0
	if family == _contact.family:
		return
	_contact.family = family
	Livery.dye(_fabric, family)
	_contact.pose()
	for i in range(COLS, COUNT):
		points[i] = _contact.resolve(points[i], 0.04)
	_solved = points
	_fabric.set_shader_parameter("points", points)


func sling(mount: Transform3D, id: int, paired: bool, stow: float) -> void:
	# Catch the moving grip as it rounds the shoulder. Keep the straps
	# attached through the handoff, including a draw reversed mid-swing.
	var catch := 0.57 if id == Gear.ITEMS.Greatsword else 0.505
	if stow < catch:
		if _sling:
			_sling.hide()
		return
	if not _sling:
		_sling = Sling.new()
		add_child(_sling)
	_sling.show()
	var stand_off := _contact.torso.basis.z * 0.035
	var left := _rig.to_global(points[2] + stand_off)
	var right := _rig.to_global(points[COLS - 3] + stand_off)
	_sling.fit(mount, id, left, right, paired)


func avoid_sheath(transform: Transform3D, length: float, head := 0.0) -> void:
	var local := _rig.global_transform.affine_inverse() * transform
	var factors := local.basis.get_scale()
	var scale_factor := factors[factors.max_axis_index()]
	_contact.hip_gear(local * (Vector3.UP * 0.12), local * (Vector3.UP * length),
			0.09 * scale_factor, head * scale_factor)


func reset(floor_y := 0.04) -> void:
	_contact.pose()
	for i in COUNT:
		var rest := _weave.rest[i]
		var upper := smoothstep(0.96, 1.37, rest.y)
		var p := rest.lerp(_contact.torso * rest, upper)
		points[i] = _contact.resolve(p, floor_y) if i >= COLS else p
	_velocity.fill(Vector3.ZERO)
	_last_frame = _rig.global_transform
	_sim_frame = _last_frame
	_solved = points
	_pending = 0.0
	_fabric.set_shader_parameter("points", points)


func roll_clearance(stow: float) -> float:
	if _backed and stow > 0.5:
		return 0.34 if _contact.shield else 0.275
	return 0.15 if _contact.has_scabbard() else 0.04


func back_mount(socket: Vector3, angle: float, item: int, padding := 0.095) -> Transform3D:
	# Tilt a rigid support plane with the drape, pivoting at mid-back.
	# Work in metres so character proportions never stretch the weapon.
	var size := _rig.global_basis.get_scale()
	# Find the shallowest plane at the shoulder which clears the lower
	# cloth. A shield only spans the upper portion of the sheet.
	var pivot := Vector3.UP * 1.36 * size.y
	var edge := points[COLS / 2].z * size.z + 0.056
	var slope := _contact.rake * size.z / size.y
	var cutoff := 0.68 if _contact.shield else 0.0
	for point in points:
		if point.y > 1.16 or point.y < cutoff:
			continue
		var required := (point.z * size.z - edge) / (pivot.y - point.y * size.y)
		slope = maxf(slope, required)
	# During a deep tuck a long weapon needs to lie lengthwise along
	# the spine. Pivot at the strap instead of swinging its tip through
	# the floor as the character rolls over the opposite shoulder.
	var fold := _roll
	var pitch := lerpf(atan(minf(slope, 0.52)), PI * 0.5, fold)
	var tilt := Basis(Vector3.RIGHT, -pitch)
	var sword := item == Gear.ITEMS.Greatsword
	var reach := 0.49 if sword else (0.0 if _contact.shield else -0.20)
	socket.x *= 1.0 - fold
	angle = lerpf(angle, PI if sword else 0.0, fold)
	var depth := 0.0
	for point in points:
		if point.y >= cutoff:
			depth = maxf(depth, tilt.z.dot(point * size - pivot))
	var along := lerpf(socket.y * size.y - pivot.y, reach, fold)
	var offset := tilt * Vector3(socket.x * size.x, along, depth + padding)
	if fold < 0.5 and (sword or item == Gear.ITEMS.Staff):
		# Swing the tip uphill in the plane of the rack. Projecting the
		# floor into that plane also handles a short wearer on a slope.
		var n := tilt.inverse() * _floor.normal
		var span := 1.57 if sword else 0.82
		var range_y := span * maxf(0.001, Vector2(n.x, n.y).length())
		var height := _floor.distance_to(pivot + offset)
		if height < range_y:
			var required := atan2(n.x, n.y) + acos(clampf(height / range_y, -1.0, 1.0))
			var swing := (PI if sword else 0.0) - angle
			angle -= clampf(required - swing, 0.0, 0.52)
	return _rig.global_transform.orthonormalized() * Transform3D(
			tilt * Basis(Vector3.BACK, angle), pivot + offset)


func advance(delta: float, speed: float, floor_y: float, stow := 0.0,
		floor_axis := Vector3.UP, roll := 0.0) -> void:
	var frame := _rig.global_transform
	_contact.floor_axis = floor_axis
	_roll = roll
	# Weapon mounts use metre coordinates and cloth uses the scaled rig.
	var axis := floor_axis / frame.basis.get_scale()
	_floor = Plane(axis.normalized(), floor_y / axis.length())
	_gravity = frame.basis.orthonormalized().transposed() * Vector3.DOWN * 9.81
	_contact.tension = smoothstep(0.16, 0.6, stow) if _backed else 0.0
	# Don't inject a correction, respawn or frame stall as a huge impulse.
	if delta <= 0.0 or delta > 0.1 or frame.origin.distance_to(_last_frame.origin) > 1.5:
		reset(floor_y)
		return
	var before := _contact.torso
	_contact.pose(speed)
	# Solve at a fixed rate even on a variable-refresh display. Only the
	# completed steps feed back into the integrator. Between those steps
	# display a short prediction with the *current* shoulder pins.
	var air := frame.basis.inverse() * Wind.at(_rig) * 2.2
	_pending += delta
	points = _solved
	while _pending >= STEP - 0.0000001:
		_pending = maxf(0.0, _pending - STEP)
		var t := 1.0 - _pending / delta
		var pins := _contact.torso if t >= 1.0 else before.interpolate_with(_contact.torso, t)
		var body := frame if t >= 1.0 else _last_frame.interpolate_with(frame, t)
		var motion := _motion(body, STEP, speed)
		_sim_frame = body
		var relative := Vector3(motion.origin.x, 0, motion.origin.z) / STEP
		_step(pins, motion, air + relative.limit_length(7.5), floor_y)
	_solved = points
	_last_frame = frame
	if _pending > 0.0000001:
		_predict(_motion(frame, _pending, speed), floor_y)
	_fabric.set_shader_parameter("points", points)


func _motion(frame: Transform3D, dt: float, speed: float) -> Transform3D:
	var motion := frame.affine_inverse() * _sim_frame
	# An in-place preview has a stride but no forward translation.
	# Give its cloth the same inertia and air speed as a travelling rig.
	if Vector2(motion.origin.x, motion.origin.z).length() < 0.3 * dt:
		motion.origin.z = speed * dt / frame.basis.z.length()
	return motion


func _turn(motion: Transform3D, dt: float) -> Basis:
	var yaw := motion.basis.orthonormalized().get_euler().y
	return Basis(Vector3.UP, clampf(yaw * 0.64, -4.2 * dt, 4.2 * dt))


func _shift(motion: Transform3D, dt: float) -> Vector3:
	return motion.origin.limit_length(10.0 * dt) * Vector3(0.195, 0.10, 0.125)


func _predict(motion: Transform3D, floor_y: float) -> void:
	var turn := _turn(motion, _pending)
	var shift := _shift(motion, _pending)
	points = _solved.duplicate()
	for i in COLS:
		points[i] = _contact.torso * _weave.rest[i]
	for i in range(COLS, COUNT):
		var p := points[i]
		var upper := smoothstep(0.94, 1.42, _weave.rest[i].y)
		p = p.lerp(turn * p + shift, 1.0 - 0.68 * upper) + _velocity[i] * _pending
		points[i] = _finish(i, p, floor_y)


func _finish(i: int, p: Vector3, floor_y: float) -> Vector3:
	var above := points[i - COLS]
	var edge := p - above
	edge.y = minf(edge.y, -0.012)
	var result := above + edge.limit_length(_weave.drop[i - COLS] * 1.045)
	result = _contact.resolve(result, floor_y)
	if _contact.floor_axis.y > 0.99:
		result.y = minf(result.y, above.y)
	return result


# As the wearer folds at the hips the first half of the drape runs
# almost horizontally over the back. Integrate the bend along the cut
# instead of letting the cloth bunch up against the back of the thighs.
func _curve_over_back(pins: Transform3D) -> void:
	var pitch := atan2(-pins.basis.y.z, pins.basis.y.y)
	for row in range(1, ROWS):
		var fold := smoothstep(0.29, 1.0, float(row) / (ROWS - 1))
		var turn := lerpf(pitch * 1.12, 0.13, fold)
		_curve[row] = _curve[row - 1] + Vector3(0, -cos(turn), sin(turn)) / (ROWS - 1)


func _step(pins: Transform3D, motion: Transform3D, air: Vector3, floor_y: float) -> void:
	var turn := _turn(motion, STEP)
	var shift := _shift(motion, STEP)
	_time += STEP
	var damping := exp(-(5.05 + _contact.tension * 4.65) * STEP)
	var pressure := air * (1.09 + 0.041 * air.length())
	for i in COLS:
		points[i] = pins * _weave.rest[i]
	if _contact.tuck > 0.0:
		_curve_over_back(pins)
	# Use the actual sheet normal, so turning a fold edge-on spills air.
	for i in range(COLS, COUNT):
		var across := points[i + 1 if i % COLS < COLS - 1 else i] - points[i - 1 if i % COLS else i]
		_normal[i] = (points[i] - points[i - COLS]).cross(across).normalized()
	for i in range(COLS, COUNT):
		var rest := _weave.rest[i]
		var upper := smoothstep(0.94, 1.42, rest.y)
		var p := points[i].lerp(turn * points[i] + shift, 1.0 - 0.68 * upper)
		_start[i] = p
		var velocity := turn * _velocity[i] * damping
		var normal := _normal[i]
		var normal_force := normal.dot(pressure)
		var ripple := sin(13.0 * rest.x + 7.0 * rest.y + _time * 9.8)
		var drag := 0.31 * pressure + (0.69 + 0.18 * ripple) * normal_force * normal
		# Light bias toward the cut of the fabric, strongest near the yoke.
		var target := rest.lerp(pins * rest, upper)
		var bias := (target - p) * Vector3(23.0, 5.0, 6.0) * (1.0 + 4.0 * upper)
		var shelter := _contact.tension * (smoothstep(0.59, 0.77, p.y) if _contact.shield else 1.0)
		var force := _gravity + drag * (1.0 - 0.71 * shelter) + bias
		var prediction := p + velocity * STEP + force * STEP * STEP
		if _contact.tuck > 0.0:
			var col := i % COLS
			var pin := _weave.rest[col]
			var row := i / COLS
			var fall := pin.y - _weave.rest[(ROWS - 1) * COLS + col].y
			var guide := points[col] + _curve[row] * fall
			guide.x += rest.x - pin.x
			var weight := _contact.tuck * lerpf(0.53, 0.16, float(row) / (ROWS - 1))
			prediction = prediction.lerp(guide, weight)
		points[i] = prediction

	for iteration in Weave.ITERATIONS:
		_weave.relax(points, iteration)
		if iteration == 0:
			for i in range(COLS, COUNT):
				points[i] = _contact.resolve(points[i], floor_y)
	# Limit stretch along each warp and project contact last. This keeps
	# an abrupt landing from folding a row over its neighbour.
	for i in range(COLS, COUNT):
		var p := _finish(i, points[i], floor_y)
		var v := ((p - _start[i]) / STEP).limit_length(4.85)
		# A grazing heel can move faster than the character. Dissipate
		# that impulse before it can throw the hem over the belt.
		if v.y > 0.0:
			v.y = minf(v.y * 0.85, 1.65)
		_velocity[i] = v
		points[i] = p
