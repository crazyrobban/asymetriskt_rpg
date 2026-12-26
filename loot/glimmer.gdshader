shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform bool sparkle = false;

void vertex() {
	// Face the camera and keep each particle's animated scale.
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * scale.x, INV_VIEW_MATRIX[1] * scale.y,
			INV_VIEW_MATRIX[2] * scale.z, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float radius = length(p);
	float halo = pow(max(1.0 - radius, 0.0), 2.5);
	float light = halo * (0.90 + 0.10 * sin(TIME * 2.4));
	if (sparkle) {
		float rays = max(0.0, 1.0 - pow(sqrt(p.x) + sqrt(p.y), 2.0));
		light = halo * 0.45 + rays * 2.2;
	}
	ALBEDO = tint.rgb * COLOR.rgb * light;
	ALPHA = tint.a * COLOR.a;
}
