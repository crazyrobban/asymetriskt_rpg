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
const APPROACH := 96.0
const SIGHT := 640.0
const HORIZON := 672.0

class Job:
	var data: Landscape
	var task: int

	func _init(route: Route, index: int, progress: Landscape.Sampling, startup: bool) -> void:
		data = Landscape.new(route, index)
		data.sampling = progress
		task = WorkerThreadPool.add_task(data.sample, startup, "North Road terrain")


var center := -1
var _last_z := 0.0
var resident: Dictionary[int, Node3D] = {}
var _wanted: Array[int] = []
var _jobs: Dictionary[int, Job] = {}
var _busy := false
var _budget := Budget.new()
@onready var _road: Node3D = get_parent()
@onready var _eye: Camera3D = _road.get_node("Player/Orbit/Shoulder/Camera3D")


func contains(point: Vector3) -> bool:
	return resident.has(Route.zone_at(point.z))


# All requested sections are live. A sample for the next gate can wait
# alongside them without adding a scene, collision or a fourth texture.
func settled() -> bool:
	if _busy or _wanted.size() != resident.size():
		return false
	for index in _wanted:
		if not resident.has(index):
			return false
	return true


# The optional playtest display distinguishes sampled data from a
# playable section. Inspect only the active job, never its working arrays.
func sampling_index() -> int:
	if _jobs.size() != 1:
		return -1
	var index: int = _jobs.keys()[0]
	return -1 if _jobs[index].data.sampling.cancelled() else index


func sampled(index: int) -> bool:
	return _jobs.has(index) and WorkerThreadPool.is_task_completed(_jobs[index].task)


func _focus(index: int) -> void:
	center = index
	_wanted.assign([index])
	if index > 0:
		_wanted.append(index - 1)
	if index + 1 < Route.ZONES.size():
		_wanted.append(index + 1)


func open(point: Vector3, preview: Arrival, journey: Journey) -> void:
	_last_z = point.z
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


# A far plane measures depth, not distance. At a 42 degree yaw on a
# 16:9 screen its outer corner could see 898 m along the valley. Keep
# even the corners inside the fogged horizon, independent of job timing.
func _fit_view() -> void:
	var basis := _eye.get_camera_transform().basis
	var lens := _eye.get_camera_projection()
	var reach := absf(basis.z.z) + absf(basis.x.z / lens.x.x) + absf(basis.y.z / lens.y.y)
	var depth := minf(SIGHT, HORIZON / maxf(1.0, reach))
	if not is_equal_approx(_eye.far, depth):
		_eye.far = depth


# Start sampling before a crossing, only when travelling towards it. A
# short retreat keeps these samples. Retreat farther and cancel the job.
func _approaching(z: float, movement: float) -> int:
	var progress := -z - center * Route.LENGTH
	var step := 1 if progress > Route.LENGTH * 0.5 else -1
	var index := center + step * 2
	if index < 0 or index >= Route.ZONES.size():
		return -1
	var distance := Route.LENGTH - progress if step > 0 else progress
	if distance <= APPROACH + HYSTERESIS and _jobs.has(index):
		return index
	return index if distance <= APPROACH and movement * step > 0.001 else -1


func follow(point: Vector3) -> void:
	_fit_view()
	var movement := _last_z - point.z
	_last_z = point.z
	# At the switch the next strip is still 768 m away. Even the camera
	# cannot see it yet. Do not thrash when backing through a gate.
	var index := Route.zone_at(point.z)
	if index != center and absf(point.z + (center + 0.5) * Route.LENGTH) > Route.LENGTH * 0.5 + HYSTERESIS:
		_focus(index)
	if _busy:
		_budget.start(_resume, FRAME_USEC)
		_resume.emit()
		return
	# Outside initial generation there is at most one worker and a single
	# in-flight scene operation. Recheck demand if the player turned back.
	var next := -1
	for wanted in _wanted:
		if not resident.has(wanted):
			next = wanted
			break
	var shifting := next >= 0 or resident.size() != _wanted.size()
	if not shifting:
		next = _approaching(point.z, movement)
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
	if not shifting:
		return
	_budget.start(_resume, FRAME_USEC)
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
