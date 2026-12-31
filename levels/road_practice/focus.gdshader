shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float far_edge;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float z = textureLod(depth, uv, 0.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		z = z * 2.0 - 1.0;
	#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, z, 1.0);
	float blur = smoothstep(far_edge, far_edge + 5.3, -view.z / view.w);
	float level = blur * log2(max(1.0, VIEWPORT_SIZE.y / 89.0));
	vec2 span = vec2(5.4) * blur / vec2(1280.0, 720.0);
	vec3 color = textureLod(frame, uv, level).rgb * 0.25;
	for (int i = 0; i < 6; i++) {
		float theta = 2.4 * float(i);
		vec2 offset = span * vec2(sin(theta), cos(theta)) * sqrt(float(i) / 5.0);
		color += textureLod(frame, uv + offset, level).rgb * 0.125;
	}
	float paper = 1.0 - smoothstep(0.24, 0.60, uv.x);
	float edge = smoothstep(0.36, 0.78, length((uv - vec2(0.67, 0.49)) * vec2(1.37, 1.0)));
	vec3 ink = vec3(0.018, 0.041, 0.065);
	vec3 haze = vec3(0.07, 0.13, 0.18);
	if (!OUTPUT_IS_SRGB) {
		ink = pow(ink, vec3(2.2));
		haze = pow(haze, vec3(2.2));
	}
	color = mix(color, haze, blur * 0.57);
	color *= 1.0 - 0.52 * smoothstep(0.67, 1.0, uv.y);
	ALBEDO = mix(color, ink, 1.0 - (1.0 - 0.91 * paper) * (1.0 - 0.57 * edge));
}
