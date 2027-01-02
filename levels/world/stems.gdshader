shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"
#include "res://levels/world/brush.gdshaderinc"

// The same mesh and batch carry the flowers and the insects. Vary their
// path and wingbeat at the roots so individual plants need no updates.
vec3 visitor(vec3 base, vec3 point, mat3 basis, float phase, float t, vec3 eye) {
	float random = fract(phase * 0.17254);
	float size = 1.0 - smoothstep(13.0, 20.0, distance(eye, base));
	if (random > 0.096 || size <= 0.0) {
		return base;
	}
	float scale = length(basis[1]);
	vec3 wing = transpose(basis) * (point - base) / (scale * scale);
	float arc = t * (0.85 + random * 2.16) + phase;
	float beat = 0.43 + 0.98 * sin(arc * 37.73);
	wing.y += abs(wing.x) * sin(beat);
	wing.x *= cos(beat);
	vec2 along = normalize(vec2(1.34 * cos(arc), 1.49 * cos(2.0 * arc)));
	vec2 drift = vec2(1.34 * sin(arc), 0.745 * sin(2.0 * arc));
	float h = 0.84 + 0.26 * cos(arc) + 0.12 * sin(arc * 3.18) + 0.034 * sin(arc * 16.0);
	vec2 wings = mat2(vec2(along.y, -along.x), along) * wing.xz;
	return base + vec3(drift.x, h * scale, drift.y) + size * vec3(wings.x, wing.y, wings.y);
}

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float phase = dot(base.xz, vec2(7.21, 2.4));
	if (COLOR.a < 0.4) {
		VERTEX = visitor(base, VERTEX, mat3(MODEL_MATRIX), phase, TIME, CAMERA_POSITION_WORLD);
		COLOR.rgb *= 1.24;
	} else {
		float h = max(0.0, VERTEX.y - base.y);
		float supple = 1.0 - INSTANCE_CUSTOM.r;
		vec2 wind = wind_at(base.xz, phase, TIME) * (0.18 * supple);
		VERTEX += supple * part_foliage(base, mix(base,VERTEX,.62), .84, h, .92);
		VERTEX.xz += wind * h * smoothstep(0.0, 0.81, h);
		VERTEX.y -= h * dot(wind, wind) * 0.5;
		if (COLOR.a < 0.93) {
			// Poppies and blue cornflowers form small interleaved drifts.
			float band = sin(base.x * 0.68 + sin(base.z * 1.2)) + 0.69 * sin(base.z * 0.86);
			float red = smoothstep(0.68, 0.88, band);
			float blue = smoothstep(0.61, 0.92, -band);
			if (COLOR.a > 0.74) {
				COLOR.rgb = mix(COLOR.rgb, vec3(0.36, 0.438, 0.903), blue * 0.83);
				COLOR.rgb = mix(COLOR.rgb, vec3(0.884, 0.149, 0.069), red * 0.92);
			} else {
				COLOR.rgb = mix(COLOR.rgb, vec3(0.164, 0.095, 0.08), red);
			}
		}
		COLOR.rgb *= mix(0.57, 1.0, smoothstep(-0.15, 0.38, h)) + 0.09 * sin(phase);
		// Shorten burned crops above the root. The blackened stubble
		// still sits in the original furrow when the wind blows.
		float ash = INSTANCE_CUSTOM.r;
		VERTEX.y -= h * ash * (0.81 + 0.086 * sin(phase * 2.3));
		COLOR.rgb = mix(COLOR.rgb, vec3(.128, .096, .075) + .05 * sin(phase), sqrt(ash));
		COLOR.rgb += vec3(.73, .098, .015) * INSTANCE_CUSTOM.g * (0.21 + 0.57 * h);
	}
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(VIEW_MATRIX[1].xyz + n * 0.44);
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
