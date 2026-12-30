extends RefCounted
## Named view of a compact schema declaration, shared by codecs, editors and
## validation. Definitions describe fields. Values stay on their owners.
var default_value: Variant
var numeric := false
var minimum: float
var maximum: float
var step: float
var unit := ""
var choices: Array = []
var target_kind := ""
var multiple := false
var requires_link := false
var expression := false


func _init(spec: Array) -> void:
	default_value = spec[0]
	if spec.size() == 5:
		numeric = true
		minimum = spec[1]
		maximum = spec[2]
		step = spec[3]
		unit = spec[4]
	elif spec.size() == 2:
		if spec[1] is String and spec[1] == "logic":
			expression = true
		elif spec[1] is Array:
			choices = spec[1]
		elif spec[1].begins_with("@"):
			target_kind = spec[1].substr(1)
			multiple = default_value is Array
			requires_link = not multiple and default_value != ""


func accepts(value: Variant) -> bool:
	if numeric:
		if not (value is int or value is float): return false
		return is_finite(value) and value >= minimum and value <= maximum and (step < 1 or value == roundf(value))
	if typeof(value) != typeof(default_value): return false
	if value is String:
		if requires_link and value.is_empty(): return false
		return value.length() <= 240 and (choices.is_empty() or value in choices)
	return value is bool or value is Array or value is Dictionary
