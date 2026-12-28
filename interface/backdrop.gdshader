shader_type canvas_item;
render_mode unshaded;

// The hall light falls on the active portrait. The rest of the painted
// scenery stays in the shadows behind the numbers and the control hints.
uniform float focus = 0.5;
uniform float span = 0.22;
uniform float strength = 1.0;
uniform bool tome = false;

void fragment() {
	vec2 uv = UV;
	vec3 ink = vec3(0.019, 0.046, 0.075);
	float edge = smoothstep(0.70, 1.03, uv.y);
	if (tome) {
		uv.y = clamp((UV.y - 0.094) / 0.906, 0.0, 1.0);
		vec3 page = texture(TEXTURE, uv).rgb;
		float glow = 0.51 + 0.25 * sin(TIME * 1.4) + 0.18 * sin(TIME * 2.7);
		float aura = 1.0 - smoothstep(0.02, 0.235, length((uv - vec2(0.692, 0.24)) * vec2(1.7, 1.0)));
		page += vec3(0.01, 0.15, 0.21) * aura * glow;
		float candle = 1.0 - smoothstep(0.0, 0.14, length((uv - vec2(0.95, 0.235)) * vec2(1.7, 1.0)));
		page += vec3(0.11, 0.06, 0.0) * candle * (0.6 + 0.16 * sin(TIME * 5.2) + 0.14 * sin(TIME * 8.3));
		COLOR = vec4(mix(ink, page, (0.34 + 0.66 * smoothstep(0.18, 0.55, uv.x)) * (1.0 - edge * 0.3)), COLOR.a);
	} else {
		float offset = uv.x - focus;
		uv.x = clamp(offset + 0.5, 0.0, 1.0);
		vec3 hall = texture(TEXTURE, uv).rgb;
		float pool = 1.0 - smoothstep(span * 0.46, span * 1.42, abs(offset));
		float exposure = (0.125 + pool * 0.77) * strength * (1.0 - 0.62 * edge);
		COLOR = vec4(mix(ink, hall, exposure), COLOR.a);
	}
}
