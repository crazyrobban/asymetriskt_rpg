extends RefCounted
## A small inextensible warp with more give on the bias and across the
## pleats. Rest lengths are measured once on the wearer's actual pattern.

const Tailoring := preload("res://inventory/tailoring.gd")
# Drop in the 1.8 m skeleton's local space. The root scales with the wearer.
const FALL := [1.068, 0.721, 1.402]
const Cut := preload("res://player/armor/cloak_cut.gd")
# Keep the point count in player/cloak.gdshader in sync with these two.
const COLS := 11
const ROWS := 13
const COUNT := COLS * ROWS
const ITERATIONS := 2

var cut: int
var rest := PackedVector3Array()
var drop := PackedFloat32Array()
var _links: Array[Vector2i] = []
var _length := PackedFloat32Array()
var _compliance := PackedFloat32Array()
var _tension := PackedFloat32Array()


func _init(fit: float, fat: float, female: bool, length := Tailoring.MEDIUM) -> void:
	cut = length
	var shoulder := Cut.width(fit, fat, female)
	var waist := 0.028 * fit + 0.048 * fat
	for row in ROWS:
		var t := float(row) / (ROWS - 1)
		var flare := 0.293 if cut == Tailoring.SHORT else 0.323
		var width := lerpf(shoulder, flare + 0.51 * waist, pow(t, 0.73))
		for col in COLS:
			var u := 2.0 * col / (COLS - 1) - 1.0
			var pin := Cut.pin(u, fit, fat, female)
			if row == 0:
				rest.append(pin)
				continue
			# Cut a rounded hem. The folds give the fabric excess width to
			# gather on the inside of a turn and open on the outside.
			var folds := cos(u * PI * 4.0 + 0.48 * t) * (0.009 + 0.012 * t)
			var fall: float = FALL[cut] - (0.008 if cut == Tailoring.LONG else 0.044) * u * u
			var back := 0.158 + 0.3 * waist + 0.035 * t - (0.084 + 0.022 * t) * u * u + folds
			var depth := lerpf(pin.z, back, smoothstep(0.0, 0.18, t))
			if cut == Tailoring.LONG:
				# Distribute a small train over three rows instead of stretching
				# a single row onto the ground. Keep the corners rounded.
				depth += (0.285 - 0.049 * u * u) * pow(maxf(0.0, (t - 0.67) / 0.33), 1.23)
			var i := rest.size()
			rest.append(Vector3(u * width, pin.y - fall * t, depth))
			drop.append(rest[i].distance_to(rest[i - COLS]))
			_link(i, i - COLS, 0.012)
			if col > 0:
				_link(i, i - 1, 0.055)
				# Alternate the bias to avoid pulling the hem to one side.
				if (col + row) % 2:
					_link(i, i - COLS - 1, 0.19)
				else:
					_link(i - 1, i - COLS, 0.19)
			# Bending across two cells resists sharp creases without
			# welding the whole sheet to an upright pose.
			if row > 1:
				_link(i, i - 2 * COLS, 1.45)
			if col > 1:
				_link(i, i - 2, 2.75)
	_tension.resize(_links.size())


func _link(a: int, b: int, compliance: float) -> void:
	_links.append(Vector2i(a, b))
	_length.append(rest[a].distance_to(rest[b]))
	_compliance.append(compliance)


func relax(points: PackedVector3Array, iteration: int) -> void:
	# XPBD distance constraints. Keep each multiplier for the whole
	# substep so softer links don't get stiffer with every iteration.
	if iteration == 0:
		_tension.fill(0.0)
	var reverse := iteration % 2 == 1
	var count := _links.size()
	for j in count:
		var k := count - 1 - j if reverse else j
		var link := _links[k]
		var free := link.y >= COLS
		var edge := points[link.y] - points[link.x]
		var length := maxf(edge.length(), 0.00001)
		# Compliance is pre-scaled for the fixed 1/60 s solve.
		var alpha := _compliance[k]
		var tension := (length - _length[k] - alpha * _tension[k]) / ((2.0 if free else 1.0) + alpha)
		_tension[k] += tension
		var step := edge * (tension / length)
		if free:
			points[link.y] -= step
		points[link.x] += step
