@tool
@abstract
extends "res://tools/armor/pattern.gd"
## Fitting surfaces shared by the leather, mail, lacquer, plate and robe cuts.

const Forms := preload("res://tools/armor/forms.gd")
var _arm: Tailor
var _width: float
var _opening: float


@abstract func cut(forms: Forms) -> void


func _hem(x: float) -> float:
	var a := x / chart.radius
	return 1223.0 - 57.0 * pow(absf(cos(a)), 6.0)


func _neckline(x: float) -> float:
	var a := acos(clampf(absf(cos(x / chart.radius)), 0.0, 1.0))
	return 1438.0 + 34.0 * smoothstep(0.0, 0.72, a) - 183.0 * smoothstep(0.76, 1.55, a)


func _shell(x: float, y: float) -> float:
	var front := maxf(0, cos(x / chart.radius))
	var chest := smoothstep(1150, 1260, y) * (1.0 - smoothstep(1360, 1460, y))
	# Bridge the sternum instead of pulling the hide into every hollow.
	return 14.0 + chest * (6.0 + 10.0 * pow(front, 12.0))


func _dome(p: Vector3) -> PackedVector3Array:
	# Turn the top shell down over the two arm lames past the deltoid.
	var data := chart.at(p)
	var q := data[0]
	var t := smoothstep(224, 317, -p.y)
	q.y -= t * (q.y - 1322) * 0.81
	# As the edge turns down its outward normal turns towards the arm.
	q.x += chart.side * (p.z - 25.0) * t * 0.85
	q.z *= 1.0 - t * 0.59
	data[0] = q
	# At the turned edge, transition to the arm's binding. A simple
	# projection of the shoulder alone pulls the lip inwards on a high guard.
	var outer := smoothstep(224, 291, -p.y) * (1.0 - smoothstep(1425, 1510, q.y))
	if outer > 0:
		var a := atan2(q.x * chart.side - 212.0, -q.z)
		var lower := _arm.at(Vector3(a * _arm.radius, q.y, 0))
		var w := _arm.weights
		chart.weights = chart.weights.lerp(Vector4(w.w, 1.0 - w.w, 0.0, 0.0), outer)
		for k in range(1, data.size()):
			data[k] = data[k].lerp(lower[k], outer)
	return data


func turn_sleeve(width: float, opening: float) -> void:
	_width = width
	_opening = opening
	use(chart, _shoulder_wrap)


# Turn the embroidered edge of the shoulder wrap onto the sleeve.
# Following the deltoid here keeps the gold border in front of the
# lining, including on the inside of a raised arm.
func _shoulder_wrap(p: Vector3) -> PackedVector3Array:
	var surface := _dome(p)
	var t := (p.x - chart.width * 0.25) / _width
	var rise := p.y + 298.0 - _opening * t * t
	var edge := 1.0 - smoothstep(32.0, 96.0, rise)
	if edge > 0.0:
		var x := (PI * 0.5 + 1.36 * t) * _arm.radius
		var sleeve := _arm.at(Vector3(x, 1335.0 + 21.0 * t * t + rise, p.z + 8.0))
		var torso := _arm.weights.w
		chart.weights = chart.weights.lerp(Vector4(torso, 1.0 - torso, 0.0, 0.0), edge)
		for i in surface.size():
			surface[i] = surface[i].lerp(sleeve[i], edge)
	return surface


func _collar(p: Vector3) -> PackedVector3Array:
	var a := p.x / 104.0
	var s := sin(a)
	var c := cos(a)
	var t := p.y / 100.0
	var slope := pow(absf(s), 1.48)
	var neck := smoothstep(0.33, 1.0, t)
	var y := lerpf(1444 + 66 * slope + 11 * maxf(0, -c), 1550 + 13 * slope, t)
	var x := lerpf(131, 75, neck) + p.z
	var z := lerpf(117, 71, t) + p.z
	var pos := Vector3(s * x, y, 4 - c * z)
	chart.weights = Vector4(1.0 - neck * 0.22, neck * 0.22, 0.0, 0.0)
	var data := PackedVector3Array([pos])
	var female := Vector3(-s * lerpf(19, 21, neck), -7 * slope, maxf(0, c) * 17 + 3 * c)
	var fit := Vector3(s * lerpf(14, 4, neck), 2 * slope, -c * lerpf(23, 3, neck))
	for shape: String in chart.keys:
		var shift := Vector3.ZERO
		if shape.begins_with("Female"):
			shift = female
		if shape.ends_with("Fit") or shape.ends_with("Soft"):
			shift += fit * (0.62 if shape.begins_with("Female") else 1.0)
		if shape.ends_with("Fat") or shape.ends_with("Soft"):
			shift += Vector3(3 * s, 0, -3 * c)
		data.append(shift)
	return data


func collar(forms: Forms) -> void:
	use(Tailor.new(forms.shirt.skin, Forms.VEST, ["Torso", "Head"]), _collar)
	chart.width = 104.0 * TAU


## Cut in under the moving arms. Keep continuous mail or padded cloth
## behind the separate breast and back plates.
func foundation(style: int, ease := 8.0) -> void:
	var w := chart.width
	panel(Vector2(w, 460), 64, 24, style, func(u: float, v: float) -> Vector3:
		var x := w * (u - 0.5)
		var y := lerpf(984.0, _neckline(x) + 5.0, v)
		var depth := ease + (_shell(x, y) - 14.0) * 0.54
		return Vector3(x, y, depth)
	, 9, true)


func girdle(style: int, depth: float, metal: int, wide := 54.0) -> void:
	band(1039, wide + 27, depth - 6, BARK | SEWN, 56, 6, 12)
	band(1039, wide, depth, style, 56, 4, 8)
	for x in [-358, -164, -87, 87, 164, 358]:
		patch(Vector3(x, 1039, depth + 5), Vector2(18, wide + 13), BARK, 8, 8, 3)
		for s in [-1, 1]:
			stud(Vector3(x, 1039 + s * (wide - 6) * 0.5, depth + 6), 3.3, metal)
	buckle(Vector3(0, 1039, depth + 8), Vector2(74, wide + 3), 7.0, false, metal)
	for i in 4:
		stud(Vector3(-65 - i * 18, 1039, depth), 3, WELT, 6)


func pauldrons(forms: Forms, s: int) -> void:
	_arm = forms.sleeve(s, true)
	use(forms.shoulder(s), _dome)


## A two-loop belt purse. The gusset is deeper below the flap and the
## fastening strap stays attached to the crown of the bag on broad hips.
func purse(x: float, y: float, depth: float, width: float, height: float) -> void:
	var mid := Vector3(x, y, depth)
	for s in [-1, 1]:
		var loop := mid + Vector3(width * 0.30 * s, height * 0.37, 1)
		patch(loop, Vector2(18, 68), HIDE | SEWN, 9.0, 10.0, 3, 5)
		stud(loop + Vector3(0, 21, 1), 3.2, BRONZE)
	panel(Vector2(width, height), 12, 9, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var h := v * 2.0 - 1.0
		var bulge := (1.0 - t * t) * (1.0 - 0.56 * h * h)
		return mid + Vector3(t * width * (0.50 - 0.10 * h * h),
				height * (h * 0.43 + t * t * 0.11 - 0.17), 11 + 12 * bulge)
	, 27)
	panel(Vector2(width, height * 0.60), 14, 8, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		return mid + Vector3(t * width * (0.455 + v * 0.05),
				height * lerpf(0.13 * t * t - 0.25, 0.43, v), 27 - 8 * t * t - 15 * pow(v, 4))
	, 16)
	patch(mid + Vector3(0, -0.22 * height, 29), Vector2(22, 53), OXBLOOD | SEWN, 15, 13, 4, 6)
	stud(mid + Vector3(0, -0.31 * height, 30), 5, BRONZE, 10)
