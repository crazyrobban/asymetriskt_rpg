extends Node
## A section spans 800 m across the whole valley, including both byways.
## The map's named area can change without crossing a terrain boundary.

signal loaded(index: int)
signal unloaded(index: int)
signal _resume

const Route := preload("res://levels/world/north_road/route.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Budget := preload("res://levels/world/build_budget.gd")
const Arrival := preload("res://levels/world/north_road/arrival.gd")
const Journey := preload("res://interface/journey.gd")
const FRAME_USEC := 1600
const HYSTERESIS := 32.0
const SIGHT := 640.0

class Job:
	var data: Landscape
	var task: int

	func _init(route: Route, index: int, progress: Landscape.Sampling, startup: bool) -> void:
		data = Landscape.new(route, index)
		data.sampling = progress
		task = WorkerThreadPool.add_task(data.sample, startup, "North Road terrain")


var center := -1
var resident: Dictionary[int, Node3D] = {}
var _wanted: Array[int] = []
var _jobs: Dictionary[int, Job] = {}
var _busy := false
var _budget := Budget.new()
@onready var _road: Node3D = get_parent()


func contains(point: Vector3) -> bool:
	return resident.has(Route.zone_at(point.z))


func settled() -> bool:
	if _busy or not _jobs.is_empty() or _wanted.size() != resident.size():
		return false
	for index in _wanted:
		if not resident.has(index):
			return false
	return true


func _focus(index: int) -> void:
	center = index
	_wanted.assign([index])
	if index > 0:
		_wanted.append(index - 1)
	if index + 1 < Route.ZONES.size():
		_wanted.append(index + 1)


func open(point: Vector3, preview: Arrival, journey: Journey) -> void:
	_focus(Route.zone_at(point.z))
	var sampling := Landscape.Sampling.new()
	sampling.count = _wanted.size()
	for index in _wanted:
		_jobs[index] = Job.new(_road.plan, index, sampling, true)
	if preview:
		await preview.light_player(_road)
	for i in _wanted.size():
		var index := _wanted[i]
		if journey:
			while not WorkerThreadPool.is_task_completed(_jobs[index].task):
				journey.advance(18 + int(20 * sampling.fraction()))
				await get_tree().process_frame
		if _road.is_queued_for_deletion():
			return
		await _install(index)
		if journey:
			journey.advance(38 + 22 * (i + 1) / _wanted.size())
			await get_tree().process_frame


func _exit_tree() -> void:
	# A reroll or disconnect must not leave jobs reading the old plan.
	for job: Job in _jobs.values():
		job.data.sampling.cancel()
	for job: Job in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
	_jobs.clear()


func follow(point: Vector3) -> void:
	# At the switch the next strip is still 768 m away. Even the camera
	# cannot see it yet. Do not thrash when backing through a gate.
	var index := Route.zone_at(point.z)
	if index != center and absf(point.z + (center + 0.5) * Route.LENGTH) > Route.LENGTH * 0.5 + HYSTERESIS:
		_focus(index)
	if settled():
		return
	_budget.start(_resume, FRAME_USEC)
	if _busy:
		_resume.emit()
		return
	# Outside initial generation there is at most one worker and a single
	# in-flight scene operation. Recheck demand if the player turned back.
	var next := -1
	for wanted in _wanted:
		if not resident.has(wanted):
			next = wanted
			break
	if not _jobs.is_empty():
		var pending: int = _jobs.keys()[0]
		var job := _jobs[pending]
		# A reversal can put an abandoned section back on the list before
		# its worker exits. Never install that partial height field.
		if pending != next or job.data.sampling.cancelled():
			job.data.sampling.cancel()
			if WorkerThreadPool.is_task_completed(job.task):
				WorkerThreadPool.wait_for_task_completion(job.task)
				_jobs.erase(pending)
			return
	if next >= 0 and not _jobs.has(next):
		_jobs[next] = Job.new(_road.plan, next, Landscape.Sampling.new(), false)
	for old in resident:
		if old not in _wanted:
			_retire(old)
			return
	if next >= 0 and WorkerThreadPool.is_task_completed(_jobs[next].task):
		_install(next)


func _install(index: int) -> void:
	_busy = true
	var job := _jobs[index]
	WorkerThreadPool.wait_for_task_completion(job.task)
	_jobs.erase(index)
	var section: Node3D = await _road.build_section(job.data, _budget)
	resident[index] = section
	_road.inventory.refresh_drops()
	_busy = false
	loaded.emit(index)


func _retire(index: int) -> void:
	_busy = true
	var section := resident[index]
	resident.erase(index)
	_road.leave_section(section)
	_road.inventory.refresh_drops()
	# Thousands of collision shapes can cost several frames to tear down.
	# Remove them from the back so deleting one never renumbers its siblings.
	while section.get_child_count() > 0:
		await _budget.pause()
		var child := section.get_child(-1)
		if child.name == &"Trunks" or child.name == &"Scree":
			while child.get_child_count() > 0:
				await _budget.pause()
				child.get_child(-1).free()
		child.free()
	section.free()
	_busy = false
	unloaded.emit(index)
