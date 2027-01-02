extends RefCounted
## State is owned by a single editing session. Never merge it into library data.
var values := {}
var equipment := {}


func reset() -> void:
	values.clear()
	equipment.clear()


func context(base: Dictionary) -> Dictionary:
	return base.merged({"examples":values,"equipment":equipment},true)


func put(key: String, value: Variant, original: Variant) -> void:
	if value == original: values.erase(key)
	else: values[key] = {"value":value}
