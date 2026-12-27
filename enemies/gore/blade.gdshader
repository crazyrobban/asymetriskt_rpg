shader_type spatial;
render_mode cull_disabled;

// Overlay only the cutting surface above the hilt (or on the axe cheeks).
uniform float start;
uniform float span;
uniform float load_amount;
uniform bool axe;
varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX += NORMAL * 0.00035;
}

float noise_at(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float reach = axe ? abs(local.x) : local.y;
	if (reach < start || (axe && local.y < 0.395)) {
		discard;
	}
	vec2 p = (axe ? local.yx : local.xy) * vec2(140.0, 48.0);
	float grain = noise_at(floor(p));
	float smear = 0.13*sin(1.7*p.x + p.y*0.19) + 0.16*grain;
	float depth = (reach - start)/span + smear + load_amount - 1.15;
	if (depth < 0.0 && (depth < -0.23 || grain < 0.82)) {
		discard;
	}
	ALBEDO = mix(vec3(0.095, 0.001, 0.003), vec3(0.42, 0.004, 0.008), grain);
	ROUGHNESS = 0.16;
	SPECULAR = 0.78;
}
