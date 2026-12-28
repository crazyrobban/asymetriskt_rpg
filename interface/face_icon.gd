extends Control
## Render a local copy of the saved face once, then release the rig. The small
## portrait texture stays valid when the lobby is hidden during play.

const Stage := preload("res://characters/portrait_stage.tscn")
const Model := preload("res://player/class_model.gd")
const Style := preload("res://interface/style.gd")
var _role := ""
var _look := {}
var _stage: SubViewport
var _model: Model


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func display(character: Dictionary) -> void:
	var role: String = character.get("base_class", "")
	var look: Dictionary = character.get("appearance", {})
	if _role == role and _look == look:
		return
	_role = role
	_look = look
	queue_redraw()
	if _role.is_empty() or DisplayServer.get_name() == "headless":
		clear()
		return
	if not _stage:
		_stage = Stage.instantiate()
		_stage.size = Vector2i(168, 168)
		add_child(_stage)
	if is_instance_valid(_model):
		_model.free()
	_model = Model.new(_role, _look)
	_stage.add_child(_model)
	_model.rotate_y(0.18)
	var h: float = _model.appearance.height / 180.0
	var camera: Camera3D = _stage.get_node("Camera")
	camera.fov = 18.0
	camera.position = Vector3(0, 1.67, -1.30) * h
	camera.look_at(Vector3.UP * 1.64 * h)
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	# UPDATE_ONCE is consumed inside the renderer. The node's property
	# can still read UPDATE_ONCE after the frame is complete.
	RenderingServer.frame_post_draw.connect(_release.bind(_model.get_instance_id()), CONNECT_ONE_SHOT)


func _release(model_id: int) -> void:
	if is_instance_valid(_model) and _model.get_instance_id() == model_id:
		_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_model.queue_free()
		_model = null


func clear() -> void:
	if _stage:
		_stage.queue_free()
		_stage = null
	_model = null


func _draw() -> void:
	paint(self, size * 0.5, minf(size.x, size.y) * 0.5 - 2)


func paint(canvas: Control, center: Vector2, radius: float) -> void:
	if not _role:
		return
	var accent: Color = Style.ROLE.get(_role, Style.GOLD)
	canvas.draw_circle(center, radius, Style.INK)
	canvas.draw_circle(center, radius, Color(accent, 0.35))
	if _stage:
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 64:
			var axis := Vector2.from_angle(i * TAU / 64)
			points.append(center + axis * radius)
			uv.append(Vector2.ONE * 0.5 + axis * 0.5)
		canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, _stage.get_texture())
	else:
		Style.mark(canvas, Style.role_icon(_role), center, radius, accent)
	canvas.draw_arc(center, radius, 0, TAU, 64, Style.BRASS, 1.5, true)
