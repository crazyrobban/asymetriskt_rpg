shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float fury = 0.0;
varying float offset;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec4 p = MODEL_MATRIX[3] + vec4(0.0, 2.77 * size, 0.0, 0.0);
	offset = dot(p.xz, vec2(0.16, 0.49));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], p);
	VERTEX.xy *= size;
}

void fragment() {
	float h = 1.0 - UV.y;
	vec2 p = vec2(UV.x * 0.67 + offset, h * 0.43 - TIME * 0.66);
	float wind = texture(grain, p).r - 0.5;
	float grit = texture(grain, p * 1.85 - vec2(wind, 0.34 * TIME)).r;
	float edge = abs(UV.x - 0.5 + h * (wind * 0.55 + 0.057));
	float flares = 0.83 - edge * 2.8 - h + wind * 0.55 + (grit - 0.52) * 0.61;
	float haze = 1.0 - smoothstep(0.13, 0.49, length(vec2(UV.x - 0.5, h * 0.51)));
	float heat = smoothstep(0.0, 0.8, flares);
	ALBEDO = mix(vec3(1.13, 0.105, 0.014), vec3(1.67, 1.02, 0.27), heat);
	vec3 cold = mix(vec3(0.34, 0.041, 0.85), vec3(0.74, 0.74, 1.59), heat);
	ALBEDO = mix(ALBEDO, cold, fury);
	ALPHA = (smoothstep(-0.15, 0.13, flares) + 0.28 * haze) * smoothstep(0.01, 0.052, h);
}
