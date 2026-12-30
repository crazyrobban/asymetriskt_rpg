shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 dx = vec2(SCREEN_PIXEL_SIZE.x, 0.0);
	vec2 dy = vec2(0.0, SCREEN_PIXEL_SIZE.y);
	vec4 source = texture(frame, SCREEN_UV);
	vec3 a = texture(frame, SCREEN_UV - dx).rgb;
	vec3 b = texture(frame, SCREEN_UV + dx).rgb;
	vec3 c = texture(frame, SCREEN_UV - dy).rgb;
	vec3 d = texture(frame, SCREEN_UV + dy).rgb;

	// Emphasize fine texture, tapering off at silhouettes and bright highlights.
	vec3 low = min(source.rgb, min(min(a, b), min(c, d)));
	vec3 high = max(source.rgb, max(max(a, b), max(c, d)));
	float contrast = dot(high - low, vec3(0.2126, 0.7152, 0.0722));
	float gain = 1.7 * (1.0 - smoothstep(0.06, 0.58, contrast));
	vec3 detail = source.rgb - (a + b + c + d) * 0.25;
	vec3 correction = clamp(detail * gain, vec3(-0.09), vec3(0.09));
	// Lift the lowest six steps above 8-bit rounding. Zero still bypasses this pass.
	float strength = max(amount, 0.25 * sqrt(amount));
	COLOR = vec4(clamp(source.rgb + strength * correction, 0.0, 1.0), source.a);
}
