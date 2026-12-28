shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"

varying vec3 pigment;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[1].xyz);
	float height = max(0.0, VERTEX.y - base.y);
	float tip = smoothstep(0.0, 0.44 * scale, height);
	vec2 wind = wind_at(base.xz, INSTANCE_CUSTOM.x * TAU, TIME);
	float flutter = sin(dot(VERTEX.xz, vec2(16.0, 7.0)) + TIME * 5.1);
	vec2 bend = wind * 0.42 + vec2(0.07, -0.06) * flutter;
	VERTEX.xz += height * tip * bend;
	VERTEX.y -= height * tip * dot(bend, bend) * 0.5;
	// Sink tips into the soil before the entire tile leaves visibility range.
	float far_edge = 39.0 + INSTANCE_CUSTOM.x * 6.0;
	float fade = smoothstep(23.0, far_edge, distance(CAMERA_POSITION_WORLD, base));
	VERTEX.y -= fade * (height + 0.18);
	vec3 hue = mix(vec3(0.22, 0.41, 0.13), vec3(0.64, 0.7, 0.25), INSTANCE_CUSTOM.y);
	hue = mix(hue, mix(vec3(0.46, 0.36, 0.16), vec3(0.83, 0.64, 0.29), INSTANCE_CUSTOM.y), INSTANCE_CUSTOM.z);
	// The root sits in occlusion. The moving wave shows the pale underside.
	hue = mix(hue, vec3(0.91, 0.83, 0.44), tip * tip * (0.07 + INSTANCE_CUSTOM.x * 0.16));
	pigment = hue * (0.43 + 0.68 * tip + wind.x * tip * 0.17 + flutter * 0.041);
	NORMAL = normalize(vec3(0.34 * NORMAL.x + bend.x, 1.0, 0.34 * NORMAL.z + bend.y));
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(max(pigment, vec3(0.0)), vec3(2.2));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
}
