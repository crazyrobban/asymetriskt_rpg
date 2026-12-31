extends RefCounted
## Only the main thread builds nodes, render resources and collision shapes.
## A synchronous build (the first view, Valley, or a tool) has no deadline.
## Live work resumes from a signal on the stream, so replacing the world
## also disconnects any suspended builds belonging to its previous seed.

var _resume: Signal
var _until := 0


func start(continuation: Signal, usec: int) -> void:
	_resume = continuation
	_until = Time.get_ticks_usec() + usec


func pause() -> Variant:
	if _until and Time.get_ticks_usec() >= _until:
		return _resume
	return null
