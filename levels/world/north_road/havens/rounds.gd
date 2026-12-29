extends RefCounted
## A short repeating errand in plot-local metres. Evaluate absolute time so
## returning to a street never restarts everyone at their first stop.

const EASE := 0.41

var route: PackedVector2Array
var period := 0.0
var pace: float
var rest: float
var durations := PackedFloat64Array()
var offset: float
var foot: Vector2
var bearing := 0.0
var speed := 0.0


func _init(path: PackedVector2Array, velocity: float, wait: float, phase: float) -> void:
	route = path
	pace = velocity
	rest = wait
	_measure()
	offset = period * phase
	locate(0.0)


func _measure() -> void:
	for i in route.size():
		var length := route[i].distance_to(route[(i + 1) % route.size()])
		assert(length > pace * EASE)
		var duration := length / pace + EASE
		durations.append(duration)
		period += duration + rest


func locate(seconds: float) -> void:
	var t := fposmod(seconds + offset, period)
	for i in route.size():
		var duration := durations[i]
		var end := route[(i+1) % route.size()]
		var heading := route[i].direction_to(end)
		bearing = atan2(-heading.x, -heading.y)
		# Square velocity ramps, with an exact stop at both ends.
		if t < duration:
			var start := minf(1.0, t/EASE)
			var stop := clampf((duration-t)/EASE, 0.0, 1.0)
			speed = pace * minf(start, stop)
			var metres := pace * (t - EASE*0.5 + EASE*0.5*(1.0-start)**2 - EASE*0.5*(1.0-stop)**2)
			foot = route[i] + heading * metres
			return
		t -= duration
		if t < rest:
			speed = 0.0
			foot = end
			var onward := end.direction_to(route[(i+2) % route.size()])
			var turning := smoothstep(rest - minf(rest, 1.13), rest, t)
			bearing = lerp_angle(bearing, atan2(-onward.x, -onward.y), turning)
			return
		t -= rest
