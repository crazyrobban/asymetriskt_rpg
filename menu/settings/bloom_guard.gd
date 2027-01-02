extends CompositorEffect
## The Forward+ glow pyramid can turn a single NaN into a wide white spot.
## Repair only non-finite scene samples, before the first downsample.
## The workgroup shares its original colours so adjacent bad pixels never
## race another thread's write. No full-size intermediate image is needed.

const SOURCE := """
#version 450
layout(local_size_x = 8, local_size_y = 8) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict image2D scene;
shared vec4 tile[64];

bool invalid(vec4 sample_color) {
	return any(isnan(sample_color)) || any(isinf(sample_color));
}

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	ivec2 last = imageSize(scene) - 1;
	uint i = gl_LocalInvocationIndex;
	vec4 pixel = imageLoad(scene, min(p, last));
	tile[i] = pixel;
	barrier();
	if (!invalid(pixel) || any(greaterThan(p, last))) return;
	vec4 other = tile[i ^ 1u];
	if (invalid(other)) other = tile[i ^ 8u];
	if (invalid(other)) other = tile[i ^ 9u];
	imageStore(scene, p, invalid(other) ? vec4(0., 0., 0., 1.) : other);
}
"""

var _device: RenderingDevice
var _shader: RID
var _pipeline: RID


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	RenderingServer.call_on_render_thread(_setup)


func _setup() -> void:
	_device = RenderingServer.get_rendering_device()
	if not _device:
		return
	var source := RDShaderSource.new()
	source.source_compute = SOURCE
	var code := _device.shader_compile_spirv_from_source(source)
	if not code.compile_error_compute.is_empty():
		push_error(code.compile_error_compute)
		return
	_shader = _device.shader_create_from_spirv(code)
	_pipeline = _device.compute_pipeline_create(_shader)


func _render_callback(_kind: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not buffers or not _pipeline.is_valid():
		return
	var size := buffers.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	for view in buffers.get_view_count():
		var image := RDUniform.new()
		image.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		image.binding = 0
		image.add_id(buffers.get_color_layer(view))
		var bindings := UniformSetCacheRD.get_cache(_shader, 0, [image])
		var list := _device.compute_list_begin()
		_device.compute_list_bind_compute_pipeline(list, _pipeline)
		_device.compute_list_bind_uniform_set(list, bindings, 0)
		_device.compute_list_dispatch(list, (size.x + 7) / 8, (size.y + 7) / 8, 1)
		_device.compute_list_end()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _shader.is_valid():
		# Freeing the shader also retires its dependent pipeline and sets.
		_device.free_rid(_shader)
