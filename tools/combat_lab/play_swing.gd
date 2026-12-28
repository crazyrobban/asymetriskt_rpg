extends "res://tools/combat_lab/loaded_swing.gd"
## Playtest-only entries to clips which normally follow another cut.
var direct := false
var gather := 0.0


func apply(model, pose: float) -> Vector3:
	if style == Style.AXE:
		var step := super.apply(model, pose)
		var weight := smoothstep(0.0, 0.125, pose) * (1.0 - smoothstep(0.72, 0.915, pose))
		return light.blend_rise(model, step, 0.0, weight)
	if direct and light_rise and not finish_frame:
		return _rise_from_light(model, pose if rising else 0.0, true)
	var movement := super.apply(model, pose)
	if style == Style.GUARD_HEAVY and rising and gather > 0.0:
		# The normal rise keeps its longer brake on a miss. Only gather
		# for takeoff after the player asks for a jump and the rise hits.
		var shift := Bound.Leap.GATHER * gather
		movement.x += 0.14 * gather
		model.human.position.z += shift
		model.human.main_target.origin.z -= shift / model.human.scale.z
	return movement
