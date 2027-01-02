shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// A single batch of falling streaks, anchored in the world. The short and
// long drops travel at different speeds. Wrapping happens beyond the fade.
uniform sampler2D roof_map : filter_nearest, repeat_disable;
uniform vec2 roof_corner;
uniform float roof_span;
uniform float strength = 0.0;
varying float opacity;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float speed = mix(5.8, 10.1, COLOR.a);
	vec3 down = vec3(0.132 + 0.049 * COLOR.z, -1.0, 0.068);
	vec3 size = vec3(23.0, 14.0, 23.0);
	vec3 drift = down * speed * TIME;
	drift.xz += vec2(0.43, 0.27) * sin(TIME * 1.3 + COLOR.x * 5.2);
	vec3 d = mod(COLOR.rgb * size + drift - eye + 0.5 * size, size) - 0.5 * size;
	// Every corner of a drop uses the same height, even at a roof edge.
	vec2 cell = (eye.xz + d.xz - roof_corner) / roof_span;
	float ceiling = textureLod(roof_map, cell, 0.).r;
	float r = length(d);
	float fade = smoothstep(0.82, 2.7, r) * (1.0 - smoothstep(9.0, 11.35, r));
	fade *= 1.0 - smoothstep(5.4, 6.93, abs(d.y));
	fade *= smoothstep(.01, .16, eye.y + d.y - ceiling);
	float width = mix(0.0061, 0.018, smoothstep(1.0, 12.0, r));
	vec3 point = eye + d + INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) * width;
	point += down * (UV.y - 0.5) * mix(0.078, 0.24, COLOR.a);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point, 1.0);
	opacity = fade * mix(0.25, 0.51, COLOR.a) * strength;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.81, 0.89, 0.96) : vec3(0.62, 0.77, 0.91);
	ALPHA = opacity * (1.0 - p.y * p.y) * (1.0 - p.x * p.x);
}
