shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying float phase;
varying float life;
varying float weight;

void vertex() {
	// Each puff keeps drifting from the position the wing had when it
	// was released. Expand it as it cools, fading before reaching the lens.
	life = INSTANCE_CUSTOM.y;
	phase = fract(float(INSTANCE_ID) * 0.618);
	vec4 center = MODEL_MATRIX[3];
	float radius = length(MODEL_MATRIX[0].xyz) * (0.63 + 1.24 * life);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * radius, INV_VIEW_MATRIX[1] * radius,
			INV_VIEW_MATRIX[2], center);
	float distance_to_eye = length(CAMERA_POSITION_WORLD - center.xyz);
	weight = smoothstep(0.9, 3.28, distance_to_eye) * smoothstep(0.01, 0.17, life);
	weight *= 1.0 - smoothstep(0.23, 1.0, life);
}

void fragment() {
	vec2 q = UV * 0.34 + vec2(phase, life * 0.36);
	float curls = texture(clouds, q).r;
	float grit = texture(clouds, q * 2.67 - curls * 0.17).r;
	float plume = 1.0 - 2.0 * length(UV - 0.5);
	float fog = plume + (curls - 0.5) * 0.67 + (grit - 0.5) * 0.33;
	vec3 ash = mix(vec3(0.077, 0.059, 0.084), vec3(0.31, 0.089, 0.028), (1.0 - life) * grit);
	ALBEDO = OUTPUT_IS_SRGB ? ash : pow(ash, vec3(2.2));
	ALPHA = 0.52 * smoothstep(0.02, 0.94, fog) * smoothstep(0.0, 0.27, plume) * weight;
}
