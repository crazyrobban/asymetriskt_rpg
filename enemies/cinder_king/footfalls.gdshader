shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float now;
varying vec2 sole;
varying float contact;
varying float age;

void vertex() {
	sole = vec2(VERTEX.x, -VERTEX.z);
	contact = INSTANCE_CUSTOM.x < 0.0 ? INSTANCE_CUSTOM.y : -1.0;
	age = now - INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 p = sole;
	if (contact >= 0.0) {
		float r = length(p * vec2(1.25, 0.88));
		ALBEDO = vec3(0.012, 0.006, 0.021);
		ALPHA = 0.69 * (1.0 - smoothstep(0.19, 1.03, r)) * contact;
	} else {
		// Split the forward edge into the three talons of the imp.
		float heat = 1.0 - smoothstep(0.0, 1.21, age);
		float noise = texture(grain, p * 0.96).r;
		float heel = length((p + vec2(0, 0.19)) * vec2(1.08, 0.88)) - 0.305;
		vec2 toe = vec2(abs(p.x) - step(0.114, abs(p.x)) * 0.22, p.y - 0.21);
		float claw = length(toe * vec2(1.0, 0.3)) - 0.11;
		float pad = min(heel, claw) + 0.113 * (noise - 0.5);
		float line = 1.0 - smoothstep(0.0, 0.06, abs(pad));
		vec3 ember = vec3(1.0, 0.236, 0.024) * heat * (line * 0.71 + 0.52 * noise);
		ALBEDO = OUTPUT_IS_SRGB ? ember : pow(ember, vec3(2.2));
		ALPHA = 0.72 * (1.0 - smoothstep(-0.02, 0.06, pad)) * (1.0 - smoothstep(0.34, 2.06, age));
	}
}
