shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled, alpha_to_coverage;
#include "res://levels/world/wind.gdshaderinc"

uniform sampler2D tussock : filter_linear_mipmap, repeat_disable;
uniform vec3 walker;
uniform vec3 trail;
varying vec3 pigment;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[1].xyz);
	float height = max(0.0, VERTEX.y - base.y);
	float tip = smoothstep(0.0, 0.44 * scale, height);
	vec2 wind = wind_at(base.xz, INSTANCE_CUSTOM.x * TAU, TIME);
	float flutter = sin(dot(VERTEX.xz, vec2(16.0, 7.0)) + TIME * 5.1);
	vec2 bend = wind * 0.417 + vec2(0.072, -0.061) * flutter;
	// Each tuft tests one short segment. A jump lifts the influence off the ground.
	vec3 offset = base - walker;
	if (dot(offset, offset) < 16.0) {
		vec3 step_line = trail - walker;
		float t = clamp(dot(offset, step_line) / max(0.001, dot(step_line, step_line)), 0.0, 1.0);
		vec3 away = offset - t * step_line;
		float pressure = (1.0 - smoothstep(0.028, 0.436, dot(away, away))) * (1.0 - 0.41 * t);
		bend += pressure * (away.xz * inversesqrt(0.019 + dot(away.xz, away.xz)) - bend);
		VERTEX.y -= height * pressure * 0.37;
	}
	if (UV.x > 0.5) {
		VERTEX.y += height * (0.52 * (INSTANCE_CUSTOM.x - 0.5) + 0.35 * (UV.x - 1.5));
	}
	VERTEX.xz += height * tip * bend;
	VERTEX.y -= height * tip * dot(bend, bend) * 0.52;
	// Sink tips into the soil before the entire tile leaves visibility range.
	float far_edge = 74.0 + INSTANCE_CUSTOM.x * 17.0;
	float fade = smoothstep(41.0, far_edge, distance(CAMERA_POSITION_WORLD, base));
	VERTEX.y -= fade * (height + 0.18);
	vec3 hue = mix(vec3(0.24, 0.409, 0.139), vec3(0.618, 0.674, 0.25), INSTANCE_CUSTOM.y);
	hue = mix(hue, mix(vec3(0.46, 0.36, 0.16), vec3(0.83, 0.64, 0.29), INSTANCE_CUSTOM.y), INSTANCE_CUSTOM.z);
	hue = mix(hue, vec3(0.91, 0.83, 0.44), tip * tip * (0.07 + INSTANCE_CUSTOM.x * 0.16));
	pigment = hue * (0.65 + 0.401 * tip + wind.x * tip * 0.14 + flutter * 0.032);
	NORMAL = normalize(vec3(0.17 * NORMAL.x + bend.x, 1.0, 0.17 * NORMAL.z + bend.y));
}

void fragment() {
	vec3 base = pigment;
	float coverage = 1.0;
	if (UV.x > 0.5) {
		vec4 spray = texture(tussock, UV - vec2(1.0, 0.0), -0.91);
		coverage = spray.a * (1.0 - 0.64 * smoothstep(0.64, 1.0, UV.y));
		float value = dot(spray.rgb, vec3(0.31, 0.56, 0.13));
		base *= vec3(0.308) + value * 1.391;
	}
	ALPHA = coverage;
	ALPHA_SCISSOR_THRESHOLD = 0.62;
	ALPHA_ANTIALIASING_EDGE = 0.29;
	ALPHA_TEXTURE_COORDINATE = UV.x > 0.5 ? UV * vec2(textureSize(tussock, 0)) : FRAGCOORD.xy;
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(max(base, vec3(0.0)), vec3(2.2));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
}
