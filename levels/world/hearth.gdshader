shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D smoke : repeat_enable, filter_linear_mipmap;
varying float phase;

void vertex() {
	// Turn each chimney's wisps towards the camera, keeping its base fixed.
	vec3 world = MODEL_MATRIX[3].xyz;
	phase = dot(world.xz, vec2(0.13, 0.076));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec2 drift = vec2(0.81, 0.42) * (1.7 + 0.52 * sin(phase + 0.66 * TIME));
	VERTEX.x += dot(drift, INV_VIEW_MATRIX[0].xz) * pow(1.0 - UV.y, 1.64);
}

void fragment() {
	float h = 1.0 - UV.y;
	vec2 p = vec2(UV.x * 0.43, (h - TIME * 0.147) * 0.37) + fract(phase);
	float billow = texture(smoke, p).r - 0.5;
	float eddy = texture(smoke, p * 1.6 + 0.41).r - 0.5;
	float lateral = UV.x - 0.5 + h * (0.32 * eddy + 0.1 * sin(phase + TIME * 0.78 - h * 9.0));
	float mask = 1.0 - smoothstep(0.0, 0.048 + h * 0.46, abs(lateral));
	ALBEDO = vec3(0.69, 0.7, 0.71);
	ALPHA = mask * smoothstep(0.0, 0.04, h) * (1.0 - smoothstep(0.19, 0.96, h)) *
			clamp(0.32 + billow * 0.68 + eddy * 0.52, 0.03, 0.57);
}
