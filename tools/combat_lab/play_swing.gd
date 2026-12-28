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
	if two_step:
		var human = model.human
		var recenter := 0.75 * minf(stride_length, Underhand.ADVANCE)
		if finish_frame:
			# A late jump input may only have started the gather at the crest.
			# Finish loading over the first few frames without moving the axe.
			var blend := 1.0 - smoothstep(0, 7, finish_frame)
			var remaining := Bound.Leap.GATHER * (1.0 - gather) * blend
			human.position.z -= remaining
			human.main_target.origin.z += remaining / human.scale.z
			movement.x -= 0.14 * maxf(0.0, 0.70 - gather) * blend
			var flight := smoothstep(Bound.TAKEOFF, Bound.Leap.LAND - 4, finish_frame)
			movement.z *= flight
			human.position.z += recenter * (1.0 - flight)
		elif rising:
			# Keep the left sole planted while the right closes the stance.
			# Step the left forward as the hips start lifting the axe.
			var roll := smoothstep(0.365, 0.53, pose) * (1.0 - smoothstep(0.55, 0.72, pose))
			human.fixed_grip_roll.x -= deg_to_rad(24) * roll
			var front := smoothstep(Underhand.SECOND_STEP, Underhand.FRONT_PLANT, pose)
			front_lift = (0.047 if long_step else 0.083) * sin(PI * front) * smoothstep(0, 0.20, stride_length)
			movement.y = front_lift
			movement.z = movement.z * (1.0 - front) + (travelled - stride_length * front) / human.scale.z
			# The old in-place rise already drove the hips well forward.
			# Recenter over the advancing stance, then settle in the new guard.
			human.position.z += recenter * stride_progress * (1.0 - smoothstep(0.585, 0.78, pose))
			if long_step:
				var draw := smoothstep(0.08, 0.325, pose) * (1.0 - smoothstep(0.39, 0.54, pose))
				human.position.z += weight_delay * draw
	return movement
