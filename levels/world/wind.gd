extends RefCounted
## CPU sample of the same travelling front as wind.gdshaderinc. Only
## actors in the valley's World3D feel it, never portraits or test rooms.

const GROUP := &"valley_wind"


static func at(body: Node3D) -> Vector3:
	var terrain := body.get_tree().get_first_node_in_group(GROUP) as Node3D
	if terrain == null or terrain.get_world_3d() != body.get_world_3d():
		return Vector3.ZERO
	var p := body.global_position
	var t := Time.get_ticks_msec() * 0.001
	var front := p.x * 0.37 + p.z * 0.19 - t * 1.65
	var gust := sin(front + 0.7 * sin(p.z * 0.51 - t * 0.81))
	var ripple := sin(-0.57 * p.x + 0.89 * p.z + t * 3.2)
	return Vector3(0.90, 0, 0.43) * (0.32 + 0.54 * gust + 0.19 * ripple) \
			+ Vector3(-0.43, 0, 0.90) * (0.19 * sin(t * 1.92) + 0.08 * ripple)
