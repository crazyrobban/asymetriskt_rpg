@tool
extends "res://tools/armor/coat.gd"
## A travel robe, open at both hems for riding. The split skirts hang
## from the same waist as the bodice, then follow each leg separately.

var _bodice: Tailor
var _forearm: Tailor
var _hips := PackedVector3Array()
var _leg: Tailor
var _waist: Tailor


func cut(forms: Forms) -> void:
	_bodice = forms.chest()
	_waist = forms.waist()
	use(_bodice)
	foundation(WOOL, 11)
	use(chart, _pleats)
	_facing()
	_sash()
	for s: int in [-1, 1]:
		_sleeve(forms, s)
		pauldrons(forms, s)
		_mantlet()
		_skirt(forms, s)
	collar(forms)
	_cowl()


func _pleats(p: Vector3) -> PackedVector3Array:
	var fold := sin(13.0 * p.x / chart.radius + 0.008 * p.y)
	p.z += 0.67 * (_shell(p.x, p.y) - 14.0) + fold * 2.0
	return chart.at(p)


func _facing() -> void:
	# A folded, double-breasted wool coat. The bound edge follows a
	# shallow curve down from the neck to the outside of the belt.
	for side in [-1, 1]:
		var origin := 0.0 if side > 0 else chart.width * .5
		panel(Vector2(315, 446), 34, 33, WOOL | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1
			var w := lerpf(123, 158, smoothstep(.3, .81, v))
			var x := t * w
			var y := lerpf(1002, _neckline(x) + 10, v)
			var folds := cos(t * 11.0 + 1.65 * v) * 2.5
			return Vector3(origin + x, y, (21 if side > 0 else 17) + folds)
		, 9)
	panel(Vector2(80, 451), 10, 36, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		var x := _lapel(v)
		return Vector3(x + (u - .5) * (54 + 43 * v), 1030 + v * 427.0, 26.0 + sin(PI * u) * 2.5)
	, 10)
	# Toggle fastenings sit on short, stitched leather tabs.
	for i in 5:
		var v := .214 + i * .143
		var point := Vector3(_lapel(v), 1030 + 427.0 * v, 30)
		patch(point, Vector2(94, 18), BARK | SEWN, 12, 9, 12, 4)
		patch(point + Vector3(3, 0, 5), Vector2(12, 38), TAN, 9, 7, 4, 6)
		for s in [-1, 1]:
			stud(point + Vector3(35 * s, 0, 1), 3.2, BRONZE)
	var back := chart.width * .5
	for i in 2:
		# A lowered hood, folded at the nape.
		panel(Vector2(321, 153), 35, 18, FOLD if i == 0 else VELVET, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1
			var lift := 29.0 * i
			var y := lerpf(1285 + 122 * t * t + lift, 1477, v)
			var fall := 4 * sin(PI * v) + 1.8 * cos(15 * t - v)
			return Vector3(back + t * (143.0 + 12 * v - i * 7), y, 22.0 + i * 5 + fall)
		, 8)


func _lapel(v: float) -> float:
	return 63 - 119 * v * v + 5.0 * sin(TAU * v)


func _sash() -> void:
	use(_bodice)
	band(1046, 116, 28, FOLD | SEWN, 60, 10, 11)
	for i in 3:
		panel(Vector2(chart.width, 41), 64, 5, VELVET, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * chart.width
			var y := 1007.0 + 24.0 * i + 10.0 * sin(2.0 * x / chart.radius + i * 0.54)
			return Vector3(x, y + 39.0 * v, 35.0 - 5.0 * v + 3.0 * sin(PI * v))
		, 8, true)
	band(1041, 37, 39, BARK | SEWN, 64, 5, 9)
	buckle(Vector3(0, 1041, 44), Vector2(60, 38), 5, false, BRONZE)
	for i in 4:
		stud(Vector3(-48 - i * 13, 1041, 39), 2.8, WELT, 6)
	purse(-161, 990, 47, 134, 117)
	_journal()


func _journal() -> void:
	# Leather-bound field notes with a page block and brass corners.
	var mid := Vector3(173, 964, 40)
	for side in [-1, 1]:
		patch(mid + Vector3(34 * side, 55, 1), Vector2(22, 111), HIDE | SEWN, 8, 14, 4, 10)
		stud(mid + Vector3(34 * side, 85, 2), 3.6, BRONZE)
	patch(mid, Vector2(104, 152), BARK, 8, 17, 12, 12)
	patch(mid + Vector3(0, 0, 15), Vector2(96, 144), LINEN, 4, 17, 12, 11)
	patch(mid + Vector3(0, 0, 18), Vector2(104, 152), OXBLOOD | SEWN, 7, 5, 12, 12)
	patch(mid + Vector3(44, 0, 21), Vector2(18, 154), BARK | SEWN, 6, 24, 5, 14)
	for side in [-1, 1]:
		patch(mid + Vector3(-39, 65 * side, 20), Vector2(24, 23), BRONZE, 12, 8, 5, 4)
		stud(mid + Vector3(-39, 65 * side, 21), 3.1, IRON)
	patch(mid + Vector3(1, -6, 24), Vector2(111, 22), HIDE | SEWN, 8, 13, 13, 4)
	stud(mid + Vector3(-34, -6, 25), 5, BRONZE)


func _mantlet() -> void:
	turn_sleeve(192, 47)
	var mid := chart.width * .25
	for j in 2:
		var color := WOOL | SEWN if j == 0 else FOLD | SEWN
		panel(Vector2(388, 181), 39, 18, color, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := mid + t * (192.0 - 44.0 * v - 6.0 * j)
			var low := -298.0 + 47.0 * t * t + 42.0 * j + 7 * sin(9 * t)
			var y := lerpf(low, -92.0 - 39.0 * t * t, v)
			var fold := 4.5 * cos(6.0 * PI * t - 1.9 * v) * (1.0 - v)
			return Vector3(x, y, 13.0 + fold - 7.0 * v + 9.0 * j)
		, 8)


func _cowl() -> void:
	band(52, 103, 8, FOLD | SEWN, 52, 9, 8)
	for i in 3:
		panel(Vector2(chart.width, 56), 64, 9, VELVET if i == 0 else WOOL,
				func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * chart.width
			var a := x / 104.0
			var y := -16.0 + 25.0 * i + 58.0 * v + 11.0 * sin(3.0 * a + 0.9 * i) - 9.0 * cos(a)
			return Vector3(x, y, 16.0 + 7.0 * sin(v * PI) + 3.0 * i + 7.0 * (1.0 - cos(a)))
		, 11, true)


func _bell(p: Vector3) -> PackedVector3Array:
	# Gather the loose sleeve above a gauntlet. The sleeve follows the
	# same arm bones, and the guard can sit over the fitted wool lining.
	var angle := p.x / _forearm.radius
	var gather := lerpf(.96, .54, smoothstep(1100, 1138, p.y))
	alter(&"Tuck", Vector3(-chart.side * sin(angle), 0, cos(angle)) * (p.z * gather))
	var source := _forearm.at(p)
	var result := PackedVector3Array([source[0]])
	for key in chart.keys:
		var i := _forearm.keys.find(key)
		result.append(Vector3.ZERO if i < 0 else source[i + 1])
	chart.weights = _forearm.weights
	return result


func _sleeve(forms: Forms, s: int) -> void:
	use(forms.sleeve(s, true))
	panel(Vector2(chart.width, 217), 42, 16, WOOL, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - .5)
		var wrinkle := sin(31 * v + 3 * sin(TAU * u)) + .61 * cos(46 * v + TAU * u)
		return Vector3(x, 1184 + 226 * v, 10.0 + 2.4 * wrinkle + 1.7 * cos(8 * u * TAU))
	, 8, true)
	band(1203, 31, 14, FOLD | SEWN, 36, 4, 7)
	_forearm = forms.sleeve(s, false)
	var prefix := "Right" if s > 0 else "Left"
	use(Tailor.new(forms.shirt.skin, Forms.VEST, [prefix + "Arm", prefix + "Forearm",
			prefix + "Hand", "Torso"], s), _bell)
	chart.width = _forearm.width
	# A gathered inner cuff where the undersleeve meets the hand.
	band(913, 52, 9, FOLD | SEWN, 36, 5, 9)
	# Wider over the back of the hand. Tuck it in when wearing guards.
	panel(Vector2(chart.width, 228), 44, 21, WOOL, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * chart.width
		var t := 0.5 - 0.5 * cos(x / _forearm.radius)
		var ripples := 2.1 * sin(v * 26 + sin(u * 3 * TAU)) + 3.1 * sin(u * TAU * 7 + v)
		var depth := 27.0 + (1.0 - v) * (4.0 + 8.0 * t) + ripples
		return Vector3(x, lerpf(961.0 - 72.0 * t, 1143.0, v), depth)
	, 8, true)
	panel(Vector2(chart.width, 53), 44, 8, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * chart.width
		var t := 0.5 - 0.5 * cos(x / _forearm.radius)
		return Vector3(x, 950.0 - 68.0 * t + 53.0 * v, 38.0 + 7.0 * t - 4.0 * v + 3.0 * sin(u * TAU * 7.0))
	, 14, true)
	# Gather the bell into the fitted undersleeve below the elbow.
	panel(Vector2(chart.width, 51), 44, 5, FOLD, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * chart.width
		return Vector3(x, 1130.0 + 43.0 * v, 2.0 + 31.0 * (1.0 - v * v))
	, 4, true)
	band(1131, 23, 31, FOLD | SEWN, 44, 4, 11)


# Take one waist-to-thigh profile per physique rather than wrapping
# the whole skirt tightly to the legs. Its folds can then hang straight
# from the outside of the seat, with less of the offset at the hem.
func _measure_hips(leg: Tailor) -> void:
	var outer := leg.at(Vector3(leg.width * 0.25, 840, 0))
	var front := leg.at(Vector3(0, 796, 0))
	var back := leg.at(Vector3(leg.width * 0.5, 872, 0))
	_hips.clear()
	for key in Forms.VEST:
		var j := leg.keys.find(key) + 1
		var ease := Vector3.ZERO
		if j > 0:
			ease.x = maxf(0.0, outer[j].x * leg.side)
			ease.y = minf(0.0, front[j].z)
			ease.z = maxf(0.0, back[j].z)
		_hips.append(ease)


func _drape(p: Vector3) -> PackedVector3Array:
	var a := p.x / chart.radius
	var t := clampf((935.0 - p.y) / 727.0, 0.0, 1.0)
	var s := chart.side * sin(a)
	var c := cos(a)
	var ripple := (sin(17.0 * a + t * 0.94) + 0.36 * cos(29.0 * a - 3.0 * t)) * (6.0 + 9.0 * t)
	# Extra ease over the seat is taken up when the player crouches.
	var seat := smoothstep(808.0, 877.0, p.y) * maxf(0.0, -c)
	# Carry the folds over the front of the thighs. Fade the allowance
	# out in both directions so the belt and free hem keep their cut.
	var rise_over_leg := smoothstep(555, 725, p.y) * (1.0 - smoothstep(803, 942, p.y))
	var thigh_front := smoothstep(0.08, 0.52, sin(a)) * smoothstep(0.24, 0.69, c)
	var edge := p.z + ripple + 11.0 * seat + 18.5 * rise_over_leg * thigh_front
	var x := s * (200.0 + 74.0 * t + edge)
	var z := -5.0 + 40.0 * t - c * (145.0 + 46.0 * t + edge)
	var base := Vector3(x, p.y, z)
	# Match the lining's hip and thigh weights, so folds at the seat
	# follow the leg into a crouch and the waist turns with the torso.
	var rise := smoothstep(855.0, 1003.0, p.y)
	var knees := 1.0 - smoothstep(334.0, 680.0, p.y)
	var margin := 13.0 + 14.0 * (1.0 - smoothstep(940, 1020, p.y))
	var body := _waist.at(Vector3(a * _waist.radius * chart.side, p.y, margin + p.z))
	var belt := _waist.weights
	var pelvis := Vector4(belt.x, belt.z + belt.w, 0, belt.y)
	_leg.at(Vector3(a * _leg.radius, p.y, 0))
	var limb := _leg.weights
	var thigh := Vector4(limb.z, limb.x, limb.y, limb.w)
	var binding := Vector4(0, 1.0 - knees, knees, 0)
	chart.weights = binding.lerp(thigh, smoothstep(705, 826, p.y)).lerp(pelvis, rise)
	var shift := 1.0 - t * 0.62
	var result := PackedVector3Array([base.lerp(Vector3(body[0].x, p.y, body[0].z), rise)])
	for i in chart.keys.size():
		var ease := _hips[i]
		var depth := lerpf(ease.y, ease.z, 0.5 - 0.5 * c)
		var delta := Vector3(ease.x * s, 0, depth)
		var belt_delta := body[i + 1] if i < Tailor.PHYSIQUE.size() else Vector3.ZERO
		result.append((shift * delta).lerp(belt_delta, rise))
	return result


func _skirt(forms: Forms, s: int) -> void:
	_leg = forms.leg(s, true)
	_measure_hips(_leg)
	var prefix := "Right" if s > 0 else "Left"
	use(Tailor.new(forms.shirt.skin, Forms.VEST, ["Hips", prefix + "Thigh",
			prefix + "Shin", "Torso"], s), _drape)
	chart.radius = _bodice.radius
	var w := _bodice.width * 0.5
	var seam := func(u: float, v: float) -> Vector3:
		var t := 1.0 - smoothstep(0.0, 0.84, v)
		var x := lerpf(-2.0 + 27.0 * t, w + 1.0 - 7.0 * t, u)
		var y := 218.0 + 66.0 * pow(1.0 - u, 5.0) + 14.0 * sin(u * PI * 5.0)
		y += 7 * sin(u * TAU * 9 + s) + 3.7 * sin(u * TAU * 17)
		return Vector3(x, lerpf(y, 1037.0, v), 0.0)
	panel(Vector2(739, 816), 64, 40, WOOL | SEWN, seam, 6)
	# Paired lengths of woven braid run from the sash to the hem.
	for edge in [0.0, 0.938]:
		panel(Vector2(46, 809), 7, 42, FOLD | SEWN, func(u: float, v: float) -> Vector3:
			return seam.call(edge + .062 * u, v) + Vector3(0, 0, 6)
		, 7)
	panel(Vector2(739, 56), 64, 8, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		return seam.call(u, .069 * v) + Vector3(0, 0, 10)
	, 8)
	# One faded woven band above the mudguard, with no metal on the hem.
	panel(Vector2(739, 26), 64, 5, VELVET | ETCHED, func(u: float, v: float) -> Vector3:
		return seam.call(u, .084 + .031 * v) + Vector3(0, 0, 6)
	, 6)
