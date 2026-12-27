shader_type spatial;
render_mode world_vertex_coords, specular_disabled, cull_disabled;
#include "res://levels/world/wind.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 rest;
varying vec2 canopy_uv;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[1].xyz);
	float height = max(0.0, VERTEX.y - base.y);
	float flex = smoothstep(1.8, 9.0, height / scale);
	float phase = dot(base.xz, vec2(2.31, 4.77));
	vec2 wind = wind_at(base.xz, phase, TIME);
	if (COLOR.a > 0.08 && COLOR.a < 0.45) {
		// Blossom only. A gust moves a petal away from its own tree. Shrink
		// near the ground so the return to the canopy is invisible.
		float id = phase + 155.3 * COLOR.a;
		float age = fract(id + TIME * (0.157 + 0.041 * sin(id)));
		float roll = TIME * 3.3 + id;
		vec3 petal = VERTEX - base;
		petal.yz = mat2(vec2(cos(roll), sin(roll)), vec2(-sin(roll), cos(roll))) * petal.yz;
		VERTEX = base + petal * smoothstep(0.0, 0.08, min(age, 1.0 - age));
		VERTEX.xz += scale * vec2(sin(id), cos(id)) * (2.12 + 0.95 * cos(id * 1.32));
		VERTEX.xz += age * (vec2(3.1, 1.57) + wind) + 0.48 * vec2(cos(roll), sin(roll * 0.7));
		VERTEX.y += scale * (4.38 + sin(id * 0.61)) * (1.0 - age) + 0.09 * sin(roll);
		COLOR.a = 1.0;
	}
	// The root and collision trunk stay planted. Branches lag the tips.
	vec2 branch = VERTEX.xz - base.xz;
	rest = VERTEX - base;
	vec3 axis = abs(NORMAL);
	canopy_uv = axis.y > max(axis.x, axis.z) ? rest.xz : (axis.x > axis.z ? rest.zy : rest.xy);
	float flutter = sin(phase + dot(branch, vec2(1.2, 1.7)) + TIME * 2.7);
	VERTEX.xz += height * flex * wind * 0.055;
	VERTEX.y += length(branch) * flex * flutter * 0.045;
	COLOR.rgb *= 0.98 + (0.09 + COLOR.a * 0.06) * sin(phase);
}

void fragment() {
	vec3 tint = COLOR.rgb;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	// Alpha distinguishes bark and foliage. Project onto the rest pose so
	// dapple and bark grain travel with each branch as it sways.
	if (COLOR.a > 0.5) {
		float clusters = texture(grain, canopy_uv * 0.26).r;
		float detail = texture(grain, canopy_uv * 1.43).r;
		float dapple = smoothstep(0.37, 0.72, 0.56 * clusters + 0.44 * detail);
		float light = mix(0.82, 1.18, dapple) + (detail - 0.5) * 0.24;
		vec3 up = VIEW_MATRIX[1].xyz;
		n = normalize(n + up * 0.41);
		tint *= light;
		tint += vec3(0.055, 0.034, 0.004) * dapple;
	} else {
		vec2 p = canopy_uv;
		float knots = texture(grain, p * vec2(0.19, 0.07)).r;
		float fiber = texture(grain, p * vec2(2.1, 0.13) + knots * 0.17).r;
		tint *= (0.82 + 0.68 * (fiber - 0.36)) * mix(0.54, 1.07, smoothstep(-0.3, 1.42, rest.y));
	}
	NORMAL = n;
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(max(tint, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
}
