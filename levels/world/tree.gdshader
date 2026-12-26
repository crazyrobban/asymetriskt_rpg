shader_type spatial;
render_mode world_vertex_coords, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[1].xyz);
	float height = max(0.0, VERTEX.y - base.y);
	float flex = smoothstep(1.8, 9.0, height / scale);
	float phase = dot(base.xz, vec2(2.31, 4.77));
	vec2 wind = wind_at(base.xz, phase, TIME);
	// The root and collision trunk stay planted. Branches lag the tips.
	vec2 branch = VERTEX.xz - base.xz;
	float flutter = sin(phase + dot(branch, vec2(1.2, 1.7)) + TIME * 2.7);
	VERTEX.xz += height * flex * wind * 0.055;
	VERTEX.y += length(branch) * flex * flutter * 0.045;
	COLOR.rgb *= 0.98 + 0.085 * sin(phase);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}
