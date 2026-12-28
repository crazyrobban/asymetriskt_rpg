extends "res://tools/combat_lab/shaft_bash.gd"
## Committed step and shove. Positive distances are forward along the
## heading chosen at input. Both ankles use the same local origin as the root.
const ADVANCE := 0.58
const PLANT := 16
const BRACE := 25
const REAR_LAND := 38
const FRONT_LAND := 52
const END := 60
const DRIVE_PHASES := [DRIVE, PLANT - DRIVE, EXTEND - PLANT]
const HIT_PHASES := [BRACE - EXTEND, REAR_LAND - BRACE, FRONT_LAND - REAR_LAND, END - FRONT_LAND]
const MISS_PHASES := [34 - EXTEND, END - 34]
var advance: float
var _push: float


func _init(gap: float) -> void:
	advance = clampf(gap - 0.98, 0.0, ADVANCE)
	# At the edge of reach the shaft only catches the target as the
	# elbows finish extending. Leave enough room to follow with a heavy.
	_push = lerpf(0.54, 0.28, smoothstep(1.59, 1.87, gap))


func duration() -> int:
	return END


func phase() -> String:
	if frame < DRIVE:
		return "Load rear leg"
	if frame < PLANT:
		return "Drive"
	if frame < EXTEND:
		return "Shaft bash" if contact < 0 else "Contact"
	if contact < 0:
		return "Overextended" if frame < 34 else "Recover"
	if frame < BRACE:
		return "Absorb"
	if frame < REAR_LAND:
		return "Rear step"
	if frame < FRONT_LAND:
		return "Front step"
	return "Settle"


func retreat_distance() -> float:
	return lerpf(0.90, 0.94, resistance) if contact >= 0 else 0.0


func push_distance() -> float:
	return _push


func travel() -> Vector3:
	var drive := advance * smoothstep(10, EXTEND, frame)
	var back := retreat_distance() * smoothstep(BRACE, FRONT_LAND, frame)
	return Vector3.BACK * (back - drive)


func pose(model, step: Vector3) -> Vector3:
	var human = model.human
	var connected := contact >= 0
	var load := smoothstep(0, DRIVE, frame) * (1.0 - smoothstep(DRIVE, 18, frame))
	var launch := smoothstep(12, EXTEND, frame)
	var drive := launch * (1.0 - smoothstep(21 if connected else 30, 34 if connected else 51, frame))
	var press := smoothstep(15, EXTEND, frame) * (1.0 - smoothstep(23 if connected else 30, 34 if connected else 48, frame))
	var brace := smoothstep(0, 13, frame) * (1.0 - smoothstep(36, END, frame))
	var recoil := 0.0
	var catch := 0.0
	var brake := 0.0
	if connected:
		recoil = resistance * smoothstep(contact, contact + 5, frame) * (1.0 - smoothstep(26, 36, frame))
		brake = smoothstep(contact, BRACE, frame) * (1.0 - smoothstep(BRACE, 33, frame))
		catch = smoothstep(28, REAR_LAND, frame) * (1.0 - smoothstep(REAR_LAND + 1, 55, frame))

	# Start the pelvis before the late elbow extension. Keep the centre
	# of mass low between the feet as the rear leg catches the retreat.
	step.x += 0.13 * load + 0.10 * drive + 0.055 * brake + 0.225 * catch
	human.position.x += 0.10 * load - 0.075 * drive + 0.065 * catch
	human.position.z += 0.12 * load - 0.105 * drive + 0.05 * recoil + 0.06 * catch
	var lean := -9.0 + 5.0 * load - 21.0 * drive + 7.0 * brake + 6.0 * catch
	_brace(model, drive, press, brace, lean, load, recoil)
	return step


func roll_feet(human) -> void:
	var rig: Skeleton3D = human.skeleton
	var lead := smoothstep(6, PLANT, frame)
	var follow := smoothstep(PLANT, BRACE - 2, frame)
	# Peel the rear foot off promptly as the lead foot catches the drive.
	follow += 0.30 * sin(PI * follow)
	var rear := smoothstep(BRACE, REAR_LAND, frame)
	var front := smoothstep(REAR_LAND, FRONT_LAND, frame)
	var back := retreat_distance()
	var offset := travel().z
	var left := back * front - advance * lead - offset
	var right := back * rear - advance * follow - offset
	var left_lift := 0.068 * sin(PI * lead) * smoothstep(0, 0.20, advance)
	var right_lift := 0.052 * sin(PI * follow) * smoothstep(0, 0.20, advance)
	if contact >= 0:
		right_lift += 0.074 * sin(PI * rear)
		left_lift += 0.070 * sin(PI * front)
	var heel := -0.60 * smoothstep(9, PLANT, frame) * (1.0 - smoothstep(PLANT, BRACE, frame))
	_roll_foot(rig, "Right", heel, right_lift, right / human.scale.z)
	_roll_foot(rig, "Left", 0.0, left_lift, left / human.scale.z)
