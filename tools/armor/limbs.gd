@tool
@abstract
extends "res://tools/armor/pattern.gd"
## Joint cuts shared by the metal sets. The order follows the bind
## pose from cuff to hand, belt to knee and shin to forefoot.

const Forms := preload("res://tools/armor/forms.gd")
const Livery := preload("res://player/armor/livery.gd")
var family: int


func _init(style: int) -> void:
	family = style


func arms(forms: Forms) -> void:
	for s in [-1, 1]:
		use(forms.sleeve(s, false), cinched)
		_vambrace()
		use(forms.hand(s))
		_hand()


func legs(forms: Forms) -> void:
	use(forms.waist())
	band(993, 72, 7, BARK | SEWN, 52, 4, 9)
	band(978, 24, 11, WOOL | TOOLED, 52, 3, 5)
	for s in [-1, 1]:
		use(forms.leg(s, true))
		_thigh()
		use(forms.leg(s, true))
		_knee()


func boots(forms: Forms) -> void:
	for s in [-1, 1]:
		use(forms.leg(s, false))
		_shin()
		use(forms.foot(s))
		_toe()


@abstract func _vambrace() -> void
@abstract func _hand() -> void
@abstract func _thigh() -> void
@abstract func _shin() -> void


func _knee() -> void:
	for y in [477, 588]:
		band(y, 20, 6, HIDE | SEWN, 32, 3, 8)
		stud(Vector3(112, y, 7), 4, EDGE)
	panel(Vector2(207, 151), 26, 16, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var y := v * 2.0 - 1.0
		return Vector3(x * (103.0 - 39.0 * y * y), 532 + y * (73 - 27 * x * x),
				10 + 16 * (1.0 - y * y) * (1.0 - x * x) + 2.1 * cos(PI * x) * (1.0 - y * y))
	, 11)
	for s in [-1, 1]:
		stud(Vector3(s * 88, 532, 13), 4.5, BRONZE)
	if family == Livery.CHAIN:
		ring(Vector3(0, 532, 29), 27.0, 4.0, IRON)
		stud(Vector3(0, 532, 27), 10, EDGE)


func _toe() -> void:
	panel(Vector2(187, 66), 24, 8, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(t * (107.0 - 52 * v), 32 + v * (64.0 - 34.0 * t * t), 8)
	, 10)
	patch(Vector3(chart.width * 0.5, 65, 6), Vector2(170, 68), BARK | SEWN, 24, 9, 20, 7)
	band(119, 26, 11, BARK | SEWN, 40, 4, 12)
	buckle(Vector3(81, 119, 15), Vector2(30, 25), 3.8, false, EDGE)
