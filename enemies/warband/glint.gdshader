shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// A short flash at the stirrup marks the instant the arbalist commits to aim.
void vertex() {
	float radius = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX[3] + vec4(VERTEX.xy * radius, 0.0, 0.0));
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float r = length(p);
	float ray = min(p.x, p.y * 1.6);
	float star = exp(-ray * 27.0) * max(0.0, 1.0 - r);
	ALBEDO = mix(vec3(1.0, 0.12, 0.025), vec3(1.0, 0.9, 0.62), 1.0 - smoothstep(0.0, 0.34, r));
	ALPHA = clamp(star + 1.8 * exp(-5.4 * r), 0.0, 1.0);
}
